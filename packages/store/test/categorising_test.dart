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
  int minor = -1000,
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
    amount: _money(minor),
    payee: payee,
    rawText: text,
    fees: fees,
    splits:
        splits ??
        [
          Split(
            amount: _money(minor),
            categoryId: _id(category!),
            source: CategorySource.user,
          ),
        ],
  ),
], _change())).single;

/// The entries that [labels] became, in their order, each of another amount.
Future<List<Payment>> _import(
  List<String> labels, {
  int sign = -1,
  int daysAgo = 3,
}) async {
  final verdicts = await _store.imports.judge(_bank, [
    for (final (i, label) in labels.indexed)
      StatementLine(
        line: i,
        day: today.addDays(-daysAgo),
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
    // Each part of a purchase counts.
    test('eng_026_v_7', () async {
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

  group('what was last bought from a payee', () {
    Future<String?> last(String payee) async {
      final id = await _store.guesses.lastBought(await _payee(payee));
      return _ids.entries.where((one) => one.value == id).firstOrNull?.key;
    }

    test('is the newest purchase, whenever it was typed', () async {
      await _typed('Zorglub', 'groceries', day: today.addDays(-2));
      await _typed('Zorglub', 'pets', day: today.addDays(-9));
      await _typed('Autre', 'restaurants', day: today);
      expect(await last('Zorglub'), 'groceries');
      final newest = await _typed(
        'Zorglub',
        'pets',
        minor: -10,
        day: today.addDays(-2),
        fees: [Fee(accountId: _bank, amount: _money(900))],
      );
      expect(await last('Zorglub'), 'pets');
      await _store.entries.delete(newest, _change());
      expect(await last('Zorglub'), 'groceries');
    });

    test('of several parts, the largest', () async {
      Future<String> parts(int pets, int groceries, {String? id}) => _typed(
        'Zorglub',
        null,
        id: id,
        splits: [
          for (final (category, minor) in [
            ('pets', pets),
            ('groceries', groceries),
          ])
            Split(
              amount: _money(minor),
              categoryId: _id(category),
              source: CategorySource.user,
            ),
        ],
      );
      final id = await parts(-300, -700);
      expect(await last('Zorglub'), 'groceries');
      // One that was taken away is none.
      await _typed('Zorglub', 'pets', id: id, minor: -500);
      expect(await last('Zorglub'), 'pets');
    });

    test('is never money that came in, nor what can not be picked', () async {
      Future<void> comes(String category) async => await _store.entries.save([
        Payment(
          accountId: _bank,
          day: today,
          amount: _money(500),
          payee: 'Zorglub',
          splits: [
            Split(
              amount: _money(500),
              categoryId: _id(category),
              source: CategorySource.user,
            ),
          ],
        ),
      ], _change());
      await comes('salary');
      await comes('pets');
      await _typed('Zorglub', 'salary');
      expect(await last('Zorglub'), isNull);
      await _typed('Zorglub', 'groceries');
      await _typed('Zorglub', 'restaurants', day: today);
      expect(await last('Zorglub'), 'restaurants');
      await _store.categories.archive(_id('restaurants'), _change());
      expect(await last('Zorglub'), 'groceries');
    });

    test('waits for no rate', () async {
      await _store.entries.save([
        Payment(
          accountId: _bank,
          day: today,
          amount: _money(0),
          foreign: ForeignAmount(
            original: Money(-20000, Currency.of('TND')),
            status: FxStatus.unconverted,
          ),
          payee: 'Zorglub',
          splits: [
            Split(
              amount: _money(0),
              categoryId: _id('groceries'),
              source: CategorySource.user,
            ),
          ],
        ),
      ], _change());
      expect(await last('Zorglub'), 'groceries');
    });
  });

  group('to learn from today on', () {
    Future<void> forget() => _store.settings.write(
      SettingKey.learnsSince,
      '${_change().at.millisecondsSinceEpoch}',
      now: now,
    );

    test('what was chosen before teaches nothing, and stays', () async {
      final ids = [
        for (var i = 0; i < 4; i++) await _typed('Zorglub', 'groceries'),
      ];
      expect((await _given('ZORGLUB')).$1, 'groceries');
      final payee = await _payee('Zorglub');
      await forget();
      expect(await _hits('ZORGLUB'), isEmpty);
      expect(await _given('ZORGLUB 12'), _nothing);
      expect((await _db.payeeMemories(today))[payee]!.confirmed, isEmpty);
      expect(await _db.timesChosen(payee, _id('groceries')), 0);
      for (final id in ids) {
        expect(_said(await _read(id)).$1, 'groceries');
      }
      await _typed('Zorglub', 'groceries');
      expect(await _hits('ZORGLUB'), {'groceries': 1});
    });

    test('the usual category of a payee teaches nothing', () async {
      Future<String> usual({String? id}) => _typed(
        'Zorglub',
        null,
        id: id,
        splits: [
          Split(
            amount: _money(-1000),
            categoryId: _id('groceries'),
            source: CategorySource.payeeDefault,
          ),
        ],
      );
      final id = await usual();
      expect(await _hits('ZORGLUB'), isEmpty);
      await usual(id: id);
      expect(await _hits('ZORGLUB'), isEmpty);
      await _typed('Zorglub', 'groceries', id: id);
      expect(await _hits('ZORGLUB'), {'groceries': 1});
      await usual(id: id);
      expect(await _hits('ZORGLUB'), isEmpty);
    });

    test('what is said again of an old one teaches', () async {
      final typed = await _typed('Monoprix', 'groceries');
      final same = await _typed('Picard', 'groceries');
      for (final payee in ['Naturalia', 'Biocoop']) {
        await _typed(
          payee,
          null,
          splits: [
            Split(
              amount: _money(-1000),
              categoryId: _id('groceries'),
              source: CategorySource.words,
            ),
          ],
        );
      }
      await forget();
      await _typed('Monoprix', 'restaurants', id: typed);
      // Its day changed, not what was said of it.
      await _typed('Picard', 'groceries', id: same, day: today);
      final waiting = await _store.guesses.watch().first;
      Guess of(String payee) =>
          waiting.singleWhere((one) => one.payee == payee);
      await _store.guesses.correct(of('Naturalia'), _id('pets'), _change());
      await _store.guesses.confirm(of('Biocoop'), _change());
      expect(await _hits('MONOPRIX'), {'restaurants': 1});
      expect(await _hits('PICARD'), isEmpty);
      expect(await _hits('NATURALIA'), {'pets': 1});
      expect(await _hits('BIOCOOP'), {'groceries': 1});
    });

    test('what the app did is not newer than the word of the user', () async {
      // One of a ledger of before, where a choice had no moment of its own.
      await _typed('Monoprix', 'groceries');
      await _db.customStatement(
        'UPDATE transaction_split SET confirmed_at = NULL',
      );
      expect(await _hits('MONOPRIX'), {'groceries': 1});
      await forget();
      expect(await _hits('MONOPRIX'), isEmpty);
      // Its day changed, not what was said of it.
      final one = (await _store.entries.watchLatest(limit: 1).first).single;
      await _typed('Monoprix', 'groceries', id: one.id, day: today);
      expect(await _hits('MONOPRIX'), isEmpty);
    });
  });

  group('the list of the app', () {
    test('ENG-005 vector 7: a trade that nobody met', () async {
      final entry = (await _import(['PHARMACIE CENTRALE'])).single;
      expect(_said(entry), ('pharmacy', CategorySource.starter, 5000));
      expect(entry.splits.single.evidence, {'PHARMACIE'});
      final guess = (await _store.guesses.watch().first).single;
      expect(guess.source, CategorySource.starter);
    });

    test('ENG-026 vector 6: what the user says comes first', () async {
      for (var i = 0; i < 4; i++) {
        await _typed('Pharmacie du port', 'pets');
      }
      final said = await _given('PHARMACIE CENTRALE');
      expect(said, ('pets', CategorySource.words, 10000));
    });

    test('ENG-026 vector 5: two words that do not agree say nothing', () async {
      const label = 'BOULANGERIE CAFE DU PORT';
      expect(await _given(label), _nothing);
      // They agree once the two are one category.
      await _store.categories.merge(
        from: _id('coffee'),
        into: _id('bakery'),
        change: _change(),
      );
      expect(await _given(label), ('bakery', CategorySource.starter, 5000));
    });

    test('follows a category through its merges, and its new name', () async {
      for (final (from, into) in [('pharmacy', 'doctor'), ('doctor', 'care')]) {
        await _store.categories.merge(
          from: _id(from),
          into: _id(into),
          change: _change(),
        );
      }
      await _db.customStatement(
        "UPDATE category SET name = 'Soins', name_key = NULL "
        "WHERE id = '${_id('care')}'",
      );
      expect((await _given('PHARMACIE CENTRALE')).$1, 'care');
      await _store.categories.archive(_id('care'), _change());
      expect(await _given('PHARMACIE CENTRALE'), _nothing);
    });

    test('money in is no purchase, and a salary no expense', () async {
      expect(await _given('SALAIRE DECEMBRE'), _nothing);
      final paid = (await _import(['SALAIRE DECEMBRE'], sign: 1)).single;
      expect(_said(paid), ('salary', CategorySource.starter, 5000));
      final back = (await _import(['PHARMACIE CENTRALE'], sign: 1)).single;
      expect(_said(back), _nothing);
    });

    test('a category whose first name is not known is not found', () async {
      await _db.customStatement(
        "UPDATE category SET seed_key = NULL WHERE id = '${_id('pharmacy')}'",
      );
      expect(await _given('PHARMACIE CENTRALE'), _nothing);
    });

    test('a guess of the list teaches nothing until it is confirmed', () async {
      await _import(['PHARMACIE A', 'PHARMACIE B', 'PHARMACIE C']);
      expect(await _hits('PHARMACIE'), isEmpty);
      for (final guess in await _store.guesses.watch().first) {
        await _store.guesses.confirm(guess, _change());
      }
      expect(await _hits('PHARMACIE'), {'pharmacy': 3});
      final said = await _given('PHARMACIE D');
      expect(said, ('pharmacy', CategorySource.words, 10000));
    });
  });

  group('while an entry is typed', () {
    Future<Categorised> asked(
      String payee, {
      CategoryKind kind = CategoryKind.expense,
    }) => _store.guesses.suggest(
      // The amount often comes after the name.
      RuleSubject(
        amount: _money(0),
        accountId: _bank,
        day: today,
        source: EntrySource.manual,
        payee: payee,
      ),
      kind: kind,
      today: today,
    );

    /// Saves what the form shows once [asked] has answered.
    Future<String> save(
      String payee,
      Categorised found, {
      bool isConfirmed = false,
    }) => _typed(
      payee,
      null,
      splits: [
        Split(
          amount: _money(-1000),
          categoryId: found.categoryId,
          source: found.source,
          confidence: found.confidence,
          evidence: found.words,
          isConfirmed: isConfirmed,
        ),
      ],
    );

    test('its name says the category, without an amount yet', () async {
      final found = await asked('Pharmacie du port');
      expect(found.categoryId, _id('pharmacy'));
      expect(found.source, CategorySource.starter);
      expect(found.confidence, 5000);
      expect(found.words, {'PHARMACIE'});
      final income = await asked(
        'Pharmacie du port',
        kind: CategoryKind.income,
      );
      expect(income.categoryId, isNull);
      final salary = await asked('Salaire', kind: CategoryKind.income);
      expect(salary.categoryId, _id('salary'));
    });

    test('a payee that is known is asked about first', () async {
      for (var i = 0; i < 2; i++) {
        await _typed('Pharmacie du port', 'pets');
      }
      final found = await asked('  pharmacie du PORT ');
      expect(found.categoryId, _id('pets'));
      expect(found.source, CategorySource.learned);
    });

    test('what is not sure is offered, and nothing given', () async {
      final found = await asked('Boulangerie café');
      expect(found.categoryId, isNull);
      expect([
        for (final one in found.suggested) one.categoryId,
      ], unorderedEquals([_id('bakery'), _id('coffee')]));
    });

    test('saved as it was found, it waits and teaches nothing', () async {
      for (final name in ['A', 'B', 'C']) {
        await save('Pharmacie $name', await asked('Pharmacie $name'));
      }
      expect(await _hits('PHARMACIE'), isEmpty);
      expect(await _store.guesses.count().first, 3);
      expect(await _store.guesses.kept(), (kept: 0, all: 0));
    });

    test('accepted, it is as good as confirmed in the list', () async {
      for (var i = 0; i < 2; i++) {
        await save(
          'Pharmacie A',
          await asked('Pharmacie A'),
          isConfirmed: true,
        );
      }
      expect(await _hits('PHARMACIE'), {'pharmacy': 2});
      expect(await _store.guesses.count().first, 0);
      expect(await _store.guesses.kept(), (kept: 2, all: 2));
      // Agreeing is not choosing by hand.
      expect(
        await _store.guesses.asksAlways(
          await _payee('Pharmacie A'),
          _id('pharmacy'),
        ),
        isFalse,
      );
    });

    test('another one chosen instead counts as not kept', () async {
      final found = await asked('Pharmacie A');
      await _typed(
        'Pharmacie A',
        null,
        splits: [
          Split(
            amount: _money(-1000),
            categoryId: _id('pets'),
            source: CategorySource.user,
            proposedId: found.categoryId,
          ),
        ],
      );
      expect(await _hits('PHARMACIE'), {'pets': 1});
      expect(await _store.guesses.kept(), (kept: 0, all: 1));
    });

    test('accepted when it is opened again, and only once', () async {
      final id = await save('Pharmacie A', await asked('Pharmacie A'));
      Future<Object?> confirmedAt() async =>
          (await _db.select(_db.transactionSplitTable).get())
              .singleWhere((row) => row.transactionId == id)
              .confirmedAt;
      Future<void> saveAgain({required bool isConfirmed}) => _typed(
        'Pharmacie A',
        null,
        id: id,
        splits: [
          Split(
            amount: _money(-1000),
            categoryId: _id('pharmacy'),
            source: CategorySource.starter,
            isConfirmed: isConfirmed,
          ),
        ],
      );
      await saveAgain(isConfirmed: false);
      expect(await confirmedAt(), isNull);
      await saveAgain(isConfirmed: true);
      final first = await confirmedAt();
      expect(first, isNotNull);
      await saveAgain(isConfirmed: true);
      expect(await confirmedAt(), first);
      final part = (await _read(id)).splits.single;
      expect(part.confidence, 5000);
      expect(part.evidence, {'PHARMACIE'});
    });

    test('only what the app found can be confirmed', () async {
      final id = await _typed(
        'Chez Léa',
        null,
        splits: [
          Split(
            amount: _money(-1000),
            categoryId: _id('restaurants'),
            source: CategorySource.user,
            isConfirmed: true,
          ),
        ],
      );
      expect((await _read(id)).splits.single.isConfirmed, isFalse);
    });
  });

  group('the word of the user', () {
    Future<List<Guess>> waiting() => _store.guesses.watch().first;

    Future<void> confirmAll() async {
      for (final guess in await waiting()) {
        await _store.guesses.confirm(guess, _change());
      }
    }

    test('what was found waits, the most frequent first', () async {
      await bakers();
      for (var i = 0; i < 3; i++) {
        await _typed('Chez Léa', 'restaurants');
      }
      await _store.payees.claim(
        await _payee('Chez Léa'),
        'CB LEA SARL',
        _change(),
      );
      await _import(['CB BOULANGERIE X 12/12', 'ZXQ 4471']);
      await _import(['CB LEA SARL 14/12', 'CB LEA SARL 15/12']);
      final (first, second) = switch (await waiting()) {
        [final one, final two] => (one, two),
        final other => fail('${other.length} groups'),
      };
      expect((first.payee, first.count), ('Chez Léa', 2));
      expect(first.payeeId, await _payee('Chez Léa'));
      expect(first.categoryId, _id('restaurants'));
      expect(first.source, CategorySource.learned);
      expect(first.confidence, 10000);
      expect((second.payee, second.label), (null, 'BOULANGERIE X'));
      expect(second.payeeId, isNull);
      expect(second.words, {'BOULANGERIE'});
      expect((second.categoryId, second.count), (_id('groceries'), 1));
      expect(await _store.guesses.count().first, 3);
    });

    test('one payee is one group, whatever the bank wrote', () async {
      for (var i = 0; i < 3; i++) {
        await _typed('Chez Léa', 'restaurants');
      }
      final id = await _payee('Chez Léa');
      await _store.payees.claim(id, 'CB LEA SARL', _change());
      await _store.payees.claim(id, 'CB LEA PLAGE', _change());
      await _import(['CB LEA SARL 14/12', 'CB LEA PLAGE 15/12']);
      expect((await waiting()).single.count, 2);
    });

    test('the reason shown is the one of the newest', () async {
      await bakers();
      await _import(['CB BOULANGERIE X']);
      await _typed('Autre', 'groceries', text: 'CB BOULANGERIE Z');
      await _import(['CB BOULANGERIE X'], daysAgo: 9);
      final guess = (await waiting()).single;
      expect((guess.count, guess.confidence), (2, 8333));
    });

    test('confirmed, it teaches and waits no more, until the undo', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      expect(entry.splits.single.isConfirmed, isFalse);
      final done = await _store.guesses.confirm(
        (await waiting()).single,
        _change(),
      );
      expect(await waiting(), isEmpty);
      expect(await _hits('BOULANGERIE'), {'groceries': 6, 'restaurants': 1});
      final read = await _read(entry.id!);
      expect(read.splits.single.isConfirmed, isTrue);
      expect(_said(read), ('groceries', CategorySource.words, 8333));
      await _store.guesses.undo(done, _change());
      expect(await waiting(), hasLength(1));
      expect(await _hits('BOULANGERIE'), {'groceries': 5, 'restaurants': 1});
    });

    test('corrected, the group is what the user said', () async {
      await bakers();
      final entries = [
        ...await _import(['CB BOULANGERIE X 11/12', 'CB BOULANGERIE X 12/12']),
      ];
      final done = await _store.guesses.correct(
        (await waiting()).single,
        _id('restaurants'),
        _change(),
      );
      for (final entry in entries) {
        expect(_said(await _read(entry.id!)), (
          'restaurants',
          CategorySource.user,
          null,
        ));
      }
      expect(await waiting(), isEmpty);
      final said = (await _read(entries.first.id!)).splits.single;
      expect(said.evidence, isEmpty);
      expect(await _hits('BOULANGERIE'), {'groceries': 5, 'restaurants': 3});
      await _store.guesses.undo(done, _change());
      final back = await _read(entries.first.id!);
      expect(_said(back), ('groceries', CategorySource.words, 8333));
      expect(back.splits.single.evidence, {'BOULANGERIE'});
      expect((await waiting()).single.count, 2);
    });

    test('an undo leaves what the user changed since', () async {
      await bakers();
      final [one, two] = await _import([
        'CB BOULANGERIE X 11/12',
        'CB BOULANGERIE X 12/12',
      ]);
      final done = await _store.guesses.correct(
        (await waiting()).single,
        _id('restaurants'),
        _change(),
      );
      await _typed('Chez Léa', 'pharmacy', id: one.id);
      await _store.guesses.undo(done, _change());
      expect(_said(await _read(one.id!)).$1, 'pharmacy');
      expect(_said(await _read(two.id!)).$1, 'groceries');
    });

    test('an undo follows a category that was merged since', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      final done = await _store.guesses.correct(
        (await waiting()).single,
        _id('restaurants'),
        _change(),
      );
      for (final (from, into) in [
        ('groceries', 'bakery'),
        ('bakery', 'coffee'),
      ]) {
        await _store.categories.merge(
          from: _id(from),
          into: _id(into),
          change: _change(),
        );
      }
      await _store.guesses.undo(done, _change());
      expect(_said(await _read(entry.id!)).$1, 'coffee');
      // What was proposed is that one too.
      await confirmAll();
      expect(await _store.guesses.kept(), (kept: 1, all: 1));
    });

    test('an undo knows what it said under another name', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      final done = await _store.guesses.correct(
        (await waiting()).single,
        _id('coffee'),
        _change(),
      );
      await _store.categories.merge(
        from: _id('coffee'),
        into: _id('bakery'),
        change: _change(),
      );
      await _store.guesses.undo(done, _change());
      expect(_said(await _read(entry.id!)).$1, 'groceries');
    });

    test('an undo holds whatever the clock of the phone gives', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      final at = DateTime(2026, 12, 24, 8, 30, 12, 345, 678);
      final done = await _store.guesses.confirm(
        (await waiting()).single,
        Change(at: at, today: today, newId: _change().newId),
      );
      expect((await _read(entry.id!)).splits.single.isConfirmed, isTrue);
      await _store.guesses.undo(done, _change());
      expect((await _read(entry.id!)).splits.single.isConfirmed, isFalse);
    });

    test('an undo is played once', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      final done = await _store.guesses.confirm(
        (await waiting()).single,
        _change(),
      );
      await _store.guesses.undo(done, _change());
      await confirmAll();
      await _store.guesses.undo(done, _change());
      expect((await _read(entry.id!)).splits.single.isConfirmed, isTrue);
    });

    test('an undo leaves the same category for another reason', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      final done = await _store.guesses.correct(
        (await waiting()).single,
        _id('coffee'),
        _change(),
      );
      await _typed(
        'Chez Léa',
        null,
        id: entry.id,
        splits: [
          Split(
            amount: _money(-1000),
            categoryId: _id('coffee'),
            source: CategorySource.payeeDefault,
          ),
        ],
      );
      await _store.guesses.undo(done, _change());
      expect(_said(await _read(entry.id!)).$1, 'coffee');
    });

    test('a category that is gone is refused', () async {
      await bakers();
      await _import(['CB BOULANGERIE X']);
      await _store.categories.merge(
        from: _id('coffee'),
        into: _id('bakery'),
        change: _change(),
      );
      await expectLater(
        _store.guesses.correct(
          (await waiting()).single,
          _id('coffee'),
          _change(),
        ),
        throwsA(isA<EntryRefused>()),
      );
    });

    test('only what the user saw is confirmed', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      final seen = (await waiting()).single;
      await _typed('Chez Léa', 'pharmacy', id: entry.id);
      await _store.guesses.confirm(seen, _change());
      expect((await _read(entry.id!)).splits.single.isConfirmed, isFalse);
      await _store.guesses.correct(seen, _id('restaurants'), _change());
      expect(_said(await _read(entry.id!)).$1, 'pharmacy');
    });

    test('nor what was merged, chosen or confirmed since', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      Future<int> agree(Guess guess) async =>
          (await _store.guesses.confirm(guess, _change())).count;
      final first = (await waiting()).single;
      await _store.categories.merge(
        from: _id('groceries'),
        into: _id('bakery'),
        change: _change(),
      );
      expect(await agree(first), 0);
      final second = (await waiting()).single;
      expect(await agree(second), 1);
      expect(await agree(second), 0);
      await _typed('Chez Léa', 'bakery', id: entry.id);
      expect(await agree(second), 0);
      final part = (await _read(entry.id!)).splits.single;
      expect((part.source, part.isConfirmed), (CategorySource.user, false));
    });

    test('what a statement holds asks to be changed, not agreed to', () async {
      await bakers();
      final entry = (await _import(['CB BOULANGERIE X'])).single;
      await _db.customStatement(
        "UPDATE \"transaction\" SET status = 'reconciled' "
        "WHERE id = '${entry.id}'",
      );
      final guess = (await waiting()).single;
      final change = _store.guesses.correct(guess, _id('coffee'), _change());
      await expectLater(change, throwsA(isA<EntryReconciled>()));
      expect(_said(await _read(entry.id!)).$1, 'groceries');
      final done = await _store.guesses.correct(
        guess,
        _id('coffee'),
        _change(),
        evenReconciled: true,
      );
      expect((await _read(entry.id!)).status, EntryStatus.reconciled);
      await _store.guesses.undo(done, _change());
      await _store.guesses.confirm((await waiting()).single, _change());
      expect(await waiting(), isEmpty);
    });

    group('the last proposals', () {
      test('are kept, or not', () async {
        await bakers();
        expect(await _store.guesses.kept(), (kept: 0, all: 0));
        await _import(['CB BOULANGERIE X', 'CB BOULANGERIE Y']);
        // One that waits is neither.
        expect(await _store.guesses.kept(), (kept: 0, all: 0));
        final [one, two] = await waiting();
        await _store.guesses.confirm(one, _change());
        await _store.guesses.correct(two, _id('coffee'), _change());
        expect(await _store.guesses.kept(), (kept: 1, all: 2));
        expect(await _store.guesses.kept(last: 1), (kept: 0, all: 1));
      });

      test('follow a merge', () async {
        await bakers();
        await _import(['CB BOULANGERIE X']);
        await confirmAll();
        await _store.categories.merge(
          from: _id('groceries'),
          into: _id('bakery'),
          change: _change(),
        );
        expect(await _store.guesses.kept(), (kept: 1, all: 1));
      });
    });

    test('a proposal that was corrected is not kept by a merge', () async {
      await bakers();
      await _import(['CB BOULANGERIE X']);
      final coffee = _id('coffee');
      await _store.guesses.correct((await waiting()).single, coffee, _change());
      await _store.categories.merge(
        from: _id('groceries'),
        into: coffee,
        change: _change(),
      );
      expect(await _store.guesses.kept(), (kept: 0, all: 1));
    });

    test('what is hidden neither waits nor counts', () async {
      await bakers();
      final [one, two] = await _import(['CB BOULANGERIE X', 'ZXQ BOULANGERIE']);
      await _store.guesses.confirm((await waiting()).first, _change());
      await _store.entries.deleteAll([one.id!, two.id!], _change());
      expect(await waiting(), isEmpty);
      expect(await _store.guesses.count().first, 0);
      expect(await _store.guesses.kept(), (kept: 0, all: 0));
    });

    group('a part keeps what is known of it', () {
      late Payment entry;
      setUp(() async {
        await bakers();
        entry = (await _import(['CB BOULANGERIE X'])).single;
      });

      Split part(String category, CategorySource source, int share) => Split(
        amount: _money(entry.amount.minor * share ~/ 100),
        categoryId: _id(category),
        source: source,
      );
      Future<List<Split>> save(List<Split> parts) async {
        final rest = parts
            .skip(1)
            .fold(entry.amount, (left, one) => left - one.amount);
        await _store.entries.save([
          Payment(
            id: entry.id,
            accountId: entry.accountId,
            day: entry.day,
            amount: entry.amount,
            rawText: entry.rawText,
            source: entry.source,
            status: entry.status,
            splits: [parts.first.of(rest), ...parts.skip(1)],
          ),
        ], _change());
        return (await _read(entry.id!)).splits;
      }

      const words = CategorySource.words;
      const user = CategorySource.user;

      test('when the user corrects it by hand', () async {
        await save([part('coffee', user, 100)]);
        expect(await _store.guesses.kept(), (kept: 0, all: 1));
      });

      test('when it moves down, and up again', () async {
        await confirmAll();
        final two = await save([
          part('coffee', user, 60),
          part('groceries', words, 40),
        ]);
        expect(two.last.isConfirmed, isTrue);
        expect(two.last.confidence, 8333);
        expect(two.last.evidence, {'BOULANGERIE'});
        expect((two.first.isConfirmed, two.first.confidence), (false, null));
        expect(await _store.guesses.kept(), (kept: 1, all: 1));
        final one = await save([part('groceries', words, 100)]);
        expect((one.single.isConfirmed, one.single.confidence), (true, 8333));
        expect(await _store.guesses.kept(), (kept: 1, all: 1));
      });

      test('but not the word of the user on another category', () async {
        await confirmAll();
        final now = await save([part('coffee', user, 100)]);
        expect(now.single.isConfirmed, isFalse);
        expect(now.single.evidence, isEmpty);
      });

      test('but not when it became two others', () async {
        await save([part('coffee', user, 60), part('pharmacy', user, 40)]);
        expect(await _store.guesses.kept(), (kept: 0, all: 0));
      });

      test('when it is divided and chosen again by hand', () async {
        await save([part('coffee', user, 60), part('groceries', user, 40)]);
        expect(await _store.guesses.kept(), (kept: 1, all: 1));
      });

      test('and not what was known of the part above it', () async {
        await save([part('groceries', words, 60), part('coffee', user, 40)]);
        expect(await _store.guesses.kept(), (kept: 0, all: 0));
        await save([part('coffee', user, 100)]);
        expect(await _store.guesses.kept(), (kept: 0, all: 0));
      });
    });

    group('always in this category', () {
      Future<bool> asks(String category) async => await _store.guesses
          .asksAlways(await _payee('Chez Léa'), _id(category));

      test('is asked the second time, and never after a no', () async {
        await _typed('Chez Léa', 'restaurants');
        expect(await asks('restaurants'), isFalse);
        await _typed('Chez Léa', 'restaurants');
        expect(await asks('restaurants'), isTrue);
        final id = await _payee('Chez Léa');
        await _store.guesses.decline(id, _id('restaurants'), _change());
        await _store.payees.rename(id, 'Chez Zoé', _change());
        await _typed('Chez Zoé', 'restaurants');
        final restaurants = _id('restaurants');
        expect(await _store.guesses.asksAlways(id, restaurants), isFalse);
        // Another category is another question.
        await _typed('Chez Zoé', 'coffee');
        await _typed('Chez Zoé', 'coffee');
        final coffee = _id('coffee');
        expect(await _store.guesses.asksAlways(id, coffee), isTrue);
        await _store.payees.setUsualCategory(id, coffee, _change());
        expect(await _store.guesses.asksAlways(id, coffee), isFalse);
      });

      test('counts what the user chose, for this payee', () async {
        await _typed('Chez Léa', 'restaurants');
        await _typed('Paul', 'restaurants');
        await _typed(
          'Chez Léa',
          null,
          splits: [
            Split(
              amount: _money(-1000),
              categoryId: _id('restaurants'),
              source: CategorySource.payeeDefault,
            ),
          ],
        );
        expect(await asks('restaurants'), isFalse);
      });

      test('a no is for its own categories', () async {
        for (final one in ['coffee', 'bakery', 'restaurants']) {
          await _typed('Chez Léa', one);
          await _typed('Chez Léa', one);
        }
        final id = await _payee('Chez Léa');
        for (final one in ['coffee', 'restaurants']) {
          await _store.guesses.decline(id, _id(one), _change());
        }
        expect(await asks('coffee'), isFalse);
        expect(await asks('restaurants'), isFalse);
        await _store.categories.merge(
          from: _id('pharmacy'),
          into: _id('bakery'),
          change: _change(),
        );
        expect(await asks('bakery'), isTrue);
      });

      test('a no outlives a merge of payees and of categories', () async {
        for (final payee in ['Chez Léa', 'Léa']) {
          await _typed(payee, 'restaurants');
          await _typed(payee, 'coffee');
        }
        final (lea, old) = (await _payee('Chez Léa'), await _payee('Léa'));
        await _store.guesses.decline(lea, _id('coffee'), _change());
        await _store.guesses.decline(old, _id('restaurants'), _change());
        await _store.payees.merge(from: old, into: lea, change: _change());
        expect(await asks('restaurants'), isFalse);
        expect(await asks('coffee'), isFalse);
        await _store.categories.merge(
          from: _id('coffee'),
          into: _id('bakery'),
          change: _change(),
        );
        expect(await asks('bakery'), isFalse);
      });

      test('fills what had none, and the undo empties it', () async {
        final bare = await _typed(
          'Chez Léa',
          null,
          splits: [Split(amount: _money(-1000))],
        );
        final chosen = await _typed('Chez Léa', 'coffee');
        final other = await _typed(
          'Paul',
          null,
          splits: [Split(amount: _money(-1000))],
        );
        final id = await _payee('Chez Léa');
        final done = await _store.guesses.always(
          id,
          _id('restaurants'),
          _change(),
        );
        expect(done.count, 1);
        expect(_said(await _read(bare)), (
          'restaurants',
          CategorySource.payeeDefault,
          null,
        ));
        expect(_said(await _read(chosen)).$1, 'coffee');
        expect(_said(await _read(other)).$1, isNull);
        Future<String?> usual() async => (await _store.payees.watch().first)
            .singleWhere((one) => one.id == id)
            .usualCategoryId;
        expect(await usual(), _id('restaurants'));
        await _store.guesses.undo(done, _change());
        expect(_said(await _read(bare)), _nothing);
        expect(await usual(), isNull);
      });

      test('money that came in is no expense', () async {
        await _typed('Chez Léa', 'restaurants');
        final id = await _payee('Chez Léa');
        final back = (await _store.entries.save([
          Payment(
            accountId: _bank,
            day: today,
            amount: _money(500),
            payee: 'Chez Léa',
            splits: [Split(amount: _money(500))],
          ),
        ], _change())).single;
        await _store.guesses.always(id, _id('restaurants'), _change());
        expect(_said(await _read(back)), _nothing);
      });

      test(
        'what waits for its rate is filled, and what is hidden not',
        () async {
          final usd = Currency.of('USD');
          Future<String> bare({
            ForeignAmount? foreign,
            int minor = -1000,
          }) async => (await _store.entries.save([
            Payment(
              accountId: _bank,
              day: today,
              amount: _money(minor),
              payee: 'Chez Léa',
              foreign: foreign,
              splits: [Split(amount: _money(minor))],
            ),
          ], _change())).single;
          final late = await bare(
            minor: 0,
            foreign: ForeignAmount(
              original: Money(-2000, usd),
              status: FxStatus.unconverted,
            ),
          );
          final hidden = await bare();
          await _store.entries.delete(hidden, _change());
          await _store.guesses.always(
            await _payee('Chez Léa'),
            _id('restaurants'),
            _change(),
          );
          expect(_said(await _read(late)).$1, 'restaurants');
          await _store.entries.bringBack(hidden, _change());
          expect(_said(await _read(hidden)), _nothing);
        },
      );

      test('the undo gives back what the usual category became', () async {
        await _typed('Chez Léa', 'restaurants');
        final id = await _payee('Chez Léa');
        await _store.payees.setUsualCategory(id, _id('coffee'), _change());
        final done = await _store.guesses.always(
          id,
          _id('restaurants'),
          _change(),
        );
        await _store.categories.merge(
          from: _id('coffee'),
          into: _id('bakery'),
          change: _change(),
        );
        await _store.guesses.undo(done, _change());
        final payee = (await _store.payees.watch().first).single;
        expect(payee.usualCategoryId, _id('bakery'));
      });

      test('the undo leaves a usual category changed since', () async {
        await _typed('Chez Léa', 'restaurants');
        final id = await _payee('Chez Léa');
        final done = await _store.guesses.always(
          id,
          _id('restaurants'),
          _change(),
        );
        await _store.payees.setUsualCategory(id, _id('coffee'), _change());
        await _store.guesses.undo(done, _change());
        final payee = (await _store.payees.watch().first).single;
        expect(payee.usualCategoryId, _id('coffee'));
      });

      test('what a statement holds asks first', () async {
        final bare = await _typed(
          'Chez Léa',
          null,
          splits: [Split(amount: _money(-1000))],
        );
        await _db.customStatement(
          "UPDATE \"transaction\" SET status = 'reconciled'",
        );
        final id = await _payee('Chez Léa');
        await expectLater(
          _store.guesses.always(id, _id('coffee'), _change()),
          throwsA(isA<EntryReconciled>()),
        );
        final payee = (await _store.payees.watch().first).single;
        expect(payee.usualCategoryId, isNull);
        await _store.guesses.always(
          id,
          _id('coffee'),
          _change(),
          evenReconciled: true,
        );
        expect(_said(await _read(bare)).$1, 'coffee');
      });
    });
  });

  group('what a category was shipped as', () {
    Future<Map<String, Object?>> row(String id) async =>
        (await _db
                .customSelect("SELECT * FROM category WHERE id = '$id'")
                .get())
            .single
            .data;

    test('outlives its name', () async {
      final one = (await _store.categories.watch().first).firstWhere(
        (one) => one.id == _id('coffee'),
      );
      await _store.categories.save(
        Category(
          id: one.id,
          parentId: one.parentId,
          name: 'Le petit noir',
          kind: one.kind,
          nature: one.nature,
          icon: one.icon,
          colour: one.colour,
        ),
        _change(),
        language: 'fr',
      );
      final now = await row(_id('coffee'));
      expect((now['name_key'], now['seed_key']), (null, 'food.coffee'));
    });

    test('and where it went is remembered', () async {
      await _store.categories.merge(
        from: _id('coffee'),
        into: _id('bakery'),
        change: _change(),
      );
      final gone = await row(_id('coffee'));
      expect(gone['merged_into_id'], _id('bakery'));
      expect((await row(_id('bakery')))['merged_into_id'], isNull);
    });
  });
}
