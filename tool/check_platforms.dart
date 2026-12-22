/// Compares the Android and iPhone projects with 06-architecture.md §2 and §3,
/// so that the minimum systems cannot drift (`NFR-005`).
library;

import 'dart:io';

const spec = 'docs/spec/06-architecture.md';
const appGradle = 'app/android/app/build.gradle.kts';
const gradleSettings = 'app/android/settings.gradle.kts';
const gradleWrapper = 'app/android/gradle/wrapper/gradle-wrapper.properties';
const manifest = 'app/android/app/src/main/AndroidManifest.xml';
const backupRules =
    'app/android/app/src/main/res/xml/data_extraction_rules.xml';
const xcodeProject = 'app/ios/Runner.xcodeproj/project.pbxproj';
const List<String> platformFiles = [
  spec,
  appGradle,
  gradleSettings,
  gradleWrapper,
  manifest,
  backupRules,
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

/// A setting inside a comment is no setting, and one after it is still one.
String _withoutComments(String path, String text) => switch (path) {
  spec => text,
  _ when path.endsWith('.xml') => text.replaceAll(
    RegExp(r'<!--[\s\S]*?-->'),
    '',
  ),
  _ when path.endsWith('.kts') => text.replaceAll(
    RegExp(r'/\*[\s\S]*?\*/|(?<!:)//[^\n]*'),
    '',
  ),
  _ => text,
};

List<String> checkPlatforms(Map<String, String> sources) {
  final files = sources.map(
    (path, text) => MapEntry(path, _withoutComments(path, text)),
  );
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
    ).allMatches(files[path]!).map((m) => m[1]!.trim()).toList();
    if (found.isEmpty || found.any((v) => v != value)) {
      problems.add('$path: $message, found $found');
    }
  }

  expectOnly(
    appGradle,
    r'\bminSdk(?:Version)?\s*(?:=|\()\s*([^\n)]+)',
    minSdk,
    'minSdk is $minSdk',
  );
  expectOnly(
    appGradle,
    r'\bcompileSdk(?:Version)?\s*(?:=|\()\s*([^\n)]+)',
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
  expectOnly(
    manifest,
    'android:dataExtractionRules="(.+?)"',
    '@xml/data_extraction_rules',
    'the transfer to a new phone must be ruled out too',
  );
  for (final way in ['cloud-backup', 'device-transfer']) {
    final rules = RegExp('<$way>([\\s\\S]*?)</$way>')
        .firstMatch(files[backupRules]!)?[1];
    for (final domain in ['root', 'file', 'database', 'sharedpref']) {
      if (rules == null || !rules.contains('<exclude domain="$domain"')) {
        problems.add('$backupRules: $way must leave out $domain');
      }
    }
  }
  for (final match in RegExp(
    r'''["']([\w.-]+:[\w.-]+):([^"']+)["']''',
  ).allMatches(files[appGradle]!)) {
    if (!chapter.contains('${match[1]}:${match[2]}')) {
      problems.add(
        '$appGradle: ${match[0]} is not in $spec §2, native libraries',
      );
    }
  }
  for (final type in ['debug', 'profile', 'release']) {
    final block = RegExp(
      '^        (?:$type|getByName\\("$type"\\)) \\{([\\s\\S]*?)^        }',
      multiLine: true,
    ).firstMatch(files[appGradle]!)?[1];
    if (!(block ?? '').contains('applicationIdSuffix = ".')) {
      problems.add('$appGradle: a $type build would replace the real app');
    }
  }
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
