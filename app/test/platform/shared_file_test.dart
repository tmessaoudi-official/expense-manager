import 'dart:async';

import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:expense_manager/platform/shared_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gives one file after the other, as the phone does.
final class _Shared implements SharedFile {
  new([List<Object?> files = const []]) : _files = [...files];

  final List<Object?> _files;
  Future<void>? waits;
  late void Function() _tell;

  void come(Object file) {
    _files.add(file);
    _tell();
  }

  @override
  void onCome(void Function() tell) => _tell = tell;

  @override
  Future<Uint8List?> receive() async {
    final file = _files.isEmpty ? null : _files.removeAt(0);
    await waits;
    if (file is Exception) throw file;
    return file as Uint8List?;
  }
}

final class _Camera extends Fake implements ReceiptPictures {
  @override
  Future<Uint8List?> lost() async => Uint8List.fromList([9]);

  @override
  Future<bool> isAsking() async => false;
}

Uint8List _file(int byte) => Uint8List.fromList([byte]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('The phone', () {
    const channel = PhoneShared.channel;
    final phone =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    void answer(Object? Function(MethodCall call) answer) =>
        phone.setMockMethodCallHandler(channel, (call) async => answer(call));
    tearDown(() => phone.setMockMethodCallHandler(channel, null));

    test('gives the file, and is told the most that is read', () async {
      answer((call) {
        expect(call.method, 'take');
        expect(call.arguments, 40 * 1024 * 1024);
        return _file(1);
      });
      expect(await PhoneShared.takeFrom(channel), [1]);
      answer((_) => null);
      expect(await PhoneShared.takeFrom(channel), isNull);
    });

    test('says why it gives none', () async {
      answer((_) => throw PlatformException(code: 'tooLarge'));
      await expectLater(
        PhoneShared.takeFrom(channel),
        throwsA(isA<FileTooLarge>()),
      );
      answer((_) => throw PlatformException(code: 'notRead'));
      await expectLater(
        PhoneShared.takeFrom(channel),
        throwsA(isA<PhotoNotRead>()),
      );
    });

    test('is not waited for without end', () async {
      final never = Completer<Object?>();
      phone.setMockMethodCallHandler(channel, (_) => never.future);
      await expectLater(
        PhoneShared.takeFrom(channel, patience: Duration.zero),
        throwsA(isA<PhotoNotRead>()),
      );
    });

    test('a PDF has a limit of its own', () async {
      final heavy = Uint8List(10 * 1024 * 1024 + 1);
      answer((_) => heavy);
      expect(await PhoneShared.takeFrom(channel), hasLength(heavy.length));
      heavy.setAll(0, '%PDF-1.4'.codeUnits);
      await expectLater(
        PhoneShared.takeFrom(channel),
        throwsA(isA<FileTooLarge>()),
      );
    });
  });

  group('A file that is shared', () {
    ProviderContainer app(_Shared shared) => ProviderContainer.test(
      overrides: [
        sharedFileProvider.overrideWithValue(shared),
        receiptPicturesProvider.overrideWithValue(_Camera()),
      ],
    );

    test('waits, whether it opens the app or comes later', () async {
      final shared = _Shared([_file(1)]);
      final phone = app(shared)..read(photoWaitingProvider);
      await pumpEventQueue();
      expect(phone.read(photoWaitingProvider), [1]);
      expect(phone.read(photoWaitingProvider.notifier).take(), [1]);
      expect(phone.read(photoWaitingProvider), isNull);
      shared.come(_file(2));
      await pumpEventQueue();
      expect(phone.read(photoWaitingProvider), [2]);
    });

    test('waits behind the one that came before', () async {
      // Two before the app looked, and one that cannot be read between them.
      final shared = _Shared([_file(1), const PhotoNotRead(), _file(2)]);
      final phone = app(shared)..read(photoWaitingProvider);
      await pumpEventQueue();
      expect(phone.read(photoLostProvider), PhotoLoss.shared);
      shared.come(_file(3));
      await pumpEventQueue();
      final waiting = phone.read(photoWaitingProvider.notifier);
      expect(
        [for (var at = 0; at < 4; at++) waiting.take()?.single],
        [
          1, 2, 3, null, //
        ],
      );
    });

    test('is told when too many wait', () async {
      final shared = _Shared();
      final phone = app(shared)..read(photoWaitingProvider);
      await pumpEventQueue();
      for (var at = 1; at <= 5; at++) {
        shared.come(_file(at));
      }
      await pumpEventQueue();
      expect(phone.read(photoLostProvider), isNull);
      shared.come(_file(6));
      await pumpEventQueue();
      expect(phone.read(photoLostProvider), PhotoLoss.shared);
    });

    test('takes no place of the photo that the camera left', () async {
      for (final isFirst in [true, false]) {
        final shared = _Shared(isFirst ? [_file(1)] : const []);
        final phone = app(shared);
        final waiting = phone.read(photoWaitingProvider.notifier);
        phone.read(photoWaitingProvider);
        await pumpEventQueue();
        await waiting.find();
        if (!isFirst) shared.come(_file(1));
        await pumpEventQueue();
        expect(waiting.take(), [9]);
        expect(waiting.take(), [1]);
        expect(waiting.take(), isNull);
      }
    });

    test('goes when all is erased, even one that is still read', () async {
      final shared = _Shared([_file(1)]);
      final phone = app(shared);
      final waiting = phone.read(photoWaitingProvider.notifier);
      phone.read(photoWaitingProvider);
      await pumpEventQueue();
      await waiting.find();
      waiting.forget();
      expect(waiting.take(), isNull);
      final other = Completer<void>();
      shared
        ..waits = other.future
        ..come(_file(2));
      waiting.forget();
      other.complete();
      await pumpEventQueue();
      expect(phone.read(photoWaitingProvider), isNull);
    });

    test('that did not come is told, with the reason', () async {
      final shared = _Shared([const PhotoNotRead()]);
      final phone = app(shared)..read(photoWaitingProvider);
      await pumpEventQueue();
      expect(phone.read(photoLostProvider), PhotoLoss.shared);
      shared.come(const FileTooLarge());
      await pumpEventQueue();
      // The first is told, then the other: neither takes its place.
      expect(phone.read(photoLostProvider), PhotoLoss.shared);
      phone.read(photoLostProvider.notifier).told();
      expect(phone.read(photoLostProvider), PhotoLoss.tooLarge);
      phone.read(photoLostProvider.notifier).told();
      expect(phone.read(photoLostProvider), isNull);
    });
  });
}
