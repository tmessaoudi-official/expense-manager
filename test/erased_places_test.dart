import 'dart:io';

import 'package:test/test.dart';

/// `TRU-006`: erasing takes the folder of the ledger, whatever is in it, its
/// key, each `Secret`, and all temporary files. This holds as long as the app
/// keeps nothing anywhere else (07-delivery.md §1.2). A new place comes here
/// only with the code that erases it.
void main() {
  final places = RegExp(
    r'getApplication\w+|getExternal\w*|getDir\(|codeCacheDir|noBackupFiles|'
    r'SecureKeyVault\.storage|package:\w*picker\w*/\w+|package:share_plus|'
    r'getTemporary\w+|getExternal\w+|getLibrary\w+|'
    r'getDownloads\w+|systemTemp|SharedPreferences|PreferenceManager|'
    'DataStore|openFileOutput|cacheDir|filesDir|FilesDir|openOrCreateDatabase|'
    r'\bstorage\.\w+|support\.path|'
    r'FlutterSecureStorage\(|UserDefaults|FileManager|SecItemAdd',
    caseSensitive: false,
  );

  const folders = [
    'app/lib', 'app/android/app/src/main', 'app/ios/Runner', //
    'packages/engines/lib', 'packages/store/lib',
    'packages/drive_access/lib', 'packages/drive_access/android', //
  ];
  final files = {
    for (final folder in folders)
      for (final file in Directory(folder).listSync(recursive: true))
        if (file is File &&
            RegExp(r'\.(dart|kt|java|swift)$').hasMatch(file.path))
          file.path: file.readAsStringSync(),
  };

  test('the app keeps things in the places that erasing knows', () {
    // One by one: a second use may be for another place.
    final found = [
      for (final MapEntry(key: path, value: text) in files.entries)
        for (final match in places.allMatches(text)) '$path: ${match[0]}',
    ];
    const dialogs = 'app/lib/platform/backup_files.dart';
    const former = 'app/lib/moving/former_files.dart';
    const pictures = 'app/lib/platform/receipt_pictures.dart';
    const shared = 'app/lib/platform/file_to_share.dart';
    const android =
        'app/android/app/src/main/kotlin/io/github/tmessaoudiofficial/'
        'expense_manager';
    expect(
      found,
      unorderedEquals([
        // The folder of the ledger.
        'app/lib/start/start.dart: getApplicationSupportDirectory',
        'app/lib/start/start.dart: support.path',
        // The folder around it: only marked as not for backups.
        'app/ios/Runner/AppDelegate.swift: FileManager',
        // Its key, and the secrets.
        'app/lib/platform/secure_key_vault.dart: FlutterSecureStorage(',
        // Read, written and forgotten.
        for (var use = 0; use < 3; use++)
          'app/lib/platform/secure_key_vault.dart: SecureKeyVault.storage',
        'app/lib/platform/secure_key_vault.dart: storage.read',
        'app/lib/platform/secure_key_vault.dart: storage.write',
        // The words that the reader of receipts knows: a copy of what the app
        // ships, the same for everyone.
        '$android/ReceiptReader.kt: codeCacheDir',
        // The photo of a receipt: deleted once it is read, and with the
        // temporary files when it was not.
        '$pictures: package:image_picker/image_picker',
        // A receipt picked among the files: the copy that the phone makes of
        // it is deleted once it is read, as those of the dialogs below.
        '$pictures: package:file_picker/file_picker',
        // An empty file, that says one may still come: a temporary one too.
        '$pictures: getTemporaryDirectory',
        // The backup of another app: a copy that is deleted once it is read,
        // and what its dialog copied.
        '$former: getTemporaryDirectory',
        '$former: package:file_picker/file_picker',
        // A receipt that the user shares: the copy of it that is given is
        // deleted once the dialog closed, and with the temporary files.
        '$shared: getTemporaryDirectory',
        '$shared: package:share_plus',
        // What the dialogs of the phone left.
        '$dialogs: getTemporaryDirectory',
        '$dialogs: package:android_file_picker/android_file_picker',
        '$dialogs: package:file_picker/file_picker',
      ]),
    );
  });

  test('no other package may keep something by itself', () {
    // A new one comes here once its code was read.
    expect(
      {
        for (final MapEntry(key: path, value: text) in files.entries)
          if (path.endsWith('.dart'))
            for (final match in RegExp(
              '^(?:import|export) .package:([a-z0-9_]+)/',
              multiLine: true,
            ).allMatches(text))
              match[1],
      },
      {
        // Ours.
        'drive_access', 'engines', 'expense_manager', 'store', //
        // Code alone.
        'archive',
        'crypto',
        'cryptography',
        'decimal',
        'drift',
        'ffi',
        'fl_chart',
        'flutter',
        'flutter_riverpod',
        'go_router',
        'http',
        'image',
        'intl',
        'material_ui',
        'pdfium_flutter',
        'sqlite3',
        'timezone',
        'uuid',
        'xml', //
        // What they keep is erased.
        'android_file_picker', 'file_picker', 'flutter_secure_storage',
        'path_provider', //
        // The words of the reminders that wait: erasing drops them all.
        'flutter_local_notifications', //
        // A photo that was not read, in the temporary files, and its path: the
        // next start reads it and forgets both.
        'image_picker', //
        // They ask the phone, and keep nothing.
        'local_auth', 'local_auth_android', 'local_auth_darwin', //
        // Its copy of what is shared is a temporary file.
        'share_plus', //
        // When the next backup is due, and nothing of the user.
        'workmanager', //
      },
    );
  });
}
