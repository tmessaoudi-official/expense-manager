import 'package:test/test.dart';

import '../tool/check_store.dart';

void main() {
  test('reads the version of the code', () {
    expect(readVersion('  int get schemaVersion => 12;'), 12);
    expect(readVersion('nothing'), isNull);
  });

  test('accepts an export that is the code', () {
    expect(
      checkSchema(version: 2, committed: {1: 'a', 2: 'b\n'}, fresh: 'b'),
      isEmpty,
    );
  });

  // `FND-003` acceptance 3.
  test('refuses changed tables under an old version number', () {
    expect(
      checkSchema(version: 1, committed: {1: 'a'}, fresh: 'b').single,
      contains('the version is still 1'),
    );
  });

  test('refuses a version that was never exported', () {
    expect(
      checkSchema(version: 2, committed: {1: 'a'}, fresh: 'b').single,
      contains('version 2 has no exported schema'),
    );
    expect(
      checkSchema(version: 3, committed: {1: 'a', 3: 'c'}, fresh: 'c').single,
      contains('version 2 has no exported schema'),
    );
  });

  test('refuses an export the code went back on', () {
    expect(
      checkSchema(version: 1, committed: {1: 'a', 2: 'b'}, fresh: 'a').single,
      contains('version 2 is exported'),
    );
  });
}
