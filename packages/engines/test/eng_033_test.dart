import 'package:engines/engines.dart';
import 'package:test/test.dart';

Money _eur(int minor) => Money(minor, Currency.of('EUR'));

const _card = AccountLimits(
  dayMostMinor: 2500,
  closedWeekdays: {7},
  holidaysOf: 'FR',
  beyond: BeyondLimit.rest,
  restAccountId: 'bank',
);

final _tuesday = Day(2026, 12, 29);
final _sunday = Day(2026, 12, 27);

LimitShare _share(
  int amount, {
  Day? day,
  int spent = 0,
  int? balance,
  AccountLimits limits = _card,
}) => limits.shareOf(
  _eur(amount),
  day: day ?? _tuesday,
  spent: _eur(spent),
  balance: balance == null ? null : _eur(balance),
);

({int share, int rest, LimitReason? why}) _said(LimitShare one) =>
    (share: one.share.minor, rest: one.rest.minor, why: one.reason);

Split _part(int minor, String category) =>
    Split(amount: _eur(minor), categoryId: category);

List<String> _parts(List<Split> all) => [
  for (final one in all) '${one.categoryId} ${one.amount.minor}',
];

void main() {
  group('what an account still pays', () {
    test('eng_033_v_1', () {
      expect(_said(_share(3200)), (
        share: 2500,
        rest: 700,
        why: LimitReason.dayMost,
      ));
    });

    test('eng_033_v_2', () {
      expect(_said(_share(3200, spent: 1500)), (
        share: 1000,
        rest: 2200,
        why: LimitReason.dayMost,
      ));
      expect(_said(_share(3200, spent: 3000)), (
        share: 0,
        rest: 3200,
        why: LimitReason.dayMost,
      ));
    });

    test('eng_033_v_3', () {
      expect(_said(_share(3200, day: _sunday)), (
        share: 0,
        rest: 3200,
        why: LimitReason.weekday,
      ));
      expect(_said(_share(3200, day: Day(2026, 7, 14))), (
        share: 0,
        rest: 3200,
        why: LimitReason.holiday,
      ));
    });

    test('eng_033_v_4', () {
      expect(easter(2027), Day(2027, 3, 28));
      expect(easter(2028), Day(2028, 4, 16));
      expect(easter(2038), Day(2038, 4, 25));
      for (final day in [
        Day(2027, 3, 29),
        Day(2028, 4, 17),
        Day(2038, 4, 26),
        Day(2027, 5, 6),
        Day(2027, 5, 17),
      ]) {
        expect(isHoliday(day, 'FR'), isTrue, reason: '$day');
        expect(isHoliday(day.addDays(1), 'FR'), isFalse, reason: '$day');
      }
    });

    test('eng_033_v_5', () {
      expect(_said(_share(2000, balance: 1200)), (
        share: 1200,
        rest: 800,
        why: LimitReason.balance,
      ));
      const stops = AccountLimits(dayMostMinor: 2500, beyond: BeyondLimit.stop);
      expect(_said(_share(2000, balance: 1200, limits: stops)), (
        share: 2000,
        rest: 0,
        why: null,
      ));
    });

    test('eng_033_v_6', () {
      final (mine, theirs) = divideParts([
        _part(-2000, 'food'),
        _part(-1200, 'home'),
      ], _eur(-2500));
      expect(_parts(mine), ['food -2000', 'home -500']);
      expect(_parts(theirs), ['home -700']);
    });

    test('says nothing within the limits, and nothing without one', () {
      expect(_said(_share(1000, spent: 1500, balance: 1000)), (
        share: 1000,
        rest: 0,
        why: null,
      ));
      expect(_card.leftOn(_tuesday, spent: _eur(400)), _eur(2100));
      const days = AccountLimits(
        closedWeekdays: {6, 7},
        beyond: BeyondLimit.stop,
      );
      expect(days.leftOn(_tuesday, spent: _eur(400)), isNull);
      expect(_said(_share(99999, limits: days)).rest, 0);
      expect(days.leftOn(Day(2026, 12, 26), spent: _eur(0)), _eur(0));
      // The country says nothing when none was chosen.
      expect(days.leftOn(Day(2026, 7, 14), spent: _eur(0)), isNull);
    });

    test('takes a balance below zero as none', () {
      expect(_said(_share(500, balance: -100)), (
        share: 0,
        rest: 500,
        why: LimitReason.balance,
      ));
    });

    test('a day without is named before an empty account', () {
      expect(
        _share(500, day: _sunday, balance: -100).reason,
        LimitReason.weekday,
      );
    });

    test('names the lower of the most of the day and the balance', () {
      expect(_share(3200, balance: 2600).reason, LimitReason.dayMost);
      expect(_share(3200, balance: 2400).reason, LimitReason.balance);
    });

    test('knows the eleven days of France, and no other country', () {
      final days = [
        for (var day = Day(2027, 1, 1); day.year == 2027; day = day.addDays(1))
          if (isHoliday(day, 'FR')) '$day'.substring(5),
      ];
      expect(days, [
        '01-01', '03-29', '05-01', '05-06', '05-08', '05-17', //
        '07-14', '08-15', '11-01', '11-11', '12-25',
      ]);
      expect(isHoliday(Day(2027, 1, 1), 'TN'), isFalse);
    });

    test('parts that end where the share ends are not cut', () {
      final (mine, theirs) = divideParts([
        _part(-2000, 'food'),
        _part(-1200, 'home'),
      ], _eur(-2000));
      expect(_parts(mine), ['food -2000']);
      expect(_parts(theirs), ['home -1200']);
      // The account pays nothing: every part goes to the other one.
      final (none, all) = divideParts([_part(-3200, 'food')], _eur(0));
      expect(none, isEmpty);
      expect(_parts(all), ['food -3200']);
    });

    test('parts put together again are those that were typed', () {
      final typed = [_part(-2000, 'food'), _part(-1200, 'home')];
      for (final share in [-1, -1999, -2000, -2001, -3199]) {
        final (mine, theirs) = divideParts(typed, _eur(share));
        expect(_parts(joinParts(mine, theirs)), [
          'food -2000',
          'home -1200',
        ], reason: '$share');
      }
    });
  });
}
