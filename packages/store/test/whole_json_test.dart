import 'package:store/src/whole_json.dart';
import 'package:test/test.dart';

void main() {
  test('whole numbers come back as they were written', () {
    const largest = 9223372036854775807;
    expect(
      readWholeJson('{"a":-1450,"b":[{"c":$largest}],"d":null,"e":"1.5"}'),
      {
        'a': -1450,
        'b': [
          {'c': largest},
        ],
        'd': null,
        'e': '1.5',
      },
    );
  });

  test('what is no object is refused', () {
    for (final json in ['[1]', 'null', '7', '"a"', '']) {
      expect(() => readWholeJson(json), throwsFormatException, reason: json);
    }
  });

  test('any other number is refused', () {
    for (final number in ['1.5', '14.0', '1e3', '9223372036854775808']) {
      expect(
        () => readWholeJson('{"a":[$number]}'),
        throwsFormatException,
        reason: number,
      );
    }
  });
}
