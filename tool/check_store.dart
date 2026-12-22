/// Holds the committed files of the database to the tables they come from
/// (06-architecture.md §5.3): the generated Dart code, and the exported schema
/// of the current version.
///
/// `--write` regenerates both. Until the first install on a real phone, version
/// 1 is changed in place. After it, a changed table needs a new version number,
/// its migration and its samples in `packages/store/test/samples`.
library;

import 'dart:io';

const store = 'packages/store';
const generated = '$store/lib/src/database.g.dart';
const schemas = '$store/drift_schemas';

/// The version the code declares. Drift reads it from the same line.
int? readVersion(String database) =>
    switch (RegExp(r'int get schemaVersion => (\d+);').firstMatch(database)) {
      final match? => int.parse(match[1]!),
      null => null,
    };

/// Compares the committed export of [version] with a [fresh] one.
List<String> checkSchema({
  required int version,
  required Map<int, String> committed,
  required String fresh,
}) {
  final problems = [
    for (var v = 1; v < version; v++)
      if (!committed.containsKey(v)) 'version $v has no exported schema',
    for (final v in committed.keys)
      if (v > version) 'version $v is exported and the code is at $version',
  ];
  final own = committed[version];
  if (own == null) {
    problems.add(
      'version $version has no exported schema: run '
      '"dart run tool/check_store.dart --write"',
    );
  } else if (own.trim() != fresh.trim()) {
    problems.add(
      'the tables changed and the version is still $version: raise '
      'schemaVersion, write the migration and export again',
    );
  }
  return problems;
}

Map<int, String> readSchemas(Directory folder) => {
  if (folder.existsSync())
    for (final file in folder.listSync().whereType<File>())
      if (RegExp(r'_v(\d+)\.json$').firstMatch(file.path) case final match?)
        int.parse(match[1]!): file.readAsStringSync(),
};

void main(List<String> arguments) {
  final write = arguments.contains('--write');
  void run(List<String> command) {
    final result = Process.runSync(
      Platform.resolvedExecutable,
      command,
      workingDirectory: store,
    );
    if (result.exitCode != 0) {
      stderr.write('${result.stdout}${result.stderr}');
      throw ProcessException('dart', command, 'failed', result.exitCode);
    }
  }

  final version = readVersion(
    File('$store/lib/src/database.dart').readAsStringSync(),
  );
  if (version == null) throw StateError('No schema version in database.dart');

  final problems = <String>[];
  final before = File(generated).existsSync()
      ? File(generated).readAsStringSync()
      : '';
  run(['run', 'build_runner', 'build']);
  if (!write && File(generated).readAsStringSync() != before) {
    problems.add(
      '$generated was out of date. It has just been written again: commit it',
    );
  }

  final folder = Directory.systemTemp.createTempSync('schema');
  try {
    final fresh = File('${folder.path}/fresh.json');
    run([
      'run', 'drift_dev', 'schema', 'dump', //
      'lib/src/database.dart', fresh.path,
    ]);
    if (write) fresh.copySync('$schemas/drift_schema_v$version.json');
    problems.addAll(
      checkSchema(
        version: version,
        committed: readSchemas(Directory(schemas)),
        fresh: fresh.readAsStringSync(),
      ),
    );
  } finally {
    folder.deleteSync(recursive: true);
  }
  problems.forEach(stderr.writeln);
  stdout.writeln(
    'check_store: ${problems.length} problem(s), schema version $version',
  );
  if (problems.isNotEmpty) exitCode = 1;
}
