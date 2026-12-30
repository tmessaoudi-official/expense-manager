/// Compares a built Android package with the committed list of permissions and
/// with the minimum version (06-architecture.md §3, §5.2 and §7).
library;

import 'dart:io';

import 'check_platforms.dart' show readMinSdk, spec;

const permissionList = 'tool/android_permissions.txt';

List<String> checkApk({
  required String badging,
  required String manifest,
  required String permissions,
  required String resources,
  required String minSdk,
  required bool release,
}) {
  String? read(String pattern) =>
      RegExp(pattern, multiLine: true).firstMatch(badging)?[1];

  final app = read("^package: name='([^']+)'");
  if (app == null) return ['the package could not be read'];
  final problems = <String>[];
  final found = read("^(?:min)?[sS]dkVersion:'([^']+)'");
  if (found != minSdk) {
    problems.add('the minimum Android level is $found, not $minSdk');
  }
  final asked = RegExp(
    "^uses-permission(?:-sdk-23)?: name='([^']+)'",
    multiLine: true,
  ).allMatches(badging).map((m) => m[1]!.replaceFirst('$app.', '<app>.'));
  final listed = permissions
      .split('\n')
      .map((line) => line.split('#').first.trim())
      .where((line) => line.isNotEmpty)
      .toSet();
  for (final name in asked.toSet().difference(listed)) {
    problems.add('$name is not in the list $permissionList');
  }
  for (final name in listed.difference(asked.toSet())) {
    problems.add('$name is in the list and not in the package');
  }
  if (!RegExp(r'allowBackup(\(0x[0-9a-f]+\))?=false').hasMatch(manifest)) {
    problems.add('the system backup is not switched off');
  }
  // Only the Dart side names it: what makes the package smaller may drop it,
  // and no reminder would be shown.
  if (!RegExp(r'\bdrawable/ic_reminder\b').hasMatch(resources)) {
    problems.add('the picture of the reminders is not in the package');
  }
  if (release && badging.contains('application-debuggable')) {
    problems.add('the release can be opened with a debugger');
  }
  return problems;
}

void main(List<String> arguments) {
  final [aapt2, apk, kind] = arguments;
  String run(List<String> command) {
    final result = Process.runSync(aapt2, command);
    if (result.exitCode != 0) {
      throw ProcessException(aapt2, command, '${result.stderr}');
    }
    return result.stdout as String;
  }

  final badging = run(['dump', 'badging', apk]);
  final problems = checkApk(
    badging: badging,
    manifest: run(['dump', 'xmltree', '--file', 'AndroidManifest.xml', apk]),
    permissions: File(permissionList).readAsStringSync(),
    resources: run(['dump', 'resources', apk]),
    minSdk: readMinSdk(File(spec).readAsStringSync()),
    release: kind == 'release',
  )..forEach(stderr.writeln);
  stdout
    ..writeln(badging.split('\n').first)
    ..writeln('check_apk: ${problems.length} problem(s)');
  if (problems.isNotEmpty) exitCode = 1;
}
