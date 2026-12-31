import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:expense_manager/platform/shared_file.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:file_picker/file_picker.dart';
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

  /// A PDF or a picture from the files of the phone. Null when the user picked
  /// none. Throws [PhotoNotRead], or [FileTooLarge].
  Future<Uint8List?> file();

  /// The one that was taken while the phone closed the app to make room for the
  /// camera. Asked for once, when the app starts. Throws [PhotoNotRead] when
  /// one was asked for and none came: the phone may still be writing it. Throws
  /// [PhotoGone] when it will not come.
  Future<Uint8List?> lost();

  /// Whether the user is at the camera or at their pictures now.
  Future<bool> isAsking();
}

final receiptPicturesProvider = Provider<ReceiptPictures>(
  (ref) => const PhonePictures(),
);

/// A photo that no page has read yet, or a file that another app shared. It is
/// only in memory: what the phone wrote is deleted once it is here.
final photoWaitingProvider = NotifierProvider<PhotoWaiting, Uint8List?>(
  PhotoWaiting.new,
);

enum PhotoLoss {
  /// It was asked for, and never came back.
  camera,

  /// Another app shared it, and it could not be read.
  shared,

  /// Another app shared it.
  tooLarge,
}

/// What did not come, until it is told.
final photoLostProvider = NotifierProvider<PhotoLost, PhotoLoss?>(
  PhotoLost.new,
);

final class PhotoLost extends Notifier<PhotoLoss?> {
  /// The one that is told now goes first. Each is told once, however many
  /// files it is about.
  final List<PhotoLoss> _all = [];

  /// How many were told: one that comes back at once is another one.
  int get turn => _turn;
  int _turn = 0;

  @override
  PhotoLoss? build() => null;

  void say(PhotoLoss loss) {
    if (!_all.contains(loss)) _all.add(loss);
    state = _all.first;
  }

  void told() {
    if (_all.isNotEmpty) _all.removeAt(0);
    _turn++;
    state = _all.firstOrNull;
  }

  void forget() {
    _all.clear();
    state = null;
  }
}

