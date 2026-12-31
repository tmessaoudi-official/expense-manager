import 'dart:io';

import 'package:test/test.dart';

/// What the guardrails of the spec ask of the code as a whole.
void main() {
  // `rulesApply` is the one place that knows whether the rules of a country may
  // speak. A figure of a country that is written elsewhere would not ask it.
  test('guard_jurisdiction_scope: no code but these names a country', () {
    final country = RegExp("'(?:FR|TN)'");
    final found = {
      for (final folder in [
        'app/lib',
        'packages/engines/lib',
        'packages/store/lib',
      ])
        for (final file in Directory(folder).listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              country.hasMatch(file.readAsStringSync()))
            file.path,
    };
    expect(found, {
      // What the user picks from.
      'app/lib/ledger/places.dart',
      'packages/engines/lib/src/ledger/country.dart',
      'packages/engines/lib/src/money/currency_table.dart',
      // Friday.
      'packages/engines/lib/src/series/recurrence.dart',
      // Said of an account only when the user asked for it.
      'packages/engines/lib/src/time/holidays.dart',
    });
  });
}
