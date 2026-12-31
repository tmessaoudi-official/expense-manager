import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

/// A Tuesday. The week began on Monday 21.
final _today = Day(2026, 12, 22);
final _monday = Day(2026, 12, 21);

Candidate _of(
  String target, {
  SuggestionKind kind = .price,
  Currency? pocket,
  int? impact,
  Day? urgentOn,
  bool isHistory = false,
}) => Candidate(
  kind: kind,
  target: target,
  pocket: pocket ?? _eur,
  impact: impact == null ? null : Money(impact, pocket ?? _eur),
  urgentOn: urgentOn,
  isHistory: isHistory,
);

KeptSuggestion _kept(
  String id,
  Candidate of, {
  Day? shownOn,
  SuggestionState state = .shown,
  Day? decidedOn,
  Day? until,
  bool wasUrgent = false,
  bool isForgiven = false,
}) => KeptSuggestion(
  id: id,
  key: of.key,
  kind: of.kind,
  impact: of.impact,
  shownOn: shownOn ?? _today,
  wasUrgent: wasUrgent,
  state: state,
  decidedOn: decidedOn,
  until: until,
  isForgiven: isForgiven,
);

Suggestions _suggest(
  List<Candidate> candidates, {
  List<KeptSuggestion> kept = const [],
  Day? today,
  Day? weekStart,
  Set<SuggestionKind> off = const {},
}) => suggest(
  candidates,
  kept: kept,
  today: today ?? _today,
  weekStart: weekStart ?? _monday,
  off: off,
);

List<String> _shown(Suggestions all) => [
  for (final one in all.shown) one.of.target,
];

