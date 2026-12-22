import 'dart:io';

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

  test('a changed decimal count changes the table', () {
    final json = File(source).readAsStringSync();
    final changed = json.replaceFirst('"exponent": 3', '"exponent": 2');
    expect(changed, isNot(json));
    expect(generate(changed), isNot(generate(json)));
  });
}
