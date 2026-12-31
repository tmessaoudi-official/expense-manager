/// Refuses code that adds amounts without looking at their currency, outside
/// the money type and the conversion engine (`CUR-001` acceptance 3).
///
/// Two `Money` of different currencies already refuse to be added when the
/// code runs. The silent way is to add their minor units, in Dart or in the
/// database, so that is what is looked for; or to give the minor units of one
/// amount another currency. A variable is followed when its name means one
/// amount in the whole file, in a pattern or not. A value passed through a
/// function or a field of another name is not.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const folders = ['packages/engines/lib', 'packages/store/lib', 'app/lib'];

/// Where minor units may be added: the type that compares the currencies, and
/// the engine that converts them.
const allowed = [
  'packages/engines/lib/src/money/money.dart',
  'packages/engines/lib/src/fx/',
];

/// Written at the end of a line that adds amounts known to share a currency.
const exemption = '// one currency:';

const _message =
    'an amount is taken without its currency: add or convert Money, or end the '
    'line with "$exemption <reason>"';

final _reason = RegExp('${RegExp.escape(exemption)} *[^ ]');
final _amountName = RegExp(r'(^m|M)inor$');
final _sumInSql = RegExp(
  r'\b(sum|total|avg)\s*\([^)]*minor\b|\bminor\s*[-+]|_minor\s*[-+]|'
  r'[-+]\s*(\w+\.)?\w*_?minor\b',
  caseSensitive: false,
);

List<String> checkOneCurrency(String path, String source) {
  if (allowed.any(path.startsWith)) return const [];
  final parsed = parseString(content: source, path: path);
  final visitor = _Visitor(amountNames(parsed.unit), _Followed.of(parsed.unit));
  parsed.unit.accept(visitor);
  final lines = source.split('\n');
  final problems = <int>{
    for (final offset in [...visitor.found, ...visitor.relabelled])
      parsed.lineInfo.getLocation(offset).lineNumber,
  }.where((line) => !_reason.hasMatch(lines[line - 1])).toList()..sort();
  return [for (final line in problems) '$path:$line: $_message'];
}

/// Whether [node] is the bare number of an amount. [names] are the variables
/// that hold one.
bool isAmount(Expression? node, Set<String> names) {
  bool holds(Expression? part) => isAmount(part, names);
  bool named(String name) => _amountName.hasMatch(name) || names.contains(name);
  return switch (node) {
    SimpleIdentifier(:final name) => named(name),
    PrefixedIdentifier(:final identifier) => _amountName.hasMatch(
      identifier.name,
    ),
    PropertyAccess(:final propertyName) => _amountName.hasMatch(
      propertyName.name,
    ),
    ParenthesizedExpression(:final expression) => holds(expression),
    PostfixExpression(:final operand) => holds(operand),
    PrefixExpression(:final operand) => holds(operand),
    ConditionalExpression(:final thenExpression, :final elseExpression) =>
      holds(thenExpression) || holds(elseExpression),
    BinaryExpression(:final leftOperand, :final operator, :final rightOperand)
        when _carries.contains(operator.type) =>
      holds(leftOperand) || holds(rightOperand),
    MethodInvocation(:final target, :final methodName, :final argumentList) =>
      _asItIs.contains(methodName.name) && holds(target) ||
          '$target.${methodName.name}' == 'BigInt.from' &&
              argumentList.arguments.any(
                (one) => one is Expression && holds(one),
              ),
    _ => false,
  };
}

/// What gives the same number back, but for its sign or its type.
const Set<String> _asItIs = {'abs', 'toDouble', 'toInt'};

/// What leaves an amount an amount.
const Set<TokenType> _carries = {
  TokenType.QUESTION_QUESTION, TokenType.STAR, //
  TokenType.TILDE_SLASH, TokenType.PERCENT,
};
const Set<TokenType> _adds = {TokenType.PLUS, TokenType.MINUS};

/// The variables of [node] that are given the bare number of an amount.
Set<String> amountNames(AstNode node) {
  final names = _Names();
  node.accept(names);
  return names.found;
}

final class _Names extends RecursiveAstVisitor<void> {
  final Set<String> found = {};

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    if (isAmount(node.initializer, found)) found.add(node.name.lexeme);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitPatternField(PatternField node) {
    final name = _variableOf(node.pattern);
    if (name != null && _amountName.hasMatch(node.effectiveName ?? '')) {
      found.add(name);
    }
    super.visitPatternField(node);
  }
}

