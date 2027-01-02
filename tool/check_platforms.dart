/// Compares the Android and iPhone projects with 06-architecture.md §2 and §3,
/// so that the minimum systems cannot drift (`NFR-005`).
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const spec = 'docs/spec/06-architecture.md';
const appGradle = 'app/android/app/build.gradle.kts';
const gradleSettings = 'app/android/settings.gradle.kts';
const rootGradle = 'app/android/build.gradle.kts';
const gradleWrapper = 'app/android/gradle/wrapper/gradle-wrapper.properties';
const gradleWrapperJar = 'app/android/gradle/wrapper/gradle-wrapper.jar';
const gradleProperties = 'app/android/gradle.properties';
const readerLanguage =
    'app/android/app/src/main/assets/tessdata/fra.traineddata';
const gradleChecksums = 'app/android/gradle/verification-metadata.xml';

/// Everything beside the sources of the app: Gradle reads files by their names,
/// so one more is one more program that runs while the app is built.
const Set<String> _androidFiles = {
  appGradle, gradleSettings, rootGradle, gradleProperties, //
  gradleChecksums, gradleWrapper, gradleWrapperJar, //
  'app/android/.gitignore', 'app/android/gradlew', 'app/android/gradlew.bat',
};
const _androidSources = 'app/android/app/src/';

const String _jvmArguments =
    'org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G '
    '-XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError';

/// Settings of Gradle can name another Java, or a program to start with it.
const Set<String> _gradleSettings = {
  _jvmArguments,
  'android.useAndroidX=true',
  'android.newDsl=false',
  'android.builtInKotlin=false',
};

/// What the settings may bring in: the app, and the part of Flutter that
/// builds it.
const _included = {
  'include(":app")',
  r'includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")',
};

/// What Gradle publishes for the wrapper of the version of §2, at
/// services.gradle.org/distributions/gradle-9.5.0-wrapper.jar.sha256.
const _wrapperSha256 =
    '497c8c2a7e5031f6aa847f88104aa80a93532ec32ee17bdb8d1d2f67a194a9c7';

/// What it publishes for that version itself, beside
/// services.gradle.org/distributions/gradle-9.5.0-all.zip.
const _gradleSha256 =
    'a3c4ba4aca8f0075688b9c5b18939fd28e8cb4357c227da5c1d9f38343791439';

/// A plugin runs while the app is built, and can put anything into it.
const _plugins = {
  'dev.flutter.flutter-plugin-loader', 'dev.flutter.flutter-gradle-plugin', //
  'com.android.application', 'org.jetbrains.kotlin.android',
  'com.android.library', // the plugin of this repository
};

/// Where libraries and plugins may come from.
const _repositories = {'google()', 'mavenCentral()', 'gradlePluginPortal()'};

/// The reader of receipts is published nowhere else. JitPack builds what it is
/// asked for: it gives this group only, and [gradleChecksums] knows its files.
const _readerRepository =
    'maven("https://jitpack.io") '
    '{ content { includeGroup("cz.adaptech.tesseract4android") } }';

/// Of [gradleChecksums], whole: a line more could trust anything.
const _checksumsSha256 =
    'b8fadc9d03b1be604233e61792adcdec4ebb9ef0d2ae77c9e07ac69b025dfaed';

/// The plugin of this repository, which is built into the app.
const pluginFolder = 'packages/drive_access/android';
const pluginGradle = '$pluginFolder/build.gradle.kts';
const _pluginCode =
    '$pluginFolder/src/main/kotlin/io/github/tmessaoudiofficial/drive_access/'
    'DriveAccessPlugin.kt';
const Set<String> _pluginFiles = {
  pluginGradle,
  '$pluginFolder/src/main/AndroidManifest.xml',
  _pluginCode,
};
const manifest = 'app/android/app/src/main/AndroidManifest.xml';
const backupRules =
    'app/android/app/src/main/res/xml/data_extraction_rules.xml';
const xcodeProject = 'app/ios/Runner.xcodeproj/project.pbxproj';
const appDelegate = 'app/ios/Runner/AppDelegate.swift';
const List<String> platformFiles = [
  spec,
  appGradle,
  gradleSettings,
  rootGradle,
  gradleProperties,
  gradleWrapper,
  gradleChecksums,
  pluginGradle,
  manifest,
  backupRules,
  xcodeProject,
  appDelegate,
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
  gradleChecksums => text,
  _ when path.endsWith('.xml') => text.replaceAll(
    RegExp(r'<!--[\s\S]*?-->'),
    '',
  ),
  _ when path.endsWith('.kts') || path.endsWith('.swift') => text.replaceAll(
    RegExp(r'/\*[\s\S]*?\*/|(?<!:)//[^\n]*'),
    '',
  ),
  _ => text,
};

