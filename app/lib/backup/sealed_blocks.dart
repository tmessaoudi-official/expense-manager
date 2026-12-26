import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:expense_manager/backup/backup_header.dart';
import 'package:expense_manager/backup/backup_refused.dart';

const _nonce = 24;
const _seal = 16;
const _cipher = DartXchacha20.poly1305Aead();

/// The whole file: the header, then [content] in blocks. Each is sealed with
/// its number, whether it is the last, and the header, so none can be moved,
/// repeated, left out or taken from another file.
Uint8List sealBlocks(
  Uint8List content, {
  required SecretKeyData key,
  required BackupHeader header,
  void Function(double done)? onProgress,
  Random? chance,
}) {
  final random = chance ?? Random.secure();
  final file = BytesBuilder(copy: false)..add(header.bytes);
  // An empty content still has one block: it says that it is empty.
  final count = max(1, (content.length / header.block).ceil());
  for (var index = 0; index < count; index++) {
    final box = _cipher.encryptSync(
      Uint8List.sublistView(
        content,
        index * header.block,
        min((index + 1) * header.block, content.length),
      ),
      secretKey: key,
      nonce: [for (var i = 0; i < _nonce; i++) random.nextInt(256)],
      aad: _bound(header, index, isLast: index == count - 1),
    );
    file
      ..add(box.nonce)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    onProgress?.call((index + 1) / count);
  }
  return file.takeBytes();
}

/// The content of [file]. Nothing of a block is given before its seal is
/// checked, and nothing at all before every block is.
Uint8List openBlocks(
  Uint8List file, {
  required SecretKeyData key,
  required BackupHeader header,
  void Function(double done)? onProgress,
}) {
  final content = BytesBuilder(copy: false);
  var from = header.bytes.length;
  for (var index = 0; from < file.length || index == 0; index++) {
    final to = min(from + _nonce + header.block + _seal, file.length);
    if (to - from < _nonce + _seal) {
      throw BackupRefused(index == 0 ? .doesNotOpen : .damaged);
    }
    try {
      content.add(
        Uint8List.fromList(
          _cipher.decryptSync(
            SecretBox(
              Uint8List.sublistView(file, from + _nonce, to - _seal),
              nonce: Uint8List.sublistView(file, from, from + _nonce),
              mac: Mac(Uint8List.sublistView(file, to - _seal, to)),
            ),
            secretKey: key,
            aad: _bound(header, index, isLast: to == file.length),
          ),
        ),
      );
    } on SecretBoxAuthenticationError {
      throw BackupRefused(index == 0 ? .doesNotOpen : .damaged);
    }
    from = to;
    onProgress?.call(from / file.length);
  }
  return content.takeBytes();
}

/// What a block is sealed together with.
Uint8List _bound(BackupHeader header, int index, {required bool isLast}) =>
    (BytesBuilder(copy: false)
          ..add(header.bytes)
          ..add(Uint8List(8)..buffer.asByteData().setUint64(0, index))
          ..addByte(isLast ? 1 : 0))
        .takeBytes();
