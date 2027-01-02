import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:engines/engines.dart' hide Series;
import 'package:store/src/database.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';

/// The receipts that were photographed, from the draft to the entry they go
/// with (`CAP-007`, `CAP-011`, `ENG-006` rule 9).
late Store _store;
late StoreDatabase _db;
late String _bank;
late String _meal;
late String _food;
late String _wine;
int _minute = 0;

final Currency _eur = Currency.of('EUR');
Money _euros(int minor) => Money(minor, _eur);
Change _change() => changeAt(++_minute);

const _lines = [
  'CHEZ LEA', '22/12/2026', 'PAIN 5,00', 'VIN 15,00', 'REMISE -2,00', //
  'TOTAL 18,00', 'TITRES RESTAURANT 8,00', 'CB 10,00',
];

ReceiptPhoto _photo([String name = 'one']) =>
    (path: name, mime: 'image/jpeg', sha256: 'f' * 64, size: 1200);

ReceiptDraft _read(List<String> lines) => readReceipt(
  lines,
  country: 'FR',
  accountCurrency: _eur,
  payees: PayeeFinder(const []),
  today: today,
);

Future<String> _draft([
  List<String> lines = _lines,
  String name = 'one',
]) async {
  final id = await _store.receipts.begin(_photo(name), _change());
  await _store.receipts.keepRead(
    id,
    lines: lines,
    draft: _read(lines),
    source: ReceiptSource.tesseract,
    languages: 'fra',
    change: _change(),
  );
  return id;
}

Payment _spent(int minor, {Day? day, String payee = 'Chez Lea'}) => Payment(
  accountId: _bank,
  day: day ?? today,
  amount: _euros(-minor),
  splits: [Split(amount: _euros(-minor), categoryId: _food, source: .user)],
  payee: payee,
  source: EntrySource.receipt,
);

/// As the review page does: the entry and what binds it, as one.
Future<({String entryId, String? photoToDelete})> _save(
  String id,
  Payment entry,
  Change change, {
  required bool keepsPhoto,
  Map<String, String> accounts = const {},
  Map<int, String> moved = const {},
}) => _store.together(() async {
  final entryId = (await _store.entries.save([entry], change)).single;
  final photo = await _store.receipts.attach(
    id,
    entryId,
    change,
    keepsPhoto: keepsPhoto,
    day: entry.day,
    accounts: accounts,
    moved: moved,
  );
  return (entryId: entryId, photoToDelete: photo);
});

Future<List<String>> _drafts() async => [
  for (final one in await _store.receipts.watchDrafts().first) one.id,
];

