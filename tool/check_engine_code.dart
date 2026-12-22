/// Keeps floating point, fixed decimal counts and the clock out of the engines
/// and the store (`FND-002` acceptance 2, 06-architecture.md §4).
library;

import 'dart:io';

const folders = ['packages/engines/lib', 'packages/store/lib'];

final Map<String, RegExp> _banned = {
  'floating point': RegExp(
    r'\b(double|num)\b|\.toDouble\(|\b\d+\.\d|(?<![~/*])/(?![/*=])',
  ),
  'a fixed number of decimals: ask the currency': RegExp(
    r'(\*|/|%)\s*1000?\b|\b1000?\s*\*',
  ),
  'the clock: take the day as an input': RegExp(
    r'DateTime\.(now|timestamp)\b|\bStopwatch\b',
  ),
};

/// Comments and strings, longest form first. What a string computes inside
/// braces is code and is kept.
final _quiet = RegExp(
  r"//[^\n]*|/\*[\s\S]*?\*/|r'[^'\n]*'|"
  r'r"[^"\n]*"|'
  r"'''[\s\S]*?'''|"
  r"'(?:\\.|[^'\\\n])*'|"
  r'"(?:\\.|[^"\\\n])*"',
);

String _codeOnly(String source) => source.replaceAllMapped(_quiet, (match) {
  final text = match[0]!;
  final kept = StringBuffer();
  if (!text.startsWith('/') && !text.startsWith('r')) {
    for (final inner in RegExp(r'\$\{([^}]*)\}').allMatches(text)) {
      kept.write(' ${inner[1]} ');
    }
  }
  // Line numbers must survive.
  return '$kept${'\n' * '\n'.allMatches(text).length}';
});

List<String> checkEngineCode(String path, String source) {
  final problems = <String>[];
  final lines = _codeOnly(source).split('\n');
  for (var i = 0; i < lines.length; i++) {
    for (final MapEntry(key: what, value: pattern) in _banned.entries) {
      if (pattern.hasMatch(lines[i])) {
        problems.add('$path:${i + 1}: $what');
        break;
      }
    }
  }
  return problems;
}

void main() {
  final files = [
    for (final folder in folders)
      for (final entry in Directory(folder).listSync(recursive: true))
        if (entry is File && entry.path.endsWith('.dart')) entry,
  ];
  final problems = [
    for (final file in files)
      ...checkEngineCode(file.path, file.readAsStringSync()),
  ]..forEach(stderr.writeln);
  stdout.writeln(
    'check_engine_code: ${problems.length} problem(s) in '
    '${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
