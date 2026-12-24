/// Holds the texts of the app to the translation files (`FND-008`
/// acceptance 1): no text is written in a file that builds widgets, and the
/// generated code matches the translations. `--write` regenerates that code.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const folder = 'app/lib';
const translations = '$folder/l10n';

/// Written at the end of a line whose text nobody reads: a name used by code.
const exemption = '// not shown:';

final _widgets = RegExp(
  'package:(?:material_ui|cupertino_ui|flutter/(?:widgets|material|cupertino)'
  r'\.dart)',
);

/// The texts written in [source], when it can build widgets. A route is not a
/// text: "/home".
List<String> checkTexts(String path, String source) {
  final parsed = parseString(content: source, path: path);
  final buildsWidgets = parsed.unit.directives
      .whereType<UriBasedDirective>()
      .any((directive) => _widgets.hasMatch('${directive.uri}'));
  if (!buildsWidgets && !path.contains('/ui/')) return [];
  final visitor = _Visitor();
  parsed.unit.accept(visitor);
  final lines = source.split('\n');
  return [
    for (final (offset, text) in visitor.found)
      if (parsed.lineInfo.getLocation(offset).lineNumber case final line
          when !lines[line - 1].contains(exemption))
        '$path:$line: "$text" is written here. Move it to $translations',
  ];
}

final _letter = RegExp(r'\p{L}', unicode: true);
final _route = RegExp(r'^/[a-z/:-]*$');

final class _Visitor extends RecursiveAstVisitor<void> {
  final List<(int, String)> found = [];

  void _text(AstNode node, String text) {
    if (_letter.hasMatch(text) && !_route.hasMatch(text)) {
      found.add((node.offset, text));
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
      _text(node, node.value);

  @override
  void visitInterpolationString(InterpolationString node) =>
      _text(node, node.value);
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
  problems.forEach(stderr.writeln);
  stdout.writeln(
    'check_texts: ${problems.length} problem(s) in ${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
