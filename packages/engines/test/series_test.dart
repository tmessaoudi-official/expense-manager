import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// `ENG-008`: a series through time, and what the user said of its dates.
final Currency _eur = Currency.of('EUR');
Money _euros(int minor) => Money(minor, _eur);

Terms _terms(
  Day from, {
  Day? anchor,
  int day = 5,
  Recurrence? recurrence,
  int price = 8000,
  String account = 'bank',
  String? payee = 'energy',
  String? to,
  bool isVariable = false,
  (Day, int)? trial,
}) => Terms(
  from: from,
  anchor: anchor ?? from,
  recurrence: recurrence ?? Monthly(day: day),
  price: _euros(price),
  accountId: account,
  payeeId: to == null ? payee : null,
  toAccountId: to,
  isAmountVariable: isVariable,
  trialEndsOn: trial?.$1,
  trialPrice: trial == null ? null : _euros(trial.$2),
);

Series _series(
  List<Terms> terms, {
  String id = 'series',
  Map<Day, Said> said = const {},
  Set<String> refused = const {},
  Day? endedOn,
}) => Series(
  id: id,
  terms: terms,
  said: said,
  refused: refused,
  endedOn: endedOn,
);

Settlement _paid(
  String id,
  Day day, {
  int minor = 8000,
  String account = 'bank',
  String? payee = 'energy',
  String? to,
}) => Settlement(
  id: id,
  day: day,
  amount: _euros(minor),
  accountId: account,
  payeeId: to == null ? payee : null,
  toAccountId: to,
);

/// Each date, its state and what paid it: `2026-11-05 paid by a`.
List<String> _told(
  Series series,
  Iterable<Settlement> payments,
  Day today, {
  Day? until,
}) => [
  for (final date in follow([series], payments, today: today)[series.id]!)
    if (date.day <= (until ?? today.addDays(daysAhead)))
      [
        '${date.day} ${date.state.name}',
        if (date.paidBy case final one?) ' by ${one.id}',
        if (date.isByHand) ', said so',
      ].join(),
];

TermsChange _changeTerms(
  List<DueDate> dates,
  Terms next, {
  required Day today,
  required bool keepsOpen,
}) => changeTerms(
  dates.first.series,
  dates,
  next,
  today: today,
  keepsOpen: keepsOpen,
);

