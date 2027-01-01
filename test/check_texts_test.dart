import 'dart:convert';
import 'dart:io';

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

  group('what is said of the money of the user', () {
    List<String> check(String key, String text) => checkInsights(
      'app_fr.arb',
      jsonEncode({'insightAny': 'Rien', key: text, '@$key': '3 !'}),
    );

    void refuses(String key, List<String> texts) {
      for (final text in texts) {
        expect(check(key, text), hasLength(1), reason: text);
      }
    }

    void accepts(String key, List<String> texts) {
      for (final text in texts) {
        expect(check(key, text), isEmpty, reason: text);
      }
    }

    test('is a fact', () {
      accepts('insightA', [
        'D’habitude, vous y payez environ {amount}.',
        '{amount} on {day}. You usually pay about {usual} there.',
        'C’est normal',
        'Un paiement a peut-être été saisi ou débité en double.',
      ]);
    });

    test('eng_017_v_2', () {
      refuses('insightA', [
        'Vous avez dépensé 40 % de plus',
        'You spent 40 % more',
      ]);
      accepts('insightA', ['Vous avez dépensé {percent} de plus']);
    });

    test('guard_no_free_digits: a figure comes from the ledger or the '
        'code', () {
      for (final key in ['insightA', 'reminderA', 'horizonA', 'reviewA']) {
        refuses(key, [
          'Plus de 3 paiements',
          '{amount}, 25 % de plus',
          '{count, plural, =1{1 paiement} other{{count} paiements}}',
        ]);
        accepts(key, [
          '{count, plural, =0{Aucun} one{{count} fois} other{{count} fois}}',
        ]);
      }
      // What is no figure of the ledger.
      accepts('lockChooseHelp', ['De 4 à 12 chiffres']);
    });

    test('guard_no_provider_names: names nobody that sells money, or what '
        'they sell', () {
      refuses('note', [
        'Moins de frais chez Revolut',
        'Ouvrez un livret A',
        'Send it with Western Union',
        'Une assurance-vie',
      ]);
      accepts('note', ['Votre visage', 'Emprunt', 'Otherwise']);
    });

    test('guard_no_fx_timing: a rate is neither good nor bad, now or '
        'later', () {
      refuses('note', [
        'Convertissez maintenant',
        'A good rate',
        'Le taux est meilleur que hier',
        'Attendez un autre taux',
        '{amount} better than the reference',
        'It is cheaper to exchange there',
        'Échangez vos euros maintenant',
        'Convertissez aujourd’hui',
        'Convert today',
        'C’est le moment de convertir',
      ]);
      accepts('note', [
        'Sauvegarder maintenant',
        '{now} contre {before}, à cause du taux',
        'Au taux de référence du {day}',
      ]);
    });

    test('what is owed is no order', () {
      accepts('note', [
        'Vous devez {amount} à {name}',
        'Après : vous devez maintenant {amount}',
      ]);
      refuses('note', [
        'Vous devez payer {amount}',
        'Vous devez {amount}, il faut payer',
        'Vous devez {name}',
      ]);
    });

    test('guard_wording: tells nobody what to do', () {
      refuses('note', [
        'You should spend less',
        'We recommend this account',
        'Tu devrais payer moins',
        'Vous devriez payer moins',
        'Il faut comparer',
        'Nous conseillons ce compte',
        'This account is suitable for you',
        'Un compte adapté à vos besoins',
      ]);
      refuses('insightA', ['Un conseil', 'A better shop', 'Trop cher']);
      refuses('suggestPrice', ['Moins cher ailleurs']);
      // The other texts of a card.
      for (final key in [
        'seriesPriceMore',
        'seriesPriceLess',
        'limitIsOver',
        'monthLeftOut',
        'budgetRunsOut',
        'usualSaid',
      ]) {
        refuses(key, ['Environ {amount} économisés', 'Environ 12 %']);
      }
      // A word that a choice gives, not one that is filled in.
      refuses('insightA', [
        '{side, select, up{better} other{cheaper}} than before',
        '{side, select, a{should} other{must}}',
      ]);
      accepts('note', ['Trop d’essais', 'Les conseils arrivent bientôt']);
    });

    test('guard_tone: blames nobody, and stays calm', () {
      refuses('note', [
        'You overspent',
        'A bad month',
        'A streak of {count} days',
        'Your score',
        'More than other users',
        'Un excès',
        'Attention, limite proche',
        'C’est beaucoup !',
      ]);
    });

    test('guard_estimate_labels: an estimate says so, and promises '
        'nothing', () {
      refuses('horizonA', [
        'Il manquera sûrement {amount}, c’est sûr',
        'The probability is low',
        'Vous avez une chance de tenir',
        'With confidence',
      ]);
      for (final key in ['suggestOverYear', 'seriesPriceMore']) {
        refuses(key, ['{amount} sur un an.']);
      }
      accepts('suggestOverYear', ['Environ {amount} sur un an.']);
    });

    test('is looked for by its name, and must be there', () {
      expect(
        checkInsights('app_fr.arb', jsonEncode({'insightsHidden': 'Bien'})),
        hasLength(1),
      );
    });

    test('the texts of the app keep to all of it', () {
      for (final language in ['fr', 'en']) {
        final path = 'app/lib/l10n/app_$language.arb';
        expect(checkInsights(path, File(path).readAsStringSync()), isEmpty);
      }
    });
  });
}
