import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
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

/// What is in a backup. Throws [BackupRefused] when it cannot be read.
Future<Backup> readBackup(
  Uint8List file,
  String passphrase, {
  Progress? onProgress,
}) => _apart(_Reading(file, passphrase), onProgress);

/// The key of a file. Slow on purpose.
Future<SecretKeyData> keyOf(String passphrase, BackupHeader header) async {
  final key = await DartArgon2id(
    memory: header.cost.memory,
    iterations: header.cost.passes,
    parallelism: header.cost.lanes,
    hashLength: 32,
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
    final key = await keyOf(passphrase, header);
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
