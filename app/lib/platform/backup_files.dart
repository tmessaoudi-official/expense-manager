import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:expense_manager/backup/backup_refused.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Where the user keeps the backups: the dialogs of the phone.
abstract interface class BackupFiles {
  /// Writes [bytes] where the user says. False when they closed the dialog.
  Future<bool> save(String name, Uint8List bytes);

  /// A file that the user picks, null when they closed the dialog. Throws
  /// [BackupRefused] for one that cannot be a backup.
  Future<Uint8List?> pick();

  /// Erases what is left of the files that were saved or picked before the app
  /// was closed: some phones are given a copy first.
  Future<void> tidy();

  /// Erases what the dialogs left in the app: a copy of what was picked, when
  /// the app was closed meanwhile, and its name.
  Future<void> forget();
}

final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const PhoneBackupFiles(),
);

final class PhoneBackupFiles implements BackupFiles {
  const new();

  /// More than any ledger, and what a phone can still hold at once.
  static const int _largest = 256 * 1024 * 1024;

  /// One piece of what goes to the phone.
  static const int _piece = 1024 * 1024;

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    // A file that is replaced stays as it is until all of the new one is there.
    // Not every phone can: then it is given whole.
    try {
      final saved = FilePicker.supportsSaveFileFromStream
          ? await FilePicker.saveFileFromStream(
              fileName: name,
              data: Stream.fromIterable([
                for (var from = 0; from < bytes.length; from += _piece)
                  Uint8List.sublistView(
                    bytes,
                    from,
                    min(from + _piece, bytes.length),
                  ),
              ]),
            )
          : await FilePicker.saveFile(fileName: name, bytes: bytes);
      return saved != null;
    } finally {
      await tidy();
    }
  }

  @override
  Future<void> tidy() async {
    // An iPhone keeps them in another folder than the one emptied here.
    for (final erase in [FilePicker.clearTemporaryFiles, _empty]) {
      try {
        await erase();
        // The file is saved, or not: that is what the user hears. The next
        // start of the app tries again.
        // ignore: avoid_catches_without_on_clauses
      } catch (_) {}
    }
  }

  @override
  Future<Uint8List?> pick() async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return null;
      if ((file.lengthSync() ?? 0) > _largest) {
        throw const BackupRefused(.tooLarge);
      }
      final read = BytesBuilder(copy: false);
      await for (final piece in file.readAsByteStream()) {
        // The first line of ours is JSON: a film is not read to its end.
        if (read.isEmpty && piece.isNotEmpty && piece.first != 0x7b) {
          throw const BackupRefused(.notABackup);
        }
        read.add(piece);
        if (read.length > _largest) throw const BackupRefused(.tooLarge);
      }
      return read.takeBytes();
    } on PlatformException {
      throw const BackupRefused(.notRead);
    } on FileSystemException {
      throw const BackupRefused(.notRead);
    } finally {
      // Android copies what is picked into the folder of the app first.
      await FilePicker.clearTemporaryFiles();
    }
  }

  @override
  Future<void> forget() async {
    if (FilePickerPlatform.instance case final FilePickerAndroid android) {
      // Told once, then forgotten. First, because it waits for the copy of a
      // choice that the phone gives back to an app it had closed.
      await android.retrieveLostData();
    }
    await FilePicker.clearTemporaryFiles();
    await _empty();
  }

  /// The package empties one folder of several. Nothing here is meant to last.
  Future<void> _empty() async {
    final temporary = await getTemporaryDirectory();
    if (!temporary.existsSync()) return;
    FileSystemException? stays;
    for (final one in temporary.listSync(followLinks: false)) {
      try {
        await one.delete(recursive: true);
      } on FileSystemException catch (problem) {
        // The others go all the same.
        stays = problem;
      }
    }
    if (stays != null) throw stays;
  }
}
