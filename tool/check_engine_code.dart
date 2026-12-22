/// Keeps floating point, fixed decimal counts and the clock out of the engines
/// and the store, and floating point out of the code that receives a rate
/// (`FND-002` acceptance 2, 06-architecture.md §4). It reads the code with
/// Dart's own parser, so the way a line is written does not matter.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const folders = ['packages/engines/lib', 'packages/store/lib'];
const appFolder = 'app/lib';

/// Written at the end of a line whose 100 or 1000 has nothing to do with money.
const exemption = '// not money:';

const _floatingPoint = 'floating point';
const _fixedDecimals =
    'a fixed number of decimals: ask the currency, or end the line with '
    '"$exemption <reason>"';
const _clock = 'the clock: take the day or the moment as an input';

const _floatNames = {
  'double', 'num', 'toDouble', 'Float32List', 'Float64List', //
  'RealColumn', 'real',
};
const _clockNames = {
  'Stopwatch', 'currentDateAndTime', 'currentDate', 'currentTimestamp', //
};

List<String> checkEngineCode(
  String path,
  String source, {
  bool onlyFloatingPoint = false,
}) {
  final parsed = parseString(content: source, path: path);
  final visitor = _Visitor();
  parsed.unit.accept(visitor);
  final lines = source.split('\n');
  final problems = <int, String>{};
  for (final (offset, what) in visitor.found) {
    final line = parsed.lineInfo.getLocation(offset).lineNumber;
    if (onlyFloatingPoint && what != _floatingPoint) continue;
    if (what == _fixedDecimals && lines[line - 1].contains(exemption)) continue;
    problems.putIfAbsent(line, () => what);
  }
  return [
    for (final line in problems.keys.toList()..sort())
      '$path:$line: ${problems[line]}',
  ];
}

final class _Visitor extends RecursiveAstVisitor<void> {
  final List<(int, String)> found = [];

  void _name(Token token) {
    if (_floatNames.contains(token.lexeme)) {
      found.add((token.offset, _floatingPoint));
    } else if (_clockNames.contains(token.lexeme)) {
      found.add((token.offset, _clock));
    }
  }

  @override
  void visitNamedType(NamedType node) {
    _name(node.name);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    _name(node.token);
    final parent = node.parent;
    final isMember =
        parent is PropertyAccess && parent.propertyName == node ||
        parent is PrefixedIdentifier && parent.identifier == node ||
        parent is MethodInvocation && parent.methodName == node;
    if (isMember && {'now', 'timestamp'}.contains(node.name)) {
      final target = switch (parent) {
        PropertyAccess(:final target) => '$target',
        PrefixedIdentifier(:final prefix) => prefix.name,
        MethodInvocation(:final target) => '$target',
        _ => '',
      };
      if (target.endsWith('DateTime')) found.add((node.offset, _clock));
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitConstructorName(ConstructorName node) {
    if ('${node.type}'.endsWith('DateTime') &&
        {'now', 'timestamp'}.contains(node.name?.name)) {
      found.add((node.offset, _clock));
    }
    super.visitConstructorName(node);
  }

  @override
  void visitDotShorthandInvocation(DotShorthandInvocation node) {
    if ({'now', 'timestamp'}.contains(node.memberName.name)) {
      found.add((node.offset, _clock));
    }
    super.visitDotShorthandInvocation(node);
  }

  @override
  void visitDoubleLiteral(DoubleLiteral node) =>
      found.add((node.offset, _floatingPoint));

  @override
  void visitIntegerLiteral(IntegerLiteral node) {
    if (node.value == 100 || node.value == 1000) {
      found.add((node.offset, _fixedDecimals));
    }
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (node.operator.type == TokenType.SLASH) {
      found.add((node.operator.offset, _floatingPoint));
    }
    super.visitBinaryExpression(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (node.operator.type == TokenType.SLASH_EQ) {
      found.add((node.operator.offset, _floatingPoint));
    }
    super.visitAssignmentExpression(node);
  }
}

Iterable<File> _dartFiles(String folder) => Directory(folder)
    .listSync(recursive: true)
    .whereType<File>()
    .where(
      (file) => file.path.endsWith('.dart') && !file.path.endsWith('.g.dart'),
    );

void main() {
  final files = [for (final folder in folders) ..._dartFiles(folder)];
  // A rate arrives as a number inside JSON, where the network client is.
  final network = _dartFiles(appFolder)
      .where((file) => file.readAsStringSync().contains('package:http/'));
  final problems = [
    for (final file in files)
      ...checkEngineCode(file.path, file.readAsStringSync()),
    for (final file in network)
      ...checkEngineCode(
        file.path,
        file.readAsStringSync(),
        onlyFloatingPoint: true,
      ),
  ]..forEach(stderr.writeln);
  stdout.writeln(
    'check_engine_code: ${problems.length} problem(s) in '
    '${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
