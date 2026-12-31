import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drive_access/drive_access.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart';
import 'package:store/store.dart' show Change;

import '../phone.dart';
import '../rates/network.dart';
import 'fake_files.dart';

/// What was asked of Drive, whole.
typedef Asked = ({
  String method,
  Uri url,
  Map<String, String> headers,
  Uint8List body,
});

/// One file or folder of the Drive below.
final class Held {
  new({
    required this.id,
    required this.name,
    required this.properties,
    required this.at,
    this.bytes,
    this.parent,
  });

  final String id;
  final String name;
  final Map<String, Object?> properties;
  final DateTime at;
  Uint8List? bytes;
  final String? parent;
  bool isTrashed = false;
}

/// Stands for Google Drive, and for the rates like its parent: a list of files
/// by hand, which answers as the pages of Google say it does.
final class FakeDrive extends RecordingNetwork {
  final List<Asked> requests = [];
  final List<Held> held = [];
  final Map<String, Map<String, Object?>> _sessions = {};

  /// The tokens it takes. Null takes any.
  Set<String>? tokens;

  String address = 'quelquun@example.com';

  /// Answers this in the place of what was asked.
  Response? Function(Asked asked)? refuses;

  /// Like a phone without a connection.
  bool isAway = false;

  /// Keeps other bytes than the ones sent.
  bool isCareless = false;

  /// Says nothing of what the bytes add up to.
  bool isSilent = false;

  /// Answers 201 where it made something.
  bool says201 = false;

  /// Runs before an answer.
  Future<void> Function(Asked asked)? meanwhile;

  /// The clock of Drive, which is not the one of the phone.
  DateTime clock = DateTime.utc(2026, 12, 22, 8);
  int _made = 0;

  List<Held> get backups => [
    for (final one in held)
      if (one.bytes != null && !one.isTrashed) one,
  ];

  /// Lies there already.
  Held hold({
    Uint8List? bytes,
    String install = 'another',
    String phone = 'Autre Phone 3',
    DateTime? madeAt,
  }) {
    final one = Held(
      id: 'file${++_made}',
      name: 'x.backup',
      properties: {
        'kind': 'backup',
        'made_at': (madeAt ?? clock).toUtc().toIso8601String(),
        'phone': phone,
        'install': install,
      },
      at: clock = clock.add(const Duration(minutes: 1)),
      bytes: bytes ?? utf8.encode('{"x":1}'),
    );
    held.add(one);
    return one;
  }

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    if (request.url.host != AppHost.drive.address) {
      return await super.send(request);
    }
    final asked = (
      method: request.method,
      url: request.url,
      headers: request.headers,
      body: request is Request ? request.bodyBytes : Uint8List(0),
    );
    requests.add(asked);
    await meanwhile?.call(asked);
    if (isAway) throw ClientException('no connection', request.url);
    final response = refuses?.call(asked) ?? _answer(asked);
    final isMade = says201 && {'POST', 'PUT'}.contains(asked.method);
    return StreamedResponse(
      Stream.value(response.bodyBytes),
      isMade && response.statusCode == 200 ? 201 : response.statusCode,
      headers: response.headers,
      request: request,
    );
  }

  Response _answer(Asked asked) {
    final token = asked.headers['authorization']?.replaceFirst('Bearer ', '');
    if (token == null || !(tokens?.contains(token) ?? true)) {
      return Response('{"error":{"code":401}}', 401);
    }
    final Uri(:path, queryParameters: query) = asked.url;
    Map<String, Object?> body() =>
        jsonDecode(utf8.decode(asked.body)) as Map<String, Object?>;
    switch ((asked.method, path.split('/'))) {
      case ('GET', [..., 'about']):
        return _json({
          'user': {'emailAddress': address},
        });
      case ('GET', [..., 'v3', 'files']):
        final kind = RegExp("value='(.*?)'").firstMatch(query['q']!)![1];
        return _json({
          'files': [
            for (final one in held.reversed)
              if (!one.isTrashed && one.properties['kind'] == kind) _said(one),
          ],
        });
      case ('POST', ['', 'drive', ...]):
        return _json(_said(_keep(body(), null)));
      case ('POST', ['', 'upload', ...]):
        final session = 's${_sessions.length}';
        _sessions[session] = body();
        return Response(
          '',
          200,
          headers: {
            'location':
                'https://${AppHost.drive.address}/upload/drive/v3/files'
                '?upload_id=$session',
          },
        );
      case ('PUT', _):
        final bytes = Uint8List.fromList(asked.body);
        if (isCareless) bytes[bytes.length ~/ 2] ^= 1;
        return _json(_said(_keep(_sessions[query['upload_id']]!, bytes)));
      case (final method, [..., 'files', final id]):
        final one = held.where((one) => one.id == id).firstOrNull;
        if (one == null) return Response('{"error":{"code":404}}', 404);
        if (method == 'PATCH') {
          one.isTrashed = body()['trashed']! as bool;
          return _json({'id': id});
        }
        return query['alt'] == 'media'
            ? Response.bytes(one.bytes!, 200)
            : _json(_said(one));
      default:
        throw StateError('not known here: $asked');
    }
  }

  Held _keep(Map<String, Object?> body, Uint8List? bytes) {
    final one = Held(
      id: 'file${++_made}',
      name: body['name']! as String,
      properties: body['appProperties']! as Map<String, Object?>,
      parent: (body['parents'] as List?)?.single as String?,
      at: clock = clock.add(const Duration(minutes: 1)),
      bytes: bytes,
    );
    held.add(one);
    return one;
  }

  Map<String, Object?> _said(Held one) => {
    'id': one.id,
    'createdTime': one.at.toIso8601String(),
    'appProperties': one.properties,
    if (one.bytes case final bytes?) ...{
      'size': '${bytes.length}',
      if (!isSilent) 'sha256Checksum': '${sha256.convert(bytes)}',
    },
  };

  static Response _json(Map<String, Object?> body) => Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json; charset=UTF-8'},
  );
}

