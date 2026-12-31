import 'package:expense_manager/platform/biometrics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

final class _Phone implements LocalAuthentication {
  new(this._answer);

  final bool Function() _answer;
  Invocation? asked;

  @override
  Future<bool> noSuchMethod(Invocation invocation) async {
    asked = invocation;
    return _answer();
  }
}

const BiometricWords _words = (title: 't', reason: 'r', cancel: 'c');

Future<Recognised> _asked(bool Function() answer) =>
    PhoneBiometrics(_Phone(answer)).recognise(_words);

void main() {
  test('a finger or a face, and not the code of the phone', () async {
    final phone = _Phone(() => true);
    expect(await PhoneBiometrics(phone).recognise(_words), Recognised.yes);
    expect(phone.asked!.namedArguments[#biometricOnly], isTrue);
    expect(await _asked(() => false), Recognised.no);
  });

  test('a phone that does not ask is not someone who said no', () async {
    const silent = {
      LocalAuthExceptionCode.temporaryLockout,
      LocalAuthExceptionCode.biometricLockout,
      LocalAuthExceptionCode.noCredentialsSet,
      LocalAuthExceptionCode.noBiometricsEnrolled,
      LocalAuthExceptionCode.noBiometricHardware,
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable,
    };
    for (final code in LocalAuthExceptionCode.values) {
      expect(
        await _asked(() => throw LocalAuthException(code: code)),
        silent.contains(code) ? Recognised.notAsked : Recognised.no,
        reason: '$code',
      );
    }
    expect(await _asked(() => throw Exception()), Recognised.no);
  });
}
