/// Writes the currency table of `packages/engines` from
/// `packages/engines/data/currencies.json` (`FND-004`). No network.
///
/// `dart run tool/generate_currencies.dart` writes it. A test fails when the
/// committed table is not what this would write.
library;

import 'dart:convert';
import 'dart:io';

const source = 'packages/engines/data/currencies.json';
const target = 'packages/engines/lib/src/money/currency_table.dart';

/// A Dart string in plain ASCII: a direction mark or a narrow space that cannot
/// be seen in the source would be lost at the next edit.
String _text(Object? value) {
  final out = StringBuffer("'");
  for (final rune in (value! as String).runes) {
    if (rune < 0x20 || rune > 0x7E) {
      out.write('\\u{${rune.toRadixString(16)}}');
    } else {
      final char = String.fromCharCode(rune);
      out.write(r"'\$".contains(char) ? '\\$char' : char);
    }
  }
  return "$out'";
}

String generate(String json) {
  final data = jsonDecode(json) as Map<String, Object?>;
  final currencies = (data['currencies']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final locales = (data['locales']! as Map<String, Object?>)
      .cast<String, Map<String, Object?>>();
  final countries = (data['countries']! as Map<String, Object?>)
      .cast<String, String>();
  final out = StringBuffer('''
// Written by tool/generate_currencies.dart from $source.
// Do not edit: a test compares this file with what the generator writes.
// Sources: ISO 4217 List One, published ${data['iso_list_version']}, and Unicode CLDR ${data['cldr_version']} (its licence is
// packages/engines/data/LICENSE-CLDR).
// dart format off
// ignore_for_file: type=lint

import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/currency_format.dart';

const isoListVersionOfTable = ${_text(data['iso_list_version'])};
const cldrVersionOfTable = ${_text(data['cldr_version'])};

const Map<String, Currency> currencyTable = {
''');
  for (final c in currencies) {
    out.writeln(
      '  ${_text(c['code'])}: Currency(${_text(c['code'])}, '
      'numericCode: ${_text(c['numeric'])}, '
      'storageExponent: ${c['exponent']}, displayDigits: ${c['digits']}, '
      'cashDigits: ${c['cash_digits']}, cashStep: ${c['cash_step']}, '
      'isAccountable: ${c['accountable']}, '
      'defaultSymbol: ${_text(c['symbol'])}, '
      'nameEn: ${_text(c['name_en'])}, nameFr: ${_text(c['name_fr'])}, '
      'nameAr: ${_text(c['name_ar'])}, '
      'oneEn: ${_text(c['one_en'])}, manyEn: ${_text(c['many_en'])}, '
      'oneFr: ${_text(c['one_fr'])}, manyFr: ${_text(c['many_fr'])}),',
    );
  }
  out.writeln('};\n\nconst Map<String, LocaleFormat> localeTable = {');
  locales.forEach((locale, entry) {
    final native = entry['native'] as Map<String, Object?>?;
    final arabicMinus = native == null
        ? ''
        : 'arabicMinusSign: ${_text(native['minusSign'])}, ';
    out.writeln(
      '  ${_text(locale)}: LocaleFormat(pattern: ${_text(entry['pattern'])}, '
      'decimalSeparator: ${_text(entry['decimal'])}, '
      'groupSeparator: ${_text(entry['group'])}, '
      'minusSign: ${_text(entry['minus'])}, '
      '${arabicMinus}symbols: {',
    );
    (entry['symbols']! as Map<String, Object?>).forEach((code, symbol) {
      out.writeln('    ${_text(code)}: ${_text(symbol)},');
    });
    out.writeln('  }),');
  });
  out.writeln('};\n\nconst Map<String, String> countryCurrency = {');
  countries.forEach((country, code) {
    out.writeln('  ${_text(country)}: ${_text(code)},');
  });
  out.writeln('};');
  return '$out';
}

void main() {
  File(target).writeAsStringSync(generate(File(source).readAsStringSync()));
  stdout.writeln('Wrote $target');
}
