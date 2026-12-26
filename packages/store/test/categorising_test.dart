import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/categoriser.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The category that a line of a bank is given (`ENG-005`, `ENG-026`).
late StoreDatabase _db;
late Store _store;
late String _bank;
late String _purse;
late Map<String, String> _ids;
int _minute = 0;
int _files = 0;

final Currency _eur = Currency.of('EUR');

Change _change() => changeAt(++_minute);
Money _money(int minor) => Money(minor, _eur);

Future<String> _account(String name, AccountType type) => _store.accounts.save(
  Account(
    name: name,
    type: type,
    country: 'FR',
    opening: _money(1000000),
    openingDay: today.addDays(-900),
  ),
  _change(),
);

String _id(String category) =>
    _ids[category] ?? (throw ArgumentError.value(category));

/// A purchase the user typed, with the category they chose.
Future<String> _typed(
  String payee,
  String? category, {
  Day? day,
  String? id,
  String? text,
  List<Split>? splits,
  List<Fee> fees = const [],
}) async => (await _store.entries.save([
  Payment(
    id: id,
    accountId: _bank,
    day: day ?? today.addDays(-40),
    amount: _money(-1000),
    payee: payee,
    rawText: text,
    fees: fees,
    splits:
        splits ??
        [
          Split(
            amount: _money(-1000),
            categoryId: _id(category!),
            source: CategorySource.user,
          ),
        ],
  ),
], _change())).single;

/// The entries that [labels] became, in their order, each of another amount.
Future<List<Payment>> _import(List<String> labels, {int sign = -1}) async {
  final verdicts = await _store.imports.judge(_bank, [
    for (final (i, label) in labels.indexed)
      StatementLine(
        line: i,
        day: today.addDays(-3),
        amount: _money(sign * (7000 + 100 * _files + i)),
        label: label,
      ),
  ]);
  final batch = await _store.imports.save(
    StatementImport(
      accountId: _bank,
      fileName: 'releve.csv',
      sha256: 'file ${++_files}',
      lines: [
        for (final seen in verdicts) (seen: seen, choice: const CreateEntry()),
      ],
    ),
    _change(),
  );
  final rows = await _db
      .customSelect(
        'SELECT id FROM "transaction" WHERE import_batch_id = ?1 '
        'ORDER BY amount_minor DESC',
        variables: [Variable(batch)],
      )
      .get();
  return [for (final row in rows) await _read(row.read('id'))];
}

Future<Payment> _read(String id) async =>
    (await _store.entries.read(id))! as Payment;

(String?, CategorySource, int?) _said(Payment entry) {
  final part = entry.splits.single;
  final name = _ids.entries.where((one) => one.value == part.categoryId);
  return (name.firstOrNull?.key, part.source, part.confidence);
}

Future<(String?, CategorySource, int?)> _given(String label) async =>
    _said((await _import([label])).single);

Future<Map<String, int>?> _hits(String word) async => {
  for (final MapEntry(:key, :value)
      in ((await _db.wordHits({word}))[word] ?? const {}).entries)
    _ids.entries.singleWhere((one) => one.value == key).key: value,
};

Future<String> _payee(String name) async => (await _store.payees.watch().first)
    .singleWhere((one) => one.name == name)
    .id;

const (String?, CategorySource, int?) _nothing = (
  null,
  CategorySource.none,
  null,
);

