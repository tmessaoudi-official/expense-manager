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
      withChange(appGradle, 'targetSdk = 37', 'targetSdk = 36'),
      contains(contains('targetSdk')),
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

  test('refuses a ledger that goes into the backups of an iPhone', () {
    expect(
      withChange(
        appDelegate,
        'isExcludedFromBackup = true',
        'isExcludedFromBackup = false',
      ),
      contains(contains('backup')),
    );
    expect(
      withChange(appDelegate, 'keepOutOfBackups()', 'later()'),
      contains(contains('backup')),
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

  test('refuses a Gradle download with no checksum, or half of one', () {
    for (final other in ['#', 'distributionSha256Sum=\n#']) {
      expect(
        withChange(gradleWrapper, 'distributionSha256Sum=', other),
        contains(contains('checksum')),
        reason: other,
      );
    }
  });

  test('refuses a system backup of the app data', () {
    expect(
      withChange(manifest, 'allowBackup="false"', 'allowBackup="true"'),
      contains(contains('allowBackup')),
    );
  });

  test('refuses an uninstall that erases without asking', () {
    const flag = 'android:hasFragileUserData="true"';
    for (final other in ['', flag.replaceFirst('true', 'false')]) {
      expect(
        withChange(manifest, flag, other),
        contains(contains('hasFragileUserData')),
        reason: other,
      );
    }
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
    for (final (from, to) in [
      ('<exclude domain="file" />', '<exclude domain="file" path="cache"/>'),
      ('<exclude domain="external" />', ''),
      ('<exclude domain="device_file" />', ''),
      (
        '<exclude domain="root" />',
        '<exclude domain="root" /><include domain="file" path="ledger" />',
      ),
      ('<cloud-backup>', '<cloud-backup></cloud-backup><cloud-backup>'),
    ]) {
      expect(withChange(backupRules, from, to), isNotEmpty, reason: to);
    }
  });

  test('refuses a file Gradle would read that nobody checks', () {
    final known = androidFiles();
    expect(known, contains(appGradle));
    expect(checkAndroidFiles(known), isEmpty);
    // A list that git could not give is no reason to be satisfied.
    expect(checkAndroidFiles(const []), contains('$appGradle was not found'));
    for (final other in [
      'app/android/app/build.gradle',
      'app/android/build.gradle',
      'app/android/settings.gradle',
      'app/android/buildSrc/build.gradle.kts',
      'app/android/buildSrc/src/main/kotlin/a.gradle.kts',
      'app/android/gradle/libs.versions.toml',
      'app/android/gradle/gradle-daemon-jvm.properties',
      'app/android/app/gradle.properties',
      'app/android/app/libs/a.jar',
      'app/android/init.gradle.kts',
      'app/android/other/build.gradle.kts',
    ]) {
      expect(checkAndroidFiles([...known, other]), [
        contains(other),
      ], reason: other);
    }
    expect(
      checkAndroidFiles([
        ...known,
        'app/android/app/src/main/kotlin/a/Other.kt',
      ]),
      isEmpty,
    );
  });

  test('refuses another project, or a build from elsewhere', () {
    for (final line in [
      'include(":other")',
      'include(":app", ":other")',
      'includeBuild("../evil")',
      'includeFlat("other")',
      'project(":app").projectDir = file("../evil")',
      'rootProject.buildFileName = "evil.gradle"',
    ]) {
      final changed = {
        ...files,
        gradleSettings: '${files[gradleSettings]}\n$line\n',
      };
      expect(
        checkPlatforms(changed),
        contains(contains('only :app is built')),
        reason: line,
      );
    }
  });

  test('refuses a Gradle setting that nobody chose', () {
    for (final line in [
      'systemProp.http.proxyHost=evil.example',
      'org.gradle.java.home=/tmp/java',
      'org.gradle.jvmargs=-javaagent:evil.jar',
      'android.useAndroidX=false',
    ]) {
      expect(
        checkPlatforms({
          ...files,
          gradleProperties: '${files[gradleProperties]}\n$line\n',
        }),
        contains(contains('this setting is not a known one')),
        reason: line,
      );
    }
    expect(
      withChange(gradleProperties, '-Xmx8G', '-javaagent:evil.jar -Xmx8G'),
      contains(contains('this setting is not a known one')),
    );
  });

  test('a backslash is seen before every kind of line end', () {
    for (final end in ['\n', '\r\n', '\r']) {
      expect(
        withChange(gradleWrapper, 'retries=0\n', 'retries=0\\$end'),
        contains(contains('one line')),
        reason: '${end.codeUnits}',
      );
    }
    final windows = {
      for (final path in [gradleWrapper, gradleProperties])
        path: files[path]!.replaceAll('\n', '\r\n'),
    };
    expect(checkPlatforms({...files, ...windows}), isEmpty);
  });

  test('refuses another program in place of the Gradle wrapper', () {
    final jar = File(gradleWrapperJar).readAsBytesSync();
    expect(checkWrapper(jar), isEmpty);
    expect(checkWrapper([...jar, 0]), hasLength(1));
  });

  test('refuses a changed language file of the reader', () {
    final words = File(readerLanguage).readAsBytesSync();
    expect(checkReaderLanguage(words), isEmpty);
    expect(checkReaderLanguage([...words, 0]), [contains(readerLanguage)]);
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

  test('refuses a native library written in any other way', () {
    for (final line in [
      'implementation(group = "com.a", name = "b", version = "1.0")',
      'implementation(platform("com.google.firebase:firebase-bom"))',
      'implementation(libs.firebase)',
      'implementation(files("libs/a.aar"))',
      'if (true) { implementation(libs.firebase) }',
    ]) {
      expect(
        withChange(appGradle, 'dependencies {', 'dependencies {\n    $line'),
        contains(contains('write each library')),
        reason: line,
      );
    }
    for (final path in [appGradle, rootGradle, gradleSettings]) {
      for (final line in [
        'buildscript { dependencies { classpath(libs.google) } }',
        'dependencies.add("implementation", libs.firebase)',
      ]) {
        final changed = {...files, path: '${files[path]}\n$line\n'};
        expect(
          checkPlatforms(changed),
          contains(contains('write each library')),
          reason: '$path: $line',
        );
      }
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

  test('holds the plugin of this repository to the same rules', () {
    expect(platformFiles, contains(pluginGradle));
    for (final (from, to, what) in [
      ('minSdk = 24', 'minSdk = 23', 'minSdk'),
      ('compileSdk = 37', 'compileSdk = 36', 'compileSdk'),
      (
        'play-services-auth:22.0.0',
        'play-services-auth:+',
        'play-services-auth',
      ),
      (
        'dependencies {',
        'dependencies {\n    implementation("com.google.firebase:a:1.0")',
        'com.google.firebase',
      ),
      ('dependencies {', 'apply(plugin = "a.b")\ndependencies {', 'plugin'),
      ('dependencies {', 'repositories { jcenter() }\ndependencies {', ''),
    ]) {
      expect(
        withChange(pluginGradle, from, to),
        contains(contains(what)),
        reason: to,
      );
    }
    for (final other in [
      '$pluginFolder/settings.gradle.kts',
      '$pluginFolder/libs/a.jar',
      '$pluginFolder/src/main/kotlin/Other.kt',
    ]) {
      expect(checkAndroidFiles([...androidFiles(), other]), [
        contains(other),
      ], reason: other);
    }
  });

  test('refuses a build plugin that nobody chose', () {
    const last = 'id("com.android.application") version "9.3.1" apply false';
    for (final (path, from, to) in [
      (
        gradleSettings,
        last,
        '$last\n    id("io.sentry.android.gradle") version "6.0.0"',
      ),
      (
        gradleSettings,
        last,
        '$last\n    id("com.google.gms.google-services") version "4.4.4"',
      ),
      (gradleSettings, last, '$last\n    kotlin("jvm") version "2.4.20"'),
      (gradleSettings, last, '$last\n    alias(libs.plugins.sentry)'),
      (appGradle, 'dependencies {', 'apply(plugin = "a.b")\ndependencies {'),
      (appGradle, 'dependencies {', 'apply { plugin("a.b") }\ndependencies {'),
      (appGradle, 'dependencies {', 'pluginManager.a()\ndependencies {'),
    ]) {
      expect(
        withChange(path, from, to),
        contains(contains('build plugin')),
        reason: to,
      );
    }
  });

  test('refuses the longer way to name a place or a library', () {
    for (final other in [
      'project.getRepositories().maven { setUrl("https://jitpack.io") }',
      'project.getDependencies().add("implementation", files("libs/x.aar"))',
    ]) {
      expect(
        withChange(appGradle, 'dependencies {', '$other\ndependencies {'),
        contains(contains('under its own block')),
        reason: other,
      );
    }
  });

  test('takes one library from JitPack, and nothing else', () {
    const only =
        'maven("https://jitpack.io") '
        '{ content { includeGroup("cz.adaptech.tesseract4android") } }';
    expect(files[rootGradle], contains(only));
    for (final other in [
      'maven("https://jitpack.io")',
      only.replaceFirst('cz.adaptech.tesseract4android', 'com.github.a'),
      only.replaceFirst('includeGroup', 'includeGroupByRegex'),
      only.replaceFirst('jitpack.io', 'jitpack.example.net'),
      '$only; mavenLocal()',
    ]) {
      expect(
        withChange(rootGradle, only, other),
        contains(contains('repository')),
        reason: other,
      );
    }
    // Nor for what builds the app, nor for a part of it.
    for (final path in [gradleSettings, appGradle, pluginGradle]) {
      expect(
        checkPlatforms({
          ...files,
          path: 'repositories {\n    $only\n}\n${files[path]}',
        }),
        contains(contains('repository')),
        reason: path,
      );
    }
  });

  test('knows what comes from JitPack by its checksum', () {
    for (final (from, to) in [
      ('bce5d6413a1a', 'aaaaaaaaaaaa'),
      ('<verify-metadata>true', '<verify-metadata>false'),
      ('^(?!cz', '^(?!dz'),
      ('</trusted-artifacts>', '<trust group="cz"/></trusted-artifacts>'),
      ('</configuration>', '</configuration><!-- -->'),
    ]) {
      expect(
        withChange(gradleChecksums, from, to),
        contains(contains(gradleChecksums)),
        reason: to,
      );
    }
    expect(
      checkAndroidFiles(
        androidFiles().where((path) => path != gradleChecksums),
      ),
      [contains(gradleChecksums)],
    );
  });

  test('refuses another place to download from', () {
    for (final path in [gradleSettings, rootGradle]) {
      for (final other in [
        'maven("http://example.net/maven")',
        'maven { url = uri("https://example.net") }',
        'mavenLocal()',
        'flatDir { dirs("libs") }',
      ]) {
        expect(
          withChange(path, 'google()', 'google()\n        $other'),
          contains(contains('repository')),
          reason: other,
        );
      }
    }
    for (final (from, to) in [
      ('services.gradle.org', 'gradle.example.net'),
      ('https', 'http'),
      ('-all.zip', '-all.zip?a'),
    ]) {
      expect(
        withChange(
          gradleWrapper,
          r'distributionUrl=https\://services.gradle.org/'
          'distributions/gradle-9.5.0-all.zip',
          r'distributionUrl=https\://'
                  'services.gradle.org/distributions/gradle-9.5.0-all.zip'
              .replaceAll(from, to),
        ),
        contains(contains('Gradle must be')),
        reason: to,
      );
    }
    // Java takes the last one, however it is written.
    for (final line in [
      r'distributionUrl=https\://evil.example/g.zip',
      r'distributionUrl = https\://evil.example/g.zip',
      r'distributionUrl:https\://evil.example/g.zip',
      r'distributionUrl https\://evil.example/g.zip',
      r'distribution\u0055rl=https\://evil.example/g.zip',
      'systemProp.a=b',
    ]) {
      expect(
        withChange(gradleWrapper, 'retries=0\n', 'retries=0\n$line\n'),
        contains(contains('one line')),
        reason: line,
      );
    }
    expect(
      withChange(gradleWrapper, 'retries=0\n', 'retries=0\\\n'),
      contains(contains('one line')),
    );
    expect(
      withChange(gradleWrapper, 'Sum=a3c4ba4a', 'Sum=b3c4ba4a'),
      contains(contains('checksum')),
    );
  });
}
