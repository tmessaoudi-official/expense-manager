import 'package:drive_access/drive_access.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the phone answers, as the app hears it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('drive_access');
  final phone =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => phone.setMockMethodCallHandler(channel, null));

  Matcher refuses(DriveAccessProblem problem) => throwsA(
    isA<DriveAccessRefused>().having((one) => one.problem, 'problem', problem),
  );

  for (final (code, problem) in [
    ('needs_user', DriveAccessProblem.needsUser),
    ('no_services', DriveAccessProblem.noServices),
    ('unavailable', DriveAccessProblem.unavailable),
    ('something new', DriveAccessProblem.unavailable),
  ]) {
    test(code, () async {
      phone.setMockMethodCallHandler(
        channel,
        (_) => throw PlatformException(code: code),
      );
      await expectLater(const PhoneDriveAccess().connect(), refuses(problem));
      await expectLater(const PhoneDriveAccess().token('a'), refuses(problem));
      // This one is of no weight.
      await const PhoneDriveAccess().forget('token');
    });
  }

  test('no plugin, or an empty token', () async {
    const access = PhoneDriveAccess();
    await expectLater(access.connect(), refuses(.unavailable));
    phone.setMockMethodCallHandler(channel, (_) async => '');
    await expectLater(access.connect(), refuses(.unavailable));
    phone.setMockMethodCallHandler(
      channel,
      (call) async => '${call.method} ${call.arguments}',
    );
    expect(await access.token('a'), 'token a');
  });
}
