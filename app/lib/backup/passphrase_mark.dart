import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:expense_manager/backup/backup_file.dart';
import 'package:flutter/foundation.dart';

/// What the passphrase of a backup is known by afterwards. It opens none: what
/// opens them is what this was made from.
///
/// The ledger keeps the one of the last backup, for a user who forgot the PIN
/// of the app (`TRU-001`).
abstract final class PassphraseMark {
  static String of(SharedKey key) =>
      SharedKey(_digest(key), key.salt, key.cost).write();

  /// Whether this [passphrase] is the one of the [mark]. None is, of a mark
  /// that cannot be read.
  static Future<bool> fits(String? mark, String passphrase) async {
    final known = SharedKey.read(mark);
    if (known == null || passphrase.isEmpty) return false;
    final key = await sharedKeyOf(
      passphrase,
      cost: known.cost,
      salt: known.salt,
    );
    return listEquals(_digest(key), known.bytes);
  }

  static Uint8List _digest(SharedKey key) => Uint8List.fromList(
    sha256.convert([...ascii.encode('app-lock'), ...key.bytes]).bytes,
  );
}