base class PhotoWaiting extends Notifier<Uint8List?> {
  @override
  Uint8List? build() {
    ref.read(sharedFileProvider).onCome(() => unawaited(_receive()));
    unawaited(_receive());
    return null;
  }

  /// What was looked for before the last [forget] is of no use.
  int _round = 0;

  /// The one of the camera goes first, then those that are shared, as they
  /// come in: one that a slow app still gives holds no other back.
  final List<Uint8List> _shared = [];

  /// They are in memory while the lock is closed. More is said to be lost.
  static const _most = 5;

  /// All that came since the last time.
  Future<void> _receive() async {
    final round = _round;
    for (var at = 0; at < _most; at++) {
      try {
        final file = await ref.read(sharedFileProvider).receive();
        if (!ref.mounted || round != _round || file == null) return;
        if (_shared.length == _most) {
          _say(.shared, round);
          continue;
        }
        _shared.add(file);
        state ??= file;
      } on FileTooLarge {
        _say(.tooLarge, round);
      } on PhotoNotRead {
        _say(.shared, round);
      } on Exception {
        return _say(.shared, round);
      }
      if (!ref.mounted || round != _round) return;
    }
  }

  Future<bool>? _finding;

  /// Before the folder where the phone puts it is emptied. False when one may
  /// still be written there, this one or that of a camera which was opened
  /// since: the folder waits for the next start. Two that look at the same time
  /// look once.
  Future<bool> find() =>
      _finding ??= _find().whenComplete(() => _finding = null);

  Future<bool> _find() async {
    final round = _round;
    try {
      final photo = await ref.read(receiptPicturesProvider).lost();
      if (ref.mounted && round == _round && photo != null) state = photo;
    } on PhotoNotRead {
      _say(.camera, round);
      return false;
      // It could not be read: the user takes another one.
    } on Exception {
      _say(.camera, round);
    }
    try {
      return !await ref.read(receiptPicturesProvider).isAsking();
      // Where it would be cannot be told: nothing is there.
    } on Exception {
      return true;
    }
  }

  void _say(PhotoLoss loss, int round) {
    if (ref.mounted && round == _round) {
      ref.read(photoLostProvider.notifier).say(loss);
    }
  }

  /// All that the phone holds of the user goes, this too.
  void forget() {
    _round++;
    _shared.clear();
    state = null;
    ref.read(photoLostProvider.notifier).forget();
  }

  Uint8List? take() {
    final photo = state;
    if (_shared.isNotEmpty && identical(photo, _shared.first)) {
      _shared.removeAt(0);
    }
    state = _shared.firstOrNull;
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

/// No receipt is as large: it is not read.
final class FileTooLarge implements Exception {
  const new();

  @override
  String toString() => 'FileTooLarge';
}

/// The phone has no more of the photo that was asked for.
final class PhotoGone implements Exception {
  const new();

  @override
  String toString() => 'PhotoGone';
}

/// A PDF is kept as it is; a picture is made smaller.
const int _largestPdf = 10 * 1024 * 1024;
const int largestFile = 40 * 1024 * 1024;

/// Throws [FileTooLarge].
void refuseLarge(Uint8List file) {
  if (file.length > (isPdf(file) ? _largestPdf : largestFile)) {
    throw const FileTooLarge();
  }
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

  /// Those of the pictures that the phone can open, and the PDF.
  static const _kinds = ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'];

  @override
  Future<Uint8List?> file() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: _kinds,
      );
      if (file == null) return null;
      if ((file.lengthSync() ?? 0) > largestFile) throw const FileTooLarge();
      final read = BytesBuilder(copy: false);
      await for (final piece in file.readAsByteStream()) {
        read.add(piece);
        if (read.length > largestFile) throw const FileTooLarge();
      }
      final bytes = read.takeBytes();
      refuseLarge(bytes);
      return bytes;
    } on PlatformException {
      throw const PhotoNotRead();
    } on FileSystemException {
      throw const PhotoNotRead();
    } finally {
      // Android copies what is picked into the folder of the app first.
      await FilePicker.clearTemporaryFiles();
    }
  }

  @override
  Future<Uint8List?> lost() async {
    // An iPhone does not close the app for its camera.
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    // Those that are there now: the camera may be opened while this waits.
    final asked = await _allAsked();
    try {
      for (var time = 0; ; time++) {
        final found = await _picker.retrieveLostData();
        if (found.file case final file?) return await _read(file);
        if (asked.isEmpty) return null;
        if (found.exception != null) throw const PhotoGone();
        // The phone writes it while the app starts.
        if (time == _times) throw const PhotoNotRead();
        await Future<void>.delayed(pause);
      }
    } on PlatformException {
      if (asked.isEmpty) return null;
      throw const PhotoGone();
    } on FileSystemException {
      throw const PhotoGone();
    } finally {
      for (final one in asked) {
        await _delete(one);
      }
    }
  }

  @override
  Future<bool> isAsking() async => (await _allAsked()).isNotEmpty;

  static Future<Uint8List?> _ask(ImageSource source) async {
    final asked = await _asked();
    final before = await _copies();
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
      // A copy that broke off is left there, or the photo of a camera that the
      // user left, and nobody is told where.
      for (final one in await _copies()) {
        if (!before.any((other) => other.path == one.path)) await _delete(one);
      }
    }
  }

  /// Where Android puts what was picked, a folder for each, and what the camera
  /// takes, a file for each.
  static Future<List<FileSystemEntity>> _copies() async => [
    for (final one in await _inFolder())
      if (_copy.hasMatch(one.path)) one,
  ];

  static final _copy = RegExp(
    r'/[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}[^/]*$',
  );

  static int _asks = 0;

  /// How the path of each begins.
  static Future<String> _mark() async =>
      '${(await getTemporaryDirectory()).path}/photo-asked';

  /// An empty file, there while the user is at the camera or at their pictures:
  /// one for each time. It goes with the folder.
  static Future<File> _asked() async => File(
    '${await _mark()}-${DateTime.now().microsecondsSinceEpoch}-${_asks++}',
  );

  static Future<List<File>> _allAsked() async {
    final mark = await _mark();
    return [
      for (final one in await _inFolder())
        if (one is File && one.path.startsWith(mark)) one,
    ];
  }

  static Future<List<FileSystemEntity>> _inFolder() async {
    try {
      return await File(await _mark()).parent.list().toList();
      // No folder: nothing was asked for.
    } on FileSystemException {
      return const [];
    }
  }

  static Future<void> _delete(FileSystemEntity file) async {
    try {
      await file.delete(recursive: true);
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
