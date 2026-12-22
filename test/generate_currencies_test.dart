import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import '../tool/generate_currencies.dart';

void main() {
  test('the committed currency table is what the generator writes', () {
    expect(
      File(target).readAsStringSync(),
      generate(File(source).readAsStringSync()),
      reason: 'run: dart run tool/generate_currencies.dart',
    );
  });

  test('nobody edited the data taken from the standards', () {
    expect(
      '${sha256.convert(File(source).readAsBytesSync())}\n',
      File('packages/engines/data/currencies.sha256').readAsStringSync(),
      reason: 'only tools/extract_currencies.py writes $source',
    );
  });

  test('a changed decimal count changes the table', () {
    final json = File(source).readAsStringSync();
    final changed = json.replaceFirst('"exponent": 3', '"exponent": 2');
    expect(changed, isNot(json));
    expect(generate(changed), isNot(generate(json)));
  });
}
