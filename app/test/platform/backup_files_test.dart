import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:expense_manager/platform/backup_files.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the dialogs of the phone leave in the folder of the app (`TRU-006`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final phone =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  late Directory temporary;
  late List<String> asked;
  final before = FilePickerPlatform.instance;

  setUp(() {
    temporary = Directory.systemTemp.createTempSync('left');
    asked = [];
    final picker = FilePickerAndroid();
    FilePickerPlatform.instance = picker;
    phone
      ..setMockMethodCallHandler(paths, (_) async => temporary.path)
      ..setMockMethodCallHandler(picker.methodChannel, (call) async {
        asked.add(call.method);
        // It answers once a copy that was still going on is whole.
        if (call.method == 'retrieveLostData' && temporary.existsSync()) {
          File('${temporary.path}/late').writeAsStringSync('x');
        }
        return null;
      });
  });
  tearDown(() {
    FilePickerPlatform.instance = before;
    phone.setMockMethodCallHandler(paths, null);
    if (temporary.existsSync()) temporary.deleteSync(recursive: true);
  });

  test('goes with the rest, the name of a file picked last too', () async {
    Directory('${temporary.path}/file_picker/one').createSync(recursive: true);
    File('${temporary.path}/file_picker/one/a').writeAsStringSync('x');
    Directory('${temporary.path}/file_picker_save').createSync();
    File('${temporary.path}/file_picker_save/save1').writeAsStringSync('x');
    await const PhoneBackupFiles().forget();
    expect(temporary.listSync(), isEmpty);
    expect(asked, containsAll(['clear', 'retrieveLostData']));
  });

  group('a file that was saved leaves no copy on the phone', () {
    void answer(Object? Function() answer) {
      final picker = FilePickerPlatform.instance as FilePickerAndroid;
      phone.setMockMethodCallHandler(picker.methodChannel, (call) async {
        if (call.method == 'clear') return null;
        File('${temporary.path}/save1.tmp').writeAsStringSync('x');
        return answer();
      });
    }

    test('nor when the phone refused', () async {
      answer(() => throw PlatformException(code: 'full'));
      await expectLater(
        const PhoneBackupFiles().save('a.csv', Uint8List(3)),
        throwsA(isA<Exception>()),
      );
      expect(temporary.listSync(), isEmpty);
    });

    test('and what cannot be erased yet stops nothing', () async {
      temporary.deleteSync();
      await const PhoneBackupFiles().tidy();
    });
  });

  test('is not there', () async {
    temporary.deleteSync();
    await const PhoneBackupFiles().forget();
    expect(asked, contains('clear'));
  });
}