/// The variable that [pattern] fills, if it only fills one.
String? _variableOf(DartPattern pattern) => switch (pattern) {
  DeclaredVariablePattern(:final name) => name.lexeme,
  AssignedVariablePattern(:final name) => name.lexeme,
  ParenthesizedPattern(:final pattern) => _variableOf(pattern),
  NullCheckPattern(:final pattern) => _variableOf(pattern),
  NullAssertPattern(:final pattern) => _variableOf(pattern),
  CastPattern(:final pattern) => _variableOf(pattern),
  _ => null,
};

/// What the pattern [node] looks at, as the code would write it: `x.amount`.
/// Its place in the file when it has no name, as in a loop.
String _matched(AstNode node) {
  final parent = node.parent;
  return switch (parent) {
    PatternField(:final effectiveName?, parent: final whole?) =>
      '${_matched(whole)}.$effectiveName',
    ParenthesizedPattern() ||
    NullCheckPattern() ||
    NullAssertPattern() ||
    CastPattern() ||
    LogicalAndPattern() ||
    LogicalOrPattern() ||
    GuardedPattern() ||
    CaseClause() ||
    SwitchPatternCase() ||
    SwitchExpressionCase() => _matched(parent!),
    PatternVariableDeclaration(:final expression) ||
    PatternAssignment(:final expression) ||
    IfStatement(:final expression) ||
    IfElement(:final expression) ||
    SwitchStatement(:final expression) ||
    SwitchExpression(:final expression) => '$expression',
    _ => '(${node.offset})',
  };
}

final class _Visitor extends RecursiveAstVisitor<void> with WholeTexts {
  new(this._names, this._followed);

  final Set<String> _names;
  final Map<String, String> _followed;
  final List<int> found = [];

  /// Where the figure of one amount is given a currency that is not its own.
  final List<int> relabelled = [];

  void _money(int offset, ArgumentList list) {
    final arguments = list.arguments;
    if (arguments.length != 2) return;
    final (figure, currency) = (arguments.first, arguments.last);
    final owner = _Owner.of(figure, _followed);
    final given = _followed['$currency'] ?? '$currency';
    if (owner != null && given != '$owner.currency') relabelled.add(offset);
  }

  @override
  void visitDotShorthandInvocation(DotShorthandInvocation node) {
    // Of whatever type: only an amount is made of a `minor` and a currency.
    if (node.memberName.name == 'new') _money(node.offset, node.argumentList);
    super.visitDotShorthandInvocation(node);
  }

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) {
    if (node.constructorName.name == 'new') {
      _money(node.offset, node.argumentList);
    }
    super.visitDotShorthandConstructorInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.constructorName.type.name.lexeme == 'Money') {
      _money(node.offset, node.argumentList);
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (_adds.contains(node.operator.type) &&
        (isAmount(node.leftOperand, _names) ||
            isAmount(node.rightOperand, _names))) {
      found.add(node.operator.offset);
    }
    super.visitBinaryExpression(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final adds =
        node.operator.type == TokenType.PLUS_EQ ||
        node.operator.type == TokenType.MINUS_EQ;
    if (adds &&
        (isAmount(node.leftHandSide, _names) ||
            isAmount(node.rightHandSide, _names))) {
      found.add(node.operator.offset);
    }
    super.visitAssignmentExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    final isMoney = switch (node.methodName.name) {
      'Money' => true,
      'new' => _isMoney(target),
      _ => false,
    };
    if (isMoney) _money(node.offset, node.argumentList);
    final holds = isAmount(target, _names) || _Amounts.anyIn(target, _names);
    final adds = switch (node.methodName.name) {
      'sum' || 'total' => true,
      'reduce' || 'fold' => _Adds.anyIn(node.argumentList),
      _ => false,
    };
    if (holds && adds) found.add(node.methodName.offset);
    super.visitMethodInvocation(node);
  }

  /// `Money.new` kept for later: what it will be given is not seen.
  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name == 'new' && _isMoney(node.prefix)) {
      relabelled.add(node.offset);
    }
    super.visitPrefixedIdentifier(node);
  }

  static bool _isMoney(Expression? type) => switch (type) {
    SimpleIdentifier(:final name) => name == 'Money',
    PrefixedIdentifier(:final identifier) => identifier.name == 'Money',
    _ => false,
  };

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name == 'new' && _isMoney(node.target)) {
      relabelled.add(node.offset);
    }
    if (node.propertyName.name == 'sum' &&
        _Amounts.anyIn(node.target, _names)) {
      found.add(node.propertyName.offset);
    }
    super.visitPropertyAccess(node);
  }

  @override
  void text(StringLiteral node, String text) {
    if (_sumInSql.hasMatch(text)) found.add(node.offset);
  }
}