void main() {
  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    _db = StoreDatabase(memory());
    addTearDown(_db.close);
    _store = Store(_db);
    await _store.identity.createOwner(owner, _change());
    _bank = await _account('Courant', AccountType.current);
    _purse = await _account('Poche', AccountType.cash);
    _ids = {
      for (final one in await _store.categories.watch().first)
        if (one.parentId != null) one.nameKey!.split('.').last: one.id!,
    };
  });

  /// Five in one category and one in another, at six bakers.
  Future<void> bakers() async {
    for (final (i, name) in [
      'Paul', 'Kayser', 'du Coin', 'Martin', 'Poilâne', 'Rouge', //
    ].indexed) {
      await _typed('Boulangerie $name', i == 5 ? 'restaurants' : 'groceries');
    }
  }

  test('ENG-005 vector 6: the words of what the user confirmed', () async {
    await bakers();
    expect(await _given('CB BOULANGERIE DU PORT 21/12'), (
      'groceries',
      CategorySource.words,
      8333,
    ));
  });

  test('ENG-005 vector 8: a shop nobody knows has no category', () async {
    await bakers();
    expect(await _given('ZXQ 4471'), _nothing);
  });

  test('ENG-026 vector 8: what came from another app teaches', () async {
    await _store.entries.save([
      for (var i = 0; i < 400; i++)
        Payment(
          accountId: _bank,
          day: today.addDays(-40),
          amount: _money(-1000 - i),
          rawText: 'MONOPRIX',
          splits: [
            Split(
              amount: _money(-1000 - i),
              categoryId: _id(i < 380 ? 'groceries' : 'pharmacy'),
              source: CategorySource.imported,
            ),
          ],
        ),
    ], _change());
    expect(await _given('MONOPRIX GAMBETTA'), (
      'groceries',
      CategorySource.words,
      9500,
    ));
  });

  test('below the floor nothing is applied', () async {
    await _typed('Pressing Bleu', 'groceries');
    await _typed('Pressing Vert', 'groceries');
    expect(await _given('CB PRESSING ROSE'), _nothing);
  });

  group('a payee the bank names', () {
    late String payee;
    setUp(() async {
      await _typed('Chez Léa', 'restaurants');
      payee = await _payee('Chez Léa');
      await _store.payees.claim(payee, 'CB LEA SARL', _change());
    });

    test(
      'ENG-005 vector 9: its usual category goes before the words',
      () async {
        await bakers();
        await _store.payees.claim(payee, 'CB BOULANGERIE LEA', _change());
        await _store.payees.setUsualCategory(payee, _id('pharmacy'), _change());
        final entry = (await _import(['CB BOULANGERIE LEA'])).single;
        expect(_said(entry), ('pharmacy', CategorySource.payeeDefault, null));
        expect(entry.payee, 'Chez Léa');
      },
    );

    test('ENG-005 vector 3: four of five confirmed teach', () async {
      for (final category in ['groceries', 'restaurants', 'restaurants']) {
        await _typed('Chez Léa', category);
      }
      expect(await _given('CB LEA SARL'), (
        'restaurants',
        CategorySource.learned,
        7500,
      ));
      await _typed('Chez Léa', 'restaurants');
      expect((await _given('CB LEA SARL')).$3, 8000);
    });

    test('ENG-005 vector 4: two of two minds teach nothing', () async {
      await _typed('Chez Léa', 'groceries');
      expect(await _given('CB LEA SARL'), _nothing);
    });

    test('what is older than twelve months is forgotten', () async {
      final day = Day(today.year - 1, today.month, today.day);
      await _typed('Chez Léa', 'restaurants', day: day.addDays(-1));
      expect((await _given('CB LEA SARL')).$2, CategorySource.none);
      await _typed('Chez Léa', 'restaurants', day: day);
      expect((await _given('CB LEA SARL')).$2, CategorySource.learned);
    });
  });

  test('money out is no income, and money in no expense', () async {
    await bakers();
    for (var i = 0; i < 3; i++) {
      await _store.entries.save([
        Payment(
          accountId: _bank,
          day: today.addDays(-40),
          amount: _money(200000 + i),
          payee: 'Employeur',
          splits: [
            Split(
              amount: _money(200000 + i),
              categoryId: _id('salary'),
              source: CategorySource.user,
            ),
          ],
        ),
      ], _change());
    }
    Future<(String?, CategorySource, int?)> given(
      int sign,
      String label,
    ) async => _said((await _import([label], sign: sign)).single);
    expect((await given(1, 'VIR EMPLOYEUR')).$1, 'salary');
    expect(await given(-1, 'VIR EMPLOYEUR'), _nothing);
    expect((await given(-1, 'CB BOULANGERIE X')).$1, 'groceries');
    expect(await given(1, 'CB BOULANGERIE X'), _nothing);
    // The usual category of the payee is held to the same.
    final payee = await _payee('Employeur');
    await _store.payees.claim(payee, 'VIR EMPLOYEUR', _change());
    await _store.payees.setUsualCategory(payee, _id('salary'), _change());
    expect(await given(1, 'VIR EMPLOYEUR'), (
      'salary',
      CategorySource.payeeDefault,
      null,
    ));
    expect(await given(-1, 'VIR EMPLOYEUR'), _nothing);
  });

  test('an archived category is given to nothing', () async {
    await bakers();
    await _store.categories.archive(_id('groceries'), _change());
    expect(await _given('CB BOULANGERIE DU PORT'), _nothing);
  });

  test('what the app guessed teaches nothing, in a file or after', () async {
    await bakers();
    final before = await _hits('BOULANGERIE');
    expect(before, {'groceries': 5, 'restaurants': 1});
    for (final entry in await _import([
      for (var i = 0; i < 4; i++) 'CB BOULANGERIE NORD $i',
    ])) {
      expect(_said(entry), ('groceries', CategorySource.words, 8333));
    }
    expect(await _hits('BOULANGERIE'), before);
  });

  test('a line that completes an entry leaves its category', () async {
    await bakers();
    final id = await _typed('Boulangerie Lune', 'pharmacy', day: today);
    final seen = (await _store.imports.judge(_bank, [
      StatementLine(
        line: 1,
        day: today,
        amount: _money(-1000),
        label: 'CB BOULANGERIE LUNE',
      ),
    ])).single;
    expect(seen, isA<MergeLine>());
    await _store.imports.save(
      StatementImport(
        accountId: _bank,
        fileName: 'releve.csv',
        sha256: 'other',
        lines: [(seen: seen, choice: CompleteEntry(id))],
      ),
      _change(),
    );
    expect(_said(await _read(id)), ('pharmacy', CategorySource.user, null));
    // The text of the bank is its label from now on, and says the same.
    expect(await _hits('LUNE'), {'pharmacy': 1});
  });

  test('how sure the app was follows its category, and only it', () async {
    await bakers();
    final entry = (await _import(['CB BOULANGERIE DU PORT'])).single;
    Future<Payment> save(Split part) async {
      final changed = Payment(
        id: entry.id,
        accountId: entry.accountId,
        day: entry.day,
        amount: entry.amount,
        splits: [part],
        rawText: entry.rawText,
        source: entry.source,
        status: entry.status,
        note: 'un mot',
      );
      await _store.entries.save([changed], _change());
      return await _read(entry.id!);
    }

    // As the form does, which knows the source and not the number.
    const said = ('groceries', CategorySource.words, 8333);
    final same = await save(
      Split(
        amount: entry.amount,
        categoryId: _id('groceries'),
        source: CategorySource.words,
      ),
    );
    expect((same.note, _said(same)), ('un mot', said));
    expect(_said(await save(same.splits.single)), said);
    final other = await save(
      Split(
        amount: entry.amount,
        categoryId: _id('pharmacy'),
        source: CategorySource.user,
      ),
    );
    expect(_said(other), ('pharmacy', CategorySource.user, null));
  });

  group('the count of the words', () {
    test('ENG-026 vector 7: each part of a purchase counts', () async {
      await _typed(
        'Monoprix Gambetta',
        null,
        splits: [
          for (final category in ['groceries', 'groceries', 'pharmacy', null])
            Split(
              amount: _money(-250),
              categoryId: category == null ? null : _id(category),
              source: category == null
                  ? CategorySource.none
                  : CategorySource.user,
            ),
        ],
      );
      expect(await _hits('MONOPRIX'), {'groceries': 2, 'pharmacy': 1});
      expect(await _hits('GAMBETTA'), {'groceries': 2, 'pharmacy': 1});
    });

    test('a part that was taken away teaches no more', () async {
      final id = await _typed(
        'Monoprix',
        null,
        splits: [
          for (final category in ['groceries', 'pharmacy'])
            Split(
              amount: _money(-500),
              categoryId: _id(category),
              source: CategorySource.user,
            ),
        ],
      );
      expect(await _hits('MONOPRIX'), {'groceries': 1, 'pharmacy': 1});
      await _typed('Monoprix', 'groceries', id: id);
      expect(await _hits('MONOPRIX'), {'groceries': 1});
    });

    test('what the user confirmed counts, whoever chose it', () async {
      await _typed(
        'Monoprix',
        null,
        splits: [
          Split(
            amount: _money(-1000),
            categoryId: _id('groceries'),
            source: CategorySource.words,
          ),
        ],
      );
      expect(await _hits('MONOPRIX'), isEmpty);
      await _db.customStatement(
        'UPDATE transaction_split SET confirmed_at = 1',
      );
      expect(await _hits('MONOPRIX'), {'groceries': 1});
    });

    test('the text of the bank goes before the name of the payee', () async {
      await _typed('Chez Léa', 'restaurants', text: 'CB SARL DUPONT 21/11');
      expect((await _db.wordHits()).keys, ['DUPONT']);
    });

    test('an entry that is deleted teaches again once it is back', () async {
      final id = await _typed('Monoprix', 'groceries');
      await _store.entries.delete(id, _change());
      expect(await _hits('MONOPRIX'), isEmpty);
      await _store.entries.bringBack(id, _change());
      expect(await _hits('MONOPRIX'), {'groceries': 1});
    });

    test('nor does a fee that a file completed', () async {
      await _typed(
        'Monoprix',
        'groceries',
        day: today,
        fees: [Fee(accountId: _bank, amount: _money(135))],
      );
      final seen = (await _store.imports.judge(_bank, [
        StatementLine(
          line: 1,
          day: today,
          amount: _money(-135),
          label: 'COMMISSION INTERVENTION',
        ),
      ])).single;
      final fee = switch (seen) {
        MergeLine(:final entry) => entry.id,
        AskLine(:final entries) => entries.single.id,
        _ => fail('not known'),
      };
      await _store.imports.save(
        StatementImport(
          accountId: _bank,
          fileName: 'releve.csv',
          sha256: 'fee',
          lines: [(seen: seen, choice: CompleteEntry(fee))],
        ),
        _change(),
      );
      expect((await _db.wordHits()).keys, ['MONOPRIX']);
    });

    test('merged categories add up', () async {
      await bakers();
      await _store.categories.merge(
        from: _id('restaurants'),
        into: _id('groceries'),
        change: _change(),
      );
      expect(await _hits('BOULANGERIE'), {'groceries': 6});
    });

    test('a payee that changes its name changes its words', () async {
      await _typed('Monoprix', 'groceries');
      await _store.payees.rename(await _payee('Monoprix'), 'Lidl', _change());
      expect(await _hits('MONOPRIX'), isEmpty);
      expect(await _hits('LIDL'), {'groceries': 1});
    });

    test('a fee and the difference of a cash count teach nothing', () async {
      await _typed(
        'Monoprix',
        'groceries',
        fees: [Fee(accountId: _bank, amount: _money(100))],
      );
      await _store.counts.save(
        _purse,
        counted: _money(900000),
        expected: _money(1000000),
        change: _change(),
      );
      // The user may say where the difference went: the app chose what for.
      final id =
          (await _db
                  .customSelect(
                    'SELECT adjustment_transaction_id AS id FROM cash_count',
                  )
                  .getSingle())
              .read<String>('id');
      final found = await _read(id);
      await _store.entries.save([
        Payment(
          id: id,
          accountId: found.accountId,
          day: found.day,
          amount: found.amount,
          splits: found.splits,
          payee: 'Tirelire',
        ),
      ], _change());
      final all = await _db.wordHits();
      expect(all.keys, ['MONOPRIX']);
      expect(all['MONOPRIX'], {_id('groceries'): 1});
      final known = await _db.payeeMemories(today);
      expect(
        [
          for (final one in known.values)
            if (one.confirmed.isNotEmpty) one.confirmed,
        ],
        [
          {_id('groceries'): 1},
        ],
      );
    });
  });
}
