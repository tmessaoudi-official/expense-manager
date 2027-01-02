import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// Two entries of the ledger that are one transfer (`ENG-006` rule 8,
/// `LED-005`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _other;
late String _dinars;
late List<String> _categories;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Change _change() => changeAt(++_minute);
Money _money(int minor) => Money(minor, _eur);
Day _day(int day) => Day(2026, 12, day);

Future<String> _account(
  String name, {
  AccountType type = AccountType.savings,
  String country = 'FR',
  Currency? currency,
}) => _store.accounts.save(
  Account(
    name: name,
    type: type,
    country: country,
    opening: Money(100000, currency ?? _eur),
    openingDay: today.addDays(-90),
  ),
  _change(),
);

Payment _entry(
  int day,
  int minor, {
  String? account,
  String? id,
  String? payee,
  String? note,
  Set<String> tags = const {},
  List<Split>? splits,
  bool isExpectedBack = false,
  bool isOccasional = false,
  List<Fee> fees = const [],
  Day? expiresOn,
}) => Payment(
  id: id,
  accountId: account ?? (minor < 0 ? _bank : _other),
  day: _day(day),
  amount: _money(minor),
  splits: splits ?? [Split(amount: _money(minor))],
  payee: payee,
  note: note,
  tags: tags,
  isExpectedBack: isExpectedBack,
  isOccasional: isOccasional,
  fees: fees,
  expiresOn: expiresOn,
);

Future<String> _save(Entry entry, {bool evenReconciled = false}) async =>
    (await _store.entries.save(
      [entry],
      _change(),
      evenReconciled: evenReconciled,
    )).single;

Future<List<ProposedTransfer>> _proposed() async {
  final found = await _store.transfers.watchProposed().first;
  expect(await _store.transfers.count().first, found.length);
  return found;
}

Future<List<(String, String)>> _pairs() async => [
  for (final (:outgoing, :incoming) in await _proposed())
    (outgoing.id!, incoming.id!),
];

Future<List<Object>> _ledger() async => [
  for (final (table, sql) in [
    ('entry', 'SELECT * FROM "transaction" WHERE deleted_at IS NULL'),
    ('part', 'SELECT * FROM transaction_split WHERE deleted_at IS NULL'),
    ('tag', 'SELECT * FROM transaction_tag WHERE deleted_at IS NULL'),
    ('conversion', 'SELECT * FROM conversion WHERE deleted_at IS NULL'),
  ])
    for (final row in await _db.customSelect('$sql ORDER BY id').get())
      '$table ${{...row.data}..remove('updated_at')}',
];

const SeriesFacts _bill = (
  kind: SeriesKind.bill,
  name: 'Assurance',
  categoryId: null,
  isAutopay: false,
  noticeDays: null,
  commitmentEndsOn: null,
  plannedEndOn: null,
  isReminderOn: true,
  leadDays: 3,
  isCountedOn: true,
  isEstimateCounted: true,
  isUseAsked: true,
);

Agreed _terms(String payee) => (
  first: _day(20),
  recurrence: const Monthly(day: 20),
  price: _money(20000),
  accountId: _bank,
  toAccountId: null,
  payee: payee,
  isAmountVariable: false,
  careful: null,
  isChargeUnknown: false,
  trial: null,
);

Future<bool> _isJoined(String id) => _store.transfers.watchIsJoined(id).first;

