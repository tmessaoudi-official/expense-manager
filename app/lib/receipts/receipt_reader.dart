import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Turns the photo of a receipt into lines of text, on the phone and with no
/// network (docs/spec/06-architecture.md §6.2).
abstract interface class ReceiptReader {
  /// The lines of [grey], one byte a point, from top to bottom. Null when this
  /// phone cannot read: the user types it, with the photo.
  Future<List<String>?> read(
    Uint8List grey, {
    required int width,
    required int height,
  });
}

final receiptReaderProvider = Provider<ReceiptReader>(
  (ref) => const PhoneReader(),
);

final class PhoneReader implements ReceiptReader {
  const new();

  static const channel = MethodChannel('expense_manager/receipt_reader');

  @override
  Future<List<String>?> read(
    Uint8List grey, {
    required int width,
    required int height,
  }) async {
    // Which reader runs on an iPhone is not settled (`DCN-029`).
    if (!Platform.isAndroid) return null;
    try {
      final text = await channel.invokeMethod<String>('read', {
        'grey': grey,
        'width': width,
        'height': height,
      });
      return [
        for (final line in (text ?? '').split('\n'))
          if (line.trim().isNotEmpty) line.trim(),
      ];
    } on PlatformException {
      return null;
    }
  }
}
