import 'dart:async';
import 'dart:io';

import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A picture or a PDF that another app shares with this one
/// (docs/spec/06-architecture.md §6.3).
abstract interface class SharedFile {
  /// Calls [tell] each time one comes while the app is open.
  void onCome(void Function() tell);

  /// Null when none waits. Each is given once. Throws [PhotoNotRead], or
  /// [FileTooLarge].
  Future<Uint8List?> receive();
}

final sharedFileProvider = Provider<SharedFile>((ref) => const PhoneShared());

final class PhoneShared implements SharedFile {
  const new();

  static const channel = MethodChannel('expense_manager/shared');

  @override
  void onCome(void Function() tell) {
    // An iPhone needs a second program for it (`CAP-014`).
    if (!Platform.isAndroid) return;
    channel.setMethodCallHandler((call) async => tell());
  }

  @override
  Future<Uint8List?> receive() async =>
      Platform.isAndroid ? await takeFrom(channel) : null;

  /// The app that shares it may never give it.
  static const _patience = Duration(minutes: 1);

  static Future<Uint8List?> takeFrom(
    MethodChannel channel, {
    Duration patience = _patience,
  }) async {
    try {
      final file = await channel
          .invokeMethod<Uint8List>('take', largestFile)
          .timeout(patience);
      if (file != null) refuseLarge(file);
      return file;
    } on PlatformException catch (failure) {
      throw failure.code == 'tooLarge'
          ? const FileTooLarge()
          : const PhotoNotRead();
    } on TimeoutException {
      throw const PhotoNotRead();
    }
  }
}
