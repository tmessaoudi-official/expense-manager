import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

/// What the question of the phone says.
typedef BiometricWords = ({String title, String reason, String cancel});

/// What came of the question.
enum Recognised {
  yes,

  /// Someone else, or the user closed it.
  no,

  /// The phone does not ask: too many tries, or nothing to ask with any more.
  notAsked,
}

/// Recognises the user by a finger or a face that the phone knows.
abstract interface class Biometrics {
  /// Whether the phone can, and knows one.
  Future<bool> isThere();

  Future<Recognised> recognise(BiometricWords words);

  /// Takes the question away, if there is one.
  Future<void> stop();
}

final biometricsProvider = Provider<Biometrics>(
  (ref) => PhoneBiometrics(LocalAuthentication()),
);

final class PhoneBiometrics implements Biometrics {
  const new(this._phone);

  final LocalAuthentication _phone;

  @override
  Future<bool> isThere() async {
    try {
      return (await _phone.getAvailableBiometrics()).isNotEmpty;
    } on Exception {
      return false;
    }
  }

  @override
  Future<Recognised> recognise(BiometricWords words) async {
    try {
      final isKnown = await _phone.authenticate(
        localizedReason: words.reason,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: words.title,
            signInHint: '',
            cancelButton: words.cancel,
          ),
          // No other button: the phone would name it, and it does nothing.
          const IOSAuthMessages(localizedFallbackTitle: ''),
        ],
        // The code of the phone is not the PIN of the app.
        biometricOnly: true,
        // A face is enough as it is: nothing is paid here.
        sensitiveTransaction: false,
      );
      return isKnown ? .yes : .no;
    } on LocalAuthException catch (error) {
      return switch (error.code) {
        .temporaryLockout ||
        .biometricLockout ||
        .noCredentialsSet ||
        .noBiometricsEnrolled ||
        .noBiometricHardware ||
        .biometricHardwareTemporarilyUnavailable => .notAsked,
        _ => .no,
      };
    } on Exception {
      return .no;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _phone.stopAuthentication();
    } on Exception {
      // Nothing was asked.
    }
  }
}
