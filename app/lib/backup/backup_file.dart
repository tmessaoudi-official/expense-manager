import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/backup/backup_refused.dart';
import 'package:expense_manager/backup/sealed_blocks.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:store/store.dart';

/// Told how much is done, from 0 to 1. The passphrase takes a moment first, and
/// nothing is told then.
typedef Progress = void Function(double done);

/// Nothing is all of nothing.
double shareOf(int done, int all) => all == 0 ? 1 : done / all;

/// What a backup gives back: the rows, and the instant they were read: null in
/// a file of before that was written down.
typedef Backup = ({LedgerRows rows, DateTime? madeAt});

/// The file of a [backup], for whoever knows the [passphrase] (`TRU-002`).
/// It is opened again before it is given: a backup that nobody can read is
/// worse than none.
Future<Uint8List> writeBackup(
  Backup backup,
  String passphrase, {
  KeyCost cost = usualCost,
  Progress? onProgress,
}) {
  if (passphrase.isEmpty) {
    throw ArgumentError.value('', 'passphrase');
  }
  return _apart(_Writing(backup, passphrase, cost), onProgress);
}

/// The key that several files share, with what makes it again from its
/// passphrase. It opens them all: only the secure storage of the phone holds
/// it.
final class SharedKey {
  const new(this.bytes, this.salt, this.cost);

  /// What [write] gave. Null for anything else.
  static SharedKey? read(String? text) {
    if (text == null) return null;
    try {
      if (readWholeJson(text) case {
        'key': final String key,
        'salt': final String salt,
        'memory_kib': final int memory,
        'passes': final int passes,
        'lanes': final int lanes,
      }) {
        final (bytes, grains) = (base64Decode(key), base64Decode(salt));
        if (bytes.length == _keyLength && grains.length >= 16) {
          return SharedKey(bytes, grains, (
            memory: memory,
            passes: passes,
            lanes: lanes,
          ));
        }
      }
    } on FormatException {
      // It is asked for again.
    }
    return null;
  }

  final Uint8List bytes;
  final Uint8List salt;
  final KeyCost cost;

  String write() => jsonEncode({
    'key': base64Encode(bytes),
    'salt': base64Encode(salt),
    'memory_kib': cost.memory,
    'passes': cost.passes,
    'lanes': cost.lanes,
  });
}

/// A new key from the [passphrase], or the one it gave with this [salt].
Future<SharedKey> sharedKeyOf(
  String passphrase, {
  KeyCost cost = usualCost,
  Uint8List? salt,
}) {
  if (passphrase.isEmpty) {
    throw ArgumentError.value('', 'passphrase');
  }
  return _apart(_Making(passphrase, cost, salt), null);
}

/// Whether the [passphrase] opens what is sealed with [key].
Future<bool> opensWith(SharedKey key, String passphrase) =>
    _apart(_Trying(key, passphrase), null);

/// A file, and the mark of its bytes: SHA-256, in small hexadecimal digits.
typedef MarkedFile = ({Uint8List file, String sha256});

/// As [writeBackup], with a [key] that was made before.
Future<MarkedFile> writeBackupWith(SharedKey key, Backup backup) =>
    _apart(_WritingWith(key, backup), null);

/// What is in a backup. Throws [BackupRefused] when it cannot be read.
Future<Backup> readBackup(
  Uint8List file,
  String passphrase, {
  Progress? onProgress,
}) => _apart(_Reading(file, passphrase), onProgress);

const _keyLength = 32;

/// The key of a file. Slow on purpose.
Future<SecretKeyData> keyOf(String passphrase, BackupHeader header) async {
  final key = await DartArgon2id(
    memory: header.cost.memory,
    iterations: header.cost.passes,
    parallelism: header.cost.lanes,
    hashLength: _keyLength,
  ).deriveKeyFromPassword(password: passphrase, nonce: header.salt);
  return await key.extract();
}

/// Off the thread that draws the screen.
Future<T> _apart<T>(_Work<T> work, Progress? onProgress) async {
  final port = ReceivePort();
  final heard = port.listen((done) => onProgress?.call(done as double));
  try {
    return await _run(work, port.sendPort);
  } finally {
    await heard.cancel();
    port.close();
  }
}

/// On its own: what is sent to the other side takes all that surrounds it.
Future<T> _run<T>(_Work<T> work, SendPort port) =>
    Isolate.run(() => work.run(port.send));

sealed class _Work<T> {
  const new();

  Future<T> run(Progress onProgress);
}

