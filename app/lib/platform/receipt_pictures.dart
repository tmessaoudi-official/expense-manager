import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Where the photo of a receipt comes from: the camera or the pictures of the
/// phone. Nothing of it stays in a file that is not sealed.
abstract interface class ReceiptPictures {
  /// Null when the user came back without one.
  Future<Uint8List?> take();

  /// Null when the user picked none.
  Future<Uint8List?> pick();

  /// The one that was taken while the phone closed the app to make room for the
  /// camera. Asked for once, when the app starts.
  Future<Uint8List?> lost();
}

final receiptPicturesProvider = Provider<ReceiptPictures>(
  (ref) => const PhonePictures(),
);

/// A photo that no page has read yet. It is only in memory: what the phone
/// wrote is deleted once it is here.
final photoWaitingProvider = NotifierProvider<PhotoWaiting, Uint8List?>(
  PhotoWaiting.new,
);

base class PhotoWaiting extends Notifier<Uint8List?> {
  @override
  Uint8List? build() => null;

  /// Before the folder where the phone put it is emptied.
  Future<void> find() async {
    final Uint8List? photo;
    try {
      photo = await ref.read(receiptPicturesProvider).lost();
      // It could not be read: the user takes another one.
    } on Exception {
      return;
    }
    if (ref.mounted && photo != null) state = photo;
  }

  Uint8List? take() {
    final photo = state;
    state = null;
    return photo;
  }
}

/// The user does not let the app use the camera, or the phone has none.
final class NoCamera implements Exception {
  const new();

  @override
  String toString() => 'NoCamera';
}

final class PhonePictures implements ReceiptPictures {
  const new();

  static final _picker = ImagePicker();

  @override
  Future<Uint8List?> take() async {
    try {
      return await _read(
        await _picker.pickImage(
          source: ImageSource.camera,
          requestFullMetadata: false,
        ),
      );
    } on PlatformException {
      throw const NoCamera();
    }
  }

  @override
  Future<Uint8List?> pick() async => await _read(
    await _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    ),
  );

  @override
  Future<Uint8List?> lost() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _read((await _picker.retrieveLostData()).file);
      // It could not be given back: the user takes another one.
    } on PlatformException {
      return null;
    }
  }

  /// The phone writes each one in a file of the app: it goes at once.
  static Future<Uint8List?> _read(XFile? picture) async {
    if (picture == null) return null;
    try {
      return await picture.readAsBytes();
    } finally {
      try {
        await File(picture.path).delete();
      } on FileSystemException {
        // The next start of the app empties the folder.
      }
    }
  }
}