/// The variables that hold the figure or the currency of one amount: `minor` is
/// `a.minor`.
final class _Followed extends RecursiveAstVisitor<void> {
  static Map<String, String> of(AstNode node) {
    final visitor = _Followed();
    node.accept(visitor);
    return {
      for (final MapEntry(:key, :value) in visitor._found.entries)
        if (value.length == 1) key: value.single,
    };
  }

  final Map<String, Set<String>> _found = {};

  void _add(String name, String value) => (_found[name] ??= {}).add(value);

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final value = node.initializer;
    if (value == null) return; // filled later, by a pattern or not
    final owner = isAmount(value, const {}) ? _Owner.of(value, const {}) : null;
    _add(node.name.lexeme, owner == null ? '$value' : '$owner.minor');
    super.visitVariableDeclaration(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final one in node.parameters) {
      if (one.name case final name?) _add(name.lexeme, 'given');
    }
    super.visitFormalParameterList(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    _add(node.name.lexeme, _matched(node));
    super.visitDeclaredVariablePattern(node);
  }

  @override
  void visitAssignedVariablePattern(AssignedVariablePattern node) {
    _add(node.name.lexeme, _matched(node));
    super.visitAssignedVariablePattern(node);
  }
}

/// The amount whose `minor` a figure is made of: `a.b` for `-a.b.minor.abs()`.
final class _Owner extends RecursiveAstVisitor<void> {
  new(this._followed);

  static String? of(AstNode node, Map<String, String> followed) {
    final visitor = _Owner(followed);
    node.accept(visitor);
    return visitor._owner;
  }

  final Map<String, String> _followed;
  String? _owner;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_followed[node.name] case final value? when value.endsWith('.minor')) {
      _owner ??= value.substring(0, value.length - '.minor'.length);
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name == 'minor') _owner ??= '${node.target}';
    super.visitPropertyAccess(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name == 'minor') _owner ??= '${node.prefix}';
    super.visitPrefixedIdentifier(node);
  }
}

/// Gives each text once, its parts joined, as the database gets a query.
mixin WholeTexts on RecursiveAstVisitor<void> {
  void text(StringLiteral node, String text);

  void _whole(StringLiteral node) {
    if (node.parent is! AdjacentStrings) text(node, _plain(node));
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    _whole(node);
    super.visitSimpleStringLiteral(node);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    _whole(node);
    super.visitStringInterpolation(node);
  }

  @override
  void visitAdjacentStrings(AdjacentStrings node) {
    _whole(node);
    super.visitAdjacentStrings(node);
  }
}

/// The words of a text, with a space for what is filled in later.
String _plain(StringLiteral node) => switch (node) {
  SimpleStringLiteral(:final value) => value,
  StringInterpolation(:final elements) => [
    for (final part in elements)
      if (part is InterpolationString) part.value else ' ',
  ].join(),
  AdjacentStrings(:final strings) => strings.map(_plain).join(),
};

/// A list of bare amounts: made by a closure, or written out.
final class _Amounts extends RecursiveAstVisitor<void> {
  new(this._names);

  static bool anyIn(AstNode? node, Set<String> names) {
    final visitor = _Amounts(names);
    node?.accept(visitor);
    return visitor._found;
  }

  final Set<String> _names;
  bool _found = false;

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {
    _found = _found || isAmount(node.expression, _names);
    super.visitExpressionFunctionBody(node);
  }

  @override
  void visitForElement(ForElement node) {
    final body = node.body;
    _found = _found || body is Expression && isAmount(body, _names);
    super.visitForElement(node);
  }

  @override
  void visitListLiteral(ListLiteral node) {
    _found =
        _found ||
        node.elements.any((one) => one is Expression && isAmount(one, _names));
    super.visitListLiteral(node);
  }
}

final class _Adds extends RecursiveAstVisitor<void> {
  static bool anyIn(AstNode node) {
    final visitor = _Adds();
    node.accept(visitor);
    return visitor._found;
  }

  bool _found = false;

  @override
  void visitBinaryExpression(BinaryExpression node) {
    _found = _found || _adds.contains(node.operator.type);
    super.visitBinaryExpression(node);
  }
}

void main() {
  final files = [
    for (final folder in folders)
      ...Directory(folder)
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (file) =>
                file.path.endsWith('.dart') && !file.path.endsWith('.g.dart'),
          ),
  ];
  final problems = [
    for (final file in files)
      ...checkOneCurrency(file.path, file.readAsStringSync()),
  ]..forEach(stderr.writeln);
  stdout.writeln(
    'check_one_currency: ${problems.length} problem(s) in '
    '${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
