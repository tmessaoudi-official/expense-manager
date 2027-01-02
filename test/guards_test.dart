import 'dart:io';

import 'package:test/test.dart';

/// What the guardrails of the spec ask of the code as a whole.
void main() {
  // `rulesApply` is the one place that knows whether the rules of a country may
  // speak. A figure of a country that is written elsewhere would not ask it.
  test('guard_jurisdiction_scope: no code but these names a country', () {
    final country = RegExp(
      "['\"](?:FR|TN|DZ|MA|BE|CH|DE|ES|IT|GB|US)['\"]|"
      r'Place\.(?:france|tunisia)\b',
    );
    final found = {
      for (final folder in [
        'app/lib',
        'packages/engines/lib',
        'packages/store/lib',
      ])
        for (final file in Directory(folder).listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              !file.path.endsWith('.g.dart') &&
              country.hasMatch(file.readAsStringSync()))
            file.path,
    };
    expect(found, {
      // What the user picks from.
      'app/lib/ledger/places.dart',
      // Its name, what the user says of a Tunisian account, and the holidays
      // that the user may pick.
      'app/lib/ui/formats.dart',
      'app/lib/ui/accounts/account_form.dart',
      'app/lib/ui/accounts/limits_fields.dart',
      'packages/engines/lib/src/ledger/country.dart',
      'packages/engines/lib/src/money/currency_table.dart',
      // Friday.
      'packages/engines/lib/src/series/recurrence.dart',
      // Said of an account only when the user asked for it.
      'packages/engines/lib/src/time/holidays.dart',
      // The one whose threshold the user typed.
      'packages/store/lib/src/repositories/zakat_repository.dart',
      'packages/store/lib/src/tables/zakat.dart',
    });
  });

  // Its sums mix currencies, as estimates, and are nobody else's business.
  test('guard_no_implicit_conversion: zakat is read by its own page only', () {
    expect(
      {
        for (final file in Directory('app/lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              RegExp(r'\bzakatProvider\b|\.zakat\b')
                  .hasMatch(file.readAsStringSync()))
            file.path,
      },
      {
        'app/lib/ledger/zakat.dart',
        'app/lib/ui/zakat/zakat_forms.dart',
        'app/lib/ui/zakat/zakat_screen.dart',
        // Names what an import would cut from a year of zakat: no figure.
        'app/lib/ui/moving/moving_words.dart',
      },
    );
  });
}