void main() {
  Day d(String day) => Day.parse(day);
  final sep = Day(2026, 9, 5);
  final oct = Day(2026, 10, 5);
  final nov = Day(2026, 11, 5);
  final today = Day(2026, 11, 20);

  test('its dates end ninety days ahead', () {
    expect(
      _told(_series([_terms(nov)]), [_paid('a', Day(2026, 11, 6))], today),
      [
        '2026-11-05 paid by a',
        '2026-12-05 upcoming',
        '2027-01-05 upcoming',
        '2027-02-05 upcoming',
      ],
    );
  });

  test('what was paid stays paid when the terms change', () {
    // In whatever order they are read.
    final series = _series([
      _terms(nov, price: 9500, account: 'joint'),
      _terms(sep),
    ]);
    expect(
      _told(
        series,
        [
          _paid('a', sep),
          _paid('b', oct),
          _paid('c', nov, minor: 9500, account: 'joint'),
        ],
        today,
        until: nov,
      ),
      ['2026-09-05 paid by a', '2026-10-05 paid by b', '2026-11-05 paid by c'],
    );
  });

  test('a schedule that begins later leaves no date of the old one', () {
    final series = _series([
      _terms(sep),
      _terms(nov, anchor: Day(2026, 11, 28), day: 28),
    ]);
    expect(series.days(until: Day(2026, 12, 31)), [
      sep,
      oct,
      Day(2026, 11, 28),
      Day(2026, 12, 28),
    ]);
  });

  test('nothing is expected after its end', () {
    final series = _series([_terms(sep)], endedOn: nov);
    expect(series.days(until: Day(2027, 3, 1)), [sep, oct, nov]);
    expect(
      _series([
        _terms(sep),
      ], endedOn: nov.addDays(-1)).days(until: Day(2027, 3, 1)),
      [sep, oct],
    );
  });

  test('a trial for nothing expects nothing, one that is paid does', () {
    Series trying(int price) => _series([_terms(sep, trial: (oct, price))]);
    expect(trying(0).days(until: nov), [nov]);
    expect(trying(100).days(until: nov), [sep, oct, nov]);
    final dates = follow([trying(100)], const [], today: today)['series']!;
    expect(
      [for (final date in dates.take(3)) date.price.minor],
      [100, 100, 8000],
    );
  });

  group('what the user said', () {
    test('comes before what looks right', () {
      final payments = [
        _paid('a', nov),
        _paid('b', nov.addDays(2), minor: 100),
      ];
      expect(_told(_series([_terms(nov)]), payments, today, until: nov), [
        '2026-11-05 paid by a',
      ]);
      expect(
        _told(
          _series([_terms(nov)], said: {nov: const PaidBy('b')}),
          payments,
          today,
          until: nov,
        ),
        ['2026-11-05 paid by b, said so'],
      );
      expect(
        _told(
          _series([_terms(nov)], said: {nov: const Skipped()}),
          payments,
          today,
          until: nov,
        ),
        ['2026-11-05 skipped'],
      );
    });

    test('a payment that is gone opens its date again', () {
      final series = _series([_terms(nov)], said: {nov: const PaidBy('b')});
      expect(_told(series, const [], today, until: nov), ['2026-11-05 missed']);
      // Another one may settle it meanwhile.
      expect(_told(series, [_paid('a', nov)], today, until: nov), [
        '2026-11-05 paid by a',
      ]);
    });

    test('a payment that was refused settles no date by itself', () {
      final weekly = Weekly(weekdays: [1]);
      final monday = Day(2026, 11, 16);
      final series = _series(
        [_terms(monday.addDays(-7), recurrence: weekly)],
        refused: {'a'},
      );
      final near = _paid('a', monday.addDays(2));
      expect(_told(series, [near], today, until: monday), [
        '2026-11-09 missed',
        '2026-11-16 due',
      ]);
      expect(
        _told(
          _series(
            series.terms,
            refused: {'a'},
            said: {monday: const PaidBy('a')},
          ),
          [near],
          today,
          until: monday,
        ),
        ['2026-11-09 missed', '2026-11-16 paid by a, said so'],
      );
    });

    test('a date that is of no use any more goes with its payment', () {
      final series = _series(
        [_terms(nov)],
        said: {
          d('2026-11-28'): const SettledBefore('gone'),
          d('2026-12-02'): const PaidBy('gone too'),
          d('2026-12-05'): const PaidBy('and this one'),
          d('2027-04-05'): const PaidBy('far'),
        },
      );
      expect(_told(series, const [], today, until: d('2027-04-20')), [
        '2026-11-05 missed',
        '2026-12-05 upcoming',
        '2027-01-05 upcoming',
        '2027-02-05 upcoming',
        '2027-03-05 upcoming',
        '2027-04-05 upcoming',
      ]);
      // Nor when it was free, or after the end.
      expect(
        _told(
          _series(
            [_terms(oct, trial: (nov, 0))],
            said: {
              nov: const SettledBefore('gone'),
              d('2027-01-05'): const PaidBy('gone too'),
            },
            endedOn: d('2026-12-20'),
          ),
          const [],
          today,
        ),
        ['2026-12-05 upcoming'],
      );
      // Nor does it take another one.
      expect(
        _told(
          _series(
            [_terms(d('2027-01-05'))],
            said: {d('2026-11-19'): const SettledBefore('gone')},
          ),
          [_paid('b', d('2026-11-19'))],
          today,
          until: d('2027-01-05'),
        ),
        ['2027-01-05 upcoming'],
      );
    });

    test('a date stays when the terms do not give it any more', () {
      final series = _series(
        [_terms(nov, anchor: nov.addDays(1), day: 6)],
        said: {oct: const PaidBy('a'), nov: const Skipped()},
      );
      expect(_told(series, [_paid('a', oct)], today, until: today), [
        '2026-10-05 paid by a, said so',
        '2026-11-05 skipped',
        '2026-11-06 missed',
      ]);
    });
  });

  test('one payment settles one date, over all that is expected', () {
    final phone = _series([_terms(nov, price: 1000)], id: 'phone');
    final box = _series([_terms(nov, price: 1200)], id: 'box');
    List<String?> paid(Iterable<Settlement> payments, [Series? other]) => [
      for (final dates in follow(
        [phone, other ?? box],
        payments,
        today: today,
      ).values)
        dates.first.paidBy?.id,
    ];
    final one = _paid('a', nov, minor: 1100);
    expect(paid([one]), [null, 'a'], reason: 'the first by its name');
    expect(paid([one, _paid('b', nov, minor: 1200)]), ['a', 'b']);
    // Each on the day of the other: the amounts tell them apart.
    expect(
      paid([
        _paid('a', nov.addDays(2), minor: 1000),
        _paid('b', nov.addDays(3), minor: 1200),
      ], _series([_terms(nov.addDays(2), day: 7, price: 1200)], id: 'box')),
      ['a', 'b'],
    );
    // Linked by hand to the first, it is not left for the second.
    final linked = _series(
      box.terms,
      id: 'box',
      said: {nov: const PaidBy('b')},
    );
    expect(paid([_paid('b', nov, minor: 1000)], linked), [null, 'b']);
  });

  test('a transfer is known by where it goes', () {
    final savings = _series([_terms(nov, to: 'savings', price: 5000)]);
    expect(_told(savings, [_paid('a', nov, minor: 5000)], today, until: nov), [
      '2026-11-05 missed',
    ]);
    expect(
      _told(
        savings,
        [_paid('a', nov, minor: 5000, to: 'savings')],
        today,
        until: nov,
      ),
      ['2026-11-05 paid by a'],
    );
  });

  group('a new price', () {
    final dec = Day(2026, 12, 5);
    final agreed = [_paid('a', sep, minor: 1349), _paid('b', oct, minor: 1349)];
    NewPrice? told(List<Terms> terms, Iterable<Settlement> payments) =>
        newPrice(
          follow([_series(terms)], payments, today: dec)['series']!,
          today: dec,
        );

    test('is told once a payment came at the agreed one', () {
      final risen = _paid('c', nov, minor: 1599);
      final price = told([_terms(sep, price: 1349)], [...agreed, risen])!;
      expect(price.on.day, nov);
      expect(price.before, _euros(1349));
      expect(price.now, _euros(1599));
      expect(price.changeBp, 1853);
      expect(told([_terms(nov, price: 1349)], [risen]), isNull);
      expect(told([_terms(sep, price: 1349)], agreed), isNull);
    });

    test('is judged by the next date to pay, not by one that is skipped', () {
      NewPrice? on(Map<Day, Said> said, List<Terms> terms, String today) =>
          newPrice(
            follow(
              [_series(terms, said: said)],
              [_paid('a', oct, minor: 1349), _paid('b', nov, minor: 1599)],
              today: d(today),
            )['series']!,
            today: d(today),
          );
      final skipped = {d('2026-12-05'): const Skipped()};
      final before = [_terms(oct, price: 1349)];
      final kept = [...before, _terms(d('2027-01-05'), price: 1599)];
      expect(on(skipped, before, '2026-11-20')?.now, _euros(1599));
      expect(on(skipped, kept, '2026-11-20'), isNull);
      expect(on(skipped, kept, '2026-12-10'), isNull);
      // The one of December is still to be paid, at the old price.
      expect(on(const {}, kept, '2026-12-10')?.now, _euros(1599));
    });

    test('is not told once it is kept, nor before it comes', () {
      final risen = _paid('c', nov, minor: 1599);
      final kept = [_terms(sep, price: 1349), _terms(dec, price: 1599)];
      expect(told(kept, [...agreed, risen]), isNull);
      // Said ahead: the last payment was still at the old one.
      expect(told(kept, [...agreed, _paid('c', nov, minor: 1349)]), isNull);
      expect(
        told(kept, [...agreed, risen, _paid('d', dec, minor: 1599)]),
        isNull,
      );
      expect(
        told(kept, [...agreed, risen, _paid('d', dec, minor: 1799)])!.before,
        _euros(1599),
      );
    });

    test('twice in a row is told from the agreed one, and back is none', () {
      final terms = [_terms(sep, price: 1349)];
      final risen = [...agreed, _paid('c', nov, minor: 1499)];
      expect(told(terms, risen)!.now, _euros(1499));
      final again = told(terms, [...risen, _paid('d', dec, minor: 1699)])!;
      expect((again.before, again.now), (_euros(1349), _euros(1699)));
      expect(told(terms, [...risen, _paid('d', dec, minor: 1349)]), isNull);
      expect(
        told(terms, [...risen, _paid('d', dec, minor: 1199)])!.changeBp,
        -1112,
      );
    });

    test('is not the end of a trial', () {
      final terms = [_terms(sep, price: 999, trial: (oct, 100))];
      final trial = [_paid('a', sep, minor: 100), _paid('b', oct, minor: 100)];
      expect(told(terms, trial), isNull);
      expect(told(terms, [...trial, _paid('c', nov, minor: 999)]), isNull);
      expect(
        told(terms, [...trial, _paid('c', nov, minor: 1199)])!.before,
        _euros(999),
      );
    });

    test('is told of what comes once a year', () {
      final series = _series([
        _terms(Day(2025, 11, 5), recurrence: const Yearly(month: 11, day: 5)),
      ]);
      final paid = [_paid('a', Day(2025, 11, 5)), _paid('b', nov, minor: 9000)];
      final dates = follow([series], paid, today: today)['series']!;
      expect(newPrice(dates, today: today)!.now, _euros(9000));
      expect(firstOpen(dates, today: today)!.day, Day(2027, 11, 5));
    });

    test('is not looked for at the end of a trial that cost more', () {
      final terms = [_terms(sep, price: 999, trial: (oct, 500))];
      final trial = [_paid('a', sep, minor: 500), _paid('b', oct, minor: 600)];
      expect(told(terms, trial), isNull);
      // Nor when the next date is in one that was agreed later.
      final again = [
        _terms(sep, price: 1349),
        _terms(d('2027-01-05'), price: 1349, trial: (d('2027-02-05'), 100)),
      ];
      final risen = [
        _paid('a', sep, minor: 1349),
        _paid('b', oct, minor: 1349),
        _paid('c', nov, minor: 1349),
        _paid('d', dec, minor: 1599),
      ];
      expect(told(again, risen), isNull);
      expect(told(again.take(1).toList(), risen), isNotNull);
      // Nor while it lasts: it says nothing of what a year costs.
      final long = [_terms(sep, price: 999, trial: (Day(2027, 3, 1), 500))];
      expect(told(long, trial), isNull);
    });

    test('is not looked for once nothing comes any more', () {
      final risen = [...agreed, _paid('c', nov, minor: 1599)];
      final ended = _series([_terms(sep, price: 1349)], endedOn: nov);
      final dates = follow([ended], risen, today: dec)['series']!;
      expect(dates.last.paidBy, isNotNull);
      expect(newPrice(dates, today: dec), isNull);
    });

    test('is not told in another currency, nor for what one puts aside', () {
      final risen = [...agreed, _paid('c', nov, minor: 1599)];
      final dollars = Terms(
        from: dec,
        anchor: dec,
        recurrence: const Monthly(day: 5),
        price: Money(1349, Currency.of('USD')),
        accountId: 'bank',
        payeeId: 'energy',
      );
      expect(told([_terms(sep, price: 1349), dollars], risen), isNull);
      final aside = [
        for (final one in risen)
          _paid(one.id, one.day, minor: one.amount.minor, to: 'savings'),
      ];
      final savings = [_terms(sep, price: 1349, to: 'savings')];
      final dates = follow([_series(savings)], aside, today: dec)['series']!;
      expect(dates[2].paidBy, isNotNull);
      expect(newPrice(dates, today: dec), isNull);
      // What was charged is not known in dollars: nothing is said of it.
      final abroad = Terms(
        from: sep,
        anchor: sep,
        recurrence: const Monthly(day: 5),
        price: Money(1349, Currency.of('USD')),
        accountId: 'bank',
        payeeId: 'energy',
      );
      final paid = follow(
        [
          _series([abroad]),
        ],
        risen,
        today: dec,
      )['series']!;
      expect(paid[2].paidBy, isNotNull);
      expect(paid[2].charged, isNull);
    });

    test('is not looked for where the amount says nothing', () {
      final risen = [...agreed, _paid('c', nov, minor: 1599)];
      expect(told([_terms(sep, price: 1349, isVariable: true)], risen), isNull);
      final unknown = Terms(
        from: sep,
        anchor: sep,
        recurrence: const Monthly(day: 5),
        price: _euros(1349),
        accountId: 'bank',
        payeeId: 'energy',
        isChargeUnknown: true,
      );
      expect(told([unknown], risen), isNull);
      final wage = Series(
        id: 'wage',
        isIncome: true,
        terms: [_terms(sep, price: 1349)],
      );
      final came = [
        for (final one in risen)
          Settlement(
            id: one.id,
            day: one.day,
            amount: one.amount,
            accountId: one.accountId,
            payeeId: one.payeeId,
            isIncome: true,
          ),
      ];
      final dates = follow([wage], came, today: dec)['wage']!;
      expect(dates[2].paidBy, isNotNull);
      expect(newPrice(dates, today: dec), isNull);
    });

    test('is not what the rate changed, which has its own figure', () {
      final dollar = Currency.of('USD');
      Settlement paid(String id, Day day, int euros, [int dollars = 1000]) =>
          Settlement(
            id: id,
            day: day,
            amount: _euros(euros),
            charged: Money(dollars, dollar),
            accountId: 'bank',
            payeeId: 'energy',
          );
      final series = _series([
        Terms(
          from: sep,
          anchor: sep,
          recurrence: const Monthly(day: 5),
          price: Money(1000, dollar),
          accountId: 'bank',
          payeeId: 'energy',
        ),
      ]);
      List<DueDate> dates(List<Settlement> payments) =>
          follow([series], payments, today: dec)['series']!;
      final same = dates([paid('a', sep, 920), paid('b', nov, 945)]);
      expect(newPrice(same, today: dec), isNull);
      expect(
        [for (final one in same.take(3)) rateEffectBp(one, same)],
        [null, null, 272],
      );
      final risen = dates([paid('a', sep, 920), paid('b', oct, 1134, 1200)]);
      expect(newPrice(risen, today: dec)!.changeBp, 2000);
      expect(rateEffectBp(risen[1], risen), 272);
    });
  });

  group('a bill in another currency that cost more or less', () {
    final dollar = Currency.of('USD');
    final tnd = Currency.of('TND');
    final dec = Day(2026, 12, 5);
    Settlement paid(
      String id,
      Day day,
      Money amount, {
      int dollars = 1000,
      bool isEstimated = false,
    }) => Settlement(
      id: id,
      day: day,
      amount: amount,
      charged: Money(dollars, dollar),
      accountId: 'bank',
      payeeId: 'energy',
      isEstimated: isEstimated,
    );
    RateEffect? told(List<Settlement> payments, {bool isVariable = false}) =>
        rateEffect(
          follow(
            [
              _series([
                Terms(
                  from: sep,
                  anchor: sep,
                  recurrence: const Monthly(day: 5),
                  price: Money(1000, dollar),
                  accountId: 'bank',
                  payeeId: 'energy',
                  isAmountVariable: isVariable,
                ),
              ]),
            ],
            payments,
            today: dec,
          )['series']!,
        );

    test('is told from three in a hundred on, against the one before', () {
      final more = told([
        paid('a', sep, _euros(920)),
        paid('b', oct, _euros(948)),
      ])!;
      expect(more.on.paidBy!.id, 'b');
      expect(more.price, Money(1000, dollar));
      expect(more.before, _euros(920));
      expect(more.now, _euros(948));
      expect(more.effectBp, 304);
      final less = told([
        paid('a', sep, _euros(948)),
        paid('b', nov, _euros(919)),
      ])!;
      expect(less.effectBp, -306);
      expect(
        told([paid('a', sep, _euros(920)), paid('b', oct, _euros(947))]),
        isNull,
      );
    });

    test('is about the last payment, not about an older one', () {
      expect(
        told([
          paid('a', sep, _euros(920)),
          paid('b', oct, _euros(990)),
          paid('c', nov, _euros(992)),
        ]),
        isNull,
      );
    });

    test('is nothing when the price moved too', () {
      expect(
        told([
          paid('a', sep, _euros(920)),
          paid('b', oct, _euros(1100), dollars: 1100),
        ]),
        isNull,
      );
    });

    test('is nothing before both amounts are known on the account', () {
      final before = paid('a', sep, _euros(920));
      expect(told([before]), isNull);
      expect(
        told([before, paid('b', oct, _euros(990), isEstimated: true)]),
        isNull,
      );
      expect(
        told([
          paid('a', sep, _euros(920), isEstimated: true),
          paid('b', oct, _euros(990)),
        ]),
        isNull,
      );
    });

    test('is nothing when another account paid in another currency', () {
      expect(
        told([paid('a', sep, _euros(920)), paid('b', oct, Money(31000, tnd))]),
        isNull,
      );
    });

    test('is told of an amount that varies when it was the same', () {
      expect(
        told([
          paid('a', sep, _euros(920)),
          paid('b', oct, _euros(990)),
        ], isVariable: true)?.effectBp,
        761,
      );
    });
  });

  group('other terms', () {
    List<DueDate> dates(
      Series series, [
      Iterable<Settlement> payments = const [],
      Day? on,
    ]) => follow([series], payments, today: on ?? today)[series.id]!;
    List<String> told(TermsChange change) => [
      for (final one in change.terms)
        [
          '${one.from}, first ${one.anchor}: ${one.price.minor}',
          one.accountId,
          one.recurrence,
        ].join(' '),
    ];

    test('begin at the first date that is open after the last settled', () {
      final series = _series([_terms(sep)]);
      final paid = [_paid('b', oct)];
      final all = dates(series, paid);
      // The one of September was never paid, and stays as it is.
      expect(lastSettled(all, today: today), oct);
      expect(firstOpen(all, today: today)!.day, nov);
      final change = _changeTerms(
        all,
        _terms(nov, account: 'joint'),
        today: today,
        keepsOpen: true,
      );
      expect(told(change), [
        '2026-09-05, first 2026-09-05: 8000 bank FREQ=MONTHLY;BYMONTHDAY=5',
        '2026-11-05, first 2026-11-05: 8000 joint FREQ=MONTHLY;BYMONTHDAY=5',
      ]);
      expect(change.dropped, isEmpty);
      expect(
        () => _changeTerms(all, _terms(oct), today: today, keepsOpen: true),
        throwsArgumentError,
      );
    });

    test('replace everything while nothing was settled', () {
      final change = _changeTerms(
        dates(_series([_terms(sep)])),
        _terms(sep.addDays(1), day: 6),
        today: today,
        keepsOpen: false,
      );
      expect(told(change), [
        '2026-09-05, first 2026-09-06: 8000 bank FREQ=MONTHLY;BYMONTHDAY=6',
      ]);
      expect(change.dropped, [sep]);
    });

    test('that begin later keep the dates before, or say which are gone', () {
      final all = dates(_series([_terms(sep)]), [_paid('b', oct)]);
      final later = Day(2026, 12, 28);
      TermsChange change({required bool keepsOpen}) => _changeTerms(
        all,
        _terms(later, day: 28),
        today: today,
        keepsOpen: keepsOpen,
      );
      final kept = change(keepsOpen: true);
      expect(kept.dropped, isEmpty);
      expect(_series(kept.terms).days(until: later), [
        sep,
        oct,
        nov,
        Day(2026, 12, 5),
        later,
      ]);
      final gone = change(keepsOpen: false);
      expect(gone.dropped, [nov, Day(2026, 12, 5)]);
      expect(_series(gone.terms).days(until: later), [sep, oct, later]);
    });

    test('correct a price that was announced for later', () {
      final series = _series([
        _terms(d('2027-01-05'), price: 100000),
        _terms(d('2027-03-05'), price: 110000),
        _terms(d('2027-07-05'), price: 110000, account: 'joint'),
      ]);
      final day = d('2026-12-30');
      final all = dates(series, const [], day);
      List<String> change(String from, int price) => told(
        _changeTerms(
          all,
          _terms(d(from), price: price),
          today: day,
          keepsOpen: true,
        ),
      );
      const every = 'FREQ=MONTHLY;BYMONTHDAY=5';
      // The one the user types wins on its day, and later where the price of
      // before was only said again.
      expect(change('2027-03-05', 115000), [
        '2027-01-05, first 2027-01-05: 100000 bank $every',
        '2027-03-05, first 2027-03-05: 115000 bank $every',
        '2027-07-05, first 2027-07-05: 115000 joint $every',
      ]);
      expect(change('2027-05-05', 120000), [
        '2027-01-05, first 2027-01-05: 100000 bank $every',
        '2027-03-05, first 2027-03-05: 110000 bank $every',
        '2027-05-05, first 2027-05-05: 120000 bank $every',
        '2027-07-05, first 2027-07-05: 120000 joint $every',
      ]);
    });

    test('begin on days of their own, whatever was announced', () {
      final day = d('2026-12-30');
      final all = dates(
        _series([
          _terms(d('2027-01-05'), price: 1000),
          _terms(d('2027-03-05'), price: 1100),
          _terms(d('2027-07-05'), price: 1200),
        ]),
        const [],
        day,
      );
      const every = 'FREQ=YEARLY;BYMONTH=1;BYMONTHDAY=5';
      expect(
        told(
          _changeTerms(
            all,
            _terms(
              d('2027-01-05'),
              price: 1000,
              recurrence: const Yearly(month: 1, day: 5),
            ),
            today: day,
            keepsOpen: true,
          ),
        ),
        [
          '2027-01-05, first 2027-01-05: 1000 bank $every',
          '2028-01-05, first 2028-01-05: 1200 bank $every',
        ],
      );
    });

    test('expect nothing of the days it was over', () {
      final series = _series([
        _terms(d('2026-09-05')),
      ], endedOn: d('2026-10-10'));
      final day = d('2026-12-30');
      final all = dates(series, [
        _paid('a', d('2026-09-05')),
        _paid('b', d('2026-10-05')),
      ], day);
      final change = changeTerms(
        series,
        all,
        _terms(d('2027-01-05'), account: 'joint'),
        today: day,
        keepsOpen: true,
        overSince: d('2026-10-10'),
      );
      expect(change.dropped, isEmpty);
      expect(told(change), [
        '2026-09-05, first 2026-09-05: 8000 bank FREQ=MONTHLY;BYMONTHDAY=5',
        '2026-10-11, first 2027-01-05: 8000 joint FREQ=MONTHLY;BYMONTHDAY=5',
      ]);
      // What was paid after it, or skipped, stays so.
      final late = _series(
        [_terms(d('2026-09-05'))],
        endedOn: d('2026-10-10'),
        said: {nov: const PaidBy('c'), d('2027-01-05'): const Skipped()},
      );
      final after = changeTerms(
        late,
        dates(late, [
          _paid('a', d('2026-09-05')),
          _paid('b', d('2026-10-05')),
          _paid('c', nov),
        ], day),
        _terms(d('2027-01-05'), account: 'joint'),
        today: day,
        keepsOpen: true,
        overSince: d('2026-10-10'),
      );
      expect(told(after).last, startsWith('2026-11-06, first 2027-01-05'));
      expect(after.skips, isEmpty);
      expect(_series(change.terms).days(until: d('2027-02-20')), [
        for (final one in [
          '2026-09-05', '2026-10-05', '2027-01-05', '2027-02-05', //
        ])
          d(one),
      ]);
    });

    test('keep a price that was announced for later', () {
      final mar = Day(2027, 3, 5);
      final jan = Day(2027, 1, 5);
      final series = _series([
        _terms(sep, price: 1099),
        _terms(mar, price: 1299),
      ]);
      final paid = [
        for (final (id, day) in [('a', sep), ('b', oct), ('c', nov)])
          _paid(id, day, minor: 1099),
        _paid('d', Day(2026, 12, 5), minor: 1099),
      ];
      final all = dates(series, paid, Day(2026, 12, 28));
      TermsChange change(Terms next) =>
          _changeTerms(all, next, today: Day(2026, 12, 28), keepsOpen: true);
      expect(told(change(_terms(jan, price: 1099, account: 'joint'))).skip(1), [
        '2027-01-05, first 2027-01-05: 1099 joint FREQ=MONTHLY;BYMONTHDAY=5',
        '2027-03-05, first 2027-03-05: 1299 joint FREQ=MONTHLY;BYMONTHDAY=5',
      ]);
      // On another day of the month, the price comes with its first date.
      expect(
        told(change(_terms(Day(2027, 1, 9), day: 9, price: 1099))).skip(1),
        [
          '2027-01-09, first 2027-01-09: 1099 bank FREQ=MONTHLY;BYMONTHDAY=9',
          '2027-03-09, first 2027-03-09: 1299 bank FREQ=MONTHLY;BYMONTHDAY=9',
        ],
      );
      // Another price now does not touch it, and the same one makes it one.
      expect(told(change(_terms(jan, price: 1199))).skip(1), [
        '2027-01-05, first 2027-01-05: 1199 bank FREQ=MONTHLY;BYMONTHDAY=5',
        '2027-03-05, first 2027-03-05: 1299 bank FREQ=MONTHLY;BYMONTHDAY=5',
      ]);
      expect(told(change(_terms(jan, price: 1299))).skip(1), [
        '2027-01-05, first 2027-01-05: 1299 bank FREQ=MONTHLY;BYMONTHDAY=5',
      ]);
      // From a day after it on, its price holds.
      expect(
        told(change(_terms(Day(2027, 4, 5), price: 1099, account: 'joint'))),
        [
          '2026-09-05, first 2026-09-05: 1099 bank FREQ=MONTHLY;BYMONTHDAY=5',
          '2027-03-05, first 2027-03-05: 1299 bank FREQ=MONTHLY;BYMONTHDAY=5',
          '2027-04-05, first 2027-04-05: 1299 joint FREQ=MONTHLY;BYMONTHDAY=5',
        ],
      );
    });

    test('that change before their first date bring no old one back', () {
      final all = dates(_series([_terms(sep)]), [_paid('b', oct)]);
      final jan = Day(2027, 1, 20);
      final once = _changeTerms(
        all,
        _terms(jan, day: 20),
        today: today,
        keepsOpen: false,
      );
      final twice = _changeTerms(
        dates(_series(once.terms), [_paid('b', oct)]),
        _terms(jan.addDays(1), day: 21),
        today: today,
        keepsOpen: false,
      );
      expect(told(twice), [
        '2026-09-05, first 2026-09-05: 8000 bank FREQ=MONTHLY;BYMONTHDAY=5',
        '2026-11-05, first 2027-01-21: 8000 bank FREQ=MONTHLY;BYMONTHDAY=21',
      ]);
    });

    test('move a date that was skipped ahead, or say it is back', () {
      final feb = Day(2027, 2, 5);
      final all = dates(_series([_terms(nov)], said: {feb: const Skipped()}));
      TermsChange change(Terms next) =>
          _changeTerms(all, next, today: today, keepsOpen: false);
      expect(change(_terms(nov, price: 9000)).skips, isEmpty);
      expect(change(_terms(nov.addDays(1), day: 6)).skips, {
        feb: Day(2027, 2, 6),
      });
      expect(change(_terms(Day(2026, 11, 20), day: 20)).skips, {feb: null});
      // One that is skipped and gone is settled, and stays where it is.
      final gone = dates(_series([_terms(oct)], said: {nov: const Skipped()}));
      expect(lastSettled(gone, today: today), nov);
      expect(firstOpen(gone, today: today)!.day, Day(2026, 12, 5));
      expect(
        _changeTerms(
          gone,
          _terms(Day(2026, 12, 6), day: 6),
          today: today,
          keepsOpen: false,
        ).skips,
        isEmpty,
      );
    });

    test('move each date that was skipped to the nearest that is free', () {
      final monday = Day(2026, 11, 30);
      final weekly = _series(
        [
          _terms(monday, recurrence: Weekly(weekdays: [1])),
        ],
        said: {
          monday.addDays(7): const Skipped(),
          monday.addDays(14): const Skipped(),
        },
      );
      TermsChange change(Recurrence recurrence, Day first) => _changeTerms(
        dates(weekly),
        _terms(first, recurrence: recurrence),
        today: today,
        keepsOpen: false,
      );
      expect(change(Weekly(weekdays: [2]), monday.addDays(1)).skips, {
        monday.addDays(7): monday.addDays(8),
        monday.addDays(14): monday.addDays(15),
      });
      // Half as many dates: the second one finds the next that is left.
      expect(change(Weekly(weekdays: [2], every: 2), monday.addDays(1)).skips, {
        monday.addDays(7): monday.addDays(1),
        monday.addDays(14): monday.addDays(15),
      });
      expect(change(const Monthly(day: 10), Day(2026, 12, 10)).skips, {
        monday.addDays(7): Day(2026, 12, 10),
        monday.addDays(14): null,
      });
    });

    test('begin on the day that was picked, whatever came later', () {
      final late = Day(2026, 11, 18);
      final all = dates(_series([_terms(nov), _terms(late, day: 18)]));
      final jan = Day(2027, 1, 5);
      List<Day> given(Terms next) =>
          _series(_changeTerms(all, next, today: today, keepsOpen: false).terms)
              .days(until: Day(2027, 2, 28));
      expect(given(_terms(jan)), [jan, Day(2027, 2, 5)]);
      // One of the later days: they go on.
      expect(given(_terms(Day(2027, 1, 18))), [
        Day(2027, 1, 18),
        Day(2027, 2, 18),
      ]);
    });

    test('take no trial in another currency than their price', () {
      final jan = Day(2027, 1, 5);
      final tnd = Currency.of('TND');
      final all = dates(_series([_terms(nov), _terms(jan, price: 9000)]));
      final next = Terms(
        from: nov,
        anchor: nov,
        recurrence: const Monthly(day: 5),
        price: Money(30000, tnd),
        accountId: 'bank',
        payeeId: 'energy',
        trialEndsOn: Day(2027, 2, 1),
        trialPrice: Money(5000, tnd),
      );
      final terms = _changeTerms(
        all,
        next,
        today: today,
        keepsOpen: true,
      ).terms;
      expect(
        [for (final one in terms) '${one.price} ${one.trialPrice}'],
        ['${Money(30000, tnd)} ${Money(5000, tnd)}', '${_euros(9000)} null'],
      );
      expect(terms.last.trialEndsOn, isNull);
    });

    test('leave alone a schedule that was agreed for later', () {
      final jan = Day(2027, 1, 5);
      final gap = _terms(jan, anchor: Day(2027, 1, 20), day: 20);
      final all = dates(_series([_terms(nov), gap]));
      final once = _changeTerms(
        all,
        _terms(nov, recurrence: const Once()),
        today: today,
        keepsOpen: false,
      );
      expect(told(once), [
        '2026-11-05, first 2026-11-05: 8000 bank FREQ=DAILY;COUNT=1',
        '2027-01-05, first 2027-01-20: 8000 bank FREQ=MONTHLY;BYMONTHDAY=20',
      ]);
      // One of the same schedule ends with it, the other does not.
      final both = dates(
        _series([_terms(nov), _terms(Day(2026, 12, 5), price: 9000), gap]),
      );
      expect(
        told(
          _changeTerms(
            both,
            _terms(nov, recurrence: const Once()),
            today: today,
            keepsOpen: false,
          ),
        ),
        told(once),
      );
    });

    test('keep the matches that they could take, and no word of the user', () {
      final all = follow(
        [
          _series([_terms(sep)], said: {oct: const PaidBy('b')}),
          _series([_terms(sep, payee: 'water')], id: 'water'),
        ],
        [
          _paid('a', sep),
          _paid('b', nov.addDays(-1)),
          _paid('c', nov.addDays(1)),
          _paid('w', nov.addDays(-1), payee: 'water'),
          _paid('v', oct, payee: 'water'),
        ],
        today: today,
      );
      expect(matchesToKeep(all, from: nov.addDays(4)), [
        (seriesId: 'series', day: nov, paymentId: 'c'),
        (seriesId: 'water', day: nov, paymentId: 'w'),
      ]);
      expect(matchesToKeep(all, from: nov.addDays(5)), [
        (seriesId: 'series', day: nov, paymentId: 'c'),
      ]);
    });

    test('do not take the payment of a date before them', () {
      // Paid seven days late, four days before the first date of the new ones.
      final series = _series([_terms(oct, price: 4000)]);
      final paid = [
        _paid('a', oct, minor: 4000),
        _paid('b', Day(2026, 11, 12), minor: 4000),
      ];
      final day = Day(2026, 11, 13);
      final all = dates(series, paid, day);
      final monday = Day(2026, 11, 16);
      final change = _changeTerms(
        all,
        _terms(monday, recurrence: Weekly(weekdays: [1]), price: 4000),
        today: day,
        keepsOpen: false,
      );
      List<String> after(Map<Day, Said> said) =>
          _told(_series(change.terms, said: said), paid, day, until: monday);
      expect(after(const {}), [
        '2026-10-05 paid by a',
        '2026-11-05 missed',
        '2026-11-16 paid by b',
      ]);
      final kept = matchesToKeep({'series': all}, from: change.terms.last.from);
      expect(kept, [(seriesId: 'series', day: nov, paymentId: 'b')]);
      expect(
        after({for (final one in kept) one.day: SettledBefore(one.paymentId)}),
        ['2026-10-05 paid by a', '2026-11-05 paid by b', '2026-11-16 upcoming'],
      );
      // It is no word of the user: a payment that is changed goes.
      expect(
        _told(
          _series(series.terms, said: {nov: const SettledBefore('b')}),
          [_paid('b', nov, minor: 90000)],
          day,
          until: nov,
        ),
        ['2026-10-05 missed', '2026-11-05 missed'],
      );
    });

    test('leave what the user named', () {
      final series = _series([_terms(nov)], said: {nov: const PaidBy('gone')});
      final kept = matchesToKeep(
        follow([series], [_paid('b', nov)], today: today),
        from: nov,
      );
      expect(kept, isEmpty);
    });

    for (var seed = 1; seed <= 200; seed++) {
      test('leave the past as it was ($seed)', () {
        final random = Random(seed);
        final begins = Day(2026, 1, 1).addDays(random.nextInt(60));
        Recurrence schedule() => switch (random.nextInt(4)) {
          0 => Weekly(weekdays: [1 + random.nextInt(7)]),
          1 => Monthly(day: 1 + random.nextInt(31), every: 2),
          2 => const Monthly(day: lastDayOfMonth),
          _ => Monthly(day: 1 + random.nextInt(31)),
        };
        Terms terms(Day from) => _terms(
          from,
          recurrence: schedule(),
          price: 1000 + 100 * random.nextInt(4),
          account: ['bank', 'joint'][random.nextInt(2)],
        );
        final all = {
          'a': _series([terms(begins)], id: 'a'),
          'b': _series([terms(begins.addDays(random.nextInt(40)))], id: 'b'),
        };
        final payments = [
          for (var i = 0; i < 30; i++)
            _paid(
              'p$i',
              begins.addDays(random.nextInt(200)),
              minor: 1000 + 100 * random.nextInt(4),
              account: ['bank', 'joint'][random.nextInt(2)],
            ),
        ];
        var now = begins.addDays(30);
        for (var turn = 0; turn < 5; turn++) {
          now = now.addDays(10 + random.nextInt(30));
          final known = payments.where((one) => one.day <= now).toList();
          final before = follow(all.values, known, today: now);
          final id = ['a', 'b'][random.nextInt(2)];
          final mine = before[id]!;
          final open = firstOpen(mine, today: now);
          if (open == null) continue;
          final change = _changeTerms(
            mine,
            terms(open.day.addDays(random.nextInt(25))),
            today: now,
            keepsOpen: random.nextBool(),
          );
          final from = change.terms
              .firstWhere((one) => !all[id]!.terms.contains(one))
              .from;
          final kept = matchesToKeep(before, from: from);
          for (final MapEntry(key: other, value: series) in {...all}.entries) {
            all[other] = Series(
              id: other,
              terms: other == id ? change.terms : series.terms,
              said: {
                ...series.said,
                for (final one in kept)
                  if (one.seriesId == other)
                    one.day: SettledBefore(one.paymentId),
              },
            );
          }
          final after = follow(all.values, known, today: now);
          List<String> past(List<DueDate> dates, Day? until) => [
            for (final date in dates)
              if (until == null || date.day < until)
                [
                  date.day,
                  date.state.name,
                  date.paidBy?.id,
                  date.price,
                ].join(' '),
          ];
          expect(past(after[id]!, from), past(mine, from), reason: 'its own');
          // What another series was paid stays, whatever comes beside it.
          final other = id == 'a' ? 'b' : 'a';
          expect(past(after[other]!, null), past(before[other]!, null));
          final used = [
            for (final dates in after.values)
              for (final date in dates) ?date.paidBy?.id,
          ];
          expect(used.toSet().length, used.length);
        }
      });
    }
  });

  test('what never came is changed too', () {
    final gone = _series([_terms(Day(2026, 10, 5))], endedOn: Day(2026, 10, 1));
    final dates = follow([gone], const [], today: Day(2026, 10, 10))[gone.id]!;
    expect(dates, isEmpty);
    final change = changeTerms(
      gone,
      dates,
      _terms(Day(2026, 10, 20)),
      today: Day(2026, 10, 10),
      keepsOpen: true,
    );
    expect(change.terms.last.anchor, Day(2026, 10, 20));
  });

  test('the next date is known, however far it is', () {
    List<String> told(Series series) => [
      for (final date in follow([series], const [], today: today)[series.id]!)
        '${date.day} ${date.state.name}',
    ];
    const yearly = Yearly(month: 11, day: 5);
    final far = Day(2027, 11, 5);
    expect(told(_series([_terms(nov, recurrence: yearly)])), [
      '2026-11-05 missed',
      '2027-11-05 upcoming',
    ]);
    // One that was skipped long before stays in sight.
    expect(
      told(
        _series(
          [_terms(nov, recurrence: yearly)],
          said: {far: const Skipped()},
        ),
      ),
      ['2026-11-05 missed', '2027-11-05 skipped', '2028-11-05 upcoming'],
    );
    // Nothing after its end, and nothing after one that comes once.
    expect(told(_series([_terms(nov, recurrence: yearly)], endedOn: today)), [
      '2026-11-05 missed',
    ]);
    expect(told(_series([_terms(nov, recurrence: const Once())])), [
      '2026-11-05 missed',
    ]);
    // It is the one of the terms that hold by then.
    expect(
      told(
        _series([
          _terms(nov, recurrence: yearly),
          _terms(Day(2027, 6, 1), day: 10, trial: (Day(2027, 7, 9), 0)),
        ]),
      ),
      ['2026-11-05 missed', '2027-07-10 upcoming'],
    );
  });

  test('terms that make no sense are refused', () {
    expect(() => _terms(nov, anchor: oct), throwsArgumentError);
    expect(() => _terms(nov, payee: null), throwsArgumentError);
    expect(() => _series(const []), throwsArgumentError);
    expect(
      () => Terms(
        from: nov,
        anchor: nov,
        recurrence: const Monthly(day: 5),
        price: _euros(8000),
        accountId: 'bank',
        payeeId: 'energy',
        trialEndsOn: nov,
      ),
      throwsArgumentError,
    );
  });

  group('over a year', () {
    final eur = Currency.of('EUR');
    for (final (recurrence, year, month) in <(Recurrence, int, int)>[
      (const Once(), 0, 0),
      (Weekly(weekdays: const [1]), 51948, 4329),
      (Weekly(weekdays: const [1, 4], every: 2), 51948, 4329),
      (const Monthly(day: 5), 11988, 999),
      (const Monthly(day: 5, every: 3), 3996, 333),
      (const Yearly(month: 3, day: 5), 999, 83),
      (const Yearly(month: 3, day: 5, every: 2), 500, 42),
    ]) {
      test('$recurrence', () {
        final price = Money(999, eur);
        expect(overYear(price, recurrence), Money(year, eur));
        expect(overMonth(price, recurrence), Money(month, eur));
      });
    }
  });
}