/// Everything Android could copy to a cloud or to another phone.
const _domains = {
  'root', 'file', 'database', 'sharedpref', 'external', //
  'device_root', 'device_file', 'device_database', 'device_sharedpref',
};

/// Whether [section] leaves out every domain, whole, and lets nothing in.
bool _leavesOutAll(String section) {
  final tags = {
    for (final tag in RegExp('<[^>]*>').allMatches(section))
      tag[0]!.replaceAll(RegExp(r'\s+(?=/>)'), ''),
  };
  final wanted = {for (final d in _domains) '<exclude domain="$d"/>'};
  return tags.length == wanted.length && tags.containsAll(wanted);
}

/// The lines of every block called [name] of a Gradle file, and the places that
/// name one without opening it.
Iterable<String> _linesIn(String name, String gradle) sync* {
  for (final match in RegExp('\\b$name\\b\\s*(\\{|.*)').allMatches(gradle)) {
    if (match[1] != '{') {
      yield match[0]!;
      continue;
    }
    var end = match.end;
    for (var depth = 1; depth > 0 && end < gradle.length; end++) {
      if (gradle[end] == '{') depth++;
      if (gradle[end] == '}') depth--;
    }
    yield* gradle
        .substring(match.end, end - 1)
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);
  }
}

const _wrapperNames = {
  'distributionBase', 'distributionPath', 'distributionSha256Sum', //
  'distributionUrl', 'networkTimeout', 'retries', 'retryBackOffMs', //
  'validateDistributionUrl', 'zipStoreBase', 'zipStorePath', //
};

/// The files under [folder] that are in the repository, or would be with the
/// next commit. What a build leaves behind is ignored, so a tree that was built
/// gives the same answer as a clean one. Empty when git gives none.
List<String> projectFiles([String folder = '.']) {
  final listed = Process.runSync('git', [
    'ls-files', '-z', '--cached', '--others', '--exclude-standard', //
    '--', folder,
  ]);
  if (listed.exitCode != 0) return const [];
  return (listed.stdout as String)
      .split('\u0000')
      .where((path) => path.isNotEmpty && File(path).existsSync())
      .toList();
}

List<String> androidFiles() => [
  ...projectFiles('app/android'),
  ...projectFiles(pluginFolder),
];

/// The other checks read the files Gradle uses by name. This one refuses a file
/// they would not see, and a list that misses one of them.
List<String> checkAndroidFiles(Iterable<String> paths) {
  final found = {
    for (final path in paths)
      if (!path.startsWith(_androidSources)) path,
  };
  const known = {..._androidFiles, ..._pluginFiles};
  return [
    for (final path in found.difference(known))
      '$path: Gradle could read it, and no check does',
    for (final path in known.difference(found)) '$path was not found',
  ];
}

/// The lines of a file of settings, where Java ends them.
Iterable<String> _javaLines(String text) =>
    text.split(RegExp(r'\r\n?|\n')).where((line) => line.trim().isNotEmpty);

/// The wrapper is a program that runs on every machine that builds.
List<String> checkWrapper(List<int> jar) => [
  if ('${sha256.convert(jar)}' != _wrapperSha256)
    '$gradleWrapperJar is not the one Gradle publishes',
];

/// French, the more exact file of tesseract-ocr/tessdata_best.
const _languageSha256 =
    '907743d98915c91a3906dfbf6e48b97598346698fe53aaa797e1a064ffcac913';

