/// Compares the Android and iPhone projects with 06-architecture.md §2 and §3,
/// so that the minimum systems cannot drift (`NFR-005`).
library;

import 'dart:io';

const spec = 'docs/spec/06-architecture.md';
const appGradle = 'app/android/app/build.gradle.kts';
const gradleSettings = 'app/android/settings.gradle.kts';
const gradleWrapper = 'app/android/gradle/wrapper/gradle-wrapper.properties';
const manifest = 'app/android/app/src/main/AndroidManifest.xml';
const xcodeProject = 'app/ios/Runner.xcodeproj/project.pbxproj';
const List<String> platformFiles = [
  spec,
  appGradle,
  gradleSettings,
  gradleWrapper,
  manifest,
  xcodeProject,
];

String _read(String pattern, String chapter, String what) {
  final match = RegExp(pattern).firstMatch(chapter);
  if (match == null) throw FormatException('$what was not found in $spec');
  return match[1]!;
}

String readMinSdk(String chapter) => _read(
  r'\| Android \| [\d.]+ \(API level (\d+)\)',
  chapter,
  'The minimum Android version',
);

List<String> checkPlatforms(Map<String, String> files) {
  final chapter = files[spec]!;
  final minSdk = readMinSdk(chapter);
  final compileSdk = _read(
    r'compiles against Android API level \*\*(\d+)\*\*',
    chapter,
    'The compile level',
  );
  final ios = _read(
    r'\| iPhone \| iOS ([\d.]+)',
    chapter,
    'The minimum iPhone version',
  );
  final gradle = _read(r'Gradle (\d+\.\d+\.\d+),', chapter, 'Gradle');
  final plugin = _read(
    r'Android Gradle plugin (\d+\.\d+\.\d+)',
    chapter,
    'The Android Gradle plugin',
  );
  final kotlin = _read(r'Kotlin (\d+\.\d+\.\d+)', chapter, 'Kotlin');

  final problems = <String>[];
  void expectOnly(String path, String pattern, String value, String message) {
    final found = RegExp(
      pattern,
      multiLine: true,
    ).allMatches(files[path]!).map((m) => m[1]!).toList();
    if (found.isEmpty || found.any((v) => v != value)) {
      problems.add('$path: $message, found $found');
    }
  }

  expectOnly(appGradle, r'^\s*minSdk = (.+)$', minSdk, 'minSdk is $minSdk');
  expectOnly(
    appGradle,
    r'^\s*compileSdk = (.+)$',
    compileSdk,
    'compileSdk is $compileSdk',
  );
  expectOnly(
    appGradle,
    r'^\s*isCoreLibraryDesugaringEnabled = (.+)$',
    'true',
    'desugaring must be on',
  );
  expectOnly(
    xcodeProject,
    'IPHONEOS_DEPLOYMENT_TARGET = (.+);',
    ios,
    'every IPHONEOS_DEPLOYMENT_TARGET is $ios',
  );
  expectOnly(
    gradleWrapper,
    r'^distributionUrl=.*gradle-([\d.]+)-',
    gradle,
    'Gradle must be $gradle',
  );
  expectOnly(
    gradleSettings,
    r'id\("com\.android\.application"\) version "(.+?)"',
    plugin,
    'the Android Gradle plugin must be $plugin',
  );
  expectOnly(
    gradleSettings,
    r'id\("org\.jetbrains\.kotlin\.android"\) version "(.+?)"',
    kotlin,
    'Kotlin must be $kotlin',
  );
  expectOnly(
    manifest,
    'android:allowBackup="(.+?)"',
    'false',
    'allowBackup must be false',
  );
  if (!RegExp(
    r'^distributionSha256Sum=[0-9a-f]{64}$',
    multiLine: true,
  ).hasMatch(files[gradleWrapper]!)) {
    problems.add('$gradleWrapper: the download has no checksum');
  }
  return problems;
}

void main() {
  final problems = checkPlatforms({
    for (final path in platformFiles) path: File(path).readAsStringSync(),
  })..forEach(stderr.writeln);
  stdout.writeln('check_platforms: ${problems.length} problem(s)');
  if (problems.isNotEmpty) exitCode = 1;
}