void main() {
  setUp(() async {
    _db = StoreDatabase(memory());
    _store = Store(_db);
    addTearDown(_store.close);
    _minute = 0;
    await _store.identity.createOwner(owner, _change());
    Future<String> account(String name) => _store.accounts.save(
      Account(
        name: name,
        type: AccountType.current,
        country: 'FR',
        opening: _euros(100000),
        openingDay: Day(2025, 1, 1),
      ),
      _change(),
    );
    Future<String> category(String name) => _store.categories.save(
      Category(
        name: name,
        kind: .expense,
        nature: .essential,
        colour: '#AA5500',
        icon: 'cart',
      ),
      _change(),
      language: 'fr',
    );
    _bank = await account('Banque');
    _meal = await account('Carte repas');
    _food = await category('Courses');
    _wine = await category('Vin');
  });

  group('a draft', () {
    test('holds the photo before anything was read', () async {
      final id = await _store.receipts.begin(_photo(), _change());
      final one = (await _store.receipts.read(id))!;
      expect(one.photo, _photo());
      expect((one.state, one.source), (ReceiptState.draft, ReceiptSource.none));
      expect(one.lines, isEmpty);
      expect(await _drafts(), [id]);
      expect(await _store.entries.readAll(), isEmpty);
    });

    test('gives back what was read, word for word', () async {
      final id = await _draft();
      final one = (await _store.receipts.read(id))!;
      expect(one.lines, _lines);
      expect(one.source, ReceiptSource.tesseract);
      final row = await _db.select(_db.receiptTable).getSingle();
      expect((row.totalMinor, row.currency), (1800, 'EUR'));
      expect((row.payeeText, row.receiptDate), ('CHEZ LEA', today));
      expect(row.totalConfidenceBp, 9500);
      expect(row.payments, contains('"amount_minor":800'));
      expect(await _store.receipts.linesOf(id), hasLength(3));
    });

    test('that is read again has its new lines only', () async {
      final id = await _draft();
      const less = ['CHEZ LEA', 'PAIN 5,00', 'TOTAL 5,00'];
      await _store.receipts.keepRead(
        id,
        lines: less,
        draft: _read(less),
        source: ReceiptSource.tesseract,
        languages: 'fra',
        change: _change(),
      );
      final lines = await _store.receipts.linesOf(id);
      expect([for (final one in lines) one.label], ['PAIN']);
      expect((await _store.receipts.read(id))!.lines, less);
    });

    test('that is thrown away gives its photo to delete, once', () async {
      Future<bool> hasPhotos() async =>
          (await _store.receipts.watchPhotosInUse().first).isNotEmpty;
      expect(await hasPhotos(), isFalse);
      final id = await _draft();
      expect(await hasPhotos(), isTrue);
      expect(await _store.receipts.discard(id, _change()), 'one');
      expect(await hasPhotos(), isFalse);
      expect(await _drafts(), isEmpty);
      expect(await _store.receipts.photosInUse(), isEmpty);
      expect(await _store.receipts.discard(id, _change()), isNull);
    });

    test('comes with the newest first', () async {
      final one = await _draft();
      final two = await _draft(_lines, 'two');
      expect(await _drafts(), [two, one]);
      expect(await _store.receipts.photosInUse(), {'one', 'two'});
    });
  });

  group('saving', () {
    test('writes the entry and binds the receipt to it, as one', () async {
      final id = await _draft();
      final saved = await _save(id, _spent(1800), _change(), keepsPhoto: true);
      expect(saved.photoToDelete, isNull);
      final entry = await _store.entries.read(saved.entryId);
      expect(entry!.source, EntrySource.receipt);
      expect(await _drafts(), isEmpty);
      final of = (await _store.receipts.watchOf(saved.entryId).first)!;
      expect((of.id, of.state), (id, ReceiptState.saved));
      expect(of.photo?.path, 'one');
      expect(await _store.receipts.photosInUse(), {'one'});
    });

    test('keeps what the user confirmed, not what was read', () async {
      final id = await _draft();
      await _save(
        id,
        _spent(1700, day: Day(2026, 12, 20)),
        _change(),
        keepsPhoto: true,
      );
      final row = await _db.select(_db.receiptTable).getSingle();
      expect((row.totalMinor, row.receiptDate), (1700, Day(2026, 12, 20)));
      expect(row.textRaw, _lines.join('\n'));
    });

    test('in another currency keeps the total of the paper', () async {
      final id = await _draft();
      await _save(
        id,
        Payment(
          accountId: _bank,
          day: today,
          amount: _euros(-1000),
          splits: [Split(amount: _euros(-1000))],
          foreign: ForeignAmount(
            original: Money(-33000, Currency.of('TND')),
            status: FxStatus.realised,
          ),
        ),
        _change(),
        keepsPhoto: true,
      );
      final row = await _db.select(_db.receiptTable).getSingle();
      expect((row.totalMinor, row.currency), (33000, 'TND'));
      // They were read as euros.
      expect(await _store.receipts.linesOf(id), isEmpty);
      expect(row.payments, isNull);
    });

    test('without photos gives the file to delete', () async {
      final id = await _draft();
      final saved = await _save(id, _spent(1800), _change(), keepsPhoto: false);
      expect(saved.photoToDelete, 'one');
      expect(await _store.receipts.photosInUse(), isEmpty);
      expect(
        (await _store.receipts.watchOf(saved.entryId).first)!.photo,
        isNull,
      );
    });

    test('twice writes one entry', () async {
      final id = await _draft();
      await _save(id, _spent(1800), _change(), keepsPhoto: true);
      await expectLater(
        _save(id, _spent(1800), _change(), keepsPhoto: true),
        throwsA(isA<ReceiptGone>()),
      );
      expect(await _store.entries.readAll(), hasLength(1));
    });

    test('that is refused leaves the draft as it was', () async {
      final id = await _draft();
      await expectLater(
        _save(id, _spent(0), _change(), keepsPhoto: false),
        throwsA(isA<EntryRefused>()),
      );
      expect(await _drafts(), [id]);
      expect((await _store.receipts.read(id))!.photo, _photo());
    });

    test('remembers which lines went to another category', () async {
      final id = await _draft();
      await _save(
        id,
        _spent(1800),
        _change(),
        keepsPhoto: true,
        moved: {1: _wine},
      );
      expect(
        [
          for (final one in await _store.receipts.linesOf(id))
            (one.label, one.amount.minor, one.categoryId),
        ],
        [('PAIN', 500, null), ('VIN', 1500, _wine), ('REMISE', -200, null)],
      );
      // The category becomes another one.
      await _store.categories.merge(
        from: _wine,
        into: _food,
        change: _change(),
      );
      expect((await _store.receipts.linesOf(id))[1].categoryId, _food);
    });
  });

  group('a line that the user puts right', () {
    const lines = [
      'CHEZ LEA', '22/12/2026', 'HU(LE 5,00', '0,500kg X 10,00Eur/kg', //
      'VIN 15,00', 'VIN 15,00', 'TOTAL 35,00', 'CB 35,00',
    ];
    Future<List<(String, String, String, int, int?, String?)>> of(
      String id,
    ) async => [
      for (final one in await _store.receipts.linesOf(id))
        (
          one.label, one.read, one.printed, one.amount.minor, //
          one.amountRead?.minor, one.unitPrice?.toString(),
        ),
    ];

    test('is kept beside what was read', () async {
      final id = await _draft(lines);
      expect(await of(id), [
        ('HUILE', 'HUILE', 'HU(LE', 500, null, '10'),
        ('VIN', 'VIN', 'VIN', 1500, null, null),
        ('VIN', 'VIN', 'VIN', 1500, null, null),
      ]);
      expect(await _store.receipts.saidOf(id), isEmpty);
      await _store.receipts.say(
        id,
        0,
        (name: 'Huile de noix', amount: _euros(600)),
        _change(), //
      );
      await _store.receipts.say(
        id,
        2,
        (name: null, amount: _euros(900)),
        _change(), //
      );
      expect(await of(id), [
        // The price of one is of what was printed.
        ('Huile de noix', 'HUILE', 'HU(LE', 600, 500, null),
        ('VIN', 'VIN', 'VIN', 1500, null, null),
        ('VIN', 'VIN', 'VIN', 900, 1500, null),
      ]);
      // And back to what was read.
      await _store.receipts.say(
        id,
        0,
        (name: null, amount: _euros(500)),
        _change(), //
      );
      expect((await of(id)).first, (
        'HUILE',
        'HUILE',
        'HU(LE',
        500,
        null,
        '10',
      ));
    });

    test('stays so when the draft is read again', () async {
      final id = await _draft(lines);
      const second = 2;
      await _store.receipts.say(
        id,
        second,
        (name: 'Vin rouge', amount: _euros(900)),
        _change(), //
      );
      final said = await _store.receipts.saidOf(id);
      expect(said, {second: (name: 'Vin rouge', amount: _euros(900))});
      Future<void> again(List<String> lines) => _store.receipts.keepRead(
        id,
        lines: lines,
        draft: _read(lines),
        source: ReceiptSource.tesseract,
        languages: 'fra',
        change: _change(),
      );
      await again(lines);
      expect(await _store.receipts.saidOf(id), said);
      // Of another amount, only its name is known.
      await again([...lines]..[5] = 'VIN 14,00');
      final named = {second: (name: 'Vin rouge', amount: null)};
      expect(await _store.receipts.saidOf(id), named);
      // None of its lines is an amount in the currency of an account that was
      // picked by mistake.
      await again(const ['CHEZ LEA', '22/12/2026', 'TOTAL 35,00']);
      expect(await _store.receipts.saidOf(id), isEmpty);
      await again(const ['CHEZ LEA', '22/12/2026', 'TOTAL 35,00']);
      await again(lines);
      expect(await _store.receipts.saidOf(id), named);
    });

    test('stays so when its entry is undone, or lets it go', () async {
      final id = await _draft(lines);
      await _store.receipts.say(
        id,
        0,
        (name: 'Huile', amount: _euros(600)),
        _change(), //
      );
      final said = await _store.receipts.saidOf(id);
      expect(said, hasLength(1));
      final (:entryId, photoToDelete: _) = await _save(
        id,
        _spent(3500),
        _change(),
        keepsPhoto: true,
      );
      expect(await _store.receipts.saidOf(id), said);
      await _store.receipts.detach(id, _change());
      expect(await _store.receipts.saidOf(id), said);
      expect(await _store.entries.read(entryId), isNotNull);
    });

    test('keeps what it cost where the entry holds it', () async {
      final id = await _draft(lines);
      await _save(
        id,
        _spent(3500),
        _change(), //
        keepsPhoto: true,
        moved: {1: _wine},
      );
      await expectLater(
        _store.receipts.say(
          id,
          1,
          (name: 'Rouge', amount: _euros(900)),
          _change(), //
        ),
        throwsA(isA<LineInEntry>()),
      );
      expect(await _store.receipts.saidOf(id), isEmpty);
      await _store.receipts.say(
        id,
        1,
        (name: 'Rouge', amount: null),
        _change(), //
      );
      await _store.receipts.say(
        id,
        2,
        (name: null, amount: _euros(900)),
        _change(), //
      );
      expect(
        [for (final one in await of(id)) (one.$1, one.$4)],
        [
          ('HUILE', 500), ('Rouge', 1500), ('VIN', 900), //
        ],
      );
    });

    test('gives its name to the same text of that shop', () async {
      Future<String> payee(String entryId) async =>
          (await _db
                  .customSelect(
                    'SELECT payee_id FROM "transaction" WHERE id = ?',
                    variables: [Variable(entryId)],
                  )
                  .getSingle())
              .read<String>('payee_id');
      final first = await _draft(lines);
      await _store.receipts.say(
        first,
        0,
        (name: 'Huile de noix', amount: null),
        _change(), //
      );
      final (:entryId, photoToDelete: _) = await _save(
        first,
        _spent(3500),
        _change(), //
        keepsPhoto: true,
      );
      final lea = await payee(entryId);
      expect(await _store.receipts.namesAt(lea, ['HU(LE', 'VIN', ' hu(le.']), {
        'HU(LE': 'Huile de noix', ' hu(le.': 'Huile de noix', //
      });
      final second = await _draft(lines, 'two');
      await _save(second, _spent(3500), _change(), keepsPhoto: true);
      expect((await of(second)).first.$1, 'Huile de noix');
      // Another shop prints it for something else.
      final third = await _draft(lines, 'three');
      final other = await _save(
        third,
        _spent(3500, payee: 'Chez Ali'),
        _change(), //
        keepsPhoto: true,
      );
      expect((await of(third)).first.$1, 'HUILE');
      expect(
        await _store.receipts.namesAt(await payee(other.entryId), ['HU(LE']),
        isEmpty,
      );
      // The last name said wins.
      await _store.receipts.say(
        second,
        0,
        (name: 'Huile', amount: null),
        _change(), //
      );
      expect(await _store.receipts.namesAt(lea, ['HU(LE']), {'HU(LE': 'Huile'});
    });

    test(
      'has a name of before as a proposal, which is not remembered',
      () async {
        final first = await _draft(lines);
        await _store.receipts.say(
          first,
          0,
          (name: 'Huile de noix', amount: null),
          _change(), //
        );
        await _save(first, _spent(3500), _change(), keepsPhoto: true);
        final second = await _draft(lines, 'two');
        await _save(second, _spent(3500), _change(), keepsPhoto: true);
        final shown = (await _store.receipts.linesOf(second)).first;
        expect(
          (shown.label, shown.said, shown.known, shown.read),
          ('Huile de noix', null, 'Huile de noix', 'HUILE'),
        );
        // The user takes it back where they said it: nobody says it any more.
        await _store.receipts.say(
          first,
          0,
          (name: null, amount: null),
          _change(), //
        );
        final third = await _draft(lines, 'three');
        await _save(third, _spent(3500), _change(), keepsPhoto: true);
        expect((await of(third)).first.$1, 'HUILE');
      },
    );
  });

  group('a shop that was named before', () {
    const siret = 'SIRET 732 829 320 00074';
    Future<String?> of(List<String> lines) async {
      final draft = _read(lines);
      return await _store.receipts.payeeOf(
        draft.shopKeys,
        isNamed: draft.shop != null,
      );
    }

    Future<void> saved(List<String> lines, String payee, String name) async =>
        await _save(
          await _draft(lines, name),
          _spent(1800, payee: payee),
          _change(),
          keepsPhoto: true,
        );
    Future<String?> nameOf(String? id) async => [
      for (final one in await _store.payees.watch().first)
        if (one.id == id) one.name,
    ].firstOrNull;

    test('is known by the number of its company', () async {
      await saved([..._lines, siret], 'Le Jardin vert', 'one');
      final back = await of([
        'CHEZ L',
        ..._lines.skip(1),
        'Siret 73282932000074',
      ]);
      expect(await nameOf(back), 'Le Jardin vert');
      expect(await of(_lines), isNull);
      // A name that was accepted as it was read says nothing.
      await saved([..._lines, 'Tel 04 67 00 11 22'], 'Chez Lea', 'two');
      expect(await of([..._lines, 'Tel +33 4 67 00 11 22']), isNull);
    });

    test('is known by its telephone, however it is written', () async {
      await saved([..._lines, 'Tel. 04.67.00.11.22'], 'Primeur', 'one');
      for (final written in ['+33 4 67 00 11 22', '04-67-00-11-22']) {
        expect(
          await nameOf(await of([..._lines, 'Tel $written'])),
          'Primeur',
          reason: written,
        );
      }
    });

    test('is not known by an entry that was deleted', () async {
      final id = await _draft([..._lines, siret]);
      final (:entryId, photoToDelete: _) = await _save(
        id,
        _spent(1800, payee: 'Primeur'),
        _change(), //
        keepsPhoto: true,
      );
      await _store.entries.delete(entryId, _change());
      expect(await of([..._lines, siret]), isNull);
    });
  });

  group('the name of a way to pay', () {
    Future<void> save(Map<String, String> accounts) async {
      await _save(
        await _draft(),
        _spent(1800),
        _change(),
        keepsPhoto: true,
        accounts: accounts,
      );
    }

    test('is that of the account the user said', () async {
      await save({'TITRES RESTAURANT': _meal, 'CB': _bank});
      expect(await _store.receipts.accountsOf(['Titres-Restaurant 12', 'CB']), {
        'Titres-Restaurant 12': _meal,
        'CB': _bank,
      });
      expect(await _store.receipts.accountsOf(['ESPECES', '123']), isEmpty);
    });

    test('is that of the last one said', () async {
      await save({'CB': _bank});
      await save({'CB': _meal});
      expect(await _store.receipts.accountsOf(['CB']), {'CB': _meal});
      expect(await _db.select(_db.paymentNameTable).get(), hasLength(1));
    });

    test('is nobody once the account is put away', () async {
      await save({'CB': _meal});
      await _store.accounts.archive(_meal, _change());
      expect(await _store.receipts.accountsOf(['CB']), isEmpty);
    });
  });

  test('the receipt of a deleted entry is in no file to read', () async {
    // The text of the paper is in it, and anyone can open that file.
    Future<List<int>> many() async {
      final rows = await _store.backup.livingRows();
      return [
        for (final table in ['receipt', 'receipt_line', 'attachment'])
          '\n'.allMatches(utf8.decode(rows.tables[table]!)).length,
      ];
    }

    await _draft(_lines, 'waits');
    final saved = await _save(
      await _draft(),
      _spent(1800),
      _change(),
      keepsPhoto: true,
    );
    expect(await many(), [2, 6, 2]);
    await _store.entries.delete(saved.entryId, _change());
    expect(await many(), [1, 3, 1]);
  });

  test('nor is what was said or proposed of it', () async {
    Future<List<int>> many() async {
      final rows = await _store.backup.livingRows();
      return [
        for (final table in ['rating', 'suggestion'])
          '\n'.allMatches(utf8.decode(rows.tables[table]!)).length,
      ];
    }

    final [gone, stays] = await _store.entries.save([
      _spent(1800),
      _spent(1900),
    ], _change());
    for (final id in [gone, stays]) {
      await _store.ratings.judge(id, .okay, _change(), askedOn: today);
      await _db.customInsert(
        'INSERT INTO suggestion (household_id, id, created_at, updated_at, '
        'suggestion_type, target_id, shown_on, was_urgent, is_forgiven, state) '
        "SELECT household_id, 'd' || substr(id, 2), created_at, updated_at, "
        "'SUG-001', id, '2026-03-10', 0, 0, 'shown' "
        'FROM "transaction" WHERE id = ?',
        variables: [Variable.withString(id)],
      );
    }
    expect(await many(), [2, 2]);
    await _store.entries.delete(gone, _change());
    expect(await many(), [1, 1]);
  });

  test('nor of a bill, whatever day of it is named', () async {
    Future<List<String>> targets() async {
      final rows = await _store.backup.livingRows();
      return [
        for (final table in ['snooze', 'suggestion'])
          for (final line in const LineSplitter().convert(
            utf8.decode(rows.tables[table]!),
          ))
            (jsonDecode(line) as Map<String, Object?>)['target_id']! as String,
      ];
    }

    Future<String> bill(String payee) async {
      final (:id, undo: _) = await _store.series.create(
        (
          kind: SeriesKind.bill,
          name: null,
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
        ),
        (
          first: today,
          recurrence: const Monthly(day: 20),
          price: _euros(20000),
          accountId: _bank,
          toAccountId: null,
          payee: payee,
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        _change(),
      );
      await _store.reminders.putOff(id, today, until: today, change: _change());
      await _db.customInsert(
        'INSERT INTO suggestion (household_id, id, created_at, updated_at, '
        'suggestion_type, target_id, shown_on, was_urgent, is_forgiven, state) '
        "SELECT household_id, 'd' || substr(id, 2), created_at, updated_at, "
        "'SUG-002', id || '@2026-03-10', '2026-03-10', 0, 0, 'shown' "
        'FROM series WHERE id = ?',
        variables: [Variable.withString(id)],
      );
      return id;
    }

    final (gone, stays) = (await bill('Eau'), await bill('Gaz'));
    // An account is no payment: what is said of it stays.
    await _store.reminders.putOffPassed(
      _bank,
      today,
      until: today,
      change: _change(),
    );
    final kept = ['$stays/$today', '$_bank/$today', '$stays@2026-03-10'];
    expect(
      await targets(),
      unorderedEquals([...kept, '$gone/$today', '$gone@2026-03-10']),
    );
    await _store.series.delete(gone, _change());
    expect(await targets(), unorderedEquals(kept));
  });

  group('a purchase that is there already', () {
    test('is proposed, and takes the receipt', () async {
      final typed = (await _store.entries.save([
        _spent(1800, day: today.addDays(1)),
        _spent(1900),
      ], _change())).first;
      final id = await _draft();
      final some = await _store.receipts.alreadyPaid(
        day: today,
        total: _euros(1800),
        shop: 'CHEZ LEA',
      );
      expect([for (final one in some) one.entry.id], [typed]);

      expect(
        await _store.receipts.attach(id, typed, _change(), keepsPhoto: true),
        isNull,
      );
      expect(await _store.entries.readAll(), hasLength(2));
      expect((await _store.receipts.watchOf(typed).first)!.id, id);
      // The bank says a day later than the paper.
      final row = await _db.select(_db.receiptTable).getSingle();
      expect(row.receiptDate, today);
      // It has its receipt: a second one is of another purchase.
      expect(
        await _store.receipts.alreadyPaid(day: today, total: _euros(1800)),
        isEmpty,
      );
    });

    test('has one receipt', () async {
      final saved = await _save(
        await _draft(),
        _spent(1800),
        _change(),
        keepsPhoto: true,
      );
      final other = await _draft(_lines, 'two');
      await expectLater(
        _store.receipts.attach(
          other,
          saved.entryId,
          _change(),
          keepsPhoto: false,
        ),
        throwsA(isA<HasReceipt>()),
      );
      expect(await _drafts(), [other]);
      expect(await _store.receipts.photosInUse(), {'one', 'two'});
    });

    test('is known by the part that one of two cards paid', () async {
      final bank = (await _store.entries.save([
        _spent(1000),
      ], _change())).single;
      final [one] = await _store.receipts.alreadyPaid(
        day: today,
        total: _euros(1800),
        ways: [_euros(800), _euros(1000)],
      );
      expect((one.entry.id, one.part), (bank, _euros(1000)));
    });

    test('is not one that was deleted', () async {
      final typed = (await _store.entries.save([
        _spent(1800),
      ], _change())).single;
      final id = await _draft();
      await _store.entries.delete(typed, _change());
      expect(
        await _store.receipts.alreadyPaid(day: today, total: _euros(1800)),
        isEmpty,
      );
      await expectLater(
        _store.receipts.attach(id, typed, _change(), keepsPhoto: true),
        throwsA(isA<ReceiptGone>()),
      );
      expect(await _drafts(), [id]);
    });

    test('gives its receipt back when the entry is undone', () async {
      final id = await _draft();
      final saved = await _save(id, _spent(1800), _change(), keepsPhoto: true);
      // Not while the entry is there.
      await _store.receipts.release(id, _change());
      expect(await _drafts(), isEmpty);
      await _store.together(() async {
        await _store.entries.delete(saved.entryId, _change());
        await _store.receipts.release(id, _change());
      });
      expect(await _drafts(), [id]);
      final again = (await _store.receipts.read(id))!;
      expect(again.lines, _lines);
      expect(again.photo, _photo());
      expect(again.entryId, isNull);
      // It is an ordinary draft: it is saved again, or thrown away.
      final next = await _save(id, _spent(1800), _change(), keepsPhoto: false);
      expect(next.photoToDelete, 'one');
      expect(await _drafts(), isEmpty);
    });

    test('lets its receipt go, and stays', () async {
      final id = await _draft();
      final (:entryId, photoToDelete: _) = await _save(
        id,
        _spent(1800),
        _change(),
        keepsPhoto: true,
        moved: {1: _wine},
      );
      expect(await _store.receipts.watchEntries().first, {entryId});
      await _store.receipts.detach(id, _change());
      expect(await _store.receipts.watchEntries().first, isEmpty);
      expect(await _store.entries.read(entryId), isNotNull);
      expect(await _drafts(), [id]);
      // On another entry, what was moved is said again.
      await _save(id, _spent(1800), _change(), keepsPhoto: true);
      expect([
        for (final line in await _store.receipts.linesOf(id)) line.categoryId,
      ], everyElement(isNull));
    });

    test('keeps its photo while its deletion can be undone', () async {
      final id = await _draft();
      final saved = await _save(id, _spent(1800), _change(), keepsPhoto: true);
      await _store.entries.delete(saved.entryId, _change());
      expect(await _store.receipts.photosInUse(), {'one'});
      // The paper can be photographed again.
      expect(
        await _store.receipts.alreadyPaid(day: today, total: _euros(1800)),
        isEmpty,
      );
    });
  });
}