/// Stands for the services of Google on the phone.
final class FakeAccess implements DriveAccess {
  /// Why the next question gets no token.
  DriveAccessProblem? refuses;

  /// The token it gives until it is told to forget it.
  int number = 1;

  /// How often a page of Google was shown.
  int pages = 0;

  /// It never answers.
  bool isMute = false;
  bool isMuteWhenForgetting = false;

  @override
  Future<String> connect() async {
    pages++;
    return await token('');
  }

  @override
  Future<String> token(String account) async {
    if (isMute) await Completer<void>().future;
    if (refuses case final problem?) throw DriveAccessRefused(problem);
    return 'token-$number';
  }

  @override
  Future<void> forget(String token) async {
    if (isMuteWhenForgetting) await Completer<void>().future;
    if (token == 'token-$number') number++;
  }

  @override
  Future<String> phone() async => 'Marque Modèle 7';
}

/// Stands for the secure storage of the phone.
final class FakeSecrets implements Secrets {
  final Map<Secret, String> kept = {};

  /// It keeps nothing more.
  bool isStuck = false;

  /// It forgets only once this is done.
  Completer<void>? waits;

  /// It keeps what it is given, and says that it did not.
  bool isInDoubt = false;

  /// Runs before each answer.
  Future<void> Function(Secret name)? meanwhile;

  @override
  Future<String?> read(Secret name) async {
    await meanwhile?.call(name);
    return kept[name];
  }

  @override
  Future<bool> write(Secret name, String value) async {
    if (isStuck) return false;
    kept[name] = value;
    return !isInDoubt;
  }

  @override
  Future<bool> forget(Secret name) async {
    await waits?.future;
    if (isStuck) return false;
    kept.remove(name);
    return true;
  }
}

/// The app with this Drive, and keys that take no time.
List<Override> withDrive(
  FakeDrive drive, {
  FakeAccess? access,
  FakeSecrets? secrets,
  Change Function() change = testChange,
}) {
  final (way, kept) = (access ?? FakeAccess(), secrets ?? FakeSecrets());
  return [
    driveAccessProvider.overrideWithValue(way),
    secretsProvider.overrideWithValue(kept),
    driveBackupsProvider.overrideWithValue(
      DriveBackups(
        access: way,
        secrets: kept,
        network: drive,
        change: change,
        cost: cheap,
      ),
    ),
  ];
}
