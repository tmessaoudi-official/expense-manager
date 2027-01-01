import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _read(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, Object?>;

Map<String, String> _texts(String language) => {
  for (final MapEntry(:key, :value) in _read(language).entries)
    if (!key.startsWith('@')) key: value! as String,
};

void main() {
  final french = _texts('fr');
  final english = _texts('en');

  test('both languages say the same things', () {
    expect(english.keys, unorderedEquals(french.keys));
    // Not the words of a plural or of a choice, which also stand after a brace:
    // "lent{lent}".
    Set<String> values(String text) => {
      for (final match in RegExp(r'\{(\w+),|(?<!\w)\{(\w+)\}').allMatches(text))
        match[1] ?? match[2]!,
    };
    for (final key in french.keys) {
      expect(values(english[key]!), values(french[key]!), reason: key);
      expect(english[key]!.trim(), isNotEmpty, reason: key);
    }
  });

  test('English is not French left behind', () {
    // The same word in both.
    const same = <String>{
      'appName',
      'languageFrench',
      'languageEnglish',
      'accountType',
      'countryFrance',
      'note',
      'iconFood',
      'iconBakery',
      'iconTransport',
      'iconTaxi',
      'iconParking',
      'colourOrange',
      'colourIndigo',
      'rateIs',
      'filterDays',
      'wordAndDate',
      'autoCategory',
      'budgetTitle',
      'driveTitle',
      'driveFileFrom',
      'lockMinutes',
      'seriesLeavingNotes',
      'exportFormat',
      'exportExcel',
      'exportCsv',
      'exportJson',
      'hijriDate',
      'movingSpan',
      'hijriMonthOf',
      'hijriArabic1',
      'hijriArabic2',
      'hijriArabic3',
      'hijriArabic4',
      'hijriArabic5',
      'hijriArabic6',
      'hijriArabic7',
      'hijriArabic8',
      'hijriArabic9',
      'hijriArabic10',
      'hijriArabic11',
      'hijriArabic12',
      'zakatTitle',
      'partsCount',
      'receiptByPiece',
      'receiptByKilo',
      'receiptByLitre',
    };
    expect({
      for (final key in french.keys)
        if (french[key] == english[key] &&
            french[key]!.contains(RegExp(r'\p{L}{3}', unicode: true)))
          key,
    }, same);
    for (final MapEntry(:key, :value) in english.entries) {
      // A language is called by its own name.
      if (key == 'languageFrench') continue;
      expect(value, isNot(contains(RegExp('[àâçéèêëîïôùûœ«»]'))), reason: key);
    }
  });

  test('each text says where it is used', () {
    final all = _read('fr');
    for (final key in french.keys) {
      final about = all['@$key'] as Map<String, Object?>?;
      expect(about?['description'], isNotNull, reason: key);
    }
  });

  // docs/spec/05-ux.md §1, "Calm wording".
  test('the wording is calm', () {
    // What is owed to a friend is an amount, and presses nobody.
    final loud = RegExp(
      '!|you should|you must|vous devriez|il faut|oops|oups|'
      r'vous devez(?! (?:maintenant )?\{amount\})',
      caseSensitive: false,
    );
    for (final text in [...french.values, ...english.values]) {
      expect(text, isNot(contains(loud)));
    }
  });

  // CUR-005 acceptance 2: no way to convert is ranked, and no day is advised.
  test('no text says where or when to convert', () {
    final advice = RegExp(
      'le mieux|meilleur|moins cher|avantageux|bon moment|attend(?:ez|re)|'
      r'\bbest\b|cheap|good time|when to|\bwait\b',
      caseSensitive: false,
    );
    for (final text in [...french.values, ...english.values]) {
      expect(text, isNot(contains(advice)));
    }
  });

  test('typography: curly apostrophes, and French spaces that hold', () {
    for (final text in [...french.values, ...english.values]) {
      expect(text, isNot(contains("'")));
      expect(text, isNot(contains('...')));
    }
    for (final text in french.values) {
      expect(text, isNot(contains(RegExp(r'(?:^|[^\u00a0\u202f])[?;:%]'))));
    }
  });
}
