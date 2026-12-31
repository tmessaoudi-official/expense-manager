import 'dart:io';

import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the camera of the phone leaves in the folder of the app
/// (docs/spec/06-architecture.md §5.2).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final phone =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const camera = MethodChannel('plugins.flutter.io/image_picker');
  const pictures = PhonePictures();
  late File photo;
  late List<Object?> asked;

  setUp(() {
    final folder = Directory.systemTemp.createTempSync('camera');
    addTearDown(() => folder.deleteSync(recursive: true));
    photo = File('${folder.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
    asked = [];
    phone.setMockMethodCallHandler(camera, (call) async {
      asked.add((call.arguments as Map<Object?, Object?>)['source']);
      return photo.path;
    });
  });
  tearDown(() => phone.setMockMethodCallHandler(camera, null));

  test('a photo is read, and its file is deleted at once', () async {
    expect(await pictures.take(), [1, 2, 3]);
    expect(photo.existsSync(), isFalse);
    photo.writeAsBytesSync([4]);
    expect(await pictures.pick(), [4]);
    expect(photo.existsSync(), isFalse);
    // The camera, then the pictures of the phone.
    expect(asked, [0, 1]);
  });

  test('nobody took one', () async {
    phone.setMockMethodCallHandler(camera, (_) async => null);
    expect(await pictures.take(), isNull);
    expect(await pictures.pick(), isNull);
  });

  test('the camera is refused', () async {
    phone.setMockMethodCallHandler(
      camera,
      (_) => throw PlatformException(code: 'camera_access_denied'),
    );
    await expectLater(pictures.take(), throwsA(isA<NoCamera>()));
  });
}
