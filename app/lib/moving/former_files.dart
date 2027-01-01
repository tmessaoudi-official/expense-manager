import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:engines/engines.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:store/store.dart';

/// The backup of another app, as it was read. The file itself is not kept.
typedef FormerFile = ({String name, String sha256, FormerLedger ledger});

/// Where the backup of another app comes from: the dialog of the phone.
abstract interface class FormerFiles {
  /// Null when the user closed the dialog. [onPicked] is called once they
  /// chose, before it is read. Throws [MovingFileRefused] for a file that is no
  /// such backup, and [FormerNotRead] when the phone did not give it.
  Future<FormerFile?> pick({void Function()? onPicked});
}

/// The phone did not give the file.
final class FormerNotRead implements Exception {
  const new();
}

final formerFilesProvider = Provider<FormerFiles>(
  (ref) => const PhoneFormerFiles(),
);

final class PhoneFormerFiles implements FormerFiles {
  const new();

  @override
  Future<FormerFile?> pick({void Function()? onPicked}) async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return null;
      onPicked?.call();
      if ((file.lengthSync() ?? 0) > movingFileLimits.bytes) {
        throw const MovingFileRefused(.tooLarge);
      }
      return await readFormerFile(
        file.name,
        file.readAsByteStream(),
        folder: await getTemporaryDirectory(),
      );
    } on PlatformException {
      throw const FormerNotRead();
    } finally {
      // Android copies what is picked into the folder of the app first.
      await FilePicker.clearTemporaryFiles();
    }
  }
}

/// Reads the backup whose bytes are [pieces], through a copy in [folder] that
/// does not outlive it: a database is read from a file.
Future<FormerFile> readFormerFile(
  String name,
  Stream<List<int>> pieces, {
  required Directory folder,
}) async {
  Directory? own;
  try {
    own = await folder.createTemp('former');
    final copy = File('${own.path}/backup');
    final sum = await _copied(pieces, copy);
    final clock = Stopwatch()..start();
    return (
      name: name,
      sha256: sum,
      ledger: await readMoneyManagerFile(
        copy.path,
        elapsed: () => clock.elapsed,
      ),
    );
  } on FileSystemException {
    throw const FormerNotRead();
  } finally {
    // What cannot be deleted now is at the next start.
    await own?.delete(recursive: true).then<void>((_) {}, onError: (_) {});
  }
}

/// Writes [pieces] in [to], and gives their SHA-256. A film is not copied to
/// its end.
Future<String> _copied(Stream<List<int>> pieces, File to) async {
  final sum = _Kept<crypto.Digest>();
  final into = crypto.sha256.startChunkedConversion(sum);
  final out = await to.open(mode: .writeOnly);
  var length = 0;
  try {
    await for (final piece in pieces) {
      length += piece.length;
      if (length > movingFileLimits.bytes) {
        throw const MovingFileRefused(.tooLarge);
      }
      into.add(piece);
      await out.writeFrom(piece);
    }
  } finally {
    await out.close();
  }
  into.close();
  return '${sum.value}';
}

final class _Kept<T> implements Sink<T> {
  late final T value;

  @override
  void add(T data) => value = data;

  @override
  void close() {}
}
