import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// What was proposed, what the user answered and what came of it (`ENG-018`,
/// `ENG-019`).
late StoreDatabase _db;
late Store _store;
late String _bank;
int _minute = 0;

final Currency _eur = Currency.of('EUR');

Money _euros(int minor) => Money(minor, _eur);

Change _change([Day? on]) {
  final change = changeAt(++_minute);
  return Change(at: change.at, today: on ?? today, newId: change.newId);
}

Candidate _of(
  SuggestionKind kind,
  String target, {
  int? impact,
  Day? urgentOn,
}) => Candidate(
  kind: kind,
  target: target,
  pocket: _eur,
  impact: impact == null ? null : _euros(impact),
  urgentOn: urgentOn,
);

Future<List<KeptSuggestion>> _kept() => _store.suggestions.watch().first;

/// All that is kept, in the order the user answered.
Future<List<String>> _told() async => [
  for (final one in await _kept())
    [
      one.key,
      one.state.name,
      ?one.impact?.minor,
      ?one.decidedOn,
      if (one.until case final until?) 'until $until',
      if (one.wasUrgent) 'urgent',
      if (one.isForgiven) 'forgiven',
    ].join(' '),
];

Future<void> _settle({
  List<Candidate> shown = const [],
  List<String> over = const [],
}) => _store.suggestions.settle(shown: shown, over: over, change: _change());

Future<String> _pay(
  Day day,
  int minor, {
  bool isExpectedBack = false,
  Day? writtenOn,
}) async {
  final amount = _euros(minor);
  return (await _store.entries.save([
    Payment(
      accountId: _bank,
      day: day,
      amount: amount,
      splits: [Split(amount: amount)],
      payee: 'Musique',
      isExpectedBack: isExpectedBack,
    ),
  ], _change(writtenOn))).single;
}

Future<String> _subscribe(Day first, {int price = 1349}) async =>
    (await _store.series.create(
      (
        kind: SeriesKind.subscription,
        name: null,
        categoryId: null,
        isAutopay: true,
        noticeDays: null,
        commitmentEndsOn: null,
        plannedEndOn: null,
        isReminderOn: false,
        leadDays: 3,
        isCountedOn: true,
        isEstimateCounted: true,
        isUseAsked: true,
      ),
      (
        first: first,
        recurrence: Monthly(day: first.day),
        price: _euros(price),
        accountId: _bank,
        toAccountId: null,
        payee: 'Musique',
        isAmountVariable: false,
        careful: null,
        isChargeUnknown: false,
        trial: null,
      ),
      _change(),
    )).id;

Future<List<String>> _savings([Day? on]) async => [
  for (final one in await _store.suggestions.watchSavings(on ?? today).first)
    [
      one.kind.name,
      one.proof.state.name,
      '${one.proof.realised.minor} of ${one.proof.baseline.minor}',
      if (one.estimate case final it?) 'about ${it.minor}',
    ].join(' '),
];

