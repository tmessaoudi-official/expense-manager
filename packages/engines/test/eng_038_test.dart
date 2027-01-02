import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');

const Month _march = Month(2027, 3);
const Month _april = Month(2027, 4);

const _names = {'lea': 'Lea', 'sami': 'Sami', 'elie': 'Élie'};

Money _e(int minor) => Money(minor, _eur);

int _made = 0;

/// An expense, or a refund above zero, of parts that each have a name or none.
MonthEntry _entry(
  List<(int, String?)> parts, {
  String? id,
  Day? day,
  CategoryKind? kind = CategoryKind.expense,
  bool isKnown = true,
  Repayments? repaid,
  List<Day> backOn = const [],
}) => MonthEntry(
  id: id ?? 'e${_made++}',
  day: day ?? Day(2027, 3, 10),
  currency: _eur,
  parts: [
    for (final (minor, person) in parts)
      (
        amount: _e(minor),
        kind: kind,
        categoryId: 'food',
        personId: person,
        original: null,
      ),
  ],
  isKnown: isKnown,
  repaid: repaid,
  backOn: backOn,
);

MonthResult? _of(List<MonthEntry> entries, [Month month = _march]) =>
    monthResults(
      entries,
      const [],
      from: Day(2027, 1, 1),
      until: Day(2027, 12, 31),
    )[(month, 'EUR')];

/// Each name with its sum, in their order. The last one has no name.
List<(String?, int)> _sums(
  MonthResult? result, [
  Map<String, String> names = const {'lea': 'Lea', 'sami': 'Sami'},
]) => [
  for (final (:personId, :paid) in paidFor(result, names, _eur))
    (names[personId], paid.minor),
];

void main() {
  test('eng_038_v_1', () {
    final result = _of([
      _entry([(-4000, 'lea')]),
      _entry([(-6000, null)]),
    ]);
    expect(_sums(result, {'lea': 'Lea'}), [('Lea', 4000), (null, 6000)]);
    expect(result!.all.moneyOut, _e(10000));
  });

  test('eng_038_v_2', () {
    final result = _of([
      _entry([(-1800, 'lea'), (-1200, 'sami')]),
    ]);
    expect(_sums(result), [('Lea', 1800), ('Sami', 1200), (null, 0)]);
  });

  test('eng_038_v_3', () {
    final entries = [
      _entry(
        [(-5000, 'lea')],
        repaid: (
          sum: CameBack.of(_e(5000), [
            (value: Converted(_e(2000), null), isEstimated: false),
          ]),
          last: (id: 'back', day: Day(2027, 4, 2)),
          withoutRate: const [],
        ),
        backOn: [Day(2027, 4, 2)],
      ),
    ];
    expect(_sums(_of(entries), {'lea': 'Lea'}), [('Lea', 3000), (null, 0)]);
    expect(_sums(_of(entries, _april), {'lea': 'Lea'}), [
      ('Lea', 0),
      (null, 0),
    ]);
  });

  test('eng_038_v_4', () {
    final result = _of([
      _entry([(-4000, 'lea')]),
      _entry([(1000, null)]),
    ]);
    expect(_sums(result, {'lea': 'Lea'}), [('Lea', 4000), (null, -1000)]);
    expect(result!.all.moneyOut, _e(3000));
  });

  test('the largest is the first, then by name whatever its accents', () {
    final result = _of([
      _entry([(-500, 'sami'), (-900, 'lea')]),
    ]);
    expect(_sums(result, _names), [
      ('Lea', 900),
      ('Sami', 500),
      ('Élie', 0),
      (null, 0),
    ]);
    expect(_sums(null, _names), [
      ('Élie', 0),
      ('Lea', 0),
      ('Sami', 0),
      (null, 0),
    ]);
  });

  test('what is no money out has no name', () {
    final result = _of([
      _entry([(-4000, 'lea')], kind: CategoryKind.transfer),
      _entry([(9000, null)], kind: CategoryKind.income),
      _entry([(0, 'lea')], id: 'waits', isKnown: false),
    ]);
    expect(_sums(result, {'lea': 'Lea'}), [('Lea', 0), (null, 0)]);
    expect(result!.unknownIds, {'waits'});
  });

  test('the entries behind a name are its own', () {
    final result = _of([
      _entry([(-1800, 'lea'), (-1200, 'sami')], id: 'both'),
      _entry([(-700, 'sami'), (-300, null)], id: 'half'),
      _entry([(-100, null)], id: 'none'),
    ])!;
    Set<String> behind(String? person) => result.behind(
      MonthFigure(
        month: _march,
        until: _march.last,
        currency: _eur,
        side: MonthSide.paidFor,
        personId: person,
      ),
    );
    expect(behind('lea'), {'both'});
    expect(behind('sami'), {'both', 'half'});
    expect(behind(null), {'half', 'none'});
    expect(behind('elie'), isEmpty);
  });

  test('a share of a purchase keeps its names', () {
    final one = _entry([(-1800, 'lea'), (-1200, 'sami')]).reduced(_e(-1000));
    expect(_sums(_of([one])), [('Lea', 600), ('Sami', 400), (null, 0)]);
  });

  test('the names of a month add up to its money out', () {
    final result = _of([
      for (var at = 1; at < 40; at++)
        _entry([
          (-at * 37, const ['lea', 'sami', null][at % 3]),
          (at.isEven ? -at * 11 : at * 5, at.isEven ? 'elie' : null),
        ]),
    ])!;
    final sums = [for (final one in paidFor(result, _names, _eur)) one.paid];
    expect(Money.sum(sums, _eur), result.all.moneyOut);
  });
}
