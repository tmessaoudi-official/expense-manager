import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The files of the banks, once they are in the ledger (`ENG-006`, `ENG-015`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _other;
late String _purse;
late List<String> _categories;
int _minute = 0;
int _files = 0;

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Change _change() => changeAt(++_minute);
Money _money(int minor) => Money(minor, _eur);
Day _day(int day) => Day(2026, 12, day);

Future<String> _account(String name, AccountType type) => _store.accounts.save(
  Account(
    name: name,
    type: type,
    country: 'FR',
    opening: Money(100000, _eur),
    openingDay: today.addDays(-90),
  ),
  _change(),
);

StatementLine _line(
  int day,
  int minor,
  String label, {
  String? reference,
  int? balance,
  Money? original,
}) => StatementLine(
  line: 1,
  day: _day(day),
  amount: _money(minor),
  label: label,
  reference: reference,
  balance: balance == null ? null : _money(balance),
  original: original,
);

Payment _typed(
  int day,
  int minor,
  String? payee, {
  String? id,
  List<Split>? splits,
  ForeignAmount? foreign,
  String? note,
  Set<String> tags = const {},
  List<Fee> fees = const [],
  bool isExpectedBack = false,
  bool isOccasional = false,
  bool isToReview = false,
  bool? isByCard,
}) => Payment(
  id: id,
  accountId: _bank,
  day: _day(day),
  amount: _money(minor),
  splits:
      splits ?? [Split(amount: _money(minor), categoryId: _categories.first)],
  payee: payee,
  foreign: foreign,
  note: note,
  tags: tags,
  fees: fees,
  isExpectedBack: isExpectedBack,
  isOccasional: isOccasional,
  isToReview: isToReview,
  isByCard: isByCard,
);

Future<String> _save(Entry entry, {bool evenReconciled = false}) async =>
    (await _store.entries.save(
      [entry],
      _change(),
      evenReconciled: evenReconciled,
    )).single;

/// Every new line is created and each one the guard is sure of completes its
/// entry. [answers] are for the lines it asks about, by their place.
Future<StatementImport> _chosen(
  List<StatementLine> lines, {
  Map<int, LineChoice> answers = const {},
  String? sha256,
  int unreadable = 0,
  String? account,
}) async {
  final verdicts = await _store.imports.judge(account ?? _bank, lines);
  return StatementImport(
    accountId: account ?? _bank,
    fileName: 'releve.csv',
    sha256: sha256 ?? 'file ${++_files}',
    unreadable: unreadable,
    lines: [
      for (final (i, seen) in verdicts.indexed)
        (
          seen: seen,
          choice:
              answers[i] ??
              switch (seen) {
                KnownLine() => null,
                NewLine() => const CreateEntry(),
                MergeLine(:final entry) => CompleteEntry(entry.id),
                AskLine() => throw StateError('line $i is asked about'),
              },
        ),
    ],
  );
}

Future<String> _import(
  List<StatementLine> lines, {
  Map<int, LineChoice> answers = const {},
  String? sha256,
  String? account,
}) async {
  final file = await _chosen(
    lines,
    answers: answers,
    sha256: sha256,
    account: account,
  );
  return await _store.imports.save(file, _change());
}

Future<List<String>> _said(
  List<StatementLine> lines, {
  String? account,
}) async => [
  for (final verdict in await _store.imports.judge(account ?? _bank, lines))
    switch (verdict) {
      NewLine() => 'new',
      KnownLine() => 'known',
      MergeLine() => 'merge',
      AskLine() => 'ask',
    },
];

/// Newest first. Each could be opened and saved again as it is.
Future<List<Entry>> _entries() async {
  final found = await _store.entries.watchLatest(limit: 999).first;
  for (final entry in found) {
    expect(entry.problems, isEmpty);
  }
  return found;
}

Future<Payment> _read(String id) async {
  final entry = (await _store.entries.read(id))! as Payment;
  expect(entry.problems, isEmpty);
  return entry;
}

Future<List<Map<String, Object?>>> _rows(String sql) async => [
  for (final row in await _db.customSelect(sql).get()) row.data,
];

/// Everything of the rows that are there, but the moment they changed.
Future<List<Object>> _ledger() async => [
  for (final (table, sql) in [
    ('entry', 'SELECT * FROM "transaction" WHERE deleted_at IS NULL'),
    (
      'part',
      'SELECT s.* FROM transaction_split s JOIN "transaction" t '
          'ON t.id = s.transaction_id '
          'WHERE s.deleted_at IS NULL AND t.deleted_at IS NULL',
    ),
    ('conversion', 'SELECT * FROM conversion WHERE deleted_at IS NULL'),
  ])
    for (final row in await _rows('$sql ORDER BY 2'))
      '$table ${{...row}..remove('updated_at')}',
];

Future<Money> _balance(String account) async =>
    (await _store.accounts.balancesOn(today))
        .singleWhere((held) => held.account.id == account)
        .balance;

Future<void> _rate(int day, String rate) => _store.rates.type(
  FxRate(
    base: _eur,
    quote: _tnd,
    value: Decimal.parse(rate),
    day: _day(day),
    provider: FxProvider.user,
  ),
  _change(),
);

/// 100 dinars at the rate the app has.
Future<Payment> _hotel(int day, {List<int> parts = const []}) async {
  final (:amount, :foreign, rate: _) = estimate(
    Money(-100000, _tnd),
    _eur,
    rates: await _store.rates.on(_day(day)),
    day: _day(day),
  );
  final typed = [for (final part in parts) Money(part, _tnd)];
  return _typed(
    day,
    amount.minor,
    'Hotel Africa',
    foreign: foreign,
    splits: parts.isEmpty
        ? null
        : [
            for (final (i, split) in rescale([
              for (final part in typed)
                Split(amount: Money.zero(_eur), original: part),
            ], amount).indexed)
              Split(
                amount: split.amount,
                original: split.original,
                categoryId: _categories[i],
              ),
          ],
  );
}

void main() {
  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    _db = StoreDatabase(memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account('Banque', AccountType.current);
    _other = await _account('Livret', AccountType.savings);
    _purse = await _account('Porte-monnaie', AccountType.cash);
    _categories = [
      for (final row in await _rows(
        "SELECT id FROM category WHERE system_key IS NULL AND kind = 'expense' "
        'ORDER BY id LIMIT 3',
      ))
        row['id']! as String,
    ];
  });

  group('a new line', () {
    test('becomes an entry with all the bank said', () async {
      final batch = await _import([
        _line(3, -1450, 'CB BOULANGERIE 03/12', reference: 'R1', balance: 9000),
      ]);
      final entry = (await _entries()).single as Payment;
      expect(entry.amount, _money(-1450));
      expect(entry.day, _day(3));
      expect(entry.rawText, 'CB BOULANGERIE 03/12');
      expect(entry.status, EntryStatus.cleared);
      expect(entry.source, EntrySource.import);
      expect(entry.payee, isNull);
      // The app's own list knows the trade.
      expect(entry.splits.single.source, CategorySource.starter);
      final row = (await _rows('SELECT * FROM "transaction"')).single;
      expect(row['import_batch_id'], batch);
      expect(row['external_ref'], 'R1');
      expect(row['booked_on'], '2026-12-03');
      expect(row['balance_after_minor'], 9000);
      expect(row['import_hash'], hasLength(64));
      final found = await _store.entries
          .watchFound(const EntryFilter(text: 'boulang'), limit: 9)
          .first;
      expect(found.count, 1);
      expect(await _balance(_bank), _money(98550));
    });

    test('takes the payee its text stands for, and their category', () async {
      final typed = await _save(_typed(1, -500, 'Chez Léa'));
      final payee = (await _store.payees.watch().first).single;
      await _store.payees.claim(payee.id, 'SARL DUPONT 01/12', _change());
      await _import([_line(8, -700, 'SARL DUPONT 08/12')]);
      Future<Payment> newest() async => (await _entries()).first as Payment;
      expect((await newest()).payee, 'Chez Léa');
      expect((await newest()).splits.single.categoryId, isNull);

      await _store.payees.setUsualCategory(payee.id, _categories[1], _change());
      await _import([_line(9, -800, 'SARL DUPONT 09/12')]);
      final part = (await newest()).splits.single;
      expect(part.categoryId, _categories[1]);
      expect(part.source, CategorySource.payeeDefault);
      expect(await _store.entries.read(typed), isNotNull);
    });

    test('from a machine goes to a cash account', () async {
      final lines = [_line(3, -5000, 'RETRAIT DAB 03/12')];
      final batch = await _import(
        lines,
        answers: {0: CreateWithdrawal(_purse)},
      );
      expect((await _entries()).single, isA<Transfer>());
      expect(await _balance(_bank), _money(95000));
      expect(await _balance(_purse), _money(105000));
      expect(await _said(lines), ['known']);
      await _store.imports.undo(batch, _change());
      expect(await _entries(), isEmpty);
      expect(await _balance(_purse), _money(100000));
    });

    test('from a machine abroad gives what the user counted', () async {
      final purse = await _store.accounts.save(
        Account(
          name: 'Dinars',
          type: AccountType.cash,
          country: 'TN',
          opening: Money(0, _tnd),
          openingDay: today.addDays(-90),
        ),
        _change(),
      );
      final batch = await _import(
        [_line(3, -5000, 'RETRAIT DAB TUNIS')],
        answers: {0: CreateWithdrawal(purse, received: Money(165000, _tnd))},
      );
      expect(await _balance(purse), Money(165000, _tnd));
      // Both rows are of the import: once it is undone, both are forgotten.
      final rows = await _rows('SELECT import_batch_id b FROM "transaction"');
      expect([for (final row in rows) row['b']], [batch, batch]);
    });

    test('is no transfer with what already goes with something', () async {
      // The other side of one, and a fee.
      await _store.entries.save([
        Transfer(
          fromId: _purse,
          toId: _other,
          day: _day(3),
          sent: _money(500),
          received: _money(500),
        ),
        _typed(
          3,
          -9000,
          'X',
          fees: [Fee(accountId: _other, amount: _money(700))],
        ),
      ], _change());
      final said = await _store.imports.judge(_bank, [
        _line(3, -500, 'VIR LIVRET'),
        _line(3, 700, 'VIR LIVRET'),
      ]);
      expect([for (final one in said) (one as NewLine).peerId], [null, null]);
    });

    test('may be left out, and is new the next time', () async {
      final lines = [_line(3, -500, 'X'), _line(4, -600, 'Y')];
      await _import(lines, answers: {0: const LeaveOut()});
      expect(await _said(lines), ['new', 'known']);
    });
  });

  group('ENG-006 in the ledger', () {
    test('eng_006_v_1', () async {
      final typed = await _save(
        _typed(
          3,
          -1450,
          'Boulangerie',
          note: 'pour Léa',
          tags: {'fête'},
          splits: [
            Split(amount: _money(-1000), categoryId: _categories[0]),
            Split(amount: _money(-450), categoryId: _categories[1]),
          ],
        ),
      );
      final before = await _read(typed);
      await _import([_line(4, -1450, 'CB BOULANGERIE', reference: 'R9')]);
      final after = (await _entries()).single as Payment;
      expect(after.id, typed);
      expect(after.day, _day(3));
      expect(after.payee, 'Boulangerie');
      expect(after.note, 'pour Léa');
      expect(after.tags, {'fête'});
      expect(
        [for (final s in after.splits) (s.categoryId, s.amount)],
        [for (final s in before.splits) (s.categoryId, s.amount)],
      );
      expect(after.status, EntryStatus.cleared);
      expect(after.source, EntrySource.manual);
      expect(after.rawText, 'CB BOULANGERIE');
      final row = (await _rows('SELECT * FROM "transaction"')).single;
      expect(row['booked_on'], '2026-12-04');
      expect(row['external_ref'], 'R9');
      expect(row['import_batch_id'], isNull);
      for (final text in ['boulangerie', 'pour lea']) {
        final found = _store.entries.watchFound(
          EntryFilter(text: text),
          limit: 9,
        );
        expect((await found.first).count, 1, reason: text);
      }
    });

    test('eng_006_v_2', () async {
      final lines = [_line(3, -120, 'CB CAFE'), _line(3, -120, 'CB CAFE')];
      await _import(lines);
      expect(await _entries(), hasLength(2));
      expect(await _said(lines), ['known', 'known']);
      await _import(lines);
      expect(await _entries(), hasLength(2));
      final last = (await _store.imports.watch().first).first;
      expect((last.created, last.known), (0, 2));
    });

    test('eng_006_v_3', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3, parts: [-60000, -40000]));
      expect((await _read(typed)).amount, _money(-3000));
      await _import([
        _line(4, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ]);
      final after = await _read(typed);
      expect(after.amount.minor, -3055);
      expect(after.foreign!.status, FxStatus.realised);
      expect([for (final s in after.splits) s.amount.minor], [-1833, -1222]);
    });

    test('an estimate takes the amount of the bank for good', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3, parts: [-70000, -30000]));
      expect((await _read(typed)).amount, _money(-3000));
      await _import([
        _line(
          5,
          -3055,
          'CB HOTEL AFRICA 100,000 TND',
          original: Money(-100000, _tnd),
        ),
      ]);
      Future<void> holds() async {
        final after = await _read(typed);
        expect(after.amount, _money(-3055));
        expect(after.foreign!.status, FxStatus.realised);
        expect(after.foreign!.source, FxSource.statement);
        expect(
          after.foreign!.rate,
          realisedRate(from: Money(-100000, _tnd), to: _money(-3055)),
        );
        expect(after.foreign!.rateDay, isNull);
        expect([for (final s in after.splits) s.amount.minor], [-2139, -916]);
        expect(
          [for (final s in after.splits) s.original!.minor],
          [-70000, -30000],
        );
      }

      await holds();
      await _rate(3, '3.1');
      await holds();
    });

    test('a purchase that waits is settled when the user says so', () async {
      final typed = await _save(await _hotel(3));
      expect((await _read(typed)).foreign!.status, FxStatus.unconverted);
      final lines = [_line(5, -3055, 'CB HOTEL AFRICA')];
      expect(await _said(lines), ['ask']);
      final batch = await _import(lines, answers: {0: CompleteEntry(typed)});
      expect((await _read(typed)).amount, _money(-3055));
      expect((await _read(typed)).splits.single.amount, _money(-3055));
      await _store.imports.undo(batch, _change());
      expect((await _read(typed)).amount, _money(0));
      expect((await _read(typed)).foreign!.status, FxStatus.unconverted);
      await _rate(3, '3.3333');
      expect((await _read(typed)).amount, _money(-3000));
    });

    test('a purchase that waits takes the amount of the bank', () async {
      final typed = await _save(await _hotel(3));
      final lines = [
        _line(5, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ];
      expect(await _said(lines), ['merge']);
      final batch = await _import(lines);
      Future<void> holds() async {
        final after = await _read(typed);
        expect(after.amount, _money(-3055));
        expect(after.foreign!.status, FxStatus.realised);
        expect(after.splits.single.amount, _money(-3055));
      }

      await holds();
      await _rate(3, '3.3333');
      await holds();
      // It waits no more once the import is undone: there is a rate by now.
      await _store.imports.undo(batch, _change());
      expect((await _read(typed)).amount, _money(-3000));
      expect((await _read(typed)).foreign!.status, FxStatus.estimated);
    });

    test('an entry on a statement stays there', () async {
      final typed = await _save(_typed(3, -1000, 'Boulangerie'));
      Future<EntryStatus> status() async => (await _read(typed)).status;
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(99000),
        change: _change(),
      );
      final before = await _ledger();
      final batch = await _import([_line(4, -1000, 'CB BOULANGERIE')]);
      expect(await status(), EntryStatus.reconciled);
      // Nothing of the import was confirmed since: there is nothing to ask.
      await _store.imports.undo(batch, _change());
      expect(await status(), EntryStatus.reconciled);
      expect(await _ledger(), before);
    });

    test('what the bank said once is kept when it says less', () async {
      final typed = await _save(_typed(3, -500, null));
      final answers = {0: CompleteEntry(typed)};
      await _import([
        _line(3, -500, 'CB UN', reference: 'R1', balance: 9000),
      ], answers: answers);
      await _import([_line(3, -500, 'CB DEUX')], answers: answers);
      final row = (await _rows('SELECT * FROM "transaction"')).single;
      expect((row['external_ref'], row['balance_after_minor']), ('R1', 9000));
    });

    test('a purchase abroad is settled, whatever moved', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3));
      Future<void> settled(int minor, {String? reference}) async {
        final charged = Money(-100000, _tnd);
        final lines = [
          _line(
            4,
            minor,
            'CB HOTEL AFRICA', //
            original: charged,
            reference: reference,
          ),
        ];
        final asked = (await _said(lines)).single == 'ask';
        await _import(lines, answers: {if (asked) 0: CompleteEntry(typed)});
        final foreign = (await _read(typed)).foreign!;
        expect(foreign.status, FxStatus.realised);
        expect(foreign.rate, realisedRate(from: charged, to: _money(minor)));
      }

      // The very amount of the estimate, then another one.
      await settled(-3000, reference: 'R1');
      await settled(-3055, reference: 'R1');
    });

    test('the side of a transfer keeps its amount', () async {
      final sent = (await _store.entries.save([
        Transfer(
          fromId: _bank,
          toId: _other,
          day: _day(3),
          sent: _money(500),
          received: _money(500),
        ),
      ], _change())).single;
      final answers = {0: CompleteEntry(sent)};
      await _import([
        _line(3, -500, 'VIR LIVRET', reference: 'R1'),
      ], answers: answers);
      final lines = [_line(4, -450, 'VIR LIVRET', reference: 'R1')];
      expect(await _said(lines), ['ask']);
      await expectLater(_import(lines, answers: answers), throwsArgumentError);
    });

    group('a purchase that another account covers in part', () {
      late String id;

      setUp(() async {
        id = await _save(
          Payment(
            accountId: _bank,
            day: _day(3),
            amount: _money(-3200),
            splits: [Split(amount: _money(-3200))],
            payee: 'Bistrot',
            cover: (accountId: _other, amount: _money(700)),
          ),
        );
      });

      Future<List<Object?>> said() async => [
        for (final row in await _rows(
          'SELECT amount_minor, status FROM "transaction" '
          'WHERE deleted_at IS NULL ORDER BY amount_minor',
        ))
          (row['amount_minor'], row['status']),
      ];

      test('is known by the part of its own account', () async {
        final lines = [_line(4, -2500, 'CB BISTROT')];
        expect(await _said(lines), ['merge']);
        final before = await said();
        final batch = await _import(lines);
        expect(await said(), [
          (-3200, 'cleared'),
          (-700, 'pending'),
          (700, 'cleared'),
        ]);
        expect(await _said(lines), ['known']);
        await _store.imports.undo(batch, _change());
        expect(await said(), before);
      });

      test('is not known by what all of it was', () async {
        expect(await _said([_line(4, -3200, 'CB BISTROT')]), ['new']);
        // Nor does what arrived for it answer for anything.
        expect(await _said([_line(3, 700, 'VIR')]), ['new']);
      });

      test('takes the amount of the bank, less what was covered', () async {
        await _import([_line(4, -2500, 'CB BISTROT', reference: 'R1')]);
        final lines = [_line(4, -2400, 'CB BISTROT', reference: 'R1')];
        expect(await _said(lines), ['ask']);
        final batch = await _import(lines, answers: {0: CompleteEntry(id)});
        final read = await _read(id);
        expect(read.amount, _money(-3100));
        expect(read.own, _money(-2400));
        expect(read.splits.single.amount, _money(-3100));
        await _store.imports.undo(batch, _change());
        expect((await _read(id)).amount, _money(-3200));
        expect(await _store.health.check(), isEmpty);
      });

      test('once deleted, is not brought back by a later file', () async {
        await _import([_line(4, -2500, 'CB BISTROT', reference: 'R1')]);
        await _store.entries.delete(id, _change());
        expect(
          await _said([_line(4, -2500, 'CB BISTROT PARIS', reference: 'R1')]),
          ['known'],
        );
      });

      test('keeps the amount of the bank when it covers more', () async {
        await _import(
          [_line(4, -500, 'CB BISTROT', reference: 'R1')],
          answers: {0: const CreateEntry()},
        );
        // The line is one of its own until the user says that it is this one.
        final own = (await _entries()).firstWhere((one) => one.id != id);
        final lines = [_line(4, -2500, 'CB BISTROT', reference: 'R1')];
        final batch = await _import(
          lines,
          answers: {0: CompleteEntry(own.id!)},
        );
        final read = await _read(own.id!);
        await _save(
          Payment(
            id: read.id,
            accountId: _bank,
            day: read.day,
            amount: read.amount,
            splits: read.splits,
            payee: read.payee,
            rawText: read.rawText,
            cover: (accountId: _other, amount: _money(700)),
          ),
        );
        await _store.imports.undo(batch, _change());
        // 5,00 is less than the 7,00 that the other account gave.
        expect((await _read(own.id!)).amount, _money(-2500));
        expect(await _store.health.check(), isEmpty);
      });

      test('has its other part on the other account', () async {
        final lines = [_line(3, -700, 'CB BISTROT')];
        // It bears the name of its purchase: nothing is asked.
        expect(await _said(lines, account: _other), ['merge']);
        await _import(lines, account: _other);
        expect(await said(), [
          (-3200, 'pending'),
          (-700, 'cleared'),
          (700, 'pending'),
        ]);
        expect((await _read(id)).cover?.amount, _money(700));
      });
    });

    test('a reference counts within 10 days, on both sides', () async {
      await _save(_typed(12, -500, null));
      final id = (await _entries()).single.id!;
      await _import(
        [_line(12, -500, 'CB UN', reference: 'R1')],
        answers: {0: CompleteEntry(id)},
      );
      Future<List<String>> on(int day) =>
          _said([_line(day, -450, 'CB UN', reference: 'R1')]);
      expect(
        [await on(2), await on(22)],
        [
          ['ask'],
          ['ask'],
        ],
      );
      expect(
        [await on(1), await on(23)],
        [
          ['new'],
          ['new'],
        ],
      );
    });

    test('nor does another text bring back what the user deleted', () async {
      await _import([_line(3, -500, 'CB UN', reference: 'R1')]);
      await _store.entries.delete((await _entries()).single.id!, _change());
      expect(await _said([_line(3, -500, 'CB DEUX', reference: 'R1')]), [
        'known',
      ]);
    });

    test('an entry brought back after the undo is known again', () async {
      final lines = [_line(3, -500, 'CB UN')];
      final batch = await _import(lines);
      final id = (await _entries()).single.id!;
      await _store.imports.undo(batch, _change());
      expect(await _said(lines), ['new']);
      await _store.entries.bringBack(id, _change());
      expect(await _said(lines), ['known']);
    });

    test('a name that was taken back names nobody', () async {
      await _save(_typed(1, -100, 'Boucherie'));
      final payee = (await _store.payees.watch().first).single.id;
      await _store.payees.claim(payee, 'SARL DUPONT', _change());
      await _import([_line(8, -900, 'CB SARL DUPONT')]);
      Future<List<String?>> payees() async => [
        for (final entry in await _entries())
          if (entry is Payment) entry.payee,
      ];
      expect(await payees(), ['Boucherie', 'Boucherie']);
      for (final (day, table) in [(9, 'payee_alias'), (10, 'payee')]) {
        await _db.customStatement(
          'UPDATE $table SET deleted_at = CASE WHEN deleted_at IS NULL '
          'THEN 1 END',
        );
        await _import([_line(day, -900 - day, 'CB SARL DUPONT')]);
        expect((await payees()).first, isNull, reason: table);
        await _db.customStatement('UPDATE $table SET deleted_at = NULL');
      }
    });

    test('an amount that is confirmed is never replaced', () async {
      await _save(_typed(3, -1000, 'Boulangerie'));
      await _import([_line(3, -1000, 'CB BOULANGERIE', reference: 'R1')]);
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(99000),
        change: _change(),
      );
      final lines = [_line(5, -1200, 'CB BOULANGERIE', reference: 'R1')];
      expect(await _said(lines), ['ask']);
      final id = (await _entries()).single.id!;
      await expectLater(
        _import(lines, answers: {0: CompleteEntry(id)}),
        throwsArgumentError,
      );
    });

    test('one side of a transfer is completed, and keeps its link', () async {
      await _save(
        Transfer(
          fromId: _bank,
          toId: _other,
          day: _day(3),
          sent: _money(20000),
          received: _money(20000),
        ),
      );
      final before = await _ledger();
      final lines = [_line(4, -20000, 'VIR LIVRET')];
      expect(await _said(lines), ['ask']);
      final id = (await _entries()).single.id!;
      final batch = await _import(lines, answers: {0: CompleteEntry(id)});
      expect((await _entries()).single, isA<Transfer>());
      expect(await _said(lines), ['known']);
      await _store.imports.undo(batch, _change());
      expect(await _ledger(), before);
    });

    test('a line the user deleted does not come back', () async {
      final lines = [_line(3, -500, 'CB CAFE')];
      await _import(lines);
      await _store.entries.delete((await _entries()).single.id!, _change());
      expect(await _said(lines), ['known']);
    });

    test('nor does one that completed an entry they deleted', () async {
      final typed = await _save(_typed(3, -500, 'Café'));
      final lines = [_line(3, -500, 'CB CAFE')];
      await _import(lines);
      await _store.entries.delete(typed, _change());
      // Another import, undone, changes nothing to that.
      final other = await _import([_line(9, -900, 'CB TABAC')]);
      await _store.imports.undo(other, _change());
      expect(await _said(lines), ['known']);
    });

    test('a line is known wherever the user moved it in time', () async {
      final lines = [_line(20, -500, 'CB CAFE')];
      await _import(lines);
      final entry = (await _entries()).single as Payment;
      await _save(_typed(1, -500, null, id: entry.id));
      expect(await _said(lines), ['known']);
    });
  });

  group('one write', () {
    test('refuses the same file, until it is undone', () async {
      final lines = [_line(3, -500, 'CB CAFE')];
      final batch = await _import(lines, sha256: 'same');
      final at = now.add(Duration(minutes: _minute));
      expect(await _store.imports.importedAt('same'), at);
      await expectLater(
        _import(lines, sha256: 'same'),
        throwsA(isA<FileImported>().having((e) => e.at, 'at', at)),
      );
      await _store.imports.undo(batch, _change());
      expect(await _store.imports.importedAt('same'), isNull);
      expect(await _said(lines), ['new']);
      await _import(lines, sha256: 'same');
      expect(await _entries(), hasLength(1));
    });

    test('writes nothing when the ledger moved since the preview', () async {
      final file = await _chosen([
        _line(3, -500, 'CB CAFE'),
        _line(9, -900, 'CB TABAC'),
      ]);
      await _save(_typed(9, -900, 'Tabac'));
      final before = await _ledger();
      await expectLater(
        _store.imports.save(file, _change()),
        throwsA(isA<LedgerMoved>()),
      );
      expect(await _ledger(), before);
      expect(await _store.imports.watch().first, isEmpty);
    });

    test('writes nothing when an amount was confirmed meanwhile', () async {
      await _save(_typed(3, -1000, 'Boulangerie'));
      await _import([_line(3, -1000, 'CB BOULANGERIE', reference: 'R1')]);
      final id = (await _entries()).single.id!;
      final file = await _chosen(
        [_line(5, -1200, 'CB BOULANGERIE', reference: 'R1')],
        answers: {0: CompleteEntry(id)},
      );
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(99000),
        change: _change(),
      );
      final before = await _ledger();
      await expectLater(
        _store.imports.save(file, _change()),
        throwsA(isA<LedgerMoved>()),
      );
      expect(await _ledger(), before);
    });

    test('writes nothing when one line is refused', () async {
      final before = await _ledger();
      await expectLater(
        _import(
          [_line(3, -500, 'CB CAFE'), _line(4, -5000, 'RETRAIT DAB')],
          // In the same account.
          answers: {1: CreateWithdrawal(_bank)},
        ),
        throwsA(isA<EntryRefused>()),
      );
      expect(await _ledger(), before);
      expect(await _store.imports.watch().first, isEmpty);
    });

    test('takes only an answer to its question', () async {
      final typed = await _save(_typed(3, -500, 'Café'));
      final other = await _save(_typed(20, -700, 'Gym'));
      await _save(_typed(12, -700, null));
      final lines = [
        _line(3, -500, 'CB CAFE'),
        _line(9, 900, 'VIR DE PAUL'),
        _line(9, -900, 'CB TABAC'),
        _line(12, -700, 'CB LIVRES'),
      ];
      final file = await _chosen(lines, answers: {3: const CreateEntry()});
      for (final (place, choice) in <(int, LineChoice?)>[
        (0, null),
        (0, const CompleteEntry('another')),
        (1, CreateWithdrawal(_purse)),
        (2, CompleteEntry(typed)),
        (2, CompleteEntry(other)),
        (2, null),
        // It is asked about, and this one is not among what it may be.
        (3, CompleteEntry(other)),
      ]) {
        await expectLater(
          _store.imports.save(
            StatementImport(
              accountId: _bank,
              fileName: 'x',
              sha256: 'x',
              lines: [...file.lines]
                ..[place] = (seen: file.lines[place].seen, choice: choice),
            ),
            _change(),
          ),
          throwsArgumentError,
          reason: '$place $choice',
        );
      }
      await _store.imports.save(file, _change());
      final known = await _store.imports.judge(_bank, [lines.first]);
      await expectLater(
        _store.imports.save(
          StatementImport(
            accountId: _bank,
            fileName: 'x',
            sha256: 'x',
            lines: [(seen: known.single, choice: const CreateEntry())],
          ),
          _change(),
        ),
        throwsArgumentError,
      );
    });

    test('gives an entry to one line only', () async {
      final typed = await _save(_typed(3, -500, 'Chez Léa'));
      final lines = [_line(3, -500, 'CB CAFE'), _line(4, -500, 'CB TABAC')];
      expect(await _said(lines), ['ask', 'ask']);
      await expectLater(
        _import(
          lines,
          answers: {0: CompleteEntry(typed), 1: CompleteEntry(typed)},
        ),
        throwsArgumentError,
      );
      await _import(
        lines,
        answers: {0: CompleteEntry(typed), 1: const CreateEntry()},
      );
      expect(await _entries(), hasLength(2));
    });

    test('says what came of the file', () async {
      await _import([_line(2, -100, 'CB A')]);
      await _save(_typed(5, -500, 'Café'));
      final file = await _chosen(
        [
          _line(9, -900, 'CB TABAC'),
          _line(2, -100, 'CB A'),
          _line(5, -500, 'CB CAFE'),
          _line(6, -600, 'CB LEFT'),
          _line(7, -700, 'RETRAIT DAB'),
        ],
        answers: {3: const LeaveOut(), 4: CreateWithdrawal(_purse)},
        unreadable: 2,
      );
      final id = await _store.imports.save(file, _change());
      final record = (await _store.imports.watch().first).first;
      expect(record.id, id);
      expect(record.accountId, _bank);
      expect(record.fileName, 'releve.csv');
      expect(record.at, now.add(Duration(minutes: _minute)));
      expect(record.period, (first: _day(2), last: _day(9)));
      expect(record.rows, 7);
      expect(record.created, 2);
      expect(record.known, 1);
      expect(record.completed, 1);
      expect(record.leftOut, 3);
      // 5,00 written, out of the 27,00 that no file had brought before.
      expect(record.coverage, 1851);
    });

    test('measures what was written before, and nothing else', () async {
      Future<int?> last(String account) async =>
          (await _store.imports.watchLatest().first)[account]?.coverage;
      // Left out: the ledger had nothing of it.
      await _save(_typed(5, -500, 'Café'));
      await _import(
        [_line(5, -500, 'CB CAFE'), _line(6, -1500, 'CB LEFT')],
        answers: {1: const LeaveOut()},
      );
      expect(await last(_bank), 2500);
      // An earlier file brought it: that says nothing of what was written.
      final entry = (await _entries()).single;
      await _store.entries.delete(entry.id!, _change());
      await _import([_line(5, -500, 'CB CAFE')]);
      expect(await last(_bank), isNull);
      await _import([_line(8, -100, 'CB B')]);
      expect(await last(_bank), 0);
      // The bank changed its text, and the user says that it is the same.
      final booked = [_line(8, -100, 'CB B LYON'), _line(9, -300, 'CB TABAC')];
      final former = await _store.imports.judge(_bank, booked);
      final it = (former.first as AskLine).entries.single.id;
      await _save(_typed(9, -300, 'Tabac'));
      await _import(booked, answers: {0: CompleteEntry(it)});
      expect(await last(_bank), 10000);
      // The other side of a transfer is money that this account did not have.
      await _save(_typed(3, -20000, 'Livret'));
      final came = [_line(4, 20000, 'VIR DE BANQUE')];
      final seen = await _store.imports.judge(_other, came);
      final peer = (seen.single as NewLine).peerId!;
      await _import(came, account: _other, answers: {0: JoinTransfer(peer)});
      expect(await last(_other), 0);
    });

    test('knows a line that a file brought to another account', () async {
      await _import([_line(5, -500, 'CB CAFE')], account: _other);
      final came = (await _entries()).single as Payment;
      await _store.entries.save([
        Payment(
          id: came.id,
          accountId: _bank,
          day: came.day,
          amount: came.amount,
          splits: came.splits,
          payee: came.payee,
          rawText: came.rawText,
          source: came.source,
        ),
      ], _change());
      await _import([_line(5, -500, 'CB CAFE')]);
      expect(await _entries(), hasLength(1));
      expect(
        (await _store.imports.watchLatest().first)[_bank]?.coverage,
        isNull,
      );
    });

    test('says how complete each account was, by its last file', () async {
      expect(await _store.imports.watchLatest().first, isEmpty);
      await _save(_typed(5, -500, 'Café'));
      final first = await _import([_line(5, -500, 'CB CAFE')]);
      await _import([_line(2, -100, 'CB A')], account: _other);
      final second = await _import([
        _line(5, -500, 'CB CAFE'),
        _line(9, -1500, 'CB TABAC'),
      ]);
      Future<Map<String, (String, int?)>> latest() async => {
        for (final MapEntry(:key, :value)
            in (await _store.imports.watchLatest().first).entries)
          key: (value.id, value.coverage),
      };
      final now = await latest();
      expect(now.keys, unorderedEquals([_bank, _other]));
      expect(now[_bank], (second, 0));
      expect(now[_other]?.$2, 0);
      await _store.imports.undo(second, _change());
      expect((await latest())[_bank], (first, 10000));
    });
  });

  /// Whether each row is to review, and was paid by card.
  Future<List<(Object?, Object?)>> marks() async => [
    for (final row in await _rows(
      'SELECT is_to_review AS r, is_by_card AS c FROM "transaction" '
      'WHERE deleted_at IS NULL ORDER BY amount_minor',
    ))
      (row['r'], row['c']),
  ];

  test('a file leaves what the user said of an entry', () async {
    await _save(_typed(5, -500, 'Café', isToReview: true, isByCard: true));
    await _import([_line(5, -500, 'CB CAFE')]);
    expect(await marks(), [(1, 1)]);
  });

  group('two lines that are one transfer', () {
    final left = [_line(3, -20000, 'VIR LIVRET')];
    final came = [_line(4, 20000, 'VIR DE BANQUE')];

    /// Takes the other side that the guard names for the only line of a file.
    Future<String> join(List<StatementLine> lines, {String? account}) async {
      final seen = await _store.imports.judge(account ?? _bank, lines);
      return await _import(
        lines,
        account: account,
        answers: {0: JoinTransfer((seen.single as NewLine).peerId!)},
      );
    }

    Future<Transfer> transfer() async => (await _entries()).first as Transfer;

    test('become one, and are spending or income no more', () async {
      final typed = await _save(
        _typed(3, -20000, 'Livret', note: 'Vacances', tags: {'été'}),
      );
      await join(came, account: _other);
      final one = (await _store.entries.read(typed))! as Transfer;
      expect((one.fromId, one.toId), (_bank, _other));
      expect((one.sent, one.received), (_money(20000), _money(20000)));
      expect((one.day, one.arrivalDay), (_day(3), _day(4)));
      expect(one.note, 'Vacances');
      expect(one.tags, {'été'});
      final parts = await _rows(
        'SELECT id FROM transaction_split WHERE deleted_at IS NULL',
      );
      expect(parts, isEmpty);
      expect(await _balance(_bank), _money(80000));
      expect(await _balance(_other), _money(120000));
      expect(await _said(came, account: _other), ['known']);
    });

    test('keep the words of the typed one, on either side', () async {
      final typed = await _save(
        _typed(4, 20000, 'Banque', note: 'Prime', tags: {'été'}),
      );
      final seen = await _store.imports.judge(_other, left);
      await _import(
        [...left, _line(9, -500, 'CB')],
        account: _other,
        answers: {0: JoinTransfer((seen.single as NewLine).peerId!)},
      );
      final one = (await _entries()).whereType<Transfer>().single;
      expect(one.id, isNot(typed));
      expect(one.note, 'Prime');
      expect(one.tags, {'été'});
      final record = (await _store.imports.watch().first).first;
      expect((record.created, record.completed), (2, 0));
    });

    test('are two payments again once that file is undone', () async {
      await _save(
        _typed(
          3,
          -20000,
          'Livret',
          isToReview: true,
          isByCard: false,
          splits: [
            Split(amount: _money(-1), categoryId: _categories[0], memo: 'a'),
            Split(amount: _money(-19999), categoryId: _categories[1]),
          ],
        ),
      );
      final before = await _ledger();
      final batch = await join(came, account: _other);
      // The mark is of both sides, and the card of none (`LED-017`).
      expect(await marks(), [(1, null), (1, null)]);
      await _store.imports.undo(batch, _change());
      expect(await _ledger(), before);
      expect(await _said(came, account: _other), ['new']);
    });

    test('keep the side of the file that stays', () async {
      for (final isFirst in [true, false]) {
        final first = await _import(left);
        final between = await _ledger();
        final second = await join(came, account: _other);
        await _store.imports.undo(isFirst ? first : second, _change());
        if (!isFirst) expect(await _ledger(), between);
        final kept = (await _entries()).single as Payment;
        expect(kept.accountId, isFirst ? _other : _bank);
        expect(kept.amount, _money(isFirst ? 20000 : -20000));
        expect(kept.splits.single.amount, kept.amount);
        expect(await _balance(_bank), _money(isFirst ? 100000 : 80000));
        expect(await _balance(_other), _money(isFirst ? 120000 : 100000));
        expect(await _said(left), [if (isFirst) 'new' else 'known']);
        expect(await _said(came, account: _other), [
          if (isFirst) 'known' else 'new',
        ]);
        await _store.imports.undo(isFirst ? second : first, _change());
        expect(await _entries(), isEmpty);
      }
    });

    test('take the line of the other bank too, undone in any order', () async {
      for (final isOwnFirst in [true, false]) {
        final typed = await _save(
          _typed(
            3,
            -20000,
            'Livret',
            isToReview: true,
            isByCard: true,
            splits: [
              Split(amount: _money(-5000), categoryId: _categories[0]),
              Split(amount: _money(-15000), categoryId: _categories[1]),
            ],
          ),
        );
        final before = await _ledger();
        final joined = await join(came, account: _other);
        final seen = (await _store.imports.judge(_bank, left)).single;
        expect((seen as MergeLine).entry.id, typed);
        final own = await _import(left, answers: {0: CompleteEntry(typed)});
        expect(await _said(left), ['known']);
        await _store.imports.undo(isOwnFirst ? own : joined, _change());
        expect(await _said(left), [if (isOwnFirst) 'merge' else 'known']);
        await _store.imports.undo(isOwnFirst ? joined : own, _change());
        expect(await _ledger(), before);
        await _store.entries.delete(typed, _change());
      }
    });

    test('keep what each bank said, whatever is done to the two', () async {
      Future<List<Object?>> said() async => [
        for (final row in await _rows(
          'SELECT description_raw AS t, booked_on AS b FROM "transaction" '
          'WHERE deleted_at IS NULL ORDER BY amount_minor',
        ))
          (row['t'], row['b']),
      ];
      final first = await _import(left);
      await join(came, account: _other);
      const both = [
        ('VIR LIVRET', '2026-12-03'),
        ('VIR DE BANQUE', '2026-12-04'),
      ];
      expect(await said(), both);
      final one = await transfer();
      await _store.entries.save([
        Transfer(
          id: one.id,
          fromId: one.fromId,
          toId: one.toId,
          day: _day(5),
          sent: _money(20100),
          received: _money(20100),
          note: 'Vacances',
        ),
      ], _change());
      expect(await said(), both);
      await _store.imports.undo(first, _change());
      expect(await said(), [both.last]);
    });

    test('part with the amount the user typed since', () async {
      final typed = await _save(
        _typed(
          3,
          -20000,
          'Livret',
          splits: [
            Split(amount: _money(-5000), categoryId: _categories[0]),
            Split(amount: _money(-15000), categoryId: _categories[1]),
          ],
        ),
      );
      final batch = await join(came, account: _other);
      await _store.entries.save([
        Transfer(
          id: typed,
          fromId: _bank,
          toId: _other,
          day: _day(3),
          sent: _money(1000),
          received: _money(1000),
        ),
      ], _change());
      await _store.imports.undo(batch, _change());
      final left = await _read(typed);
      expect(left.amount, _money(-1000));
      expect([for (final s in left.splits) s.amount.minor], [-250, -750]);
      expect(await _entries(), hasLength(1));
    });

    test('part once they were turned round, or sent abroad', () async {
      final dinars = await _store.accounts.save(
        Account(
          name: 'Dinars',
          type: AccountType.savings,
          country: 'TN',
          opening: Money(0, _tnd),
          openingDay: today.addDays(-90),
        ),
        _change(),
      );
      for (final (day, from, to, received) in [
        (3, _other, _bank, _money(20000)),
        (13, _bank, dinars, Money(66000, _tnd)),
      ]) {
        final typed = await _save(_typed(day, -20000, 'Livret'));
        final batch = await join([
          _line(day, 20000, 'VIR DE BANQUE'),
        ], account: _other);
        await _store.entries.save([
          Transfer(
            id: typed,
            fromId: from,
            toId: to,
            day: _day(day),
            sent: _money(20000),
            received: received,
          ),
        ], _change());
        await _store.imports.undo(batch, _change());
        final left = await _read(typed);
        expect(left.accountId, _bank);
        expect(left.amount, _money(to == _bank ? 20000 : -20000));
        expect(left.splits.single.amount, left.amount);
        expect(
          await _rows('SELECT id FROM conversion WHERE deleted_at IS NULL'),
          isEmpty,
        );
        await _store.entries.delete(typed, _change());
      }
    });

    test('leave no exchange behind, parted while they were deleted', () async {
      final dinars = await _store.accounts.save(
        Account(
          name: 'Dinars',
          type: AccountType.savings,
          country: 'TN',
          opening: Money(0, _tnd),
          openingDay: today.addDays(-90),
        ),
        _change(),
      );
      final typed = await _save(_typed(3, -20000, 'Livret'));
      final batch = await join(came, account: _other);
      await _store.entries.save([
        Transfer(
          id: typed,
          fromId: _bank,
          toId: dinars,
          day: _day(3),
          sent: _money(20000),
          received: Money(66000, _tnd),
        ),
      ], _change());
      await _store.entries.delete(typed, _change());
      await _store.imports.undo(batch, _change());
      await _store.entries.bringBack(typed, _change());
      expect((await _read(typed)).amount, _money(-20000));
      expect(
        await _rows('SELECT id FROM conversion WHERE deleted_at IS NULL'),
        isEmpty,
      );
    });

    test('stay deleted when the user deleted them', () async {
      final typed = await _save(_typed(3, -20000, 'Livret'));
      final batch = await join(came, account: _other);
      await _store.entries.delete(typed, _change());
      await _store.imports.undo(batch, _change());
      expect(await _entries(), isEmpty);
      // Brought back, it is the payment that it was.
      await _store.entries.bringBack(typed, _change());
      expect((await _read(typed)).amount, _money(-20000));
      expect(await _entries(), hasLength(1));
    });

    test('ask when one of the two is on a statement', () async {
      final typed = await _save(_typed(3, -20000, 'Livret'));
      final batch = await join(came, account: _other);
      Future<void> confirm(String account, int stated) =>
          _store.accounts.reconcile(
            account,
            day: _day(10),
            stated: _money(stated),
            change: _change(),
          );
      await confirm(_other, 120000);
      final before = await _ledger();
      await expectLater(
        _store.imports.undo(batch, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      expect(await _ledger(), before);
      await _store.imports.undo(batch, _change(), evenReconciled: true);
      expect((await _entries()).single.id, typed);

      final again = await join(came, account: _other);
      await confirm(_bank, 80000);
      // The one that stays is no transfer any more.
      await expectLater(
        _store.imports.undo(again, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      await _store.imports.undo(again, _change(), evenReconciled: true);
      expect((await _read(typed)).status, EntryStatus.reconciled);
      expect((await _read(typed)).amount, _money(-20000));
    });

    test('keep an amount that an earlier file gave one of them', () async {
      final typed = await _save(_typed(3, -20100, null));
      final answers = {0: CompleteEntry(typed)};
      await _import([
        _line(3, -20100, 'VIR', reference: 'R1'),
      ], answers: answers);
      final settled = await _import([
        _line(3, -20000, 'VIR LIVRET', reference: 'R1'),
      ], answers: answers);
      await join(came, account: _other);
      await _store.imports.undo(settled, _change());
      expect((await transfer()).sent, _money(20000));
      expect((await transfer()).received, _money(20000));
    });

    test('are never proposed with a payment that is more than that', () async {
      final payments = <Payment>[
        _typed(
          3,
          -20000,
          'A',
          fees: [Fee(accountId: _bank, amount: _money(1))],
        ),
        _typed(3, -20000, 'B', isExpectedBack: true),
        // A leg of a transfer is no expense: the mark would be lost.
        _typed(3, -20000, 'E', isOccasional: true),
      ];

      Future<String?> peer(List<StatementLine> lines, String account) async {
        final seen = await _store.imports.judge(account, lines);
        return (seen.single as NewLine).peerId;
      }

      // One that a shop paid back, though nobody waited for it.
      final bought = await _save(_typed(3, -20000, 'C'));
      expect(await peer(came, _other), bought);
      final refund = await _save(_typed(4, 300, 'C'));
      await _store.repayments.link(bought, refund, _change());
      expect(await peer(came, _other), isNull);
      // What is gone repays nothing.
      await _store.entries.delete(refund, _change());
      expect(await peer(came, _other), bought);
      await _store.entries.delete(bought, _change());
      final advance = await _save(_typed(2, -20000, 'D'));
      final returned = await _save(_typed(3, 20000, 'D'));
      final went = [_line(3, -20000, 'VIR')];
      expect(await peer(went, _other), returned);
      await _store.repayments.link(advance, returned, _change());
      expect(await peer(went, _other), isNull);
      await _store.entries.delete(advance, _change());
      expect(await peer(went, _other), returned);
      await _store.entries.delete(returned, _change());
      for (final payment in payments) {
        final id = await _save(payment);
        expect(await peer(came, _other), isNull, reason: payment.payee);
        await _store.entries.delete(id, _change());
      }
      // One in another currency, at the very amount.
      await _rate(3, '3.3333');
      final hotel = await _save(await _hotel(3));
      expect(await peer([_line(3, 3000, 'VIR')], _other), isNull);
      await _store.entries.delete(hotel, _change());
      // What a count of the cash found missing.
      await _store.counts.save(
        _purse,
        counted: _money(100300),
        expected: _money(100000),
        change: _change(),
      );
      final now = StatementLine(
        line: 1,
        day: today,
        amount: _money(-300),
        label: 'VIR',
      );
      expect(await peer([now], _other), isNull);
      // What repaid a purchase.
      final lent = await _save(_typed(1, -700, 'Paul', isExpectedBack: true));
      final back = await _save(_typed(3, 700, 'Paul'));
      expect(await peer([_line(3, -700, 'VIR')], _other), back);
      await _store.repayments.link(lent, back, _change());
      expect(await peer([_line(3, -700, 'VIR')], _other), isNull);
    });

    test('are joined to the side that was named, and no other', () async {
      await _save(_typed(3, -20000, 'Livret'));
      final other = await _save(_typed(12, -20000, 'Autre'));
      for (final (lines, peer) in [
        (came, other),
        ([_line(20, 777, 'VIR')], other),
      ]) {
        await expectLater(
          _import(lines, account: _other, answers: {0: JoinTransfer(peer)}),
          throwsArgumentError,
        );
      }
    });
  });

  group('how the files of a bank are read', () {
    StatementProfile profile(StatementLayout layout, {String? account}) =>
        StatementProfile(
          accountId: account ?? _bank,
          name: 'releve.csv',
          format: ImportFormat.csv,
          layout: layout,
          encoding: 'windows-1252',
          delimiter: ';',
        );
    List<Object?> said(StatementProfile? found) => [
      found?.name, found?.format, found?.encoding, found?.delimiter, //
      found?.layout.columns, found?.layout.firstRow, found?.layout.dayOrder,
      found?.layout.decimalMark, found?.layout.isInverted,
      found?.layout.directions,
    ];

    test('is remembered whole, for one account and one format', () async {
      for (final layout in [
        const StatementLayout(
          columns: {
            StatementField.day: 0,
            StatementField.debit: 3,
            StatementField.credit: 4,
            StatementField.label: 1,
            StatementField.reference: 5,
            StatementField.balance: 6,
          },
          firstRow: 7,
          dayOrder: DayOrder.monthFirst,
          decimalMark: ',',
        ),
        const StatementLayout(
          columns: {
            StatementField.day: 0,
            StatementField.amount: 1,
            StatementField.direction: 2,
          },
          directions: (debit: 'Débit', credit: 'Crédit'),
        ),
        // The texts of the one before are gone.
        const StatementLayout(
          columns: {StatementField.day: 2, StatementField.amount: 1},
          isInverted: true,
        ),
      ]) {
        final id = await _store.profiles.save(profile(layout), _change());
        final found = await _store.profiles.of(_bank, ImportFormat.csv);
        expect(found!.id, id);
        expect(said(found), said(profile(layout)));
      }
      expect(await _rows('SELECT id FROM import_profile'), hasLength(1));
      expect(await _store.profiles.of(_bank, ImportFormat.xlsx), isNull);
      expect(await _store.profiles.of(_other, ImportFormat.csv), isNull);
    });

    test('says which way the money goes', () async {
      Future<Object?> of(StatementLayout layout) async {
        await _store.profiles.save(profile(layout), _change());
        final rows = await _rows(
          'SELECT sign_convention s FROM import_profile',
        );
        return rows.single['s'];
      }

      const day = {StatementField.day: 0};
      expect(
        await of(
          const StatementLayout(columns: {...day, StatementField.debit: 1}),
        ),
        'debit_credit_columns',
      );
      const amount = {...day, StatementField.amount: 1};
      expect(await of(const StatementLayout(columns: amount)), 'signed');
      expect(
        await of(const StatementLayout(columns: amount, isInverted: true)),
        'inverted',
      );
      expect(
        await of(
          const StatementLayout(
            columns: {...amount, StatementField.direction: 2},
            directions: (debit: 'D', credit: 'C'),
          ),
        ),
        'direction_column',
      );
      expect(
        (await _rows('SELECT type_values t FROM import_profile')).single['t'],
        '{"debit":["D"],"credit":["C"]}',
      );
      await expectLater(
        _store.profiles.save(
          profile(const StatementLayout(columns: day)),
          _change(),
        ),
        throwsArgumentError,
      );
    });

    test('is kept with the import it served', () async {
      const layout = StatementLayout(
        columns: {StatementField.day: 0, StatementField.amount: 1},
      );
      final id = await _store.profiles.save(profile(layout), _change());
      await _store.imports.save(
        StatementImport(
          accountId: _bank,
          fileName: 'x',
          sha256: 'x',
          lines: const [],
          unreadable: 1,
          profileId: id,
        ),
        _change(),
      );
      final row = (await _rows('SELECT * FROM import_batch')).single;
      expect(row['profile_id'], id);
      expect((await _store.imports.watch().first).single.period, isNull);
    });
  });

  group('an undo', () {
    test('ENG-015 vector 5: 40 created and 9 completed go back', () async {
      final typed = [
        for (var i = 0; i < 9; i++)
          await _save(
            _typed(
              1 + i,
              -(1000 + i),
              'Shop ${'abcdefghi'[i]}x',
              note: i.isEven ? 'note $i' : null,
              splits: i % 3 == 0
                  ? [
                      Split(amount: _money(-400), categoryId: _categories[0]),
                      Split(
                        amount: _money(-(600 + i)),
                        categoryId: _categories[1],
                      ),
                    ]
                  : null,
            ),
          ),
      ];
      final before = await _ledger();
      final batch = await _import([
        for (var i = 0; i < 9; i++)
          _line(2 + i, -(1000 + i), 'CB SHOP ${'ABCDEFGHI'[i]}X', balance: i),
        for (var i = 0; i < 40; i++) _line(1 + i % 20, -(5000 + i), 'CB N$i'),
      ]);
      final record = (await _store.imports.watch().first).single;
      expect((record.created, record.completed), (40, 9));
      expect(await _entries(), hasLength(49));
      await _store.imports.undo(batch, _change());
      expect(await _ledger(), before);
      expect({for (final e in await _entries()) e.id}, typed.toSet());
      expect(
        await _rows(
          'SELECT id FROM "transaction" WHERE deleted_at IS NOT NULL',
        ),
        hasLength(40),
      );
      expect(await _store.imports.watch().first, isEmpty);
      // Again does nothing.
      await _store.imports.undo(batch, _change());
      expect(await _ledger(), before);
    });

    test('gives an estimate back to its rate, as it is by then', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3, parts: [-70000, -30000]));
      final batch = await _import([
        _line(5, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ]);
      await _rate(3, '2.5');
      await _store.imports.undo(batch, _change());
      final after = await _read(typed);
      expect(after.amount, _money(-4000));
      expect(after.foreign!.status, FxStatus.estimated);
      expect(after.status, EntryStatus.pending);
      expect([for (final s in after.splits) s.amount.minor], [-2800, -1200]);
    });

    test('leaves what the user changed since', () async {
      final typed = await _save(_typed(3, -500, 'Café', note: 'old'));
      final batch = await _import([_line(4, -500, 'CB CAFE')]);
      await _save(_typed(3, -650, 'Café', id: typed, note: 'new'));
      await _store.imports.undo(batch, _change());
      final after = await _read(typed);
      expect(after.amount, _money(-650));
      expect(after.splits.single.amount, _money(-650));
      expect(after.note, 'new');
      final row = (await _rows('SELECT * FROM "transaction"')).single;
      expect(row['import_hash'], isNull);
      expect(row['booked_on'], isNull);
      expect(row['search_text'], 'new');
    });

    test('keeps the shares of an entry divided again since', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3));
      final batch = await _import([
        _line(5, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ]);
      final held = await _read(typed);
      await _save(
        _typed(
          3,
          -3055,
          'Hotel Africa',
          id: typed,
          foreign: held.foreign,
          splits: [
            for (final (i, (minor, part)) in [
              (-1528, -50000),
              (-1527, -50000),
            ].indexed)
              Split(
                amount: _money(minor),
                original: Money(part, _tnd),
                categoryId: _categories[i],
              ),
          ],
        ),
      );
      await _store.imports.undo(batch, _change());
      final after = await _read(typed);
      expect(after.amount, _money(-3000));
      expect([for (final s in after.splits) s.amount.minor], [-1500, -1500]);
      expect(
        [for (final s in after.splits) s.categoryId],
        [_categories[0], _categories[1]],
      );
    });

    test(
      'keeps the amount of a purchase that waited and was divided',
      () async {
        final typed = await _save(await _hotel(3));
        final batch = await _import(
          [_line(5, -3055, 'CB HOTEL AFRICA')],
          answers: {0: CompleteEntry(typed)},
        );
        final held = await _read(typed);
        await _save(
          _typed(
            3,
            -3055,
            'Hotel Africa',
            id: typed,
            foreign: held.foreign,
            splits: [
              for (final (minor, part) in [(-1528, -50000), (-1527, -50000)])
                Split(amount: _money(minor), original: Money(part, _tnd)),
            ],
          ),
        );
        await _store.imports.undo(batch, _change());
        final after = await _read(typed);
        expect(after.amount, _money(-3055));
        expect(after.foreign!.status, FxStatus.realised);
        expect(after.splits, hasLength(2));
      },
    );

    test('of the first of two leaves the amount of the second', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3));
      final before = await _ledger();
      final charged = Money(-100000, _tnd);
      final first = await _import([
        _line(4, -3055, 'CB HOTEL AFRICA', original: charged),
      ]);
      // The bank writes it otherwise once it is booked.
      final booked = [_line(4, -3055, 'HOTEL AFR TUNIS')];
      expect(await _said(booked), ['ask']);
      final second = await _import(booked, answers: {0: CompleteEntry(typed)});
      await _store.imports.undo(first, _change());
      expect((await _read(typed)).amount, _money(-3055));
      expect((await _read(typed)).foreign!.status, FxStatus.realised);
      expect((await _read(typed)).rawText, 'HOTEL AFR TUNIS');
      expect(await _said(booked), ['known']);

      // Undone in its turn, the second leaves nothing of either.
      await _store.imports.undo(second, _change());
      expect(await _ledger(), before);
    });

    test('knows which import came first, whatever the clock says', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3));
      final before = await _ledger();
      final first = await _import([
        _line(4, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ]);
      final between = await _ledger();
      final file = await _chosen(
        [_line(4, -3055, 'HOTEL AFR TUNIS')],
        answers: {0: CompleteEntry(typed)},
      );
      final now = _change();
      var serial = 0;
      String older() =>
          '00000000-0000-7000-8000-${'${++serial}'.padLeft(12, '0')}';
      final second = await _store.imports.save(
        file,
        Change(at: now.at, today: now.today, newId: older),
      );
      final after = await _ledger();
      // The last first, then the first first.
      await _store.imports.undo(second, _change());
      expect(await _ledger(), between);
      final again = await _store.imports.save(
        await _chosen(
          [_line(4, -3055, 'HOTEL AFR TUNIS')],
          answers: {0: CompleteEntry(typed)},
        ),
        Change(at: now.at, today: now.today, newId: older),
      );
      expect(await _ledger(), after);
      await _store.imports.undo(first, _change());
      expect((await _read(typed)).foreign!.status, FxStatus.realised);
      expect((await _read(typed)).rawText, 'HOTEL AFR TUNIS');
      await _store.imports.undo(again, _change());
      expect(await _ledger(), before);
    });

    test('of the first of three hands over to the next one', () async {
      final typed = await _save(_typed(3, -500, null));
      final before = await _ledger();
      final batches = <String>[];
      for (final label in ['CB UN', 'CB DEUX', 'CB TROIS']) {
        batches.add(
          await _import(
            [_line(3, -500, label)],
            answers: {0: CompleteEntry(typed)},
          ),
        );
      }
      await _store.imports.undo(batches[1], _change());
      expect((await _read(typed)).rawText, 'CB TROIS');
      // The first and the last follow each other now.
      await _store.imports.undo(batches[0], _change());
      expect((await _read(typed)).rawText, 'CB TROIS');
      await _store.imports.undo(batches[2], _change());
      expect(await _ledger(), before);
    });

    test('of the first keeps what a statement said between', () async {
      final typed = await _save(_typed(3, -500, null));
      final answers = {0: CompleteEntry(typed)};
      final first = await _import([_line(3, -500, 'CB UN')], answers: answers);
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(99500),
        change: _change(),
      );
      final second = await _import([
        _line(3, -500, 'CB DEUX'),
      ], answers: answers);
      // The second still shows it: there is nothing to ask yet.
      await _store.imports.undo(first, _change());
      await _store.imports.undo(second, _change(), evenReconciled: true);
      expect((await _read(typed)).status, EntryStatus.reconciled);
      expect((await _read(typed)).rawText, isNull);
    });

    test('of both asks about an amount confirmed between them', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3));
      final first = await _import([
        _line(4, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ]);
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(96945),
        change: _change(),
      );
      final second = await _import(
        [_line(4, -3055, 'HOTEL AFR TUNIS')],
        answers: {0: CompleteEntry(typed)},
      );
      await _store.imports.undo(first, _change());
      await expectLater(
        _store.imports.undo(second, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      await _store.imports.undo(second, _change(), evenReconciled: true);
      final after = await _read(typed);
      expect(after.amount, _money(-3055));
      expect(after.status, EntryStatus.reconciled);
      expect(after.rawText, isNull);
    });

    test('of both gives back what was confirmed before them', () async {
      final typed = await _save(_typed(3, -500, null));
      final answers = {0: CompleteEntry(typed)};
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(99500),
        change: _change(),
      );
      final first = await _import([_line(3, -500, 'CB UN')], answers: answers);
      // Changed since, it is on no statement any more.
      await _save(_typed(3, -600, null, id: typed), evenReconciled: true);
      final before = (await _read(typed)).status;
      final second = await _import([
        _line(3, -600, 'CB DEUX'),
      ], answers: answers);
      expect((await _read(typed)).status, EntryStatus.cleared);
      await _store.imports.undo(first, _change());
      await _store.imports.undo(second, _change());
      expect((await _read(typed)).status, before);
    });

    test('says nothing on the account an entry moved to', () async {
      final typed = await _save(_typed(3, -500, null));
      final answers = {0: CompleteEntry(typed)};
      await _import([
        _line(3, -500, 'CB UN', reference: 'R1'),
      ], answers: answers);
      final second = await _import([
        _line(3, -500, 'CB DEUX', reference: 'R2'),
      ], answers: answers);
      final entry = await _read(typed);
      await _save(
        Payment(
          id: typed,
          accountId: _other,
          day: entry.day,
          amount: entry.amount,
          splits: entry.splits,
        ),
      );
      final moved = (await _rows('SELECT * FROM "transaction"')).single;
      await _store.imports.undo(second, _change());
      final row = (await _rows('SELECT * FROM "transaction"')).single;
      for (final name in [
        'external_ref',
        'import_hash',
        'status',
        'booked_on',
      ]) {
        expect(row[name], moved[name], reason: name);
      }
      expect(row['external_ref'], isNull);
    });

    test('gives each part back to the cent', () async {
      final typed = await _save(
        _typed(
          3,
          -1000,
          'Marché',
          splits: [
            Split(amount: _money(-5), categoryId: _categories[0]),
            Split(amount: _money(-995), categoryId: _categories[1]),
          ],
        ),
      );
      final first = await _import([
        _line(3, -1000, 'CB MARCHE', reference: 'R1'),
      ]);
      final second = await _import(
        [_line(3, -100, 'CB MARCHE', reference: 'R1')],
        answers: {0: CompleteEntry(typed)},
      );
      Future<List<int>> parts() async => [
        for (final part in (await _read(typed)).splits) part.amount.minor,
      ];
      expect(await parts(), isNot([-5, -995]));
      await _store.imports.undo(second, _change());
      expect(await parts(), [-5, -995]);
      await _store.imports.undo(first, _change());
      expect(await parts(), [-5, -995]);
    });

    test('asks about a new entry that was confirmed', () async {
      final batch = await _import([_line(3, -500, 'CB UN')]);
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(99500),
        change: _change(),
      );
      await expectLater(
        _store.imports.undo(batch, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      expect(await _entries(), hasLength(1));
      await _store.imports.undo(batch, _change(), evenReconciled: true);
      expect(await _entries(), isEmpty);
    });

    test('of two keeps the amount typed between them', () async {
      final typed = await _save(_typed(3, -500, 'Café'));
      final first = await _import([_line(3, -500, 'CB CAFE', reference: 'R1')]);
      await _save(_typed(3, -450, 'Café', id: typed));
      final second = await _import(
        [_line(3, -480, 'CB CAFE', reference: 'R1')],
        answers: {0: CompleteEntry(typed)},
      );
      Future<int> amount() async => (await _read(typed)).amount.minor;
      expect(await amount(), -480);
      await _store.imports.undo(first, _change());
      expect(await amount(), -480);
      await _store.imports.undo(second, _change());
      expect(await amount(), -450);
      expect((await _read(typed)).rawText, isNull);
      expect((await _read(typed)).status, EntryStatus.pending);
    });

    test('asks nothing about what the user deleted', () async {
      final typed = await _save(_typed(3, -1000, 'Boulangerie'));
      final batch = await _import([_line(3, -1000, 'CB BOULANGERIE')]);
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(99000),
        change: _change(),
      );
      await _store.entries.delete(typed, _change(), evenReconciled: true);
      await _store.imports.undo(batch, _change());
      // Brought back, it is still what the statement confirmed.
      await _store.entries.bringBack(typed, _change());
      expect((await _read(typed)).status, EntryStatus.reconciled);
      expect((await _read(typed)).amount, _money(-1000));
    });

    test('of two, the last first, gives everything back', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3));
      final before = await _ledger();
      final first = await _import([
        _line(4, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ]);
      final between = await _ledger();
      final second = await _import(
        [_line(4, -3055, 'HOTEL AFR TUNIS')],
        answers: {0: CompleteEntry(typed)},
      );
      await _store.imports.undo(second, _change());
      expect(await _ledger(), between);
      await _store.imports.undo(first, _change());
      expect(await _ledger(), before);
    });

    test('takes a fee and a repayment with it', () async {
      final lent = await _save(_typed(1, -3000, 'Paul', isExpectedBack: true));
      final batch = await _import([
        _line(3, 3000, 'VIR DE PAUL'),
        _line(4, -500, 'CB CAFE'),
      ]);
      final entries = await _entries();
      final paid = entries.singleWhere((e) => e.day == _day(3)) as Payment;
      final coffee = entries.singleWhere((e) => e.day == _day(4)) as Payment;
      await _store.repayments.link(lent, paid.id!, _change());
      await _save(
        _typed(
          4,
          -500,
          null,
          id: coffee.id,
          fees: [Fee(accountId: _bank, amount: _money(70))],
        ),
      );
      Future<int> awaited() async =>
          (await _store.entries
                  .watchFound(const EntryFilter(isAwaited: true), limit: 9)
                  .first)
              .count;
      expect(await awaited(), 0);
      await _store.imports.undo(batch, _change());
      expect([for (final e in await _entries()) e.id], [lent]);
      expect(await awaited(), 1);
      expect(await _balance(_bank), _money(97000));
    });

    test('asks once a statement confirmed something of it', () async {
      final typed = await _save(_typed(3, -500, 'Café'));
      final batch = await _import([
        _line(4, -500, 'CB CAFE'),
        _line(5, -700, 'CB TABAC'),
      ]);
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(98800),
        change: _change(),
      );
      final before = await _ledger();
      await expectLater(
        _store.imports.undo(batch, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      expect(await _ledger(), before);
      await _store.imports.undo(batch, _change(), evenReconciled: true);
      final left = (await _entries()).single as Payment;
      expect(left.id, typed);
      expect(left.status, EntryStatus.reconciled);
      expect(await _said([_line(5, -700, 'CB TABAC')]), ['new']);
    });

    test('asks even when only a completed entry was confirmed', () async {
      await _rate(3, '3.3333');
      final typed = await _save(await _hotel(3));
      final batch = await _import([
        _line(5, -3055, 'CB HOTEL AFRICA', original: Money(-100000, _tnd)),
      ]);
      await _store.accounts.reconcile(
        _bank,
        day: _day(10),
        stated: _money(96945),
        change: _change(),
      );
      await expectLater(
        _store.imports.undo(batch, _change()),
        throwsA(isA<EntryReconciled>()),
      );
      await _store.imports.undo(batch, _change(), evenReconciled: true);
      final after = await _read(typed);
      expect(after.amount, _money(-3055));
      expect(after.foreign!.status, FxStatus.realised);
      expect(after.status, EntryStatus.reconciled);
      expect(after.rawText, isNull);
    });

    test('leaves the other imports alone', () async {
      final first = await _import([_line(3, -500, 'CB CAFE')]);
      await _import([_line(4, -600, 'CB TABAC')]);
      await _store.imports.undo(first, _change());
      expect((await _entries()).single.day, _day(4));
      expect(await _store.imports.watch().first, hasLength(1));
    });
  });
}
