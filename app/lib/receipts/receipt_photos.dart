import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/receipts/receipt_pdf.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

const pdfType = 'application/pdf';

/// Another purpose of the same key would have another label.
const _label = 'expense-manager/receipt-photo/1';
const _nonce = 24;
const _seal = 16;
const _cipher = DartXchacha20.poly1305Aead();

/// The phone does not give the key at the moment. The photos are still there.
final class PhotosLocked implements Exception {
  const new();

  @override
  String toString() => 'PhotosLocked';
}

/// The names that [ReceiptPhotos] gives. A backup can hold any other: what is
/// written in it leads to no other file.
final _name = RegExp(r'^[0-9A-Za-z-]+\.photo$');

/// The photos of the receipts, each in a file of its own beside the ledger,
/// sealed (docs/spec/06-architecture.md §5.2). They go with the ledger when the
/// user erases it.
final class ReceiptPhotos {
  new({
    required this.folder,
    required this.vault,
    required this.receipts,
    required this.change,
    Random? chance,
  }) : _chance = chance ?? Random.secure();

  /// Beside the ledger. It is made with the first photo.
  final Directory folder;
  final KeyVault vault;
  final ReceiptRepository receipts;
  final Change Function() change;
  final Random _chance;

  /// One at a time: a file whose receipt is not written yet looks left behind.
  Future<void> _last = Future.value();

  Future<T> _inTurn<T>(Future<T> Function() work) {
    final mine = _last.then((_) => work());
    _last = mine.then((_) {}, onError: (_) {});
    return mine;
  }

  /// Keeps [photo], a JPEG that was reduced or a PDF as it is, with a draft of
  /// its own, and gives the draft. Throws [PhotosLocked]: nothing is kept then.
  Future<String> begin(Uint8List photo) => _inTurn(() async {
    final now = change();
    final name = '${now.newId()}.photo';
    final sealed = await _sealed(photo, name);
    await folder.create(recursive: true);
    final file = File('${folder.path}/$name');
    var isKept = false;
    try {
      await file.writeAsBytes(sealed, flush: true);
      final id = await receipts.begin((
        path: name,
        mime: isPdf(photo) ? pdfType : 'image/jpeg',
        sha256: '${crypto.sha256.convert(photo)}',
        size: sealed.length,
      ), now);
      isKept = true;
      return id;
    } finally {
      if (!isKept) await _delete(file);
    }
  });

  /// Null when the file is not there, as after a backup that was restored
  /// without its photos, or is not the one that was kept. Throws
  /// [PhotosLocked].
  Future<Uint8List?> open(ReceiptPhoto photo) async {
    if (!_name.hasMatch(photo.path)) return null;
    final file = File('${folder.path}/${photo.path}');
    final Uint8List sealed;
    try {
      sealed = await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
    if (sealed.length < _nonce + _seal) return null;
    try {
      return Uint8List.fromList(
        _cipher.decryptSync(
          SecretBox(
            Uint8List.sublistView(sealed, _nonce, sealed.length - _seal),
            nonce: Uint8List.sublistView(sealed, 0, _nonce),
            mac: Mac(Uint8List.sublistView(sealed, sealed.length - _seal)),
          ),
          secretKey: await _key(),
          aad: utf8.encode(photo.path),
        ),
      );
    } on SecretBoxAuthenticationError {
      return null;
    }
  }

  /// Whether one of [paths] is on this phone: a backup brings the receipts
  /// without their photos.
  bool isAnyHere(Iterable<String> paths) => paths.any(
    (path) => _name.hasMatch(path) && File('${folder.path}/$path').existsSync(),
  );

  /// Deletes the photo that a receipt let go. When it cannot, [tidy] does.
  Future<void> drop(String? path) async {
    if (path == null || !_name.hasMatch(path)) return;
    await _delete(File('${folder.path}/$path'));
  }

  /// Deletes what no receipt names: the app was closed between the two. Not
  /// while the ledger that a restore replaced is kept: these may be its photos.
  Future<void> tidy() => _inTurn(() async {
    if (!folder.existsSync()) return;
    if (ReplacedLedgers.isAny(folder.parent)) return;
    final named = await receipts.photosInUse();
    // Once more: a restore that ended meanwhile left other names.
    if (ReplacedLedgers.isAny(folder.parent)) return;
    for (final file in folder.listSync(followLinks: false)) {
      if (!named.contains(file.uri.pathSegments.last)) await _delete(file);
    }
  });

  static Future<void> _delete(FileSystemEntity file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // It is gone, or the next start tries again.
    }
  }

  Future<Uint8List> _sealed(Uint8List photo, String name) async {
    final box = _cipher.encryptSync(
      photo,
      secretKey: await _key(),
      nonce: [for (var i = 0; i < _nonce; i++) _chance.nextInt(256)],
      aad: utf8.encode(name),
    );
    return (BytesBuilder(copy: false)
          ..add(box.nonce)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .takeBytes();
  }

  /// Worked out from the key of the ledger: there is no second key to lose.
  Future<SecretKeyData> _key() async {
    final reading = await vault.read();
    if (reading is! KeyFound) throw const PhotosLocked();
    return await DartHkdf(
      hmac: DartHmac.sha256(),
      outputLength: keyLength,
    ).deriveKey(
      secretKey: SecretKeyData(reading.key),
      info: utf8.encode(_label),
    );
  }
}

/// Deletes the photos that nothing names, once for each ledger that opens.
final photosTidiedProvider = FutureProvider<void>((ref) async {
  final photos = await ref.watch(receiptPhotosProvider.future);
  await photos.tidy();
}, retry: (_, _) => null);

/// The photos of the ledger that is open.
final receiptPhotosProvider = FutureProvider<ReceiptPhotos>((ref) async {
  final store = ref.watch(storeProvider);
  final folder = await ref.watch(ledgerFolderProvider);
  return ReceiptPhotos(
    folder: Directory('${folder.path}/photos'),
    vault: ref.watch(keyVaultProvider),
    receipts: store.receipts,
    change: ref.watch(changeProvider),
  );
}, retry: (_, _) => null);
