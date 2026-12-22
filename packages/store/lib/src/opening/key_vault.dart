import 'dart:typed_data';

/// Where the phone keeps the database key: the Android Keystore or the iPhone
/// Keychain, behind the app's adapter.
abstract interface class KeyVault {
  Future<KeyReading> read();

  /// Keeps [key]. A phone that refuses is not an error here: the caller reads
  /// the key back before it trusts it.
  Future<void> write(Uint8List key);
}

/// What the phone answered. "None" and "cannot be read" lead to different
/// places, so an adapter must never turn one into the other.
sealed class KeyReading {
  const new();
}

final class KeyFound extends KeyReading {
  const new(this.key);

  final Uint8List key;
}

final class KeyAbsent extends KeyReading {
  const new();
}

final class KeyUnreadable extends KeyReading {
  const new();
}

/// The phone was not unlocked since it started.
final class KeyLocked extends KeyReading {
  const new();
}