void main() {
  setUp(() async {
    _db = StoreDatabase(memory());
    _store = Store(_db);
    addTearDown(_store.close);
    _minute = 0;
    await _store.identity.createOwner(owner, _change());
    _bank = await _store.accounts.save(
      Account(
        name: 'Banque',
        type: AccountType.current,
        country: 'FR',
        opening: _euros(100000),
        openingDay: Day(2025, 1, 1),
      ),
      _change(),
    );
  });

  test('what is shown is kept once, whoever says it twice', () async {
    final trial = _of(.trial, 's1', impact: 12000, urgentOn: today.addDays(2));
    await _settle(shown: [trial]);
    await _settle(shown: [trial, _of(.awaited, 'p1')]);
    expect(await _told(), [
      'SUG-001|s1 shown 12000 urgent',
      'SUG-007|p1 shown',
    ]);
  });

  test('what holds no more is over, and what was answered stays', () async {
    final (one, other) = (_of(.price, 's1', impact: 600), _of(.trial, 's2'));
    await _settle(shown: [one, other]);
    await _store.suggestions.answer(one, .dismissed, _change());
    await _settle(over: [for (final kept in await _kept()) kept.id]);
    expect(await _told(), [
      'SUG-001|s2 expired 2026-12-22',
      'SUG-003|s1 dismissed 600 2026-12-22',
    ]);
    // It holds again: it is a new one.
    await _settle(shown: [other]);
    expect(await _told(), contains('SUG-001|s2 shown'));
    expect(await _kept(), hasLength(3));
  });

  test('an answer keeps what it was worth then, and is taken back', () async {
    await _settle(shown: [_of(.price, 's1', impact: 600)]);
    final before = await _told();
    final undo = await _store.suggestions.answer(
      _of(.price, 's1', impact: 900),
      .accepted,
      _change(),
    );
    expect(await _told(), ['SUG-003|s1 accepted 900 2026-12-22']);
    await _store.suggestions.undo(undo, _change());
    expect(await _told(), before);
  });

  test('one that was never shown can be answered', () async {
    final undo = await _store.suggestions.answer(
      _of(.awaited, 'p1'),
      .snoozed,
      _change(),
      until: today.addDays(14),
    );
    expect(await _told(), ['SUG-007|p1 snoozed 2026-12-22 until 2027-01-05']);
    await _store.suggestions.undo(undo, _change());
    expect(await _told(), ['SUG-007|p1 shown']);
  });

  test('a snoozed one is answered in its own row', () async {
    final one = _of(.awaited, 'p1');
    await _store.suggestions.answer(
      one,
      .snoozed,
      _change(),
      until: today.addDays(14),
    );
    final undo = await _store.suggestions.answer(one, .accepted, _change());
    expect(await _told(), ['SUG-007|p1 accepted 2026-12-22']);
    await _store.suggestions.undo(undo, _change());
    expect(await _told(), ['SUG-007|p1 snoozed 2026-12-22 until 2027-01-05']);
  });

  test('only a day puts one off', () async {
    expect(
      () => _store.suggestions.answer(_of(.price, 's'), .snoozed, _change()),
      throwsArgumentError,
    );
    expect(
      () => _store.suggestions.answer(
        _of(.price, 's'),
        .dismissed,
        _change(),
        until: today,
      ),
      throwsArgumentError,
    );
    expect(await _kept(), isEmpty);
  });

  test('the answers come in their own order, within one day too', () async {
    await _settle(shown: [_of(.price, 'a'), _of(.price, 'b')]);
    await _store.suggestions.answer(_of(.price, 'b'), .dismissed, _change());
    await _store.suggestions.answer(_of(.price, 'a'), .accepted, _change());
    expect(
      [for (final one in await _kept()) one.key],
      ['SUG-003|b', 'SUG-003|a'],
    );
  });

  test('a kind is wanted again, and that is taken back', () async {
    for (final target in ['a', 'b', 'c']) {
      await _store.suggestions.answer(
        _of(.price, target),
        .dismissed,
        _change(),
      );
    }
    await _store.suggestions.answer(_of(.trial, 'a'), .dismissed, _change());
    Future<Map<SuggestionKind, Day>> muted() async => suggest(
      const [],
      kept: await _kept(),
      today: today,
      weekStart: today,
    ).muted;
    expect(await muted(), {SuggestionKind.price: today.addDays(90)});
    final ids = await _store.suggestions.forgive(.price, _change());
    expect(ids, hasLength(3));
    expect(await muted(), isEmpty);
    expect(
      (await _told()).where((one) => one.endsWith('forgiven')),
      hasLength(3),
    );
    await _store.suggestions.resent(ids, _change());
    expect(await muted(), hasLength(1));
  });

  test('a kind of a later version is left alone', () async {
    await _settle(shown: [_of(.price, 'a')]);
    await _db.customStatement(
      "UPDATE suggestion SET suggestion_type = 'SUG-099'",
    );
    expect(await _kept(), isEmpty);
    await _settle(shown: [_of(.price, 'a')]);
    expect(await _told(), ['SUG-003|a shown']);
  });

  test('an answer is work to keep, and what was only shown is not', () async {
    var since = _change().at;
    Future<bool> isChanged() =>
        _store.backup.changedSince(since, now: _change().at);
    final (one, other) = (_of(.price, 'a'), _of(.price, 'b'));
    await _settle(shown: [one, other]);
    await _settle(over: [(await _kept()).last.id]);
    expect(await isChanged(), isFalse);
    final undo = await _store.suggestions.answer(one, .dismissed, _change());
    expect(await isChanged(), isTrue);
    // A backup of now has the answer: to take it back is a change.
    since = _change().at;
    expect(await isChanged(), isFalse);
    await _store.suggestions.undo(undo, _change());
    expect(await isChanged(), isTrue);
    since = _change().at;
    // Never shown before.
    await _store.suggestions.answer(_of(.trial, 'c'), .accepted, _change());
    expect(await isChanged(), isTrue);
  });

  group('what the user did to pay less', () {
    test('an end is confirmed when nothing was charged since', () async {
      final id = await _subscribe(Day(2026, 8, 5));
      for (final month in [8, 9]) {
        await _pay(Day(2026, month, 5), -1349);
      }
      final one = _of(.cancelBy, id, impact: 16188);
      await _store.series.end(id, Day(2026, 9, 10), _change());
      expect(await _savings(Day(2026, 10, 1)), ['ended pending 0 of 1349']);
      expect(await _savings(), ['ended verified 4047 of 1349']);
      await _store.suggestions.answer(one, .accepted, _change());
      expect(await _savings(), ['ended verified 4047 of 1349 about 16188']);
      // The estimate of a price is none of an end.
      await _store.suggestions.answer(
        _of(.price, id, impact: 240),
        .accepted,
        _change(),
      );
      expect(await _savings(), ['ended verified 4047 of 1349 about 16188']);
      await _pay(Day(2026, 12, 5), -1349);
      expect(await _savings(), ['ended reversed 2698 of 1349 about 16188']);
    });

    test('what pays another contract with the same company is no charge of '
        'the one that ended', () async {
      final ended = await _subscribe(Day(2026, 8, 5));
      await _pay(Day(2026, 8, 5), -1349);
      await _pay(Day(2026, 9, 5), -1349);
      await _subscribe(Day(2026, 8, 20), price: 1399);
      for (final month in [8, 9, 10, 11]) {
        await _pay(Day(2026, month, 20), -1399);
      }
      await _store.series.end(ended, Day(2026, 9, 10), _change());
      expect(await _savings(), ['ended verified 4047 of 1349']);
    });

    test('a contract taken again with the same company is a charge of the one '
        'that ended', () async {
      final ended = await _subscribe(Day(2026, 8, 5));
      await _pay(Day(2026, 8, 5), -1349);
      await _pay(Day(2026, 9, 5), -1349);
      await _store.series.end(ended, Day(2026, 9, 10), _change());
      await _subscribe(Day(2026, 11, 8));
      await _pay(Day(2026, 11, 8), -1349);
      expect(await _savings(), ['ended reversed 1349 of 1349']);
    });

    test('one taken again on the day the other ended is one too', () async {
      final ended = await _subscribe(Day(2026, 8, 5));
      await _pay(Day(2026, 8, 5), -1349);
      await _store.series.end(ended, Day(2026, 9, 1), _change());
      await _subscribe(Day(2026, 9, 1));
      await _pay(Day(2026, 9, 1), -1349);
      await _pay(Day(2026, 10, 1), -1349);
      expect(await _savings(), ['ended reversed 1349 of 1349']);
    });

    test('a lower price is told with what was paid since', () async {
      final id = await _subscribe(Day(2026, 9, 5));
      await _pay(Day(2026, 9, 5), -1349);
      await _pay(Day(2026, 10, 5), -1349);
      await _pay(Day(2026, 11, 5), -999);
      expect(await _savings(), isEmpty);
      await _store.series.keepPrice(id, _change());
      expect(await _savings(), ['price pending 0 of 350']);
      await _pay(Day(2026, 12, 5), -999);
      expect(await _savings(), ['price verified 350 of 350']);
    });

    test('money charged twice counts once it is back', () async {
      await _pay(Day(2026, 12, 1), -4200);
      final twice = await _pay(Day(2026, 12, 2), -4200, isExpectedBack: true);
      expect(await _savings(), isEmpty);
      await _store.suggestions.answer(
        _of(.doubled, twice, impact: 4200),
        .accepted,
        _change(),
      );
      expect(await _savings(), ['refund pending 0 of 4200 about 4200']);
      final back = await _pay(Day(2026, 12, 20), 4200);
      await _store.repayments.link(twice, back, _change());
      expect(await _savings(), ['refund verified 4200 of 4200 about 4200']);
      await _store.entries.delete(twice, _change());
      expect(await _savings(), isEmpty);
    });
  });

  test('what is owed says since when nothing came', () async {
    Future<String> lend(Day day, int minor) =>
        _pay(day, -minor, isExpectedBack: true, writtenOn: day);
    final first = await lend(Day(2026, 10, 1), 5000);
    final second = await lend(Day(2026, 10, 20), 900);
    // Written down weeks after: it is no news.
    await _pay(Day(2026, 10, 3), -700, isExpectedBack: true);
    await _pay(Day(2026, 10, 2), -900);
    final back = await _pay(Day(2026, 11, 30), 2000);
    await _store.repayments.link(first, back, _change());
    final open = await _store.repayments.watchOpen().first;
    expect(
      [for (final one in open) (one.purchase.id, one.since, one.sum!.missing)],
      [
        (second, Day(2026, 10, 20), _euros(900)),
        (first, Day(2026, 11, 30), _euros(3000)),
      ],
    );
    final rest = await _pay(Day(2026, 12, 1), 900);
    await _store.repayments.link(second, rest, _change());
    expect(await _store.repayments.watchOpen().first, hasLength(1));
  });
}
