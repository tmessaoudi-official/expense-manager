import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;
import 'dart:typed_data';

import 'package:expense_manager/platform/network.dart';
import 'package:http/http.dart';
import 'package:store/store.dart' show readWholeJson;

/// Why Drive did not do what was asked.
enum DriveProblem {
  /// The token is of no use: the user has to connect again.
  connect,

  /// There is no room left on it.
  full,

  /// Not reached, or busy. Another time, perhaps.
  later,

  /// The file is not there any more.
  gone,

  /// It said no, or its answer makes no sense.
  refused,

  /// The file is no backup of this app.
  notABackup,

  /// The phone has no services of Google, or old ones.
  noServices,
}

final class DriveRefused implements Exception {
  const new(this.problem);

  final DriveProblem problem;

  @override
  String toString() => 'Drive refused: ${problem.name}'; // not shown: a log
}

/// A backup that lies on Drive.
final class DriveFile {
  const new({
    required this.id,
    required this.bytes,
    required this.storedAt,
    this.madeAt,
    this.phone,
    this.install,
    this.sha256,
  });

  factory read(Map<String, Object?> json) {
    if (json case {
      'id': final String id && != '',
      'createdTime': final String storedAt,
    }) {
      final properties = switch (json['appProperties']) {
        final Map<String, Object?> all => all,
        _ => const <String, Object?>{},
      };
      return DriveFile(
        id: id,
        // Drive writes it as a text.
        bytes: int.tryParse('${json['size']}') ?? 0,
        storedAt: DateTime.parse(storedAt).toUtc(),
        madeAt: DateTime.tryParse('${properties[_madeAt]}')?.toUtc(),
        phone: _textOf(properties[_phone]),
        install: _textOf(properties[_install]),
        sha256: _textOf(json['sha256Checksum']),
      );
    }
    throw const FormatException('no file of Drive'); // not shown: caught
  }

  static String? _textOf(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  final String id;
  final int bytes;

  /// By the clock of Drive.
  final DateTime storedAt;

  /// When the rows were read, by the clock of the phone.
  final DateTime? madeAt;

  /// The maker and the model of the phone it came from.
  final String? phone;

  /// Which install of the app sent it.
  final String? install;
  final String? sha256;
}

const _kind = 'kind';
const _madeAt = 'made_at';
const _phone = 'phone';
const _install = 'install';

/// Speaks to the Drive of the user, and sees there only what the app put there
/// (`https://developers.google.com/workspace/drive/api`). A request holds the
/// name of a file, the instant and the phone it was made on, and sealed bytes.
/// Every method throws [DriveRefused], and nothing else.
final class DriveClient {
  const new(this._network, this._token);

  final BaseClient _network;
  final String _token;

  /// How long an answer is waited for.
  static const patience = Duration(seconds: 20);

  /// The same for a whole backup.
  static const longPatience = Duration(minutes: 4);

  /// More than a list of a thousand files.
  static const int _room = 4 << 20;

  /// More than any ledger, and what a phone can still hold at once.
  static const int _largest = 256 << 20;

  static const _mostPages = 50;

  static const _folderType = 'application/vnd.google-apps.folder';
  static const _fileType = 'application/octet-stream';
  static const _fields =
      'id,size,createdTime,sha256Checksum,appProperties'; // not shown

  /// The address of the account the token is for.
  Future<String> account() async {
    final about = await _ask('GET', '/drive/v3/about', {
      'fields': 'user(emailAddress)',
    });
    if (about case {'user': {'emailAddress': final String address && != ''}}) {
      return address;
    }
    throw const DriveRefused(.refused);
  }

  /// Every backup, the newest first.
  Future<List<DriveFile>> list() async =>
      [for (final json in await _find('backup', _fields)) _fileOf(json)]
        ..sort((a, b) => b.storedAt.compareTo(a.storedAt));

  /// The folder of the backups, made when there is none.
  Future<String> folder(String name) async {
    final known = await _find('backups', 'id');
    final folder =
        known.firstOrNull ??
        await _ask(
          'POST',
          '/drive/v3/files',
          {'fields': 'id'},
          {
            'name': name,
            'mimeType': _folderType,
            'appProperties': {_kind: 'backups'},
          },
        );
    if (folder['id'] case final String id when id != '') return id;
    throw const DriveRefused(.refused);
  }

  /// Puts [bytes] into the [folder]. A transfer that is cut leaves nothing
  /// there. [isWanted] is asked just before they go.
  Future<DriveFile> send(
    Uint8List bytes, {
    required String folder,
    required String name,
    required DateTime madeAt,
    required String phone,
    required String install,
    required Future<bool> Function() isWanted,
  }) => _within(longPatience, (cut) async {
    final begin =
        AbortableRequest(
            'POST',
            _address('/upload/drive/v3/files', {
              'uploadType': 'resumable',
              'fields': _fields,
            }),
            abortTrigger: cut,
          )
          ..headers.addAll({
            'content-type': 'application/json; charset=UTF-8',
            'x-upload-content-type': _fileType,
            'x-upload-content-length': '${bytes.length}',
          })
          ..body = jsonEncode({
            'name': name,
            'parents': [folder],
            'appProperties': {
              _kind: 'backup',
              _madeAt: madeAt.toUtc().toIso8601String(),
              // Drive holds 124 bytes of a property, with its name.
              _phone: _short(phone),
              _install: install,
            },
          });
    final opened = await _send(begin);
    await _read(opened, _room);
    final place = Uri.tryParse(opened.headers['location'] ?? '');
    // The token goes nowhere else.
    if (place == null ||
        !place.isScheme('https') ||
        place.host != AppHost.drive.address) {
      throw const DriveRefused(.refused);
    }
    if (!await isWanted()) throw const DriveRefused(.later);
    final whole = AbortableRequest('PUT', place, abortTrigger: cut)
      ..headers['content-type'] = _fileType
      ..bodyBytes = bytes;
    return _fileOf(_json(await _read(await _send(whole), _room)));
  });

