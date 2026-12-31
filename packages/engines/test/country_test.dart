import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// `CUR-006` and `GRD-014`: the rules of a country speak about money spent
/// there, and about nothing else.
void main() {
  final day = Day(2026, 12, 23);

  test('guard_jurisdiction_scope: a purchase made in Tunisia is never offered '
      'what is only French', () {
    expect(rulesApply('FR', spentIn: 'FR', on: day), isTrue);
    expect(rulesApply('FR', spentIn: 'TN', on: day), isFalse);
    expect(rulesApply('FR', spentIn: otherCountry, on: day), isFalse);
  });

  test('guard_jurisdiction_scope: the rules of Tunisia say nothing, there or '
      'elsewhere', () {
    for (final country in ['TN', 'FR', otherCountry]) {
      expect(rulesApply('TN', spentIn: country, on: day), isFalse);
    }
  });

  test('guard_jurisdiction_scope: a country without a pack has no '
      'rules', () {
    for (final country in [otherCountry, 'DE', '']) {
      expect(rulesApply(country, spentIn: country, on: day), isFalse);
    }
  });

  test('guard_jurisdiction_scope: a pack that is off, or not in force yet, '
      'says nothing', () {
    RulePack pack({bool isEnabled = true, int from = 23}) => RulePack(
      country: 'FR',
      version: 2,
      validFrom: Day(2026, 12, from),
      isEnabled: isEnabled,
    );
    bool applies(List<RulePack> packs) =>
        rulesApply('FR', spentIn: 'FR', on: day, packs: packs);
    expect(applies([pack()]), isTrue);
    expect(applies([pack(from: 24)]), isFalse);
    expect(applies([pack(isEnabled: false)]), isFalse);
    // The newest one in force decides.
    expect(applies([pack(from: 1), pack(isEnabled: false)]), isFalse);
    expect(applies([pack(from: 1), pack(from: 24)]), isTrue);
    expect(applies(const []), isFalse);
  });

  test('money is spent where the account is, unless the user says', () {
    Payment paid([String? country]) => Payment(
      accountId: 'a',
      day: day,
      amount: Money(-100, Currency.of('EUR')),
      splits: [Split(amount: Money(-100, Currency.of('EUR')))],
      country: country,
    );
    expect(countryOf(paid(), account: 'FR'), 'FR');
    expect(countryOf(paid('TN'), account: 'FR'), 'TN');
  });
}
