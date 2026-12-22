import 'dart:io';

import 'package:test/test.dart';

import '../tool/check_platforms.dart';

void main() {
  late Map<String, String> files;

  setUp(() {
    files = {
      for (final path in platformFiles)
        path: File('${Directory.current.path}/$path').readAsStringSync(),
    };
  });

  List<String> withChange(String path, String from, String to) {
    final before = files[path]!;
    expect(before, contains(from), reason: 'the break must land in $path');
    return checkPlatforms({...files, path: before.replaceAll(from, to)});
  }

  test('the real project passes', () {
    expect(checkPlatforms(files), isEmpty);
  });

  test('refuses another minimum Android version, or one Flutter chooses', () {
    for (final other in ['23', '26', 'flutter.minSdkVersion']) {
      expect(
        withChange(appGradle, 'minSdk = 24', 'minSdk = $other'),
        contains(contains('minSdk')),
        reason: other,
      );
    }
  });

  test('refuses another compile level, and no desugaring', () {
    expect(
      withChange(appGradle, 'compileSdk = 37', 'compileSdk = 36'),
      contains(contains('compileSdk')),
    );
    expect(
      withChange(
        appGradle,
        'isCoreLibraryDesugaringEnabled = true',
        'isCoreLibraryDesugaringEnabled = false',
      ),
      contains(contains('desugaring')),
    );
  });

  test('refuses one build setting of the iPhone project left behind', () {
    final before = files[xcodeProject]!;
    final changed = before.replaceFirst(
      'IPHONEOS_DEPLOYMENT_TARGET = 15.0',
      'IPHONEOS_DEPLOYMENT_TARGET = 14.0',
    );
    expect(changed, isNot(before));
    expect(
      checkPlatforms({...files, xcodeProject: changed}),
      contains(contains('IPHONEOS_DEPLOYMENT_TARGET')),
    );
  });

  test('refuses another Gradle, plugin or Kotlin version', () {
    expect(
      withChange(gradleWrapper, 'gradle-9.5.0-', 'gradle-9.4.0-'),
      contains(contains('Gradle must be')),
    );
    expect(
      withChange(gradleSettings, '9.3.1', '9.3.0'),
      contains(contains('Android Gradle plugin must be')),
    );
    expect(
      withChange(gradleSettings, '2.4.20', '2.4.10'),
      contains(contains('Kotlin must be')),
    );
  });

  test('refuses a Gradle download with no checksum', () {
    expect(
      withChange(gradleWrapper, 'distributionSha256Sum=', '#'),
      contains(contains('checksum')),
    );
  });

  test('refuses a system backup of the app data', () {
    expect(
      withChange(manifest, 'allowBackup="false"', 'allowBackup="true"'),
      contains(contains('allowBackup')),
    );
  });

  test('refuses a second minimum in another spelling', () {
    for (final line in ['minSdkVersion(26)', 'minSdk= 26', 'minSdk=26']) {
      expect(
        withChange(appGradle, 'minSdk = 24', 'minSdk = 24\n        $line'),
        contains(contains('minSdk')),
        reason: line,
      );
    }
  });

  test('a setting in a comment is no setting', () {
    expect(
      withChange(
        appGradle,
        'minSdk = 24',
        '/* minSdk = 24 */ minSdkVersion(flutter.minSdkVersion)',
      ),
      contains(contains('minSdk')),
    );
    expect(
      withChange(
        manifest,
        'android:allowBackup="false"',
        '<!-- android:allowBackup="false" -->',
      ),
      contains(contains('allowBackup')),
    );
    expect(
      withChange(appGradle, 'minSdk = 24', 'minSdk = 24 // Android 7.0'),
      isEmpty,
    );
  });

  test('refuses a copy of the data from phone to phone', () {
    expect(
      withChange(manifest, 'android:dataExtractionRules=', 'android:other='),
      contains(contains('transfer')),
    );
    expect(
      withChange(backupRules, '<exclude domain="database" />', ''),
      hasLength(2),
    );
    expect(
      withChange(backupRules, 'device-transfer>', 'other>'),
      contains(contains('device-transfer')),
    );
  });

  test('refuses a native library that the specification does not name', () {
    for (final library in [
      'com.google.mlkit:text-recognition:16.0.1',
      'com.android.tools:desugar_jdk_libs:+',
    ]) {
      expect(
        withChange(
          appGradle,
          'dependencies {',
          'dependencies {\n    implementation("$library")',
        ),
        contains(contains(library)),
        reason: library,
      );
    }
  });

  test('refuses a build type that would replace the real app', () {
    for (final suffix in ['.debug', '.profile', '.nokey']) {
      expect(
        withChange(appGradle, 'applicationIdSuffix = "$suffix"', ''),
        contains(contains('would replace the real app')),
        reason: suffix,
      );
    }
  });
}