  /// What Drive holds of the file [id] now.
  Future<DriveFile> file(String id) async =>
      _fileOf(await _ask('GET', '/drive/v3/files/$id', {'fields': _fields}));

  /// The bytes of the file [id].
  Future<Uint8List> download(
    String id, {
    void Function(int bytes)? onProgress,
  }) => _within(
    longPatience,
    (cut) async => await _read(
      await _send(
        AbortableRequest(
          'GET',
          _address('/drive/v3/files/$id', {'alt': 'media'}),
          abortTrigger: cut,
        ),
      ),
      _largest,
      // The first line of ours is JSON: a film is not read to its end.
      first: 0x7b,
      onProgress: onProgress,
    ),
  );

  /// Drive keeps what is in its trash for thirty days.
  Future<void> trash(String id) =>
      _ask('PATCH', '/drive/v3/files/$id', {'fields': 'id'}, {'trashed': true});

  static String _short(String text) {
    var short = text;
    while (utf8.encode(short).length > 100) {
      short = String.fromCharCodes(short.runes.toList()..removeLast());
    }
    return short;
  }

  Uri _address(String path, Map<String, String> query) =>
      Uri.https(AppHost.drive.address, path, query);

  /// Everything of one [kind] that is not in the trash.
  Future<List<Map<String, Object?>>> _find(String kind, String fields) async {
    final found = <Map<String, Object?>>[];
    String? next;
    // One phone sends ten: a list that goes on and on is no answer.
    for (var pages = 0; pages < _mostPages; pages++) {
      final page = await _ask('GET', '/drive/v3/files', {
        'q':
            "appProperties has { key='$_kind' " // not shown: a query
            "and value='$kind' } " // not shown: a query
            'and trashed=false', // not shown: a query
        'fields': 'nextPageToken,files($fields)',
        'orderBy': 'createdTime desc', // not shown: a query
        'pageSize': '200',
        'pageToken': ?next,
      });
      if (page['files'] case final List<Object?> files) {
        found.addAll(files.whereType<Map<String, Object?>>());
      } else {
        throw const DriveRefused(.refused);
      }
      next = switch (page['nextPageToken']) {
        final String token => token,
        _ => null,
      };
      if (next == null) return found;
    }
    throw const DriveRefused(.refused);
  }

  Future<Map<String, Object?>> _ask(
    String method,
    String path,
    Map<String, String> query, [
    Map<String, Object?>? body,
  ]) => _within(patience, (cut) async {
    final request = AbortableRequest(
      method,
      _address(path, query),
      abortTrigger: cut,
    );
    if (body != null) {
      request
        ..headers['content-type'] = 'application/json; charset=UTF-8'
        ..body = jsonEncode(body);
    }
    return _json(await _read(await _send(request), _room));
  });

  /// Waiting no longer does not stop a request: the trigger does.
  Future<T> _within<T>(
    Duration within,
    Future<T> Function(Future<void> cut) what,
  ) async {
    final cut = Completer<void>();
    try {
      return await what(cut.future).timeout(within);
    } on ClientException {
      throw const DriveRefused(.later);
    } on TimeoutException {
      throw const DriveRefused(.later);
    } on IOException {
      // An encrypted connection that is refused is no ClientException.
      throw const DriveRefused(.later);
    } on FormatException {
      throw const DriveRefused(.refused);
    } finally {
      cut.complete();
    }
  }

  /// Sends it with the token, and throws for every answer but a good one.
  Future<StreamedResponse> _send(BaseRequest request) async {
    request.headers['authorization'] = 'Bearer $_token';
    final answer = await _network.send(request);
    // Drive answers 201 to some uploads.
    if (answer.statusCode case 200 || 201) return answer;
    final said = utf8.decode(await _read(answer, _room), allowMalformed: true);
    throw DriveRefused(_problemOf(answer.statusCode, said));
  }

  static DriveProblem _problemOf(int status, String said) => switch (status) {
    401 => .connect,
    403 when said.contains('storageQuotaExceeded') => .full,
    403
        when said.contains('ateLimitExceeded') ||
            said.contains('sharingRateLimit') =>
      .later,
    // The user took the permission back, or gave less than was asked.
    403 when said.contains('insufficient') => .connect,
    404 => .gone,
    408 || 429 || >= 500 => .later,
    _ => .refused,
  };

  Future<Uint8List> _read(
    StreamedResponse answer,
    int room, {
    int? first,
    void Function(int bytes)? onProgress,
  }) async {
    final bytes = BytesBuilder(copy: false);
    await for (final part in answer.stream) {
      if (bytes.isEmpty && part.isNotEmpty && (first ?? part[0]) != part[0]) {
        throw const DriveRefused(.notABackup);
      }
      bytes.add(part);
      if (bytes.length > room) {
        throw const FormatException('Far too long'); // not shown: caught
      }
      onProgress?.call(bytes.length);
    }
    return bytes.takeBytes();
  }

  static Map<String, Object?> _json(Uint8List bytes) =>
      readWholeJson(utf8.decode(bytes));

  static DriveFile _fileOf(Map<String, Object?> json) {
    try {
      return DriveFile.read(json);
    } on FormatException {
      throw const DriveRefused(.refused);
    }
  }
}
