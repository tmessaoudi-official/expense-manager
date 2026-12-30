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
    r'FlutterSecureStorage\(|UserDefaults|FileManager|SecItemAdd',
    caseSensitive: false,
  );

  test('the app keeps things in the places that erasing knows', () {
    final found = {
      for (final folder in [
        'app/lib', 'app/android/app/src/main', 'app/ios/Runner', //
        'packages/engines/lib', 'packages/store/lib',
        'packages/drive_access/lib', 'packages/drive_access/android', //
      ])
        for (final file in Directory(
          folder,
        ).listSync(recursive: true).whereType<File>())
          if (RegExp(r'\.(dart|kt|java|swift)$').hasMatch(file.path))
            for (final match in places.allMatches(file.readAsStringSync()))
              '${file.path}: ${match[0]}',
    };
    const dialogs = 'app/lib/platform/backup_files.dart';
    expect(found, {
      // The folder of the ledger.
      'app/lib/start/start.dart: getApplicationSupportDirectory',
      // Its key, and the secrets.
      'app/lib/platform/secure_key_vault.dart: FlutterSecureStorage(',
      'app/lib/platform/secure_key_vault.dart: SecureKeyVault.storage',
      // What the dialogs of the phone left.
      '$dialogs: getTemporaryDirectory',
      '$dialogs: package:android_file_picker/android_file_picker',
      '$dialogs: package:file_picker/file_picker',
    });
  });
}