final class _Writing extends _Work<Uint8List> {
  const new(this.backup, this.passphrase, this.cost);

  final Backup backup;
  final String passphrase;
  final KeyCost cost;

  @override
  Future<Uint8List> run(Progress onProgress) async {
    final header = BackupHeader.fresh(cost: cost);
    return _sealed(backup, await keyOf(passphrase, header), header, onProgress);
  }
}

final class _WritingWith extends _Work<MarkedFile> {
  const new(this.key, this.backup);

  final SharedKey key;
  final Backup backup;

  @override
  Future<MarkedFile> run(Progress onProgress) async {
    final file = _sealed(
      backup,
      SecretKeyData(key.bytes),
      BackupHeader.sharing(salt: key.salt, cost: key.cost),
      onProgress,
    );
    return (file: file, sha256: '${sha256.convert(file)}');
  }
}

final class _Making extends _Work<SharedKey> {
  const new(this.passphrase, this.cost, this.salt);

  final String passphrase;
  final KeyCost cost;
  final Uint8List? salt;

  @override
  Future<SharedKey> run(Progress onProgress) async {
    final header = switch (salt) {
      null => BackupHeader.fresh(cost: cost),
      final salt => BackupHeader.sharing(salt: salt, cost: cost),
    };
    final key = await keyOf(passphrase, header);
    return SharedKey(Uint8List.fromList(key.bytes), header.salt, cost);
  }
}

final class _Trying extends _Work<bool> {
  const new(this.key, this.passphrase);

  final SharedKey key;
  final String passphrase;

  @override
  Future<bool> run(Progress onProgress) async {
    // The very line that a file of this key will have.
    final header = BackupHeader.read(
      BackupHeader.sharing(salt: key.salt, cost: key.cost).bytes,
    );
    return listEquals((await keyOf(passphrase, header)).bytes, key.bytes);
  }
}

/// The file of a [backup], opened again before it is given.
Uint8List _sealed(
  Backup backup,
  SecretKeyData key,
  BackupHeader header,
  Progress onProgress,
) {
  final content = pack(backup);
  final file = sealBlocks(
    content,
    key: key,
    header: header,
    onProgress: (done) => onProgress(done / 2),
  );
  final read = openBlocks(
    file,
    key: key,
    header: BackupHeader.read(file),
    onProgress: (done) => onProgress((1 + done) / 2),
  );
  if (!listEquals(read, content)) {
    throw StateError('It reads otherwise'); // not shown: a fault of the app
  }
  return file;
}

final class _Reading extends _Work<Backup> {
  const new(this.file, this.passphrase);

  final Uint8List file;
  final String passphrase;

  @override
  Future<Backup> run(Progress onProgress) async {
    final header = BackupHeader.read(file);
    return unpack(
      openBlocks(
        file,
        key: await keyOf(passphrase, header),
        header: header,
        onProgress: onProgress,
      ),
    );
  }
}

const _about = 'ledger.json';
const _schema = 'schema';
const _madeAt = 'made_at';
final _table = RegExp(r'^rows/([a-z_]+)\.jsonl$');

/// A zip of the [backup]. It stays in memory: it is readable.
Uint8List pack(Backup backup) {
  final (:rows, :madeAt) = backup;
  final about = jsonEncode({
    _schema: rows.version,
    _madeAt: ?madeAt?.toUtc().toIso8601String(),
  });
  final archive = Archive()..addFile(ArchiveFile.string(_about, about));
  for (final MapEntry(key: table, value: lines) in rows.tables.entries) {
    archive.addFile(ArchiveFile.bytes('rows/$table.jsonl', lines));
  }
  return ZipEncoder().encodeBytes(archive);
}

Backup unpack(Uint8List content) {
  try {
    int? version;
    DateTime? madeAt;
    final tables = <String, Uint8List>{};
    for (final file in ZipDecoder().decodeBytes(content, verify: true)) {
      if (file.name == _about) {
        final about = readWholeJson(utf8.decode(file.content));
        version = about[_schema] as int?;
        if (about[_madeAt] case final String at) madeAt = DateTime.parse(at);
      } else if (_table.firstMatch(file.name)?[1] case final table?) {
        tables[table] = file.content;
      } else {
        throw const FormatException('unknown'); // refused below
      }
    }
    if (version == null) throw const FormatException('version');
    return (rows: (version: version, tables: tables), madeAt: madeAt);
  } on FormatException {
    throw const BackupRefused(.damaged);
  }
}
