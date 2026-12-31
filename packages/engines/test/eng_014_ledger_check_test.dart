import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// ENG-014: what is wrong with a ledger, and in which entries.
void main() {
  const accounts = [
    (id: 'bank', currency: 'EUR'),
    (id: 'wallet', currency: 'EUR'),
    (id: 'tunis', currency: 'TND'),
  ];

  CheckedEntry entry(
    String id,
    int amount, {
    String account = 'bank',
    String currency = 'EUR',
    List<int>? parts,
    String? peer,
    String? rest,
    bool isDeleted = false,
    String? original,
    FxStatus status = FxStatus.none,
    bool hasRate = false,
  }) => (
    id: id,
    accountId: account,
    currency: currency,
    amount: amount,
    parts: parts ?? [if (peer == null) amount],
    peerId: peer,
    restOfId: rest,
    isDeleted: isDeleted,
    originalCurrency: original,
    status: status,
    hasRate: hasRate,
  );

  /// Each breach as "invariant entry entry".
  List<String> of(
    List<CheckedEntry> entries, {
    List<CheckedAccount> held = accounts,
    List<CheckedConversion> conversions = const [],
  }) => [
    for (final breach in checkLedger(
      accounts: held,
      entries: entries,
      conversions: conversions,
    ))
      [breach.broken.number, ...breach.entries, ?breach.accountId].join(' '),
  ];

  group('the parts of an entry', () {
    // An expense of 30,00 with parts of 20,00 and 9,00.
    test('eng_014_v_1', () {
      expect(
        of([
          entry('shop', -3000, parts: [-2000, -900]),
        ]),
        ['1 shop'],
      );
    });

    test('add up to it', () {
      expect(
        of([
          entry('shop', -3000, parts: [-2000, -1000]),
        ]),
        isEmpty,
      );
      expect(of([entry('shop', -3000, parts: [])]), ['1 shop']);
    });

    test('are not looked at in a transfer, nor once it is deleted', () {
      final pair = [
        entry('out', -1000, peer: 'in'),
        entry('in', 1000, account: 'wallet', peer: 'out'),
      ];
      expect(of(pair), isEmpty);
      expect(
        of([
          entry('gone', -3000, parts: [1], isDeleted: true),
        ]),
        isEmpty,
      );
    });
  });

  group('a transfer', () {
    // A leg whose other leg is deleted.
    test('eng_014_v_2', () {
      expect(
        of([
          entry('out', -1000, peer: 'in'),
          entry('in', 1000, account: 'wallet', peer: 'out', isDeleted: true),
        ]),
        ['3 out in'],
      );
    });

    test('is told once, whichever leg is read first', () {
      final out = entry('out', -1000, peer: 'in');
      final back = entry('in', -1000, account: 'wallet', peer: 'out');
      expect(of([out, back]), ['3 out in']);
      expect(of([back, out]), ['3 in out']);
    });

    test('has two legs that know each other', () {
      expect(of([entry('out', -1000, peer: 'nobody')]), ['3 out']);
      expect(
        of([
          entry('out', -1000, peer: 'in'),
          entry('in', 1000, account: 'wallet', peer: 'other'),
          entry('other', -1000, peer: 'in'),
        ]),
        // The two that know each other are right; the third is not.
        ['3 out in'],
      );
      expect(
        of([
          entry('out', -1000, peer: 'in'),
          entry('in', 1000, account: 'wallet'),
        ]),
        ['3 out in'],
      );
    });

    test('is told once when a conversion is left with it', () {
      expect(
        of(
          [
            entry('out', -1000, peer: 'in', isDeleted: true),
            entry('in', 1000, account: 'wallet', peer: 'out'),
          ],
          conversions: const [(outId: 'out', intoId: 'in')],
        ),
        ['3 in out'],
      );
    });

    test('that covers a part of a purchase names it, and is less', () {
      List<CheckedEntry> covered({
        String? first = 'shop',
        String? second = 'shop',
        int whole = -3200,
        String account = 'wallet',
        bool isDeleted = false,
      }) => [
        entry('shop', whole, account: account, isDeleted: isDeleted),
        entry('out', -700, peer: 'in', rest: first),
        entry('in', 700, account: 'wallet', peer: 'out', rest: second),
      ];
      expect(of(covered()), isEmpty);
      for (final wrong in [
        covered(isDeleted: true),
        covered(second: null),
        covered(first: 'nobody', second: 'nobody'),
        covered(account: 'bank'),
        covered(whole: -700),
        covered(whole: 3200),
      ]) {
        expect(of(wrong), ['3 out in']);
      }
    });

    test('of nothing is none', () {
      expect(
        of([
          entry('out', 0, peer: 'in'),
          entry('in', 1000, account: 'wallet', peer: 'out'),
        ]),
        ['3 out in'],
      );
    });

    test('has one conversion when the currencies differ, else none', () {
      final out = entry('out', -10000, peer: 'in');
      final into = entry(
        'in',
        335000,
        account: 'tunis',
        currency: 'TND',
        peer: 'out',
      );
      const one = (outId: 'out', intoId: 'in');
      expect(of([out, into], conversions: [one]), isEmpty);
      expect(of([out, into]), ['3 out in']);
      expect(of([out, into], conversions: [one, one]), ['3 out in']);
      expect(
        of(
          [out, entry('in', 10000, account: 'wallet', peer: 'out')],
          conversions: [one],
        ),
        ['3 out in'],
      );
    });

    test('has a conversion that goes the same way, between its own legs', () {
      final legs = [
        entry('out', -10000, peer: 'in'),
        entry('in', 335000, account: 'tunis', currency: 'TND', peer: 'out'),
      ];
      expect(of(legs, conversions: const [(outId: 'in', intoId: 'out')]), [
        '3 out in',
      ]);
      expect(
        of(
          [...legs, entry('shop', -500)],
          conversions: const [(outId: 'out', intoId: 'shop')],
        ),
        ['3 out in'],
      );
    });

    test('is what a conversion is about', () {
      const one = (outId: 'shop', intoId: 'gone');
      expect(
        of(
          [entry('shop', -500), entry('gone', 500, isDeleted: true)],
          conversions: [one],
        ),
        ['3 shop gone'],
      );
    });
  });

  test('an entry is in the currency of its account', () {
    expect(of([entry('shop', -500, currency: 'TND')]), ['2 shop']);
    expect(of([entry('shop', -500, account: 'nowhere')]), ['2 shop']);
  });

  group('a purchase abroad', () {
    test('counts for nothing until there is a rate', () {
      const waits = FxStatus.unconverted;
      expect(of([entry('hotel', 0, original: 'TND', status: waits)]), isEmpty);
      expect(of([entry('hotel', -500, original: 'TND', status: waits)]), [
        '6 hotel',
      ]);
      expect(
        of([
          entry('hotel', 0, parts: [5, -5], original: 'TND', status: waits),
        ]),
        ['6 hotel'],
      );
      // Nothing would be shared out once the rate is there.
      expect(
        of([entry('hotel', 0, parts: [], original: 'TND', status: waits)]),
        ['6 hotel'],
      );
      // Divided before its day changed to one without a rate.
      expect(
        of([
          entry('hotel', 0, parts: [0, 0], original: 'TND', status: waits),
        ]),
        isEmpty,
      );
    });

    test('is an estimate because of a rate', () {
      const guess = FxStatus.estimated;
      expect(
        of([
          entry('hotel', -500, original: 'TND', status: guess, hasRate: true),
        ]),
        isEmpty,
      );
      expect(of([entry('hotel', -500, original: 'TND', status: guess)]), [
        '6 hotel',
      ]);
    });
  });

  test('gold is nowhere', () {
    expect(of([], held: const [(id: 'vault', currency: 'XAU')]), ['7 vault']);
    expect(
      of([entry('hotel', 0, original: 'XAU', status: FxStatus.unconverted)]),
      ['7 hotel'],
    );
    // The account says it, and its entries need not repeat it.
    expect(
      of(
        [entry('shop', -500, account: 'vault', currency: 'XAU')],
        held: const [(id: 'vault', currency: 'XAU')],
      ),
      ['7 vault'],
    );
  });

  // A ledger in which nothing is wrong.
  test('eng_014_v_3', () {
    expect(of([]), isEmpty);
    expect(
      of(
        [
          entry('shop', -3000, parts: [-1800, -1200]),
          entry('pay', 200000),
          entry('out', -10000, peer: 'in'),
          entry('in', 335000, account: 'tunis', currency: 'TND', peer: 'out'),
          entry('old', -5, parts: [9], isDeleted: true),
          entry('hotel', 0, original: 'TND', status: FxStatus.unconverted),
        ],
        conversions: const [(outId: 'out', intoId: 'in')],
      ),
      isEmpty,
    );
  });

  test('what is wrong comes in the order of the invariants', () {
    expect(
      of([
        entry('b', -500, currency: 'TND'),
        entry('a', -3000, parts: [-1]),
      ]),
      ['1 a', '2 b'],
    );
  });
}
