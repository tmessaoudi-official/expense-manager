import 'package:test/test.dart';

import '../tool/check_texts.dart';

const _widgets = "import 'package:material_ui/material_ui.dart';\n";

List<String> _check(String line, {String path = 'app/lib/a.dart'}) =>
    checkTexts(path, '${_widgets}void f() {\n$line\n}');

void main() {
  test('refuses a text in a file that builds widgets', () {
    for (final line in [
      "Text('Accueil');",
      "Text('ok');",
      "Tooltip(message: 'Add');",
      "MaterialApp(title: 'Expense Manager');",
      r"Text('Total $n');",
      "final label = 'a' 'b';",
      "Semantics(label: 'الرئيسية');",
      "Text('''\nlong\n''');",
      'Text("/Home page");',
    ]) {
      expect(_check(line), isNotEmpty, reason: line);
    }
  });

  test('refuses it under ui, whatever the file imports', () {
    expect(
      checkTexts('app/lib/ui/a.dart', "const title = 'Home';"),
      hasLength(1),
    );
  });

  test('names the line', () {
    expect(_check("Text('Home');").single, startsWith('app/lib/a.dart:3: '));
  });

  test('accepts what nobody reads as a text', () {
    for (final line in [
      "context.push('/settings');",
      r"Text('$name, $position');",
      "Text('+');",
      'Text(texts.tabHome);',
      "read('language'); // not shown: the key of a setting",
      "// Text('Home')",
      r"text.replaceAll(RegExp(r'(?<=\d)'), ' ');",
    ]) {
      expect(_check(line), isEmpty, reason: line);
    }
    expect(checkTexts('app/lib/start/a.dart', "const key = 'k';"), isEmpty);
  });

  test('elsewhere it refuses a sentence, and lets names for code be', () {
    for (final line in [
      "const title = 'Reste en Tunisie';",
      "const title = 'Épargne';",
      r"final title = '$n opérations';",
    ]) {
      expect(
        checkTexts('app/lib/ledger/a.dart', line),
        hasLength(1),
        reason: line,
      );
    }
    for (final line in [
      "const key = 'entry.draft';",
      r"final day = '$y-$m-$d';",
      "const address = 'https://api.example.net';",
      "f() => throw StateError('No row'); // not shown: a trace",
    ]) {
      expect(checkTexts('app/lib/ledger/a.dart', line), isEmpty, reason: line);
    }
  });

  test('refuses the sign of a currency anywhere', () {
    for (final text in [r"'$amount €'", r"r'$'", "'£'", "'₪'"]) {
      for (final path in ['app/lib/ui/a.dart', 'app/lib/ledger/a.dart']) {
        expect(
          checkTexts(path, 'final a = $text;'),
          hasLength(1),
          reason: '$path: $text',
        );
      }
    }
  });
}
