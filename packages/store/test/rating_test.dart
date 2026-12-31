import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// What the user says of a purchase, and of how much a subscription is used
/// (`WTH-001`, `WTH-002`, `ENG-036`).
late Store _store;
late StoreDatabase _db;
late String _bank;
late Map<CategoryNature, String> _categories;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Day _from = Day(2026, 12, 14);
final Day _to = Day(2026, 12, 20);
final Day _asked = Day(2026, 12, 21);

Money _euros(int minor) => Money(minor, _eur);

Change _change([Day? on]) {
  final change = changeAt(++_minute);
  return Change(at: change.at, today: on ?? today, newId: change.newId);
}

Split _part(int minor, CategoryNature? nature) =>
    Split(amount: _euros(minor), categoryId: _categories[nature]);

Future<String> _pay(
  int minor, {
  Day? day,
  CategoryNature? nature = .discretionary,
  List<Split>? parts,
  Day? writtenOn,
  Day? expiresOn,
}) async => (await _store.entries.save([
  Payment(
    accountId: _bank,
    day: day ?? Day(2026, 12, 16),
    amount: _euros(minor),
    splits: parts ?? [_part(minor, nature)],
    payee: 'Magasin',
    expiresOn: expiresOn,
  ),
], _change(writtenOn))).single;

Future<List<Purchase>> _asking() =>
    _store.ratings.watchPurchases(_from, _to).first;

