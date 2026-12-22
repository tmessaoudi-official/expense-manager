import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:store/store.dart';

/// The database key in the Android Keystore or the iPhone Keychain
/// (docs/spec/06-architecture.md §5.2). The only file that may name the
/// storage package: its default options erase the key at the first error.
final class SecureKeyVault implements KeyVault {
  const new();

  static const storage = FlutterSecureStorage(
    // With the default, an unreadable key is erased and the sentence "Data has
    // been reset" comes back in its place.
    aOptions: AndroidOptions(resetOnError: false),
    // Readable by the daily task on a locked phone, and in no backup.
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
  static const _name = 'database_key';

  /// `errSecInteractionNotAllowed`: the iPhone was not unlocked since it
  /// started. Android starts no part of the app before that moment.
  static const _lockedPhone = -25308;

  @override
  Future<KeyReading> read() async {
    final String? text;
    try {
      text = await storage.read(key: _name);
    } on PlatformException catch (error) {
      return error.details == _lockedPhone
          ? const KeyLocked()
          : const KeyUnreadable();
    }
    if (text == null) return const KeyAbsent();
    try {
      final key = base64Decode(text);
      return key.length == keyLength ? KeyFound(key) : const KeyUnreadable();
    } on FormatException {
      return const KeyUnreadable();
    }
  }

  @override
  Future<void> write(Uint8List key) async {
    try {
      await storage.write(key: _name, value: base64Encode(key));
    } on PlatformException {
      // The opening reads the key back, and says that it was not kept.
    }
  }
}
