import 'dart:convert';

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

  test('a line with a text of its own does not speak for the next one', () {
    const source = '''
const a = 'k'; // not shown: a key
const b = """
Two words
""";''';
    expect(checkTexts('app/lib/a.dart', source), hasLength(1));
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

  test('a text of several lines is let through as a whole, and alone', () {
    const xml = "'''\n<row name=\"\$n\">\n<cell name=\"\$n\"/>\n</row>'''";
    String file(String before) =>
        "const xml = $before\n    $xml;\nconst other = 'Two words';";
    expect(checkTexts('app/lib/a.dart', file('')), hasLength(3));
    expect(
      checkTexts('app/lib/a.dart', file('// not shown: XML')).single,
      startsWith('app/lib/a.dart:6: '),
    );
    // One line has its own end.
    expect(
      checkTexts('app/lib/a.dart', "// not shown: XML\nconst a = 'Two words';"),
      hasLength(1),
    );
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

  test('refuses a space that breaks before a French sign', () {
    List<String> check(String text) =>
        checkSpaces('app_fr.arb', jsonEncode({'a': text, '@a': 'an : aside'}));

    for (final text in ['Reste : rien', 'Pourquoi ?', '12 %', '« Oui']) {
      expect(check(text), hasLength(1), reason: text);
    }
    for (final text in ['Reste\u00a0: rien', 'À 10:30', 'Oui, 12\u00a0%']) {
      expect(check(text), isEmpty, reason: text);
    }
  });

  group('an insight', () {
    List<String> check(String key, String text) =>
        checkInsights('app_fr.arb', jsonEncode({key: text}));

    test('says a fact', () {
      for (final text in [
        'D’habitude, vous y payez environ {amount}.',
        '{amount} on {day}. You usually pay about {usual} there.',
        'C’est normal',
        'Un paiement a peut-être été saisi ou débité en double.',
      ]) {
        expect(check('insightA', text), isEmpty, reason: text);
      }
    });

    test('has no figure of its own', () {
      for (final text in ['Plus de 3 paiements', '{amount}, 25 % de plus']) {
        expect(check('insightA', text), hasLength(1), reason: text);
      }
    });

    test('neither advises nor judges', () {
      for (final text in [
        'You should spend less',
        'Vous devriez payer moins',
        'Il faut comparer',
        'Un conseil',
        'You overspent',
        'Trop cher',
        'A better shop',
        'Un excès',
        'C’est beaucoup !',
      ]) {
        expect(check('insightA', text), hasLength(1), reason: text);
      }
    });

    test('is looked for by its name, and must be there', () {
      expect(check('insightsHidden', 'Un conseil'), hasLength(1));
      expect(check('suggestPrice', 'Moins cher ailleurs'), hasLength(1));
      expect(
        checkInsights(
          'app_fr.arb',
          jsonEncode({'insightA': 'Bien', 'budget': '3 !'}),
        ),
        isEmpty,
      );
    });
  });
}
