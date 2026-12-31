import 'package:test/test.dart';

import '../tool/check_apk.dart';

const _badging = '''
package: name='io.example.app.nokey' versionCode='1' versionName='0.1.0'
minSdkVersion:'24'
targetSdkVersion:'36'
uses-permission: name='android.permission.INTERNET'
uses-permission: name='io.example.app.nokey.PRIVATE'
application-label:'Expense Manager'
''';
const _manifest = '''
    E: application (line=20)
      A: http://schemas.android.com/apk/res/android:allowBackup(0x01010280)=false
''';
const _permissions = '''
# why
android.permission.INTERNET
<app>.PRIVATE
''';

List<String> _check({
  String badging = _badging,
  String manifest = _manifest,
  String resources = 'resource 0x7f060000 drawable/ic_reminder',
}) => checkApk(
  badging: badging,
  manifest: manifest,
  permissions: _permissions,
  resources: resources,
  minSdk: '24',
  release: true,
);

void main() {
  test('the picture of the reminders was left out', () {
    expect(_check(resources: 'resource 0x7f060000 drawable/ic_reminders2'), [
      contains('picture of the reminders'),
    ]);
  });

  test('accepts a package that matches the committed list', () {
    expect(_check(), isEmpty);
  });

  test('refuses a permission outside the list, whatever its form', () {
    for (final line in [
      "uses-permission: name='android.permission.READ_SMS'",
      "uses-permission: name='android.permission.READ_SMS' maxSdkVersion='30'",
      "uses-permission-sdk-23: name='android.permission.READ_SMS'",
    ]) {
      expect(
        _check(badging: '$_badging$line\n'),
        contains(contains('READ_SMS is not in the list')),
        reason: line,
      );
    }
  });

  test('refuses a listed permission that the package no longer asks for', () {
    expect(
      _check(badging: _badging.replaceFirst('INTERNET', 'OTHER')),
      contains(contains('INTERNET is in the list and not in the package')),
    );
  });

  test('refuses another minimum version, in both spellings of the tool', () {
    expect(
      _check(badging: _badging.replaceFirst("'24'", "'23'")),
      contains(contains('minimum')),
    );
    expect(
      _check(badging: _badging.replaceFirst('minSdkVersion', 'sdkVersion')),
      isEmpty,
    );
  });

  test('refuses a system backup, stated or left out', () {
    expect(
      _check(manifest: _manifest.replaceFirst('=false', '=true')),
      contains(contains('backup')),
    );
    expect(_check(manifest: ''), contains(contains('backup')));
  });

  test('refuses a release that can be opened with a debugger', () {
    expect(
      _check(badging: '${_badging}application-debuggable\n'),
      contains(contains('debugger')),
    );
  });

  test('refuses output it cannot read', () {
    expect(_check(badging: ''), isNotEmpty);
  });
}