void main() {
  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    _db = StoreDatabase(memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account('Banque', type: AccountType.current);
    _other = await _account('Livret');
    _dinars = await _account('Dinars', country: 'TN', currency: _tnd);
    final rows = await _db
        .customSelect(
          'SELECT id FROM category WHERE system_key IS NULL '
          "AND kind = 'expense' ORDER BY id LIMIT 3",
        )
        .get();
    _categories = [for (final row in rows) row.read<String>('id')];
  });

  group('two entries are proposed', () {
    test('of two accounts, for the same money, in a few days', () async {
      final out = await _save(_entry(10, -20000, payee: 'Livret'));
      expect(await _pairs(), isEmpty);
      final came = await _save(_entry(13, 20000));
      final (:outgoing, :incoming) = (await _proposed()).single;
      expect((outgoing.id, incoming.id), (out, came));
      expect(outgoing.payee, 'Livret');
      await _save(_entry(14, 20000, id: came));
      expect(await _pairs(), isEmpty);
      await _save(_entry(7, 20000, id: came));
      expect(await _pairs(), [(out, came)]);
      await _save(_entry(10, 20000, id: came, account: _bank));
      expect(await _pairs(), isEmpty);
    });

    test('never of another currency, nor what is deleted', () async {
      await _save(_entry(10, -20000));
      await _save(
        Payment(
          accountId: _dinars,
          day: _day(10),
          amount: Money(20000, _tnd),
          splits: [Split(amount: Money(20000, _tnd))],
        ),
      );
      expect(await _pairs(), isEmpty);
      final came = await _save(_entry(10, 20000));
      expect(await _pairs(), hasLength(1));
      await _store.entries.delete(came, _change());
      expect(await _pairs(), isEmpty);
    });

    test('never of the past, written down late', () async {
      final out = await _save(_entry(5, -20000));
      final came = await _save(_entry(5, 20000));
      expect(await _pairs(), isEmpty);
      // Only the day it was written counts, not where it was moved to.
      await _save(_entry(20, -20000, id: out));
      final now = await _save(_entry(20, 20000));
      expect(await _pairs(), isEmpty);
      final other = await _save(_entry(21, -20000));
      expect(await _pairs(), [(other, now)]);
      expect(came, isNot(now));
    });

    test('never with what a transfer can not hold', () async {
      final out = await _save(_entry(20, -20000));
      final came = await _save(_entry(20, 20000));
      Future<void> isNone(Payment entry) async {
        await _save(entry);
        expect(await _pairs(), isEmpty);
        await _save(_entry(20, entry.amount.minor, id: entry.id));
        expect(await _pairs(), [(out, came)]);
      }

      await isNone(_entry(20, -20000, id: out, isExpectedBack: true));
      await isNone(_entry(20, -20000, id: out, isOccasional: true));
      await isNone(
        _entry(
          20,
          -20000,
          id: out,
          fees: [Fee(accountId: _bank, amount: _money(100))],
        ),
      );
      final gift = await _save(_entry(20, 700, account: _bank));
      await _store.repayments.link(out, gift, _change());
      expect(await _pairs(), isEmpty);
      await _store.entries.delete(gift, _change());
      expect(await _pairs(), [(out, came)]);
      final lunch = await _save(_entry(20, -900));
      await _store.repayments.link(lunch, came, _change());
      expect(await _pairs(), isEmpty);
    });

    test('never when it settled a date of a series', () async {
      final out = await _save(_entry(20, -20000));
      await _save(_entry(20, 20000));
      final (:id, undo: _) = await _store.series.create(
        (
          kind: SeriesKind.bill,
          name: null,
          categoryId: _categories.first,
          isAutopay: false,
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
          first: _day(20),
          recurrence: const Monthly(day: 20),
          price: _money(20000),
          accountId: _bank,
          toAccountId: null,
          payee: 'Assurance',
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        _change(),
        paidBy: out,
      );
      expect(await _pairs(), isEmpty);
      await _store.series.delete(id, _change());
      expect(await _pairs(), hasLength(1));
    });

    test('never when it can settle a date by itself', () async {
      final out = await _save(_entry(20, -20000, payee: 'Assurance'));
      final came = await _save(_entry(20, 20000));
      expect(await _pairs(), [(out, came)]);
      await _store.series.create(_bill, _terms('Assurance'), _change());
      // The date is paid, and nobody said by what.
      final bill = (await _store.series.watch(_day(22)).first).single;
      expect(bill.dates.first.paidBy!.id, out);
      expect(bill.dates.first.isByHand, isFalse);
      expect(await _pairs(), isEmpty);
      // The same payee, on an account that the series knows nothing of.
      await _save(_entry(20, 20000, id: out, account: _other));
      final other = await _save(
        _entry(20, -20000, account: _other, payee: 'Assurance'),
      );
      await _save(_entry(20, 20000, id: came, account: _bank));
      expect(await _pairs(), [(other, came)]);
    });
  });

  group('a no', () {
    test('is remembered, and can be taken back', () async {
      final out = await _save(_entry(20, -20000));
      final came = await _save(_entry(20, 20000));
      final pair = (await _proposed()).single;
      await _store.transfers.decline(pair, _change());
      expect(await _pairs(), isEmpty);
      // A third entry that fits one of them is proposed.
      final third = await _save(_entry(21, 20000, account: _other));
      expect(await _pairs(), [(out, third)]);
      await _store.transfers.forget(pair, _change());
      expect(await _pairs(), [(out, came)]);
      // And said again.
      await _store.transfers.decline(pair, _change());
      expect(await _pairs(), [(out, third)]);
    });

    test('can not be taken back once the two do not fit', () async {
      await _save(_entry(20, -20000));
      final came = await _save(_entry(20, 20000));
      final pair = (await _proposed()).single;
      await _store.transfers.decline(pair, _change());
      await _save(_entry(20, 19000, id: came));
      expect(await _store.transfers.forget(pair, _change()), isFalse);
      await _save(_entry(20, 20000, id: came));
      // The no still stands.
      expect(await _pairs(), isEmpty);
      expect(await _store.transfers.forget(pair, _change()), isTrue);
      expect(await _pairs(), hasLength(1));
    });

    test('is about these two only', () async {
      final out = await _save(_entry(20, -20000));
      final came = await _save(_entry(20, 20000));
      final first = (await _proposed()).single;
      await _store.transfers.decline(first, _change());
      final other = await _save(_entry(19, -20000));
      final second = (await _proposed()).single;
      expect((second.outgoing.id, second.incoming.id), (other, came));
      await _store.transfers.decline(second, _change());
      await _store.transfers.forget(first, _change());
      expect(await _pairs(), [(out, came)]);
    });
  });

  group('a yes', () {
    late String out;
    late String came;

    Future<void> two({String? note, String? otherNote}) async {
      out = await _save(
        _entry(
          20,
          -20000,
          payee: 'Livret',
          note: note,
          tags: {'été'},
          splits: [
            Split(amount: _money(-5000), categoryId: _categories[0], memo: 'a'),
            Split(amount: _money(-15000), categoryId: _categories[1]),
          ],
        ),
      );
      came = await _save(
        _entry(21, 20000, payee: 'Banque', note: otherNote, tags: {'Mer'}),
      );
    }

    Future<bool> join() async =>
        await _store.transfers.join((await _proposed()).single, _change());

    test('waits when a statement confirmed one of the two', () async {
      await two();
      final gap = await _store.accounts.reconcile(
        _other,
        day: _day(21),
        stated: _money(120000),
        change: _change(),
      );
      expect(gap, _money(0));
      final pair = (await _proposed()).single;
      final before = await _ledger();
      await expectLater(
        _store.transfers.join(pair, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      expect(await _ledger(), before);
      final change = _change();
      expect(
        await _store.transfers.join(pair, change, evenReconciled: true),
        isTrue,
      );

      final joined = await _ledger();
      await expectLater(
        _store.transfers.part(out, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      expect(await _ledger(), joined);
      final parted = await _store.transfers.part(
        out,
        _change(),
        evenReconciled: true,
      );
      expect(parted, isNotNull);
      // An undo was asked for by who had said yes.
      expect(await _store.transfers.joinAgain(parted!, _change()), isTrue);
      expect(await _ledger(), joined);
    });

    test('makes one transfer, with the words of both', () async {
      await two(note: 'Vacances', otherNote: 'Pour août');
      expect(await join(), isTrue);
      final one =
          (await _store.entries.watchLatest(limit: 9).first).single as Transfer;
      expect((one.id, one.fromId, one.toId), (out, _bank, _other));
      expect((one.sent, one.received), (_money(20000), _money(20000)));
      expect((one.day, one.arrivalDay), (_day(20), _day(21)));
      expect(one.note, 'Vacances\nPour août');
      expect(one.tags, {'été', 'Mer'});
      expect(await _isJoined(out), isTrue);
      expect(await _pairs(), isEmpty);
      final found = await _store.entries
          .watchFound(const EntryFilter(text: 'aout'), limit: 9)
          .first;
      expect(found.count, 1);
    });

    test('keeps the last day of what arrived', () async {
      final until = Day(2027, 2, 28);
      final left = await _save(_entry(20, -7000));
      final arrived = await _save(_entry(21, 7000, expiresOn: until));
      expect(
        await _store.transfers.join((await _proposed()).single, _change()),
        isTrue,
      );
      expect((await _store.entries.read(left))!.expiresOn, until);
      await _store.transfers.part(left, _change(), isUndo: true);
      expect((await _store.entries.read(arrived))!.expiresOn, until);
      expect((await _store.entries.read(left))!.expiresOn, isNull);
    });

    test('is undone to what was there, and proposed again', () async {
      for (final (note, other) in [
        ('Vacances', 'Pour août'),
        (null, 'Pour août'),
        ('Vacances', null),
        (null, null),
      ]) {
        await two(note: note, otherNote: other);
        final before = await _ledger();
        expect(await join(), isTrue);
        await _store.transfers.part(out, _change(), isUndo: true);
        expect(await _ledger(), before);
        expect(await _isJoined(out), isFalse);
        expect(await _pairs(), [(out, came)]);
        await _store.entries.deleteAll([out, came], _change());
      }
    });

    test('writes nothing when the two are not what they were', () async {
      await two();
      final pair = (await _proposed()).single;
      await _save(_entry(21, 19000, id: came));
      final before = await _ledger();
      expect(await _store.transfers.join(pair, _change()), isFalse);
      expect(await _ledger(), before);
      expect(await _isJoined(out), isFalse);
    });

    test('leaves what a statement confirmed as it is', () async {
      await two();
      await _store.accounts.reconcile(
        _bank,
        day: _day(21),
        stated: _money(80000),
        change: _change(),
      );
      final pair = (await _proposed()).single;
      expect(
        await _store.transfers.join(pair, _change(), evenReconciled: true),
        isTrue,
      );
      await _store.transfers.part(out, _change(), evenReconciled: true);
      final left = (await _store.entries.read(out))! as Payment;
      expect(left.status, EntryStatus.reconciled);
    });

    test('can be two entries again by hand, for good', () async {
      await two(note: 'Vacances');
      final before = await _ledger();
      await join();
      final parted = await _store.transfers.part(out, _change());
      expect(await _ledger(), before);
      expect(await _pairs(), isEmpty);

      expect(await _store.transfers.joinAgain(parted!, _change()), isTrue);
      final one = (await _store.entries.read(out))! as Transfer;
      expect(one.note, 'Vacances');
      expect(one.tags, {'été', 'Mer'});
      expect(await _isJoined(out), isTrue);
      // Nothing is left of the no.
      await _store.transfers.part(out, _change(), isUndo: true);
      expect(await _ledger(), before);
      expect(await _pairs(), [(out, came)]);
    });

    test('keeps what was changed since, in both', () async {
      await two(note: 'Vacances');
      await join();
      await _save(
        Transfer(
          id: out,
          fromId: _bank,
          toId: _other,
          day: _day(20),
          sent: _money(1000),
          received: _money(1000),
          note: 'Noël',
          tags: {'été', 'Mer'},
        ),
      );
      await _store.transfers.part(out, _change());
      final left = (await _store.entries.read(out))! as Payment;
      final arrived = (await _store.entries.read(came))! as Payment;
      expect([for (final part in left.splits) part.amount.minor], [-250, -750]);
      expect(arrived.amount, _money(1000));
      expect((left.note, arrived.note), ('Noël', 'Noël'));
      expect(left.payee, 'Livret');
    });

    test('gives back of the words those that nobody changed', () async {
      Future<void> change({required String note, required Set<String> tags}) =>
          _save(
            Transfer(
              id: out,
              fromId: _bank,
              toId: _other,
              day: _day(20),
              arrivalDay: _day(21),
              sent: _money(20000),
              received: _money(20000),
              note: note,
              tags: tags,
            ),
          );
      Future<List<(String?, String)>> left() async => [
        for (final id in [out, came])
          if ((await _store.entries.read(id))! as Payment case final one)
            (one.note, one.tags.join()),
      ];

      await two(note: 'Vacances', otherNote: 'Pour août');
      await join();
      await change(note: 'Noël', tags: {'été', 'Mer'});
      await _store.transfers.part(out, _change());
      expect(await left(), [('Noël', 'été'), ('Noël', 'Mer')]);

      await _store.entries.deleteAll([out, came], _change());
      await two(note: 'Vacances', otherNote: 'Pour août');
      await join();
      await change(note: 'Vacances\nPour août', tags: {'Neige'});
      await _store.transfers.part(out, _change());
      expect(await left(), [('Vacances', 'Neige'), ('Pour août', 'Neige')]);
    });

    test('is not undone once it was changed', () async {
      await two();
      await join();
      final one = (await _store.entries.read(out))! as Transfer;
      await _save(
        Transfer(
          id: out,
          fromId: _bank,
          toId: _other,
          day: _day(20),
          arrivalDay: one.arrivalDay,
          sent: _money(19000),
          received: _money(19000),
          tags: one.tags,
        ),
      );
      final before = await _ledger();
      expect(await _store.transfers.part(out, _change(), isUndo: true), isNull);
      expect(await _ledger(), before);
      expect(await _isJoined(out), isTrue);
    });

    test('does not come back over what was said of the two since', () async {
      Future<void> repaid() async {
        final gift = await _save(_entry(20, 700, account: _bank));
        await _store.repayments.link(out, gift, _change());
      }

      for (final (say, isFull) in <(Future<void> Function(), bool)>[
        (repaid, false),
        (
          () => _store.series.create(
            _bill,
            _terms('Assurance'),
            _change(),
            paidBy: out,
          ),
          false,
        ),
        // One more thing that a transfer can not hold is one too many.
        (repaid, true),
      ]) {
        await two();
        await join();
        if (isFull) {
          await _store.series.create(_bill, _terms('Livret'), _change());
        }
        final parted = await _store.transfers.part(out, _change());
        await say();
        final before = await _ledger();
        expect(await _store.transfers.joinAgain(parted!, _change()), isFalse);
        expect(await _ledger(), before);
        await _store.entries.deleteAll([out, came], _change());
      }
    });

    test('comes back though a series knows its payee', () async {
      await two();
      await join();
      await _store.series.create(_bill, _terms('Livret'), _change());
      final parted = await _store.transfers.part(out, _change());
      expect(await _store.transfers.joinAgain(parted!, _change()), isTrue);
    });

    test('comes back with its exchange, or not at all', () async {
      await two();
      await join();
      for (final received in [66000, 67000]) {
        await _save(
          Transfer(
            id: out,
            fromId: _bank,
            toId: _dinars,
            day: _day(20),
            sent: _money(20000),
            received: Money(received, _tnd),
            method: 'Bureau',
          ),
        );
      }
      final before = await _ledger();
      final parted = await _store.transfers.part(out, _change());
      expect(await _store.transfers.joinAgain(parted!, _change()), isTrue);
      expect(await _ledger(), before);

      final again = await _store.transfers.part(out, _change());
      await _save(_entry(20, -100, id: out));
      final since = await _ledger();
      expect(await _store.transfers.joinAgain(again!, _change()), isFalse);
      expect(await _ledger(), since);
    });

    test('is turned round and parted, and the no is right', () async {
      await two();
      await join();
      await _save(
        Transfer(
          id: out,
          fromId: _other,
          toId: _bank,
          day: _day(20),
          arrivalDay: _day(21),
          sent: _money(20000),
          received: _money(20000),
        ),
      );
      final one =
          (await _store.entries.watchLatest(limit: 9).first).single as Transfer;
      expect(one.id, came);
      expect(await _isJoined(came), isTrue);
      await _store.transfers.part(came, _change());
      expect(await _pairs(), isEmpty);
    });

    test('turned round, what was paid for someone is for nobody', () async {
      out = await _save(
        _entry(
          20,
          -20000,
          splits: [
            Split(
              amount: _money(-15000),
              categoryId: _categories.first,
              person: 'Amina',
            ),
            Split(amount: _money(-5000), person: 'Sami'),
          ],
        ),
      );
      came = await _save(_entry(21, 20000));
      await join();
      Future<void> turn(String from, String to) => _save(
        Transfer(
          id: out,
          fromId: from,
          toId: to,
          day: _day(20),
          sent: _money(20000),
          received: _money(20000),
        ),
      );
      Future<List<String?>> names(String id) async => [
        for (final part in ((await _store.entries.read(id))! as Payment).splits)
          part.person,
      ];
      await turn(_other, _bank);
      await turn(_bank, _other);
      final apart = (await _store.transfers.part(out, _change()))!;
      expect(await names(out), ['Amina', 'Sami']);

      expect(await _store.transfers.joinAgain(apart, _change()), isTrue);
      await turn(_other, _bank);
      final again = (await _store.transfers.part(came, _change()))!;
      final back = (await _store.entries.read(out))! as Payment;
      expect(back.amount, _money(20000));
      expect(await names(out), [null, null]);
      final month = await _store.months
          .watch(
            first: const Month(2026, 12),
            last: const Month(2026, 12),
            until: today,
          )
          .first;
      expect([
        for (final one in paidFor(month.results.values.single, const {}, _eur))
          if (one.personId != null) one.paid,
      ], isEmpty);

      // The undo gives the names back to the transfer, which keeps them for
      // the day it is turned round once more.
      expect(await _store.transfers.joinAgain(again, _change()), isTrue);
      await turn(_bank, _other);
      await _store.transfers.part(out, _change());
      expect(await names(out), ['Amina', 'Sami']);
    });

    test('goes away with the file that brought one of the two', () async {
      final line = StatementLine(
        line: 1,
        day: _day(21),
        amount: _money(20000),
        label: 'VIR DE BANQUE',
      );
      final seen = await _store.imports.judge(_other, [line]);
      final batch = await _store.imports.save(
        StatementImport(
          accountId: _other,
          fileName: 'releve.csv',
          sha256: 'one',
          lines: [(seen: seen.single, choice: const CreateEntry())],
        ),
        _change(),
      );
      out = await _save(_entry(20, -20000, note: 'Vacances'));
      final came = (await _proposed()).single.incoming.id!;
      await _save(
        _entry(21, 20000, id: came, note: 'De Banque', tags: {'Mer'}),
      );
      expect(await join(), isTrue);
      await _store.imports.undo(batch, _change());
      final left = (await _store.entries.watchLatest(limit: 9).first).single;
      expect((left.id, left.note), (out, 'Vacances'));
      expect(left.tags, isEmpty);
    });

    test('that was deleted since goes away with its file too', () async {
      final line = StatementLine(
        line: 1,
        day: _day(21),
        amount: _money(20000),
        label: 'VIR DE BANQUE',
      );
      final seen = await _store.imports.judge(_other, [line]);
      final batch = await _store.imports.save(
        StatementImport(
          accountId: _other,
          fileName: 'releve.csv',
          sha256: 'one',
          lines: [(seen: seen.single, choice: const CreateEntry())],
        ),
        _change(),
      );
      out = await _save(_entry(20, -20000, note: 'Vacances', tags: {'Mer'}));
      came = (await _proposed()).single.incoming.id!;
      await _save(_entry(21, 20000, id: came, note: 'De Banque'));
      expect(await join(), isTrue);
      await _store.entries.delete(out, _change());
      await _store.imports.undo(batch, _change());
      await _store.entries.bringBack(out, _change());
      final left = (await _store.entries.watchLatest(limit: 9).first).single;
      expect((left.id, left.note), (out, 'Vacances'));
      expect(left.tags, {'Mer'});
    });

    test('is not asked of a line that a series pays by itself', () async {
      final bill = await _save(_entry(9, -20000, payee: 'Assurance'));
      await _store.payees.claim(
        (await _store.payees.watch().first).single.id,
        'ASSURANCE',
        _change(),
      );
      await _store.entries.delete(bill, _change());
      await _save(_entry(20, 20000));
      Future<String?> peer() async {
        final line = StatementLine(
          line: 1,
          day: _day(21),
          amount: _money(-20000),
          label: 'ASSURANCE',
        );
        final seen = await _store.imports.judge(_bank, [line]);
        return (seen.single as NewLine).peerId;
      }

      expect(await peer(), isNotNull);
      final (:id, undo: _) = await _store.series.create(
        _bill,
        _terms('Assurance'),
        _change(),
      );
      expect(await peer(), isNull);
      await _store.series.delete(id, _change());
      expect(await peer(), isNotNull);
    });

    test('is not asked of two that the import was told apart', () async {
      out = await _save(_entry(20, -20000));
      final back = await _save(_entry(20, 9000, account: _bank));
      final lines = [
        for (final (i, minor) in [20000, -9000].indexed)
          StatementLine(
            line: i + 1,
            day: _day(21),
            amount: _money(minor),
            label: 'VIR',
          ),
      ];
      final seen = await _store.imports.judge(_other, lines);
      expect([for (final one in seen) (one as NewLine).peerId], [out, back]);
      await _store.imports.save(
        StatementImport(
          accountId: _other,
          fileName: 'releve.csv',
          sha256: 'one',
          lines: [
            for (final one in seen) (seen: one, choice: const CreateEntry()),
          ],
        ),
        _change(),
      );
      expect(await _store.entries.watchLatest(limit: 9).first, hasLength(4));
      expect(await _pairs(), isEmpty);
    });

    test(
      'of a file asks before it changes what a statement confirmed',
      () async {
        out = await _save(_entry(20, -20000));
        await _store.accounts.reconcile(
          _bank,
          day: _day(21),
          stated: _money(80000),
          change: _change(),
        );
        final line = StatementLine(
          line: 1,
          day: _day(21),
          amount: _money(20000),
          label: 'VIR DE BANQUE',
        );
        final seen = await _store.imports.judge(_other, [line]);
        final file = StatementImport(
          accountId: _other,
          fileName: 'releve.csv',
          sha256: 'one',
          lines: [(seen: seen.single, choice: JoinTransfer(out))],
        );
        final confirmed = throwsA(isA<EntryReconciled>());
        await expectLater(_store.imports.save(file, _change()), confirmed);
        expect(await _isJoined(out), isFalse);
        final batch = await _store.imports.save(
          file,
          _change(),
          evenReconciled: true,
        );
        expect(await _isJoined(out), isTrue);
        await expectLater(_store.imports.undo(batch, _change()), confirmed);
        expect(await _isJoined(out), isTrue);
        await _store.imports.undo(batch, _change(), evenReconciled: true);
        expect(await _isJoined(out), isFalse);
      },
    );

    test('of a file and an entry can be parted by hand', () async {
      out = await _save(_entry(20, -20000, note: 'Vacances', tags: {'Mer'}));
      final line = StatementLine(
        line: 1,
        day: _day(21),
        amount: _money(20000),
        label: 'VIR DE BANQUE',
      );
      final seen = await _store.imports.judge(_other, [line]);
      final batch = await _store.imports.save(
        StatementImport(
          accountId: _other,
          fileName: 'releve.csv',
          sha256: 'one',
          lines: [(seen: seen.single, choice: JoinTransfer(out))],
        ),
        _change(),
      );
      expect(await _isJoined(out), isTrue);
      await _store.transfers.part(out, _change());
      final two = await _store.entries.watchLatest(limit: 9).first;
      expect(two, hasLength(2));
      for (final Payment(:id, :note, :tags) in two.cast<Payment>()) {
        final isMine = id == out;
        expect(note, isMine ? 'Vacances' : isNull);
        expect(tags, isMine ? {'Mer'} : isEmpty);
      }
      expect(await _pairs(), isEmpty);
      await _store.imports.undo(batch, _change());
      final left = (await _store.entries.watchLatest(limit: 9).first).single;
      expect(left.id, out);
    });
  });

  test('the pairs are found fast among twenty thousand entries', () async {
    // One of forty has the other side that fits: the amounts come again and
    // again, a year apart.
    Future<void> fill(String id, String where, String amount) async {
      final columns = [
        for (final column in _db.transactionTable.$columns) column.name,
      ];
      final values = [
        for (final column in columns)
          switch (column) {
            'id' => "printf('$where%035d', i)",
            'date' => "date('2020-01-01', '+' || (i % 2000) || ' days')",
            'amount_minor' => amount,
            _ => 't.$column',
          },
      ];
      await _db.customStatement(
        'WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n '
        'WHERE i < 10000) INSERT INTO "transaction" (${columns.join(', ')}) '
        'SELECT ${values.join(', ')} FROM n, "transaction" t WHERE t.id = ?',
        [id],
      );
    }

    await fill(await _save(_entry(9, -1)), 'a', '-1000 - i % 500');
    await fill(
      await _save(_entry(9, 2)),
      'b',
      'CASE i % 40 WHEN 0 THEN 1000 + i % 500 ELSE 900000 + i END',
    );
    await _store.transfers.count().first;
    final watch = Stopwatch()..start();
    expect(await _store.transfers.count().first, 250);
    // About 50 ms here. It would take minutes if each entry were compared with
    // every other one.
    expect(watch.elapsedMilliseconds, lessThan(600));
  });

  test('a transfer that was written as one is not of two', () async {
    final id = await _save(
      Transfer(
        fromId: _bank,
        toId: _other,
        day: _day(20),
        sent: _money(500),
        received: _money(500),
      ),
    );
    expect(await _isJoined(id), isFalse);
    expect(await _store.transfers.part(id, _change()), isNull);
    expect(await _pairs(), isEmpty);
  });
}
