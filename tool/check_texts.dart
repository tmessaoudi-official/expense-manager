/// Holds the texts of the app to the translation files (`FND-008`
/// acceptance 1): no text is written in a file that builds widgets, no
/// sentence and no sign of a currency anywhere in the app, and the generated
/// code matches the translations. `--write` regenerates that code. What an
/// insight says is looked at too.
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const folder = 'app/lib';
const translations = '$folder/l10n';

/// Written at the end of a line whose text nobody reads: a name used by code.
/// For a text of several lines, at the end of the line before it.
const exemption = '// not shown:';

final _widgets = RegExp(
  'package:(?:material_ui|cupertino_ui|flutter/(?:widgets|material|cupertino)'
  r'\.dart)',
);

/// The texts written in [source]. A file that builds widgets has none; another
/// one has keys and names for code, which are single words. A route is not a
/// text: "/home".
List<String> checkTexts(String path, String source) {
  final parsed = parseString(content: source, path: path);
  final buildsWidgets = parsed.unit.directives
      .whereType<UriBasedDirective>()
      .any((directive) => _widgets.hasMatch('${directive.uri}'));
  final visitor = _Visitor(showsAll: buildsWidgets || path.contains('/ui/'));
  parsed.unit.accept(visitor);
  final lines = source.split('\n');
  return [
    for (final (offset, text, whole) in visitor.found)
      if (parsed.lineInfo.getLocation(offset).lineNumber case final line
          when !lines[line - 1].contains(exemption) &&
              (whole == null ||
                  !_isExempt(
                    lines[parsed.lineInfo.getLocation(whole).lineNumber - 2],
                  )))
        '$path:$line: "$text" is written here. Move it to $translations',
  ];
}

/// Whether [line] speaks for the text that begins under it, and not for one of
/// its own.
bool _isExempt(String line) => switch (line.indexOf(exemption)) {
  -1 => false,
  final at => !line.substring(0, at).contains(RegExp('[\'"]')),
};

/// In French a line never begins with one of these: the space before it holds
/// it to its word.
final _loose = RegExp(' [:;?!%€»]|« ');

/// The French texts of [arb] where a line can break before a colon.
List<String> checkSpaces(String path, String arb) => [
  for (final MapEntry(:key, :value)
      in (jsonDecode(arb) as Map<String, dynamic>).entries)
    if (!key.startsWith('@') && _loose.hasMatch('$value'))
      '$path: "$key" has a space that breaks. Write \\u00a0',
];

/// What an insight or a suggestion says is a fact, never a judgement or an
/// advice, and each of its figures comes from the ledger (`GRD-001`,
/// `GRD-004`, `GRD-012`, `GRD-013`).
final _saidByInsights = RegExp('^(?:insight|suggest)[A-Z]');
final _figure = RegExp(r'\d');
final _filled = RegExp(r'\{[a-zA-Z]+\}');
final _unwanted = RegExp(
  '!|'
  r'(?<!\p{L})(?:'
  r'should|recommend|suitable|probab|chance|confiden|sure(?!\p{L})|overspen|'
  'bad|fail|streak|score|other users|better|cheaper|saved|'
  'devrai|devrie|recommand|il faut|vous devez|tu dois|conseil|adapté|'
  r'sûr|excès|trop|mauvais|mal(?!\p{L})|échec|échou|série|'
  'autres utilisateurs|mieux|moins cher|économis'
  ')',
  caseSensitive: false,
  unicode: true,
);

/// What is wrong in the insights of a translation file, [arb]. A translation
/// without any is read wrong.
List<String> checkInsights(String path, String arb) {
  final texts = {
    for (final MapEntry(:key, :value)
        in (jsonDecode(arb) as Map<String, dynamic>).entries)
      if (_saidByInsights.hasMatch(key)) key: '$value',
  };
  return [
    if (texts.isEmpty) '$path: no insight is found in it',
    for (final MapEntry(:key, value: text) in texts.entries) ...[
      if (_figure.hasMatch(text.replaceAll(_filled, '')))
        '$path: "$key" says a figure that is not from the ledger',
      if (_unwanted.firstMatch(text)?.group(0) case final word?)
        '$path: "$key" says "$word", which judges or advises',
    ],
  ];
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// Two words in a row, or a letter English does not have.
final _sentence = RegExp(
  r'\p{L}{2,}[ \u00a0]\p{L}|(?![A-Za-z])\p{L}',
  unicode: true,
);

/// Where it goes and what is around it is the business of `CurrencyFormat`.
final _currencySign = RegExp(r'\p{Sc}', unicode: true);
final _route = RegExp(r'^/[a-z/:-]*$');

final class _Visitor extends RecursiveAstVisitor<void> {
  new({required this.showsAll});

  final bool showsAll;

  /// Each text with its place, and the one of the text of several lines that it
  /// is a piece of.
  final List<(int, String, int?)> found = [];

  void _text(AstNode node, String text, {required int? whole}) {
    final isShown = showsAll
        ? _letter.hasMatch(text) && !_route.hasMatch(text)
        : _sentence.hasMatch(text);
    if (isShown || _currencySign.hasMatch(text)) {
      found.add((node.offset, text, whole));
    }
  }

  // The names of files.
  @override
  void visitImportDirective(ImportDirective node) {}
  @override
  void visitExportDirective(ExportDirective node) {}
  @override
  void visitPartDirective(PartDirective node) {}
  @override
  void visitPartOfDirective(PartOfDirective node) {}

  /// A pattern looks for a text and shows none.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'RegExp') super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) =>
      _text(node, node.value, whole: node.isMultiline ? node.offset : null);

  @override
  void visitInterpolationString(InterpolationString node) => _text(
    node,
    node.value,
    whole: switch (node.parent) {
      final StringInterpolation all when all.isMultiline => all.offset,
      _ => null,
    },
  );
}

Map<String, String> _generated() => {
  for (final file in Directory(translations).listSync().whereType<File>())
    if (file.path.endsWith('.dart')) file.path: file.readAsStringSync(),
};

void main(List<String> arguments) {
  final before = _generated();
  final result = Process.runSync('flutter', [
    'gen-l10n',
  ], workingDirectory: 'app');
  if (result.exitCode != 0) {
    stderr.write('${result.stdout}${result.stderr}');
    exitCode = 1;
    return;
  }
  final after = _generated();
  final problems = <String>[];
  if (!arguments.contains('--write')) {
    for (final path in {...before.keys, ...after.keys}) {
      if (before[path] == after[path]) continue;
      problems.add(
        '$path is older than the translations: run '
        '"dart run tool/check_texts.dart --write"',
      );
      // What is committed stays as it was, so that a second run says the same.
      if (before[path] case final text?) File(path).writeAsStringSync(text);
    }
  }
  final files = Directory(folder)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => !file.path.startsWith(translations))
      .toList();
  for (final file in files) {
    problems.addAll(checkTexts(file.path, file.readAsStringSync()));
  }
  for (final file in Directory(translations).listSync().whereType<File>()) {
    if (!file.path.endsWith('.arb')) continue;
    final arb = file.readAsStringSync();
    problems.addAll(checkInsights(file.path, arb));
    if (file.path.endsWith('_fr.arb')) {
      problems.addAll(checkSpaces(file.path, arb));
    }
  }
  problems.forEach(stderr.writeln);
  stdout.writeln(
    'check_texts: ${problems.length} problem(s) in ${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
