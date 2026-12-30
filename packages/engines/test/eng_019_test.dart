import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

Money _euros(int minor) => Money(minor, _eur);

Terms _terms(
  Day first,
  int price, {
  Recurrence recurrence = const Monthly(day: 5),
  bool isVariable = false,
  Day? trialEndsOn,
}) => Terms(
  from: first,
  anchor: first,
  recurrence: recurrence,
  price: _euros(price),
  accountId: 'bank',
  payeeId: 'film',
  isAmountVariable: isVariable,
  trialEndsOn: trialEndsOn,
  trialPrice: trialEndsOn == null ? null : _euros(0),
);

Series _series(List<Terms> terms, {Day? endedOn}) =>
    Series(id: 's', terms: terms, endedOn: endedOn);

Settlement _paid(
  Day day,
  int minor, {
  String? id,
  String payee = 'film',
  String account = 'bank',
}) => Settlement(
  id: id ?? '$day',
  day: day,
  amount: _euros(minor),
  accountId: account,
  payeeId: payee,
);

/// What [series] shows, with each of [payments].
Proof? _ended(Series series, List<Settlement> payments, Day today) =>
    proofOfEnd(
      series,
      follow([series], payments, today: today)['s']!,
      payments,
      today: today,
    );

void main() {
  final from = Day(2026, 1, 5);
  final before = [
    for (final month in [1, 2, 3]) _paid(Day(2026, month, 5), 1349),
  ];
  final ended = _series([_terms(from, 1349)], endedOn: Day(2026, 3, 10));

  group('a subscription that was ended', () {
    test('is confirmed when no charge comes (eng_019_v_1)', () {
      for (final (day, state) in [
        (Day(2026, 3, 10), ProofState.pending),
        (Day(2026, 4, 15), ProofState.pending),
        (Day(2026, 4, 16), ProofState.verified),
      ]) {
        final proof = _ended(ended, before, day)!;
        expect(proof.state, state, reason: '$day');
        expect(proof.checkAfter, Day(2026, 4, 15));
        expect(proof.baseline, _euros(1349));
        expect(
          proof.realised,
          _euros(state == .verified ? 1349 : 0),
          reason: '$day',
        );
      }
      final proof = _ended(ended, before, Day(2026, 6, 20))!;
      expect(proof.realised, _euros(4047));
      expect(proof.times, 3);
    });

    test('is not confirmed when one comes (eng_019_v_2)', () {
      final charges = [...before, _paid(Day(2026, 4, 6), 1349)];
      for (final day in [Day(2026, 4, 6), Day(2026, 6, 20)]) {
        final proof = _ended(ended, charges, day)!;
        expect(proof.state, ProofState.notConfirmed);
        expect(proof.realised, _euros(0));
      }
    });

    test('counts until it is charged again (eng_019_v_3)', () {
      for (final back in [Day(2026, 8, 3), Day(2026, 8, 5), Day(2026, 8, 7)]) {
        final charges = [...before, _paid(back, 1349)];
        final proof = _ended(ended, charges, Day(2026, 9, 20))!;
        expect(proof.state, ProofState.reversed);
        expect(proof.reversedOn, back);
        expect(proof.realised, _euros(5396), reason: '$back');
      }
    });

    test('is charged again from any account, and by nobody else', () {
      final other = _ended(ended, [
        ...before,
        _paid(Day(2026, 4, 6), 1349, account: 'other'),
      ], Day(2026, 4, 7))!;
      expect(other.state, ProofState.notConfirmed);

      final proof = _ended(ended, [
        ...before,
        _paid(Day(2026, 4, 6), 1349, payee: 'bakery', id: 'x'),
        _paid(Day(2026, 4, 7), 3999, id: 'y'),
      ], Day(2026, 4, 16))!;
      expect(proof.state, ProofState.verified);
    });

    test('is not charged again by what pays one of its own dates', () {
      final late = [...before.take(2), _paid(Day(2026, 3, 12), 1349)];
      expect(_ended(ended, late, Day(2026, 4, 16))!.state, ProofState.verified);
    });

    test('counts for a year and no longer', () {
      final proof = _ended(ended, before, Day(2028, 1, 1))!;
      expect(proof.times, 12);
      // What comes after that year is another story.
      final back = _ended(ended, [
        ...before,
        _paid(Day(2027, 5, 5), 1349),
      ], Day(2028, 1, 1))!;
      expect(back.state, ProofState.verified);
      expect(back.times, 12);
    });

    test('counts the price after the trial', () {
      final trial = _series([
        _terms(from, 1349, trialEndsOn: Day(2026, 4, 1)),
      ], endedOn: Day(2026, 3, 10));
      final proof = _ended(trial, const [], Day(2026, 6, 20))!;
      expect(proof.baseline, _euros(1349));
      expect(proof.times, 3);
    });

    test('spares nothing on a day that was free', () {
      final trial = _series([
        _terms(from, 1349, trialEndsOn: Day(2026, 4, 5)),
      ], endedOn: Day(2026, 2, 3));
      // The first charge would have come on 5 May.
      expect(
        _ended(trial, const [], Day(2026, 5, 15))!.state,
        ProofState.pending,
      );
      final proof = _ended(trial, const [], Day(2026, 5, 16))!;
      expect((proof.state, proof.times), (ProofState.verified, 1));
      expect(proof.realised, _euros(1349));
    });

    test('goes by what was agreed for later', () {
      Proof after(Terms later) => _ended(
        _series([_terms(from, 1349), later], endedOn: Day(2026, 3, 10)),
        before,
        Day(2026, 6, 20),
      )!;
      Terms later(int price, Recurrence recurrence, {Day? trialEndsOn}) =>
          Terms(
            from: Day(2026, 4, 5),
            anchor: Day(2026, 4, 5),
            recurrence: recurrence,
            price: _euros(price),
            accountId: 'bank',
            payeeId: 'film',
            trialEndsOn: trialEndsOn,
            trialPrice: trialEndsOn == null ? null : _euros(0),
          );
      final cheaper = after(later(999, const Monthly(day: 5)));
      expect((cheaper.baseline, cheaper.realised), (_euros(999), _euros(2997)));
      expect(
        after(later(9999, const Yearly(month: 12, day: 5))).state,
        ProofState.pending,
      );
      final free = later(
        1349,
        const Monthly(day: 5),
        trialEndsOn: Day(2026, 5, 5),
      );
      expect(after(free).times, 1);
    });

    test('a charge at the price of before or of later is one more', () {
      final changed = _series([
        _terms(from, 1349),
        Terms(
          from: Day(2026, 4, 5),
          anchor: Day(2026, 4, 5),
          recurrence: const Monthly(day: 5),
          price: _euros(1999),
          accountId: 'bank',
          payeeId: 'film',
        ),
      ], endedOn: Day(2026, 3, 10));
      for (final again in [
        _paid(Day(2026, 4, 3), 1999),
        _paid(Day(2026, 4, 6), 1349),
      ]) {
        expect(
          _ended(changed, [...before, again], Day(2026, 7, 20))!.state,
          ProofState.notConfirmed,
        );
      }
    });

    test('a price agreed for later may be taken before its day', () {
      for (final from19 in [Day(2026, 5, 5), Day(2026, 12, 5)]) {
        final proof = _ended(
          _series([
            _terms(from, 1349),
            _terms(from19, 1999),
          ], endedOn: Day(2026, 3, 10)),
          [...before, _paid(Day(2026, 4, 18), 1999)],
          Day(2026, 7, 20),
        )!;
        expect(proof.state, ProofState.reversed);
      }
    });

    test('another purchase there is not one more, whatever comes later', () {
      Terms later(Day from, Money price, {bool isVariable = false}) => Terms(
        from: from,
        anchor: from,
        recurrence: const Monthly(day: 5),
        price: price,
        accountId: 'bank',
        payeeId: 'film',
        isAmountVariable: isVariable,
      );
      for (final one in [
        later(Day(2026, 12, 5), _euros(1349), isVariable: true),
        later(Day(2026, 5, 5), Money(1500, Currency.of('USD'))),
      ]) {
        final proof = _ended(
          _series([_terms(from, 1349), one], endedOn: Day(2026, 3, 10)),
          [...before, _paid(Day(2026, 4, 7), 25000)],
          Day(2026, 7, 20),
        )!;
        expect(proof.state, ProofState.verified);
      }
    });

    test('each date counts at its own price, in one currency', () {
      Terms later(Money price, {bool isVariable = false}) => Terms(
        from: Day(2026, 5, 5),
        anchor: Day(2026, 5, 5),
        recurrence: const Monthly(day: 5),
        price: price,
        accountId: 'bank',
        payeeId: 'film',
        isAmountVariable: isVariable,
      );
      Proof after(List<Terms> terms) => _ended(
        _series(terms, endedOn: Day(2026, 3, 10)),
        before,
        Day(2026, 7, 20),
      )!;
      final first = _terms(from, 1349);
      final fixed = after([
        Terms(
          from: from,
          anchor: from,
          recurrence: const Monthly(day: 5),
          price: _euros(1349),
          accountId: 'bank',
          payeeId: 'film',
          isAmountVariable: true,
        ),
        later(_euros(9000)),
      ]);
      expect(fixed.realised, fixed.baseline + _euros(27000));
      final about = after([first, later(_euros(9000), isVariable: true)]);
      expect(about.isAbout, isTrue);
      expect(about.realised, _euros(1349 + 3 * 9000));
      final dollars = after([first, later(Money(1500, Currency.of('USD')))]);
      expect((dollars.realised, dollars.times), (_euros(1349), 1));
    });

    test('spares nothing on a date that was skipped', () {
      final skipped = Series(
        id: 's',
        terms: [_terms(from, 1349)],
        said: {Day(2026, 4, 5): const Skipped()},
        endedOn: Day(2026, 3, 10),
      );
      expect(
        _ended(skipped, before, Day(2026, 5, 15))!.state,
        ProofState.pending,
      );
      expect(_ended(skipped, before, Day(2026, 5, 16))!.times, 1);
    });

    test('says when all that came again was written down late', () {
      Settlement late(Day day) => Settlement(
        id: '$day',
        day: day,
        amount: _euros(1349),
        accountId: 'bank',
        payeeId: 'film',
        isHistory: true,
      );
      final today = Day(2026, 6, 20);
      final old = late(Day(2026, 5, 5));
      Proof proof(List<Settlement> more) =>
          _ended(ended, [...before, ...more], today)!;
      expect(proof([old]).state, ProofState.reversed);
      expect(proof([old]).isBackKnownLate, isTrue);
      expect(
        proof([old, _paid(Day(2026, 6, 5), 1349)]).isBackKnownLate,
        isFalse,
      );
      expect(proof(const []).isBackKnownLate, isFalse);
    });

    test('is about, when each amount was another one', () {
      final series = _series([
        _terms(from, 5000, isVariable: true),
      ], endedOn: Day(2026, 3, 10));
      final proof = _ended(series, [
        _paid(Day(2026, 1, 5), 4000),
        _paid(Day(2026, 2, 5), 4400),
        _paid(Day(2026, 3, 5), 9000),
      ], Day(2026, 4, 16))!;
      expect(proof.isAbout, isTrue);
      expect(proof.baseline, _euros(4400));
      expect(_ended(ended, before, Day(2026, 4, 16))!.isAbout, isFalse);
      // Never paid: what the user had said is all there is.
      expect(
        _ended(series, const [], Day(2026, 4, 16))!.baseline,
        _euros(5000),
      );
    });

    test('proves nothing when nothing was to come', () {
      final once = _series([
        _terms(from, 1349, recurrence: const Once()),
      ], endedOn: Day(2026, 3, 10));
      expect(_ended(once, const [], Day(2026, 6, 20)), isNull);
      expect(
        _ended(_series([_terms(from, 1349)]), before, Day(2026, 6, 20)),
        isNull,
      );
    });
  });

  group('a price that went down', () {
    final lowered = _series([
      _terms(from, 1599),
      _terms(Day(2026, 4, 5), 1299),
    ]);
    final old = [
      for (final month in [1, 2, 3]) _paid(Day(2026, month, 5), 1599),
    ];
    List<Proof> at(Series series, List<Settlement> payments, Day today) =>
        proofsOfPrice(
          series,
          follow([series], payments, today: today)['s']!,
          today: today,
        );

    test('counts for each payment since (eng_019_v_4)', () {
      final proof = at(lowered, [
        ...old,
        _paid(Day(2026, 4, 5), 1299),
        _paid(Day(2026, 5, 5), 1299),
      ], Day(2026, 5, 20)).single;
      expect(proof.state, ProofState.verified);
      expect(proof.baseline, _euros(300));
      expect(proof.realised, _euros(600));
      expect(proof.verifiedOn, Day(2026, 4, 5));
    });

    test('waits for one, and is not confirmed by one at the old price', () {
      expect(
        at(lowered, old, Day(2026, 4, 2)).single.state,
        ProofState.pending,
      );
      final still = at(lowered, [
        ...old,
        _paid(Day(2026, 4, 5), 1599),
      ], Day(2026, 4, 20)).single;
      expect(still.state, ProofState.notConfirmed);
      expect(still.realised, _euros(0));
    });

    test('is a correction when the old one was never paid', () {
      expect(at(lowered, const [], Day(2026, 5, 20)), isEmpty);
    });

    test('is none when it went up, or comes less often', () {
      final up = _series([_terms(from, 1299), _terms(Day(2026, 4, 5), 1599)]);
      expect(at(up, [_paid(Day(2026, 1, 5), 1299)], Day(2026, 5, 20)), isEmpty);
      final yearly = _series([
        _terms(from, 1599),
        _terms(
          Day(2026, 4, 5),
          999,
          recurrence: const Yearly(month: 4, day: 5),
        ),
      ]);
      expect(at(yearly, old, Day(2026, 5, 20)), isEmpty);
    });

    test('counts for a year, and until the price goes up again', () {
      List<Settlement> paid(int months, int price) => [
        for (var at = 0; at < months; at++)
          _paid(dayIn(const Month(2026, 4).plus(at), 5), price),
      ];
      expect(
        at(lowered, [...old, ...paid(20, 1299)], Day(2027, 12, 1)).single.times,
        12,
      );
      final up = _series([
        _terms(from, 1599),
        _terms(Day(2026, 4, 5), 1299),
        _terms(Day(2026, 6, 5), 1699),
      ]);
      final proof = at(up, [
        ...old,
        ...paid(2, 1299),
        _paid(Day(2026, 6, 5), 1699),
      ], Day(2026, 6, 20)).single;
      expect(proof.times, 2);
    });
  });

  test('money that was charged twice counts once, when it is back', () {
    final waits = proofOfRefund(_euros(1200), backOn: null, on: from);
    expect(waits.state, ProofState.pending);
    expect(waits.realised, _euros(0));
    final back = proofOfRefund(
      _euros(1200),
      on: from,
      backOn: Day(2026, 1, 20),
    );
    expect(back.state, ProofState.verified);
    expect(back.realised, _euros(1200));
  });

  test('two currencies are two totals (eng_019_v_6)', () {
    final dinars = Money(30000, Currency.of('TND'));
    Proof of(Money money, {Day? backOn}) =>
        proofOfRefund(money, on: from, backOn: backOn);
    expect(
      confirmed([
        of(_euros(4047), backOn: from),
        of(dinars, backOn: from),
        of(_euros(100), backOn: from),
        of(_euros(999)),
      ]),
      [_euros(4147), dinars],
    );
  });
}
