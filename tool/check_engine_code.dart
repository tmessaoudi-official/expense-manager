/// Keeps floating point, fixed decimal counts and the clock out of the engines
/// and the store, their queries included; floating point out of the code that
/// receives a rate; and calculations on an amount out of the app (`FND-002`
/// acceptance 2, 06-architecture.md §4). It reads the code with Dart's own
/// parser, so the way a line is written does not matter. The type of a value is
/// not known here, only names are.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'check_one_currency.dart' show WholeTexts, amountNames, isAmount;

const folders = ['packages/engines/lib', 'packages/store/lib'];
const appFolder = 'app/lib';

/// The places that decode JSON: one quotes the figures first, the other refuses
/// a number that is not whole.
const rateFeed = 'packages/engines/lib/src/fx/rate_feed.dart';
const wholeJson = 'packages/store/lib/src/whole_json.dart';

/// Written at the end of a line whose 100 or 1000 has nothing to do with money.
const exemption = '// not money:';

/// Written at the end of a line of the app whose floating point is a place on
/// the screen: a chart has no other. An amount is never read back from it.
const drawn = '// only drawn:';

const _floatingPoint = 'floating point';
const _fixedDecimals =
    'a fixed number of decimals: ask the currency, or end the line with '
    '"$exemption <reason>"';
const _clock = 'the clock: take the day or the moment as an input';
const _calculation = 'a calculation on an amount: ask an engine for the result';

const _toFloat = {
  'toDouble', 'roundToDouble', 'floorToDouble', 'ceilToDouble', //
  'truncateToDouble',
};
const Set<String> _floatNames = {
  ..._toFloat, 'double', 'num', 'Float32List', 'Float64List', //
  'RealColumn', 'real', 'sqrt',
};
const _rounders = {
  'toStringAsFixed', 'toStringAsPrecision', 'toStringAsExponential', //
  'round', 'floor', 'ceil', 'truncate', 'shift',
};
const _jsonNames = {'jsonDecode', 'JsonDecoder'};
const _clockNames = {
  'Stopwatch', 'currentDateAndTime', 'currentDate', 'currentTimestamp', //
};

final _query = RegExp(
  r'^\s*(?:select|insert|update|delete|create|alter|with|check)\b',
  caseSensitive: false,
);
final _floatInSql = RegExp(
  r'/|\d\.\d|\b(?:real|float|double)\b|\b(?:avg|total|round)\s*\(',
  caseSensitive: false,
);
final _clockInSql = RegExp(
  r"'now'|\bcurrent_(?:date|time|timestamp)\b|"
  r'\b(?:date|time|datetime|julianday|unixepoch)\s*\(\s*\)',
  caseSensitive: false,
);

List<String> checkEngineCode(
  String path,
  String source, {
  bool onlyFloatingPoint = false,
}) {
  final parsed = parseString(content: source, path: path);
  final visitor = _Visitor(readsJson: path == rateFeed || path == wholeJson);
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

/// A screen divides a width, never an amount.
List<String> checkAppCode(String path, String source) {
  final parsed = parseString(content: source, path: path);
  final visitor = _AppVisitor(amountNames(parsed.unit));
  parsed.unit.accept(visitor);
  final lines = source.split('\n');
  return [
    for (final (offset, what) in visitor.found)
      if (parsed.lineInfo.getLocation(offset).lineNumber case final line
          when !lines[line - 1].contains(exemption) &&
              !(what == _floatingPoint && lines[line - 1].contains(drawn)))
        '$path:$line: $what',
  ];
}

final class _AppVisitor extends RecursiveAstVisitor<void> {
  new(this._amounts);

  static const Set<TokenType> _operators = {
    TokenType.SLASH, TokenType.TILDE_SLASH, //
    TokenType.PERCENT, TokenType.STAR,
    TokenType.SLASH_EQ, TokenType.TILDE_SLASH_EQ,
    TokenType.PERCENT_EQ, TokenType.STAR_EQ,
  };

  final Set<String> _amounts;
  final List<(int, String)> found = [];

  void _operation(Expression left, Token operator, Expression right) {
    if (_operators.contains(operator.type) &&
        (isAmount(left, _amounts) || isAmount(right, _amounts))) {
      found.add((operator.offset, _calculation));
    }
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    _operation(node.leftOperand, node.operator, node.rightOperand);
    super.visitBinaryExpression(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _operation(node.leftHandSide, node.operator, node.rightHandSide);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final parent = node.parent;
    final isParser =
        parent is MethodInvocation &&
        {'double', 'num'}.contains('${parent.target}') &&
        {'parse', 'tryParse'}.contains(node.name);
    if (isParser || _toFloat.contains(node.name)) {
      found.add((node.offset, _floatingPoint));
    }
    super.visitSimpleIdentifier(node);
  }
}

final class _Visitor extends RecursiveAstVisitor<void> with WholeTexts {
  new({required this.readsJson});

  final bool readsJson;
  final List<(int, String)> found = [];

  void _name(Token token) {
    if (_floatNames.contains(token.lexeme) ||
        !readsJson && _jsonNames.contains(token.lexeme)) {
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

  /// `pow` of two arguments is the one that gives a fraction.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    final isPower =
        node.methodName.name == 'pow' && node.argumentList.arguments.length > 1;
    final isJson =
        node.methodName.name == 'decode' && '${node.target}'.endsWith('json');
    if (isPower || isJson) found.add((node.offset, _floatingPoint));
    super.visitMethodInvocation(node);
  }

  /// `toStringAsFixed(2)`, `round(scale: 3)`: the count is the currency's.
  @override
  void visitArgumentList(ArgumentList node) {
    final parent = node.parent;
    if (parent is MethodInvocation &&
        _rounders.contains(parent.methodName.name) &&
        node.arguments.any(_isWritten)) {
      found.add((parent.methodName.offset, _fixedDecimals));
    }
    super.visitArgumentList(node);
  }

  static bool _isWritten(AstNode argument) => switch (argument) {
    IntegerLiteral() => true,
    NamedArgument(:final argumentExpression) => _isWritten(argumentExpression),
    PrefixExpression(:final operand) => _isWritten(operand),
    _ => false,
  };

  @override
  void text(StringLiteral node, String text) {
    final user = switch (node.parent?.parent) {
      MethodInvocation(:final methodName) => methodName.name,
      InstanceCreationExpression(:final constructorName) => '$constructorName',
      _ => '',
    };
    if (!_query.hasMatch(text) && !user.toLowerCase().startsWith('custom')) {
      return;
    }
    if (_floatInSql.hasMatch(text)) found.add((node.offset, _floatingPoint));
    if (_clockInSql.hasMatch(text)) found.add((node.offset, _clock));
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
  final app = _dartFiles(appFolder).toList();
  // A rate arrives as a number inside JSON, where the network client is.
  final network = app.where(
    (file) => file.readAsStringSync().contains('package:http/'),
  );
  final problems = [
    for (final file in files)
      ...checkEngineCode(file.path, file.readAsStringSync()),
    for (final file in network)
      ...checkEngineCode(
        file.path,
        file.readAsStringSync(),
        onlyFloatingPoint: true,
      ),
    for (final file in app) ...checkAppCode(file.path, file.readAsStringSync()),
  ]..forEach(stderr.writeln);
  stdout.writeln(
    'check_engine_code: ${problems.length} problem(s) in '
    '${files.length + app.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
