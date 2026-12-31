/// Every test vector of 03-engines.md has a test named after it that really
/// runs (06-architecture.md §10.3). `tool/built_engines.txt` lists the engines
/// that are built; each of them is complete but for the vectors it says are
/// waiting, and no other has a test yet.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const chapter = 'docs/spec/03-engines.md';
const builtList = 'tool/built_engines.txt';
const testFolders = [
  'app/test', 'packages/engines/test', 'packages/store/test', 'test', //
];

/// What the runner does not start: the pictures of the screens, drawn by hand,
/// the restore that restoring_test.dart runs in a process it kills, and the
/// checks that checks_stop_the_build_test.dart starts.
const _programs = {
  'app/test/ui/pictures.dart',
  'packages/store/test/killed_import.dart',
  'packages/store/test/killed_restore.dart',
  'test/run_checks.dart',
};

/// Without Java there is no key to look at, and the runner says so. Nothing
/// else may keep a test from running.
const _mayWait = {'test/make_signing_key_test.dart'};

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

Set<String> readBuilt(String list) => {
  for (final line in list.split('\n'))
    if (line.split('#').first.split(' waits ').first.trim() case final id
        when id.isNotEmpty)
      id,
};

/// The vectors that the chapter already has and the code does not: written as
/// "ENG-000 waits 1, 2", for all to see.
Set<String> readWaiting(String list) => {
  for (final line in list.split('\n'))
    if (line.split('#').first.split(' waits ') case [final id, final numbers])
      for (final number in numbers.split(','))
        _nameOf(id.trim(), number.trim()),
};

String _nameOf(String id, Object number) =>
    '${id.toLowerCase().replaceAll('-', '_')}_v_$number';

/// What keeps a test, a file or the others of a file from running.
const _switches = {
  'skip', 'solo', 'testOn', 'onPlatform', 'markTestSkipped', //
  'Skip', 'TestOn', 'OnPlatform',
};

const _tests = {'test', 'testWidgets'};
const Set<String> _runners = {..._tests, 'group'};

final class _Tests extends RecursiveAstVisitor<void> {
  final Set<String> names = {};
  bool isProgram = false;
  final List<String> problems = [];

  /// What keeps a test from running.
  final List<String> switches = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final arguments = node.argumentList.arguments;
    if (_runners.contains(node.methodName.name)) {
      for (final argument in arguments) {
        if (argument
            case FunctionExpression(body: BlockFunctionBody(:final block))
            when block.statements.isEmpty) {
          problems.add('${arguments.first} checks nothing');
        }
      }
    }
    if (_tests.contains(node.methodName.name) && arguments.isNotEmpty) {
      final name = arguments.first;
      if (name is StringInterpolation && '$name'.contains('eng_')) {
        problems.add('$name: write the name of a vector in full');
      }
      if (name is SimpleStringLiteral &&
          RegExp(r'^eng_\d{3}_v_\d+$').hasMatch(name.value)) {
        names.add(name.value);
      }
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (node.name.lexeme == 'main') isProgram = true;
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    _switch(node.name.lexeme);
    super.visitNamedArgument(node);
  }

  @override
  void visitAnnotation(Annotation node) {
    _switch(node.name.name);
    super.visitAnnotation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'markTestSkipped') _switch(node.name);
    super.visitSimpleIdentifier(node);
  }

  void _switch(String name) {
    if (_switches.contains(name)) {
      switches.add('"$name" keeps a test from running: repair it or remove it');
    }
  }
}

List<String> checkVectors({
  required String spec,
  required Set<String> built,
  required Map<String, String> tests,
  Set<String> waiting = const {},
  List<String> settings = const [],
}) {
  final vectors = readVectors(spec);
  if (vectors.isEmpty) throw const FormatException('No vector in $chapter');
  final problems = [
    for (final path in settings) '$path can keep tests from running',
  ];
  final tested = <String>{};
  tests.forEach((path, source) {
    final visitor = _Tests();
    parseString(content: source, path: path).unit.accept(visitor);
    // The runner opens no other file.
    if (path.endsWith('_test.dart')) {
      // A test that may wait proves nothing.
      if (!_mayWait.contains(path)) tested.addAll(visitor.names);
    } else if (visitor.isProgram && !_programs.contains(path)) {
      problems.add('$path never runs: its name must end in _test.dart');
    }
    for (final problem in [
      ...visitor.problems,
      if (!_mayWait.contains(path)) ...visitor.switches,
    ]) {
      problems.add('$path: $problem');
    }
  });
  final wanted = <String>{};
  for (final id in built) {
    final count = vectors[id];
    if (count == null) {
      problems.add('$id is in $builtList and has no vector in $chapter');
      continue;
    }
    final names = {for (var n = 1; n <= count; n++) _nameOf(id, n)};
    if (waiting.containsAll(names)) {
      problems.add(
        '$id is in $builtList and has no tested vector: it is not built',
      );
    }
    for (var n = 1; n <= count; n++) {
      final name = _nameOf(id, n);
      wanted.add(name);
      if (!tested.contains(name) && !waiting.contains(name)) {
        problems.add('$id: vector $n has no test');
      }
    }
  }
  for (final name in waiting) {
    if (!wanted.contains(name)) {
      problems.add(
        '$name waits in $builtList and is no vector of a built engine',
      );
    } else if (tested.contains(name)) {
      problems.add('$name has a test: it waits no more in $builtList');
    }
  }
  for (final name in tested.difference(wanted)) {
    problems.add(
      '$name tests no vector of a built engine: see $chapter and $builtList',
    );
  }
  return problems;
}

void main() {
  final spec = File(chapter).readAsStringSync();
  final list = File(builtList).readAsStringSync();
  final (built, waiting) = (readBuilt(list), readWaiting(list));
  final problems = checkVectors(
    spec: spec,
    built: built,
    waiting: waiting,
    tests: {
      for (final folder in testFolders)
        for (final entry in Directory(folder).listSync(recursive: true))
          if (entry is File && entry.path.endsWith('.dart'))
            entry.path: entry.readAsStringSync(),
    },
    settings: [
      for (final folder in testFolders)
        if (File('$folder/../dart_test.yaml') case final file
            when file.existsSync())
          file.path,
    ],
  )..forEach(stderr.writeln);
  stdout.writeln(
    'check_vectors: ${problems.length} problem(s), ${built.length} of '
    '${readVectors(spec).length} engines built, '
    '${waiting.length} vector(s) wait for their code',
  );
  if (problems.isNotEmpty) exitCode = 1;
}