/// The words that the reader of receipts knows: a program reads them on the
/// phone, and nobody can look at them.
List<String> checkReaderLanguage(List<int> words) => [
  if ('${sha256.convert(words)}' != _languageSha256)
    '$readerLanguage is not the one that was looked at',
];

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

  for (final path in [appGradle, pluginGradle]) {
    expectOnly(
      path,
      r'\bminSdk(?:Version)?\s*(?:=|\()\s*([^\n)]+)',
      minSdk,
      'minSdk is $minSdk',
    );
    expectOnly(
      path,
      r'\bcompileSdk(?:Version)?\s*(?:=|\()\s*([^\n)]+)',
      compileSdk,
      'compileSdk is $compileSdk',
    );
  }
  expectOnly(
    appGradle,
    r'\btargetSdk(?:Version)?\s*(?:=|\()\s*([^\n)]+)',
    _read(r'and targets API level \*\*(\d+)\*\*', chapter, 'The target level'),
    'targetSdk is the one the spec names',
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
    appDelegate,
    'isExcludedFromBackup = (.+)',
    'true',
    'the ledger must stay out of the backups of the phone',
  );
  expectOnly(
    appDelegate,
    r'^ {4}(keepOut\w+\(\))$',
    'keepOutOfBackups()',
    'the backup must be refused at each start',
  );
  expectOnly(
    gradleWrapper,
    r'^distributionUrl=https\\://services\.gradle\.org/distributions/'
        r'gradle-([\d.]+)-all\.zip$',
    gradle,
    'Gradle must be $gradle, from services.gradle.org',
  );
  // Java takes the last of two, whatever stands between a name and its value,
  // and goes on with the next line after a backslash.
  final names = <String>{};
  for (final line in _javaLines(files[gradleWrapper]!)) {
    final name = RegExp(r'^(\w+)=(?:.*[^\\])?$').firstMatch(line)?[1];
    if (!_wrapperNames.contains(name) || !names.add(name!)) {
      problems.add('$gradleWrapper: $line: one line name=value for each name');
    }
  }
  for (final line in _javaLines(files[gradleProperties]!)) {
    if (!line.startsWith('#') && !_gradleSettings.contains(line)) {
      problems.add('$gradleProperties: $line: this setting is not a known one');
    }
  }
  for (final match in RegExp(
    r'^.*\b(?:include\w*|project\w*|rootProject|buildFileName)\b.*$',
    multiLine: true,
  ).allMatches(files[gradleSettings]!)) {
    final line = match[0]!.trim();
    if (!_included.contains(line)) {
      problems.add('$gradleSettings: $line: only :app is built');
    }
  }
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
    'android:hasFragileUserData="(.+?)"',
    'true',
    'hasFragileUserData must be true: the phone asks before it erases',
  );
  expectOnly(
    manifest,
    'android:dataExtractionRules="(.+?)"',
    '@xml/data_extraction_rules',
    'the transfer to a new phone must be ruled out too',
  );
  for (final way in ['cloud-backup', 'device-transfer']) {
    final sections = RegExp('<$way>([\\s\\S]*?)</$way>')
        .allMatches(files[backupRules]!)
        .toList();
    if (sections.length != 1 || !_leavesOutAll(sections.single[1]!)) {
      problems.add('$backupRules: $way must leave out each domain, whole');
    }
  }
  for (final path in [appGradle, rootGradle, gradleSettings, pluginGradle]) {
    for (final match in RegExp(
      r'''["']([\w.-]+:[\w.-]+):([^"']+)["']''',
    ).allMatches(files[path]!)) {
      if (!chapter.contains('${match[1]}:${match[2]}')) {
        problems.add('$path: ${match[0]} is not in $spec §2, native libraries');
      }
    }
    for (final line in _linesIn('plugins', files[path]!)) {
      final id = RegExp(
        r'^id\("([\w.-]+)"\)(?: version "[\d.]+")?(?: apply false)?$',
      ).firstMatch(line)?[1];
      if (!_plugins.contains(id)) {
        problems.add('$path: $line: this build plugin is not a known one');
      }
    }
    // The older way to bring one in, and lists written in another file.
    for (final other in RegExp(
      r'\bapply\s*(?:\(|\{|<|plugin|from)|\bapply\w*\(|'
      r'\bpluginManager\b|\bbuildscript\b|\bversionCatalogs\b',
    ).allMatches(files[path]!.replaceAll('Properties().apply {', ''))) {
      problems.add('$path: ${other[0]}: name a build plugin under plugins {');
    }
    for (final other in RegExp(
      r'\bget(?:Repositories|Dependencies)\b',
    ).allMatches(files[path]!)) {
      problems.add('$path: ${other[0]}: name each one under its own block');
    }
    for (final line in _linesIn('repositories', files[path]!)) {
      if (!_repositories.contains(line) &&
          (path != rootGradle || line != _readerRepository)) {
        problems.add('$path: $line: this repository is not a known one');
      }
    }
    for (final line in _linesIn('dependencies', files[path]!)) {
      if (!RegExp(r'^\w+\("[\w.-]+:[\w.-]+:[\w.+-]+"\)$').hasMatch(line)) {
        problems.add(
          '$path: $line: write each library as kind("group:name:version"), '
          'on its own line',
        );
      }
    }
  }
  if ('${sha256.convert(utf8.encode(files[gradleChecksums]!))}' !=
      _checksumsSha256) {
    problems.add('$gradleChecksums is not the one that was looked at');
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
  expectOnly(
    gradleWrapper,
    r'^distributionSha256Sum=(.*)$',
    _gradleSha256,
    'the download must have the checksum Gradle publishes',
  );
  return problems;
}

void main() {
  final problems = [
    ...checkPlatforms({
      for (final path in platformFiles) path: File(path).readAsStringSync(),
    }),
    ...checkWrapper(File(gradleWrapperJar).readAsBytesSync()),
    ...checkReaderLanguage(File(readerLanguage).readAsBytesSync()),
    ...checkAndroidFiles(androidFiles()),
  ]..forEach(stderr.writeln);
  stdout.writeln('check_platforms: ${problems.length} problem(s)');
  if (problems.isNotEmpty) exitCode = 1;
}