void main() {
  final five = [
    for (final (at, name) in ['a', 'b', 'c', 'd', 'e'].indexed)
      _of(name, impact: 9000 - at * 1000),
  ];

  test('three a week, the others wait for the next one (eng_018_v_1)', () {
    final first = _suggest(five);
    expect(_shown(first), ['a', 'b', 'c']);
    expect(first.toKeep.map((one) => one.target), ['a', 'b', 'c']);

    final kept = [
      for (final one in first.toKeep) _kept(one.target, one, shownOn: _today),
    ];
    // Later in the same week: nothing new.
    final later = _suggest(five, kept: kept, today: Day(2026, 12, 27));
    expect(_shown(later), ['a', 'b', 'c']);
    expect(later.toKeep, isEmpty);

    final next = _suggest(
      five,
      kept: kept,
      today: Day(2026, 12, 28),
      weekStart: Day(2026, 12, 28),
    );
    expect(_shown(next), ['a', 'b', 'c', 'd', 'e']);
    expect(next.toKeep.map((one) => one.target), ['d', 'e']);
  });

  test('one that was answered this week keeps its place in the three', () {
    final all = _suggest(
      five,
      kept: [_kept('1', five.first, state: .dismissed, decidedOn: _today)],
    );
    expect(_shown(all), ['b', 'c']);
  });

  test(
    'one with a near date is not counted, and comes first (eng_018_v_2)',
    () {
      final trial = _of('t', kind: .trial, urgentOn: Day(2026, 12, 24));
      final all = _suggest([...five, trial]);
      expect(_shown(all), ['t', 'a', 'b', 'c']);
      expect(all.toKeep, hasLength(4));

      // Kept as urgent, it takes no place of the week afterwards either.
      final again = _suggest(
        [...five, trial],
        kept: [_kept('t', trial, wasUrgent: true)],
      );
      expect(_shown(again), ['t', 'a', 'b', 'c']);
    },
  );

  test('near is seven days, today included, and never a day that is over', () {
    for (final (day, isNear) in [
      (Day(2026, 12, 21), false),
      (Day(2026, 12, 22), true),
      (Day(2026, 12, 29), true),
      (Day(2026, 12, 30), false),
    ]) {
      final all = _suggest([
        ...five.take(3),
        _of('t', kind: .trial, urgentOn: day),
      ]);
      expect(_shown(all).first == 't', isNear, reason: '$day');
      expect(_shown(all), hasLength(isNear ? 4 : 3), reason: '$day');
    }
  });

  test('the nearest date comes first, and only one for each target', () {
    final all = _suggest([
      _of('x', kind: .cancelBy, urgentOn: Day(2026, 12, 28)),
      _of('y', kind: .trial, urgentOn: Day(2026, 12, 23)),
      _of('x', kind: .trial, urgentOn: Day(2026, 12, 25)),
    ]);
    expect(_shown(all), ['y', 'x']);
    expect(all.shown.last.of.kind, SuggestionKind.trial);
  });

  test('a dismissed one is quiet, until its amount moves (eng_018_v_3)', () {
    final before = _of('s', impact: 1200);
    final kept = [_kept('1', before, state: .dismissed, decidedOn: _today)];
    Suggestions at(int impact, Day day) => _suggest(
      [_of('s', impact: impact)],
      kept: kept,
      today: day,
      weekStart: day,
    );
    final nextMonth = Day(2027, 1, 22);
    expect(at(1200, nextMonth).shown, isEmpty);
    expect(at(1439, nextMonth).shown, isEmpty);
    expect(at(1440, nextMonth).shown, hasLength(1));
    expect(at(960, nextMonth).shown, hasLength(1));
    expect(at(961, nextMonth).shown, isEmpty);
    // 90 days are over.
    expect(at(1200, _today.addDays(89)).shown, isEmpty);
    expect(at(1200, _today.addDays(90)).shown, hasLength(1));
  });

  test('one that was accepted is not said again at once either', () {
    final one = _of('s', impact: 1200);
    final kept = [_kept('1', one, state: .accepted, decidedOn: _today)];
    expect(
      _suggest([one], kept: kept, today: _today.addDays(9)).shown,
      isEmpty,
    );
  });

  group('three dismissals in a row', () {
    KeptSuggestion no(String id, Day day, {bool isForgiven = false}) => _kept(
      id,
      _of(id),
      state: .dismissed,
      shownOn: day,
      decidedOn: day,
      isForgiven: isForgiven,
    );
    final kept = [
      no('1', Day(2026, 10, 1)),
      no('2', Day(2026, 11, 1)),
      no('3', Day(2026, 12, 1)),
    ];

    test('mute the kind for 90 days (eng_018_v_4)', () {
      final all = _suggest([_of('n')], kept: kept);
      expect(all.shown, isEmpty);
      expect(all.toKeep, isEmpty);
      expect(all.muted, {SuggestionKind.price: Day(2027, 3, 1)});

      final other = _suggest([_of('n', kind: .yearly)], kept: kept);
      expect(_shown(other), ['n']);

      final after = _suggest(
        [_of('n')],
        kept: kept,
        today: Day(2027, 3, 1),
        weekStart: Day(2027, 3, 1),
      );
      expect(_shown(after), ['n']);
      expect(after.muted, isEmpty);
    });

    test('begin again after a mute', () {
      final all = _suggest(
        [_of('n')],
        kept: [...kept, no('4', Day(2027, 3, 2))],
        today: Day(2027, 3, 9),
        weekStart: Day(2027, 3, 8),
      );
      expect(_shown(all), ['n']);
    });

    test('an acceptance between them begins again', () {
      final all = _suggest(
        [_of('n')],
        kept: [
          kept.first,
          _kept(
            'yes',
            _of('yes'),
            state: .accepted,
            shownOn: Day(2026, 10, 9),
            decidedOn: Day(2026, 10, 9),
          ),
          ...kept.skip(1),
        ],
      );
      expect(_shown(all), ['n']);
    });

    test('those the user took back do not count', () {
      final all = _suggest(
        [_of('n')],
        kept: [
          for (final one in ['1', '2', '3'])
            no(one, Day(2026, 12, 1), isForgiven: true),
        ],
      );
      expect(_shown(all), ['n']);
      expect(all.muted, isEmpty);
    });
  });

  test('one that holds no more is over, in silence (eng_018_v_5)', () {
    final gone = _of('gone', kind: .cancelBy);
    final all = _suggest(
      const [],
      kept: [
        _kept('1', gone),
        _kept('2', _of('later'), state: .snoozed, until: Day(2027, 1, 5)),
        _kept('3', _of('no'), state: .dismissed, decidedOn: _today),
      ],
    );
    expect(all.shown, isEmpty);
    expect(all.over, ['1', '2']);
  });

  test('it takes a new place when it holds again', () {
    final one = _of('s');
    final all = _suggest([one], kept: [_kept('1', one, state: .expired)]);
    expect(all.toKeep, [one]);
  });

  test('the currencies take turns, the largest first (eng_018_v_6)', () {
    final all = _suggest([
      _of('small', impact: 4000),
      _of('dinar', pocket: _tnd, impact: 90000),
      _of('large', impact: 12000),
    ]);
    expect(_shown(all), ['large', 'dinar', 'small']);
  });

  test('one without an amount comes after those of its currency', () {
    final all = _suggest([_of('none'), _of('some', impact: 1)]);
    expect(_shown(all), ['some', 'none']);
  });

  test('history alone proposes nothing (eng_018_v_7)', () {
    final all = _suggest([
      _of('old', kind: .doubled, isHistory: true),
      _of('new', kind: .doubled),
    ]);
    expect(_shown(all), ['new']);
    expect(all.toKeep, hasLength(1));
  });

  test('one put off comes back on its day, and takes no place of the week', () {
    final one = _of('s', kind: .awaited);
    final kept = [
      _kept(
        '1',
        one,
        shownOn: Day(2026, 12, 8),
        state: .snoozed,
        until: _today,
      ),
    ];
    expect(
      _suggest([one], kept: kept, today: _today.addDays(-1)).shown,
      isEmpty,
    );
    final all = _suggest([one, ...five], kept: kept);
    expect(_shown(all), ['a', 'b', 'c', 's']);
    expect(all.shown.last.id, '1');
    expect(all.toKeep, hasLength(3));
  });

  test('a kind that is off says nothing, not even what it showed', () {
    final one = _of('s');
    final all = _suggest([one], kept: [_kept('1', one)], off: {.price});
    expect(all.shown, isEmpty);
    expect(all.toKeep, isEmpty);
    // It would be there again if it was switched on.
    expect(all.over, isEmpty);
  });

  test('a kind that is quiet leaves its open ones where they are, though '
      'nobody looks for them', () {
    final kept = [
      _kept('1', _of('a')),
      _kept('2', _of('b'), state: .snoozed, until: Day(2026, 12, 30)),
    ];
    expect(_suggest([], kept: kept).over, ['1', '2']);
    expect(_suggest([], kept: kept, off: {SuggestionKind.price}).over, isEmpty);
    final refused = [
      for (final name in ['x', 'y', 'z'])
        _kept(name, _of(name), state: .dismissed, decidedOn: _today),
    ];
    expect(_suggest([], kept: [...refused, ...kept]).over, isEmpty);
  });

  test('what was answered of a kind is known for 90 days', () {
    final kept = [
      _kept('1', _of('a'), state: .dismissed, decidedOn: _today),
      _kept('2', _of('b'), state: .accepted, decidedOn: _today),
      _kept('3', _of('c')),
      _kept(
        '4',
        _of('d', kind: .trial),
        state: .accepted,
        decidedOn: _today,
      ),
    ];
    Set<String> on(Day day) => answeredOf(.price, kept, today: day);
    expect(on(_today.addDays(89)), {'a', 'b'});
    expect(on(_today.addDays(90)), isEmpty);
  });
}
