import 'dart:io';

import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';

/// The phone's side is played by the test: a real Keystore is VER-001 and a
/// real Keychain VER-014.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final key = Uint8List.fromList(List.generate(keyLength, (i) => 255 - i));
  final values = <String, String>{};
  final options = <Map<Object?, Object?>>[];
  Object? answer;

  setUp(() {
    values.clear();
    options.clear();
    answer = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final arguments = call.arguments as Map<Object?, Object?>;
          options.add(arguments['options']! as Map<Object?, Object?>);
          if (answer case final PlatformException error) throw error;
          if (answer case final String text) return text;
          final name = arguments['key']! as String;
          if (call.method == 'write') {
            values[name] = arguments['value']! as String;
          }
          return call.method == 'read' ? values[name] : null;
        });
  });

  const vault = SecureKeyVault();

  test('gives back the key it was given, and nothing before that', () async {
    expect(await vault.read(), isA<KeyAbsent>());
    await vault.write(key);
    expect((await vault.read() as KeyFound).key, key);
  });

  test('asks the phone never to erase the key by itself', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await vault.write(key);
    await vault.read();
    debugDefaultTargetPlatformOverride = null;
    expect(options, hasLength(2));
    for (final sent in options) {
      expect(sent['resetOnError'], 'false');
    }
  });

  test('keeps the key out of the backups of an iPhone', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await vault.write(key);
    debugDefaultTargetPlatformOverride = null;
    expect(options.single['accessibility'], 'first_unlock_this_device');
  });

  test('an error is never "no key"', () async {
    answer = PlatformException(code: 'Exception encountered');
    expect(await vault.read(), isA<KeyUnreadable>());
    answer = PlatformException(
      code: 'Unexpected security result code',
      details: -25308,
    );
    expect(await vault.read(), isA<KeyLocked>());
  });

  test('a phone that refuses the key gives a reason, not an error', () async {
    final folder = Directory.systemTemp.createTempSync('ledger');
    addTearDown(() => folder.deleteSync(recursive: true));
    answer = PlatformException(code: 'Exception encountered');
    final opening = await openStore(
      folder: folder,
      vault: vault,
      newKey: () => key,
    );
    expect(
      opening,
      isA<StoreNeedsRecovery>().having(
        (opening) => opening.reason,
        'reason',
        RecoveryReason.keyNotKept,
      ),
    );
    expect(folder.listSync(), isEmpty);
  });

  test('a value that is not a key is unreadable, not absent', () async {
    for (final text in ['Data has been reset', '', 'AAAA']) {
      answer = text;
      expect(await vault.read(), isA<KeyUnreadable>(), reason: text);
    }
  });

  test('no other file names the storage package', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where(
          (file) => file.readAsStringSync().contains(
            'package:flutter_secure_storage',
          ),
        )
        .map((file) => file.path);
    expect(files, ['lib/platform/secure_key_vault.dart']);
  });
}