Future<List<String?>> _ids() async => [
  for (final one in await _asking()) one.payment.id,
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
    _categories = {
      for (final nature in CategoryNature.values)
        nature: await _store.categories.save(
          Category(
            name: nature.name,
            kind: .expense,
            nature: nature,
            colour: '#AA5500',
            icon: 'cart',
          ),
          _change(),
          language: 'fr',
        ),
    };
  });

  group('a purchase', () {
    test('can be asked about when all of it was a choice', () async {
      final whole = await _pay(-3000);
      await _pay(-3000, nature: .essential);
      await _pay(-3000, nature: .fixed);
      await _pay(-3000, nature: null);
      await _pay(
        -3000,
        parts: [
          _part(-2000, CategoryNature.discretionary),
          _part(-1000, CategoryNature.essential),
        ],
      );
      final inParts = await _pay(
        -3000,
        parts: [
          _part(-2000, CategoryNature.discretionary),
          _part(-1000, CategoryNature.discretionary),
        ],
      );
      expect(await _ids(), [whole, inParts]);
    });

    test('is one of the days asked about, both ends included', () async {
      await _pay(-3000, day: _from.addDays(-1));
      final first = await _pay(-3000, day: _from);
      final last = await _pay(-3000, day: _to);
      await _pay(-3000, day: _to.addDays(1));
      expect(await _ids(), [first, last]);
    });

    test('is no history, no income, and no money that expired', () async {
      await _pay(-3000, writtenOn: Day(2027, 1, 10));
      await _pay(3000);
      await _pay(-3000, expiresOn: Day(2026, 12, 15));
      expect(await _ids(), isEmpty);
    });

    test('is asked about by its parts of now, not of before', () async {
      final id = await _pay(-3000, nature: .essential);
      final was = await _store.entries.read(id);
      await _store.entries.save([
        Payment(
          id: id,
          accountId: _bank,
          day: was!.day,
          amount: _euros(-3000),
          splits: [_part(-3000, CategoryNature.discretionary)],
        ),
      ], _change());
      expect(await _ids(), [id]);
    });

    test('cost what did not come back', () async {
      final id = await _pay(-5000);
      final back = await _pay(2000, nature: null);
      await _store.repayments.link(id, back, _change());
      final one = (await _asking()).single;
      expect((one.payment.id, one.cost!.minor, one.judged), (id, 3000, null));
    });

    test('waits while nobody knows what came back is worth', () async {
      final id = await _pay(-5000);
      final back = (await _store.entries.save([
        Payment(
          accountId: _bank,
          day: Day(2026, 12, 17),
          amount: _euros(0),
          foreign: ForeignAmount(
            original: Money(1000, Currency.of('CHF')),
            status: FxStatus.unconverted,
          ),
          splits: [_part(0, null)],
          payee: 'Ami',
        ),
      ], _change())).single;
      final undo = await _store.ratings.judge(
        id,
        .okay,
        _change(),
        askedOn: _asked,
      );
      await _store.repayments.link(id, back, _change());
      // Its answer keeps its place, so that no other comes in it.
      expect(await _ids(), [id]);
      expect((await _asking()).single.cost, isNull);
      await _store.ratings.undo(undo, _change());
      expect(await _ids(), isEmpty);
    });

    test('keeps its answer when what it cost is not known any more', () async {
      final id = await _pay(-3000);
      await _store.ratings.judge(id, .okay, _change(), askedOn: _asked);
      expect((await _asking()).single.cost, _euros(3000));
      await _store.entries.save([
        Payment(
          id: id,
          accountId: _bank,
          day: Day(2026, 12, 16),
          amount: _euros(0),
          foreign: ForeignAmount(
            original: Money(-3000, Currency.of('CHF')),
            status: FxStatus.unconverted,
          ),
          splits: [_part(0, .discretionary)],
          payee: 'Magasin',
        ),
      ], _change());
      expect(await _ids(), [id]);
      expect((await _asking()).single.cost, isNull);
    });

    test('keeps the last answer, which an undo takes back', () async {
      final id = await _pay(-3000);
      final first = await _store.ratings.judge(
        id,
        .worthIt,
        _change(),
        askedOn: _asked,
      );
      expect((await _asking()).single.judged!.judgement, Judgement.worthIt);
      final second = await _store.ratings.judge(
        id,
        .regret,
        _change(),
        askedOn: _asked,
      );
      expect(
        (await _store.ratings.watchJudged(id).first)!.judgement,
        Judgement.regret,
      );
      await _store.ratings.undo(second, _change());
      expect(
        (await _store.ratings.watchJudged(id).first)!.judgement,
        Judgement.worthIt,
      );
      await _store.ratings.undo(first, _change());
      expect(await _store.ratings.watchJudged(id).first, isNull);
      // Said again after that: a new answer.
      await _store.ratings.judge(id, .okay, _change(), askedOn: _asked);
      expect((await _asking()).single.judged!.judgement, Judgement.okay);
    });

    test('that was passed has an answer that says nothing', () async {
      final id = await _pay(-3000);
      await _store.ratings.judge(id, null, _change(), askedOn: _asked);
      final said = (await _asking()).single.judged;
      expect(said, isNotNull);
      expect(said!.judgement, isNull);
    });
  });

  group('a subscription', () {
    const november = Month(2026, 11);
    const october = Month(2026, 10);

    test('has one answer a month', () async {
      final ratings = _store.ratings;
      await ratings.tellUse('s1', october, const .level(.never), _change());
      await ratings.tellUse('s1', november, const .level(.often), _change());
      final undo = await ratings.tellUse(
        's1',
        november,
        const .times(4),
        _change(),
      );
      await ratings.tellUse('s2', november, null, _change());
      expect(await ratings.watchUses().first, {
        's1': {
          october: (use: const Use.level(.never)),
          november: (use: const Use.times(4)),
        },
        's2': {november: (use: null)},
      });
      // The level is back, and the number is gone.
      await ratings.undo(undo, _change());
      expect(
        (await ratings.watchUses().first)['s1']![november]!.use,
        const Use.level(.often),
      );
    });

    test('was not used a negative number of times', () async {
      expect(
        () =>
            _store.ratings.tellUse('s1', november, const .times(-1), _change()),
        throwsArgumentError,
      );
      expect(await _store.ratings.watchUses().first, isEmpty);
    });

    test('is not asked about any more once the user says so', () async {
      final (:id, undo: _) = await _store.series.create(
        (
          kind: .subscription,
          name: 'Musique',
          categoryId: null,
          isAutopay: true,
          noticeDays: null,
          commitmentEndsOn: null,
          plannedEndOn: null,
          isReminderOn: true,
          leadDays: 3,
          isCountedOn: true,
          isEstimateCounted: true,
          isUseAsked: true,
        ),
        (
          first: Day(2026, 12, 28),
          recurrence: const Monthly(day: 28),
          price: _euros(1099),
          accountId: _bank,
          toAccountId: null,
          payee: 'Musique',
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        _change(),
      );
      Future<bool> isAsked() async =>
          (await _store.series.watch(today).first).single.facts.isUseAsked;
      expect(await isAsked(), isTrue);
      final undo = await _store.series.askUse(id, _change(), isOn: false);
      expect(await isAsked(), isFalse);
      await _store.series.undo(undo, _change());
      expect(await isAsked(), isTrue);
    });
  });
}
