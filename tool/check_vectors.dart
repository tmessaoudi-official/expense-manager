/// Every test vector of 03-engines.md has a test named after it
/// (06-architecture.md §10.3). An engine is either not started or complete.
library;

import 'dart:io';

const chapter = 'docs/spec/03-engines.md';
const testFolders = ['packages/engines/test', 'packages/store/test'];

/// The number of vectors of each engine.
Map<String, int> readVectors(String spec) {
  final vectors = <String, int>{};
  for (final item in spec.split(RegExp('^### ', multiLine: true)).skip(1)) {
    final id = RegExp(r'^ENG-\d{3}').firstMatch(item)?[0];
    final list = item.split('- **Test vectors:**');
    if (id == null || list.length != 2) continue;
    final body = list[1].split(RegExp(r'^- \*\*', multiLine: true)).first;
    vectors[id] = RegExp(r'^  \d+\. ', multiLine: true).allMatches(body).length;
  }
  return vectors;
}

Set<String> _tested(String tests) => {
  for (final match in RegExp(r"'(eng_\d{3}_v_\d+)'").allMatches(tests))
    match[1]!,
};

List<String> checkVectors(String spec, String tests) {
  final vectors = readVectors(spec);
  if (vectors.isEmpty) throw const FormatException('No vector in $chapter');
  final tested = _tested(tests);
  final known = <String>{};
  final problems = <String>[];
  vectors.forEach((id, count) {
    final names = [
      for (var n = 1; n <= count; n++)
        '${id.toLowerCase().replaceAll('-', '_')}_v_$n',
    ];
    known.addAll(names);
    if (!names.any(tested.contains)) return;
    for (var n = 1; n <= count; n++) {
      if (!tested.contains(names[n - 1])) {
        problems.add('$id: vector $n has no test');
      }
    }
  });
  for (final name in tested.difference(known)) {
    problems.add('$name tests no vector of the specification');
  }
  return problems;
}

void main() {
  final tests = [
    for (final folder in testFolders)
      for (final entry in Directory(folder).listSync(recursive: true))
        if (entry is File && entry.path.endsWith('_test.dart'))
          entry.readAsStringSync(),
  ].join('\n');
  final spec = File(chapter).readAsStringSync();
  final problems = checkVectors(spec, tests)..forEach(stderr.writeln);
  final started = {for (final name in _tested(tests)) name.substring(0, 7)};
  stdout.writeln(
    'check_vectors: ${problems.length} problem(s), ${started.length} of '
    '${readVectors(spec).length} engines tested',
  );
  if (problems.isNotEmpty) exitCode = 1;
}
