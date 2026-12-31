import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Where the photo of a receipt comes from: the camera or the pictures of the
/// phone. Nothing of it stays in a file that is not sealed.
abstract interface class ReceiptPictures {
  /// Null when the user came back without one. Throws [NoCamera], or
  /// [PhotoNotRead].
  Future<Uint8List?> take();

  /// Null when the user picked none. Throws [PhotoNotRead].
  Future<Uint8List?> pick();

  /// The one that was taken while the phone closed the app to make room for the
  /// camera. Asked for once, when the app starts. Throws [PhotoNotRead] when
  /// one was asked for and none came: the phone may still be writing it.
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

  /// What was looked for before the last [forget] is of no use.
  int _round = 0;

  /// Before the folder where the phone puts it is emptied. False when it may
  /// still be written there: the folder waits for the next start.
  Future<bool> find() async {
    final round = _round;
    try {
      final photo = await ref.read(receiptPicturesProvider).lost();
      if (ref.mounted && round == _round && photo != null) state = photo;
    } on PhotoNotRead {
      return false;
      // It could not be read: the user takes another one.
    } on Exception {
      return true;
    }
    return true;
  }

  /// All that the phone holds of the user goes, this too.
  void forget() {
    _round++;
    state = null;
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

/// The phone did not give the photo: it is on a server, say, and there is no
/// network.
final class PhotoNotRead implements Exception {
  const new();

  @override
  String toString() => 'PhotoNotRead';
}

final class PhonePictures implements ReceiptPictures {
  const new({this.pause = const Duration(milliseconds: 250)});

  /// Between two times that a photo which is to come is asked for.
  final Duration pause;

  /// A slow phone copies a large photo in less.
  static const _times = 20;

  static final _picker = ImagePicker();

  @override
  Future<Uint8List?> take() async {
    try {
      return await _ask(ImageSource.camera);
    } on PlatformException {
      throw const NoCamera();
    }
  }

  @override
  Future<Uint8List?> pick() async {
    try {
      return await _ask(ImageSource.gallery);
      // It is on a server, say, and there is no network.
    } on PlatformException {
      throw const PhotoNotRead();
    }
  }

  @override
  Future<Uint8List?> lost() async {
    // An iPhone does not close the app for its camera.
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    final asked = await _asked();
    final wasAsked = asked.existsSync();
    try {
      for (var time = 0; ; time++) {
        final found = await _picker.retrieveLostData();
        if (found.file case final file?) return await _read(file);
        if (found.exception != null || !wasAsked) return null;
        // The phone writes it while the app starts.
        if (time == _times) throw const PhotoNotRead();
        await Future<void>.delayed(pause);
      }
      // It could not be given back: the user takes another one.
    } on PlatformException {
      return null;
    } finally {
      if (wasAsked) await _delete(asked);
    }
  }

  static Future<Uint8List?> _ask(ImageSource source) async {
    final asked = await _asked();
    try {
      await asked.create();
      // Without it, a photo that the phone gives late is not waited for.
    } on FileSystemException catch (_) {}
    try {
      return await _read(
        await _picker.pickImage(source: source, requestFullMetadata: false),
      );
    } on FileSystemException {
      throw const PhotoNotRead();
    } finally {
      await _delete(asked);
    }
  }

  /// An empty file, there while the user is at the camera or at their pictures.
  /// It goes with the folder.
  static Future<File> _asked() async =>
      File('${(await getTemporaryDirectory()).path}/photo-asked');

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // The next start of the app empties the folder.
    }
  }

  /// The phone writes each one in a file of the app: it goes at once.
  static Future<Uint8List?> _read(XFile? picture) async {
    if (picture == null) return null;
    try {
      return await picture.readAsBytes();
    } finally {
      await _delete(File(picture.path));
    }
  }
}
