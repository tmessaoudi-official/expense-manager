import 'dart:async';
import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the camera of the phone leaves in the folder of the app
/// (docs/spec/06-architecture.md §5.2).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final phone =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const camera = MethodChannel('plugins.flutter.io/image_picker');
  const pictures = PhonePictures(pause: Duration.zero);
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  late File photo;
  late List<Object?> asked;
  late Directory folder;

  /// What the phone does while the user is at the camera or at their pictures.
  void answer(Object? Function() answer) =>
      phone.setMockMethodCallHandler(camera, (_) async => answer());

  setUp(() {
    folder = Directory.systemTemp.createTempSync('camera');
    addTearDown(() => folder.deleteSync(recursive: true));
    photo = File('${folder.path}/photo.jpg')..writeAsBytesSync([1, 2, 3]);
    asked = [];
    phone
      ..setMockMethodCallHandler(paths, (_) async => folder.path)
      ..setMockMethodCallHandler(camera, (call) async {
        asked.add((call.arguments as Map<Object?, Object?>)['source']);
        return photo.path;
      });
  });
  tearDown(
    () => phone
      ..setMockMethodCallHandler(camera, null)
      ..setMockMethodCallHandler(paths, null),
  );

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
    answer(() => null);
    expect(await pictures.take(), isNull);
    expect(await pictures.pick(), isNull);
  });

  test('what the camera wrote is deleted when they left it', () async {
    answer(() {
      File('${folder.path}/123e4567-e89b-12d3-a456-4266141740001234.jpg')
          .writeAsBytesSync([1]);
      return null;
    });
    expect(await pictures.take(), isNull);
    expect(folder.listSync().map((one) => one.path), [photo.path]);
  });

  test('the camera is refused', () async {
    answer(() => throw PlatformException(code: 'camera_access_denied'));
    await expectLater(pictures.take(), throwsA(isA<NoCamera>()));
  });

  test('a picture that does not come is said', () async {
    answer(() => throw PlatformException(code: 'no_valid_image_uri'));
    await expectLater(pictures.pick(), throwsA(isA<PhotoNotRead>()));
    answer(() => '${folder.path}/nothing.jpg');
    await expectLater(pictures.pick(), throwsA(isA<PhotoNotRead>()));
    await expectLater(pictures.take(), throwsA(isA<PhotoNotRead>()));
    // Nothing is left to wait for at the next start.
    expect(folder.listSync().map((one) => one.path), [photo.path]);
  });

  test('a part of a picture that did not come goes at once', () async {
    final other = Directory('${folder.path}/share')..createSync();
    answer(() {
      File('${folder.path}/123e4567-e89b-12d3-a456-426614174000/a.jpg')
        ..parent.createSync()
        ..writeAsBytesSync([1]);
      throw PlatformException(code: 'no_valid_image_uri');
    });
    await expectLater(pictures.pick(), throwsA(isA<PhotoNotRead>()));
    expect(
      {for (final one in folder.listSync()) one.path},
      {photo.path, other.path},
    );
  });

  group('a photo that was taken while the app was closed', () {
    late int times;

    /// The phone has it from the time [from] on.
    void giveFrom(int from) {
      times = 0;
      phone.setMockMethodCallHandler(camera, (call) async {
        expect(call.method, 'retrieve');
        return ++times < from ? null : {'type': 'image', 'path': photo.path};
      });
    }

    /// The app is closed while the user is at the camera.
    Future<void> closeAtCamera() async {
      late List<int> before;
      answer(() {
        // What is there then is all that the next start knows.
        before = [
          for (final one in folder.listSync().whereType<File>())
            if (one.path != photo.path) one.lengthSync(),
        ];
        return null;
      });
      await pictures.take();
      expect(before, [0]);
      File('${folder.path}/photo-asked').createSync();
    }

    test('is waited for, as the phone still writes it', () async {
      await closeAtCamera();
      giveFrom(3);
      expect(await pictures.lost(), [1, 2, 3]);
      expect(folder.listSync(), isEmpty);
    });

    test('is not waited for when none was asked for', () async {
      giveFrom(3);
      expect(await pictures.lost(), isNull);
      expect(times, 1);
    });

    test('leaves alone what a camera that is open now asked for', () async {
      await closeAtCamera();
      times = 0;
      final isOpen = Completer<void>();
      final open = Completer<void>();
      Future<Uint8List?>? taken;
      phone.setMockMethodCallHandler(camera, (call) async {
        if (call.method == 'retrieve') {
          // The user is at the camera again while the first one is looked for.
          if (++times == 3) taken = pictures.take();
          return null;
        }
        isOpen.complete();
        await open.future;
        return null;
      });
      await expectLater(pictures.lost(), throwsA(isA<PhotoNotRead>()));
      // A slow computer asks twenty times before the camera is open.
      await isOpen.future;
      expect([
        for (final one in folder.listSync())
          if (one.path != photo.path) one,
      ], hasLength(1));
      expect(await pictures.isAsking(), isTrue);
      open.complete();
      await taken;
      expect(await pictures.isAsking(), isFalse);
      expect(folder.listSync().map((one) => one.path), [photo.path]);
    });

    test('that cannot be read is said', () async {
      await closeAtCamera();
      giveFrom(1);
      photo.deleteSync();
      await expectLater(pictures.lost(), throwsA(isA<PhotoGone>()));
    });

    test('that the camera could not give is said', () async {
      Object? ill() => {'type': 'image', 'errorCode': 'no_camera'};
      phone.setMockMethodCallHandler(camera, (_) async => ill());
      expect(await pictures.lost(), isNull);
      await closeAtCamera();
      phone.setMockMethodCallHandler(camera, (_) async => ill());
      await expectLater(pictures.lost(), throwsA(isA<PhotoGone>()));
    });

    test('may never come: that is said once', () async {
      await closeAtCamera();
      giveFrom(1000);
      await expectLater(pictures.lost(), throwsA(isA<PhotoNotRead>()));
      times = 0;
      expect(await pictures.lost(), isNull);
      expect(times, 1);
    });
  });

  group('from the files of the phone', () {
    late FilePickerPlatform before;
    late List<String> asks;
    late File picked;

    setUp(() {
      before = FilePickerPlatform.instance;
      asks = [];
      picked = File('${folder.path}/one.pdf')..writeAsStringSync('%PDF-1.4');
      final picker = FilePickerAndroid();
      FilePickerPlatform.instance = picker;
      phone.setMockMethodCallHandler(picker.methodChannel, (call) async {
        asks.add(call.method);
        if (call.method == 'clear') return true;
        return [
          {'path': picked.path, 'name': 'one.pdf', 'size': picked.lengthSync()},
        ];
      });
      addTearDown(() {
        phone.setMockMethodCallHandler(picker.methodChannel, null);
        FilePickerPlatform.instance = before;
      });
    });

    test('a PDF is given as it is, and its copy is cleared', () async {
      expect(await pictures.file(), picked.readAsBytesSync());
      expect(asks.last, 'clear');
    });

    test('one that is too large is not read', () async {
      const large = 10 * 1024 * 1024 + 1;
      picked.writeAsBytesSync(Uint8List(large)..setAll(0, '%PDF-'.codeUnits));
      await expectLater(pictures.file(), throwsA(isA<FileTooLarge>()));
      expect(asks.last, 'clear');
      // A picture is made smaller: it may be larger than that.
      picked.writeAsBytesSync(Uint8List(large));
      expect(await pictures.file(), hasLength(large));
      picked.writeAsBytesSync(Uint8List(40 * 1024 * 1024 + 1));
      await expectLater(pictures.file(), throwsA(isA<FileTooLarge>()));
    });

    test('one that does not come is said', () async {
      phone.setMockMethodCallHandler(
        (FilePickerPlatform.instance as FilePickerAndroid).methodChannel,
        (call) async => call.method == 'clear'
            ? true
            : throw PlatformException(code: 'unknown_path'),
      );
      await expectLater(pictures.file(), throwsA(isA<PhotoNotRead>()));
    });
  });
}
