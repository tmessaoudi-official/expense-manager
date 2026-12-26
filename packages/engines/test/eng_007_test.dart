import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

int? _coverage(List<int> there, List<int> missing) => coverageOf([
  for (final minor in there) (amount: Money(minor, _eur), wasThere: true),
  for (final minor in missing) (amount: Money(minor, _eur), wasThere: false),
]);

void main() {
  test('eng_007_v_1', () {
    // Ten lines, money in and money out: 500,00 in all, 350,00 of it known.
    expect(
      _coverage(
        [-10000, -5000, 15000, -2500, -2500],
        [-5000, 4000, -3000, -2000, -1000],
      ),
      7000,
    );
  });

  test('a cent that was missing is never said to be all', () {
    expect(_coverage([-9999999], [-1]), 9999);
    expect(_coverage([-1], [-9999999]), 0);
    expect(_coverage([-1, 2], []), 10000);
    expect(_coverage([], [-1]), 0);
  });

  test('with no money in it, a file measures nothing', () {
    expect(_coverage([], []), isNull);
    expect(_coverage([0], [0]), isNull);
  });

  test('two currencies are never added up', () {
    expect(
      () => coverageOf([
        (amount: Money(1, _eur), wasThere: true),
        (amount: Money(1, Currency.of('TND')), wasThere: false),
      ]),
      throwsA(isA<CurrencyMismatch>()),
    );
  });

  test('sums that a whole number of 64 bits cannot hold stay right', () {
    const most = 9000000000000000000;
    expect(_coverage([most, -most, most], [most]), 7500);
  });
}
