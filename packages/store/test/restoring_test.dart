import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'killed_restore.dart' show EveryStatement, textOf;
import 'ledger.dart';

/// A backup in the place of the ledger that is here (06-architecture.md §9
/// rule 3), on real, sealed files.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final eur = Currency.of('EUR');
  final day = Day(2026, 12, 20);
  final madeAt = DateTime.utc(2026, 12, 21, 8);
  late Directory folder;
  late FakeVault vault;

  /// An account named so, with [count] expenses of 10 €.
  Future<void> fill(Store store, String name, {int count = 2}) async {
    await store.identity.createOwner(owner, changeAt(0));
    final account = await store.accounts.save(
      Account(
        name: name,
        type: AccountType.current,
        country: 'FR',
        opening: Money(0, eur),
        openingDay: day,
      ),
      changeAt(1),
    );
    await store.entries.save([
      for (var i = 0; i < count; i++)
        Payment(
          accountId: account,
          day: day,
          amount: Money(-1000, eur),
          note: '$name $i',
          splits: [Split(amount: Money(-1000, eur))],
        ),
    ], changeAt(2));
  }

  Future<LedgerRows> backupOf(String name, {int count = 2}) async {
    final db = StoreDatabase(memory());
    final store = Store(db);
    await fill(store, name, count: count);
    final rows = (await store.backup.read(changeAt(3))).rows!;
    await db.close();
    return rows;
  }

  Future<void> restore(Store store, LedgerRows rows) => store.backup.restore(
    rows,
    madeAt: madeAt,
    size: 4321,
    change: changeAt(5),
  );

  Future<String> held(Store store) async =>
      textOf((await store.backup.read(changeAt(6))).rows!);

  Future<Store> opened() async =>
      (await open(folder, vault) as StoreOpened).store;

  List<String> kept() => [
    for (final file in folder.listSync())
      if (file.uri.pathSegments.last case final name
          when name.startsWith('ledger.replaced'))
        name,
  ]..sort();

  /// What a kept ledger holds, opened like any other.
  Future<String> insideOf(String name) async {
    final other = newFolder();
    File('${folder.path}/$name')
        .copySync('${other.path}/${LedgerFiles.database}');
    final store = (await open(other, vault) as StoreOpened).store;
    final text = await held(store);
    await store.close();
    return text;
  }

  setUp(() {
    folder = newFolder();
    vault = FakeVault();
  });

  test('the ledger becomes the one of the backup, to the row', () async {
    final store = await opened();
    await fill(store, 'Ancien', count: 5);
    await store.settings.write(SettingKey.draft, 'half typed', now: now);
    await store.settings.write(SettingKey.language, 'french', now: now);
    final rows = await backupOf('Nouveau');
    await restore(store, rows);
    await store.close();

    final again = await opened();
    expect(await held(again), textOf(rows));
    expect(await again.settings.read(SettingKey.draft), isNull);
    expect(await again.settings.read(SettingKey.language), isNull);
    expect(
      await again.settings.read(SettingKey.backupAt),
      madeAt.toIso8601String(),
    );
    expect(await again.settings.read(SettingKey.backupSize), '4321');
    expect(filesHolding(folder, 'Nouveau'), isEmpty);
  });

  test('the lock of the phone stays closed, and as closed as it was', () async {
    final store = await opened();
    await fill(store, 'Ancien');
    final ofPhone = SettingKey.values.where((key) => key.isOfPhone).toList();
    expect(ofPhone, isNotEmpty);
    for (final key in ofPhone) {
      await store.settings.write(key, 'of ${key.key}', now: now);
    }
    await restore(store, await backupOf('Nouveau'));
    await store.close();
    final again = await opened();
    for (final key in ofPhone) {
      expect(await again.settings.read(key), 'of ${key.key}');
    }
    // The passphrase that opened it is the one of the last backup.
    await again.backup.restore(
      await backupOf('Encore'),
      madeAt: madeAt,
      size: 1,
      change: changeAt(7),
      passphraseMark: 'known',
    );
    expect(await again.settings.read(.lockPassphrase), 'known');
    expect(await again.settings.read(.lockPin), 'of lock.pin');
  });

  test('the former one is kept whole, until another start', () async {
    // Of a start before this one, and half a copy that a kill left.
    final store = await opened();
    for (final name in ['ledger.replaced.7.db', 'ledger.replaced.tmp']) {
      File('${folder.path}/$name').writeAsStringSync('x');
    }
    await fill(store, 'Ancien');
    final former = await held(store);
    await restore(store, await backupOf('Nouveau'));
    await store.close();
    // The app opens again at once: this is no other start.
    final again = await opened();
    expect(kept(), ['ledger.replaced.8.db']);
    expect(await insideOf('ledger.replaced.8.db'), former);

    // A second one keeps what the first brought, and takes nothing away.
    final second = await held(again);
    await restore(again, await backupOf('Encore'));
    expect(kept(), ['ledger.replaced.8.db', 'ledger.replaced.9.db']);
    expect(await insideOf('ledger.replaced.8.db'), former);
    expect(await insideOf('ledger.replaced.9.db'), second);
  });

  test('it is kept where the folder of the app is a link', () async {
    // So it is on some phones, and SQLite tells the real one.
    final link = Link('${newFolder().path}/ledger')..createSync(folder.path);
    final linked = Directory(link.path);
    final store = (await open(linked, vault) as StoreOpened).store;
    await fill(store, 'Ancien');
    await restore(store, await backupOf('Nouveau'));
    await store.close();
    await open(linked, vault);
    expect(kept(), ['ledger.replaced.1.db']);
  });

  test('one that cannot be deleted does not stop a start', () async {
    final former = File('${folder.path}/ledger.replaced.7.db')
      ..writeAsStringSync('x');
    Process.runSync('chmod', ['555', folder.path]);
    addTearDown(() => Process.runSync('chmod', ['755', folder.path]));
    await ReplacedLedgers.forgetFormer(folder);
    expect(former.existsSync(), isTrue);
  });

  test('a file that does not say when leaves no last backup', () async {
    final store = await opened();
    await fill(store, 'Ancien');
    final rows = await backupOf('Nouveau');
    Future<String?> last({DateTime? at}) async {
      await store.backup.restore(
        rows,
        madeAt: at,
        size: 1,
        change: changeAt(5),
      );
      return await store.settings.read(SettingKey.backupAt);
    }

    // By a clock that ran ahead, nothing would have changed since.
    expect(await last(at: changeAt(90).at), changeAt(5).at.toIso8601String());
    expect(await last(), isNull);
    expect(await store.settings.read(SettingKey.backupSize), isNull);
  });

  test('a rehearsal tells how many entries there are, or refuses', () async {
    final store = await opened();
    await fill(store, 'Ancien');
    final before = await held(store);
    final rows = await backupOf('Nouveau', count: 7);
    expect(await BackupRepository.rehearse(rows), 7);
    expect(await store.backup.entries(), 2);
    for (final (table, lines) in [
      ('account', ''),
      (
        'transaction_split',
        utf8
            .decode(rows.tables['transaction_split']!)
            .replaceFirst('"amount_minor":-1000', '"amount_minor":-999'),
      ),
    ]) {
      await expectLater(
        BackupRepository.rehearse((
          version: rows.version,
          tables: {...rows.tables, table: utf8.encode(lines)},
        )),
        throwsA(isA<RowsRefused>()),
        reason: table,
      );
    }
    expect(await held(store), before);
    expect(filesHolding(folder, 'Nouveau'), isEmpty);
  });

  test('of an empty ledger nothing is kept', () async {
    final store = await opened();
    expect(await store.backup.hasSomething(), isFalse);
    await store.identity.createOwner(owner, changeAt(0));
    expect(await store.backup.hasSomething(), isFalse);
    await restore(store, await backupOf('Nouveau'));
    expect(kept(), isEmpty);
  });

  test('says since when there is something to lose', () async {
    final store = await opened();
    expect(await store.backup.beganAt(), isNull);
    // The app was there long before the first thing was written.
    await store.identity.createOwner(owner, changeAt(0));
    expect(await store.backup.beganAt(), isNull);
    await store.accounts.save(
      Account(
        name: 'bank',
        type: AccountType.current,
        country: 'FR',
        opening: Money(100, eur),
        openingDay: day,
      ),
      changeAt(5),
    );
    expect(await store.backup.beganAt(), changeAt(5).at);
    // An older one, by a clock that was right.
    await store.categories.save(
      const Category(
        name: 'Plongée',
        kind: CategoryKind.expense,
        nature: CategoryNature.discretionary,
        icon: 'tag',
        colour: '#336699',
      ),
      changeAt(3),
      language: 'fr',
    );
    expect(await store.backup.beganAt(), changeAt(3).at);
  });

  test('a photo that waits is something to keep', () async {
    final store = await opened();
    await store.identity.createOwner(owner, changeAt(0));
    await store.receipts.begin((
      path: 'one.photo',
      mime: 'image/jpeg',
      sha256: 'f' * 64,
      size: 1,
    ), changeAt(4));
    expect(await store.backup.beganAt(), changeAt(4).at);
  });

  test('a category alone, or a limit alone, is something to keep', () async {
    final first = await opened();
    await first.identity.createOwner(owner, changeAt(0));
    await first.categories.save(
      const Category(
        name: 'Plongée',
        kind: CategoryKind.expense,
        nature: CategoryNature.discretionary,
        icon: 'tag',
        colour: '#336699',
      ),
      changeAt(1),
      language: 'fr',
    );
    expect(await first.backup.hasSomething(), isTrue);
    await restore(first, await backupOf('Nouveau'));
    expect(kept(), hasLength(1));

    final db = StoreDatabase(memory());
    addTearDown(db.close);
    final second = Store(db);
    await second.identity.createOwner(owner, changeAt(0));
    final category =
        await (db.select(db.categoryTable)
              ..where((row) => row.kind.equalsValue(CategoryKind.expense))
              ..limit(1))
            .getSingle();
    await second.budgets.save(
      (categoryId: category.id, currency: eur, span: LimitSpan.period),
      amount: Money(20000, eur),
      from: Day(day.year, day.month, 1),
      change: changeAt(1),
    );
    expect(await second.backup.hasSomething(), isTrue);
  });

  test('every limit comes back, those of the periods before too', () async {
    final db = StoreDatabase(memory());
    final from = Store(db);
    await fill(from, 'Nouveau', count: 0);
    final account = (await from.accounts.watch().first).single.id!;
    final category =
        await (db.select(db.categoryTable)
              ..where((row) => row.kind.equalsValue(CategoryKind.expense))
              ..limit(1))
            .getSingle();
    final key = (
      categoryId: category.id,
      currency: eur,
      span: LimitSpan.period,
    );
    for (final (month, minor) in [(10, 2000), (11, 1000), (12, 3000)]) {
      final first = Day(2026, month, 1);
      await from.budgets.save(
        key,
        amount: Money(minor, eur),
        from: first,
        change: Change(
          at: changeAt(month).at,
          today: first,
          newId: changeAt(month).newId,
        ),
      );
      await from.entries.save([
        Payment(
          accountId: account,
          day: Day(2026, month, 5),
          amount: Money(-1500, eur),
          splits: [Split(amount: Money(-1500, eur), categoryId: category.id)],
        ),
      ], changeAt(20 + month));
    }
    final rows = (await from.backup.read(changeAt(40))).rows!;
    await db.close();

    final store = await opened();
    await restore(store, rows);
    final past = await store.budgets.watchPast(today: day).first;
    expect(
      [
        for (final budget in past)
          (
            budget.period.first.month,
            budget.lines.single.state.limit.minor,
            budget.over.single.over.minor,
          ),
      ],
      [(11, 1000, 500), (10, 2000, 0)],
    );
    final running = await store.budgets.watchRunning(today: day).first;
    final said = running.after(
      Payment(
        accountId: account,
        day: day,
        amount: Money(-1600, eur),
        splits: [Split(amount: Money(-1600, eur), categoryId: category.id)],
      ),
    );
    expect(said.single.key, key);
    expect(said.single.effect.after.remaining, Money(-100, eur));
  });

  test('so is a rate that was typed, alone', () async {
    final store = await opened();
    await store.identity.createOwner(owner, changeAt(0));
    Future<void> keep(FxProvider provider) async {
      final rate = FxRate(
        base: eur,
        quote: Currency.of('USD'),
        value: Decimal.parse('1.2'),
        day: day,
        provider: provider,
      );
      await (provider == FxProvider.user
          ? store.rates.type(rate, changeAt(1))
          : store.rates.keep([DatedRate(day: day, rate: rate)], changeAt(1)));
    }

    await keep(FxProvider.ecb);
    expect(await store.backup.hasSomething(), isFalse);
    await keep(FxProvider.user);
    expect(await store.backup.hasSomething(), isTrue);
  });

  test('a last backup of tomorrow counts as made today', () async {
    final db = StoreDatabase(memory());
    addTearDown(db.close);
    final store = Store(db);
    Future<String?> last() => store.settings.read(SettingKey.backupAt);
    await store.backup.settleDate(changeAt(3));
    expect(await last(), isNull);
    for (final (hour, seen) in [(2, 2), (400, 3)]) {
      await store.settings.write(
        SettingKey.backupAt,
        changeAt(hour).at.toUtc().toIso8601String(),
        now: changeAt(hour).at,
      );
      await store.backup.settleDate(changeAt(3));
      expect(await last(), changeAt(seen).at.toUtc().toIso8601String());
    }
  });

  test('one in memory has no file to keep', () async {
    final db = StoreDatabase(memory());
    addTearDown(db.close);
    final store = Store(db);
    await fill(store, 'Ancien');
    final rows = await backupOf('Nouveau');
    await restore(store, rows);
    expect(await held(store), textOf(rows));
  });

  group('nothing changes', () {
    late Store store;
    late String before;
    setUp(() async {
      store = await opened();
      await fill(store, 'Ancien');
      before = await held(store);
    });

    Future<void> refuses(LedgerRows rows, Matcher why) async {
      await expectLater(restore(store, rows), throwsA(why));
      expect(kept(), isEmpty);
      expect(await held(store), before);
      expect(await store.settings.read(SettingKey.backupAt), isNull);
      // It still takes what is written.
      await store.settings.write(SettingKey.draft, 'x', now: now);
    }

    LedgerRows having(LedgerRows rows, String table, String lines) => (
      version: rows.version,
      tables: {...rows.tables, table: utf8.encode(lines)},
    );

    test('with the rows of a newer version', () async {
      final rows = await backupOf('Nouveau');
      await refuses(
        (version: rows.version + 1, tables: rows.tables),
        isA<RowsRefused>().having(
          (it) => it.problem,
          'problem',
          LoadProblem.newer,
        ),
      );
    });

    final isDamaged = isA<RowsRefused>().having(
      (it) => it.problem,
      'problem',
      LoadProblem.damaged,
    );

    test('with a row that is no row', () async {
      final rows = await backupOf('Nouveau');
      await refuses(having(rows, 'transaction', '{"id":"x"}\n'), isDamaged);
    });

    test('with a link to a row that is not there', () async {
      final rows = await backupOf('Nouveau');
      await refuses(having(rows, 'account', ''), isDamaged);
    });

    test('with parts that do not add up', () async {
      final rows = await backupOf('Nouveau');
      final parts = utf8.decode(rows.tables['transaction_split']!);
      await refuses(
        having(
          rows,
          'transaction_split',
          parts.replaceFirst('"amount_minor":-1000', '"amount_minor":-999'),
        ),
        isDamaged,
      );
    });

    test('while something else holds the ledger', () async {
      final other = openRaw(folder, keyOf(1))
        ..execute('BEGIN')
        ..select('SELECT count(*) FROM account');
      await store.settings.write(SettingKey.language, 'french', now: now);
      before = await held(store);
      await refuses(
        await backupOf('Nouveau'),
        isA<RestoreRefused>().having(
          (it) => it.problem,
          'problem',
          RestoreProblem.busy,
        ),
      );
      other.execute('COMMIT');
      await restore(store, await backupOf('Nouveau'));
    });

    test('where the former ledger cannot be kept', () async {
      Process.runSync('chmod', ['555', folder.path]);
      addTearDown(() => Process.runSync('chmod', ['755', folder.path]));
      await refuses(await backupOf('Nouveau'), isA<FileSystemException>());
    });
  });

  test('out of room, it says so, and the ledger is the one it was', () async {
    await fill(await opened(), 'Ancien');
    final db = _open(folder);
    final store = Store(db);
    final before = await held(store);
    final pages = await db.customSelect('PRAGMA page_count').getSingle();
    final most = pages.data.values.single! as int;
    await db.customSelect('PRAGMA max_page_count = $most').get();
    await expectLater(
      restore(store, await backupOf('Nouveau', count: 900)),
      throwsA(
        isA<RestoreRefused>().having(
          (it) => it.problem,
          'problem',
          RestoreProblem.noSpace,
        ),
      ),
    );
    expect(kept(), isEmpty);
    expect(await held(store), before);
    await db.close();
  });

  test('what is written at the last moment is in the copy', () async {
    await fill(await opened(), 'Ancien');
    final other = openRaw(folder, keyOf(1));
    final db = _open(
      folder,
      _BeforeWriting(
        () => other.execute(
          "INSERT INTO setting VALUES ('language', 'english', 1)",
        ),
      ),
    );
    final rows = await backupOf('Nouveau');
    await restore(Store(db), rows);
    expect(await held(Store(db)), textOf(rows));
    expect(await insideOf(kept().single), contains('english'));
    await db.close();
  });

  group('a backup lacks something once', () {
    late StoreDatabase db;
    late Store store;
    late String account;
    late String abroad;
    final usd = Currency.of('USD');
    final read = changeAt(3).at;

    Payment expense({
      String note = 'Pain',
      ForeignAmount? foreign,
      String? id,
    }) => Payment(
      id: id,
      accountId: account,
      day: day,
      amount: Money(-1000, eur),
      note: note,
      splits: [Split(amount: Money(-1000, eur))],
      foreign: foreign,
    );

    DatedRate rate(FxProvider provider, String value) => DatedRate(
      day: day,
      rate: FxRate(
        base: eur,
        quote: usd,
        value: Decimal.parse(value),
        day: day,
        provider: provider,
      ),
    );

    /// Whether a backup of [since] lacks something at the hour [at].
    Future<bool> lacks(DateTime since, {int at = 20}) =>
        store.backup.changedSince(since, now: changeAt(at).at);

    setUp(() async {
      db = StoreDatabase(memory());
      addTearDown(db.close);
      store = Store(db);
      await fill(store, 'Compte');
      account =
          (await store.accounts.watchBalances(today).first).first.account.id!;
      [abroad] = await store.entries.save([
        expense(
          note: 'Hotel',
          foreign: ForeignAmount(
            original: Money(-1200, usd),
            status: FxStatus.estimated,
          ),
        ),
      ], changeAt(2));
      expect(await lacks(read), isFalse);
    });

    test('an entry is written, or deleted', () async {
      final [id] = await store.entries.save([expense()], changeAt(4));
      expect(await lacks(read), isTrue);
      final later = changeAt(5).at;
      expect(await lacks(later), isFalse);
      await store.entries.delete(id, changeAt(6));
      expect(await lacks(later), isTrue);
    });

    for (final status in [FxStatus.estimated, FxStatus.realised]) {
      test('a purchase abroad is corrected, ${status.name}', () async {
        Payment dinner(String note, {String? id}) => expense(
          id: id,
          note: note,
          foreign: ForeignAmount(
            original: Money(-1200, usd),
            status: status,
            source: status == FxStatus.realised ? FxSource.statement : null,
          ),
        );
        final [id] = await store.entries.save([dinner('Dîner')], changeAt(4));
        final later = changeAt(5).at;
        expect(await lacks(later), isFalse);
        await store.entries.save([dinner('Dîner à deux', id: id)], changeAt(6));
        expect(await lacks(later), isTrue);
      });
    }

    test('a purchase abroad is deleted', () async {
      await store.entries.delete(abroad, changeAt(4));
      expect(await lacks(read), isTrue);
    });

    test('but not for what is dated after today', () async {
      // The clock was ahead that day.
      await store.entries.save([expense()], changeAt(400));
      expect(await lacks(read), isFalse);
      expect(await lacks(read, at: 401), isTrue);
    });

    test('an account is changed', () async {
      await store.accounts.archive(account, changeAt(4));
      expect(await lacks(read), isTrue);
    });

    test('a rate is typed', () async {
      await store.rates.type(rate(FxProvider.user, '1.2').rate, changeAt(4));
      expect(await lacks(read), isTrue);
    });

    test('but not for what comes by itself', () async {
      // The hotel is settled with it, and the purchase that the bank gave gets
      // the rate it is compared with.
      final [paid] = await store.entries.save([
        expense(
          note: 'Taxi',
          foreign: ForeignAmount(
            original: Money(-1200, usd),
            status: FxStatus.realised,
            source: FxSource.statement,
          ),
        ),
      ], changeAt(3));
      final read = changeAt(3).at;
      Future<List<Object?>> ratesOf() async => [
        for (final id in [abroad, paid])
          (await (db.select(
            db.transactionTable,
          )..where((row) => row.id.equals(id))).getSingle()).referenceRateId,
      ];
      expect(await ratesOf(), [null, null]);
      await store.rates.keep([rate(FxProvider.ecb, '1.1')], changeAt(4));
      expect(await ratesOf(), [isNotNull, isNotNull]);
      await store.settings.write(
        SettingKey.language,
        'french',
        now: changeAt(4).at,
      );
      expect(await lacks(read), isFalse);
    });
  });

  test('rates asked for the former ledger are not kept', () async {
    final db = StoreDatabase(memory());
    addTearDown(db.close);
    final store = Store(db);
    await fill(store, 'Ancien');
    final rates = [
      DatedRate(
        day: day,
        rate: FxRate(
          base: eur,
          quote: Currency.of('USD'),
          value: Decimal.parse('1.1'),
          day: day,
          provider: FxProvider.ecb,
        ),
      ),
    ];
    final before = await store.rates.known(now);
    await restore(store, await backupOf('Nouveau'));
    expect(
      await store.rates.keepAnswer(rates, changeAt(6), of: before),
      isFalse,
    );
    final after = await store.rates.known(now);
    expect(after.held, isEmpty);
    expect(await store.rates.keepAnswer(rates, changeAt(7), of: after), isTrue);
    expect((await store.rates.known(changeAt(8).at)).held, hasLength(1));
  });

  group('killed', () {
    late String before;
    late LedgerRows rows;
    setUp(() async {
      final store = await opened();
      await fill(store, 'Ancien', count: 40);
      before = await held(store);
      await store.close();
      rows = await backupOf('Nouveau', count: 60);
    });

    test('before any statement, one whole ledger is there', () async {
      // The files as they are at that moment: all that a kill leaves.
      final left = <Directory>[];
      final witness = _BeforeEach(() {
        final copy = newFolder();
        for (final file in folder.listSync().whereType<File>()) {
          file.copySync('${copy.path}/${file.uri.pathSegments.last}');
        }
        left.add(copy);
      });
      final db = _open(folder, witness);
      await db.customSelect('SELECT 1').get();
      witness.isWatching = true;
      await restore(Store(db), rows);
      witness.isWatching = false;
      await db.close();
      expect(left, hasLength(greaterThan(40)));
      for (final (index, at) in left.indexed) {
        final store = (await open(at, vault) as StoreOpened).store;
        expect(await held(store), before, reason: 'before statement $index');
        expect(
          [for (final file in at.listSync()) file.uri.pathSegments.last]
              .where((name) => name.contains('replaced')),
          isEmpty,
        );
        await store.close();
      }
      expect(await held(await opened()), textOf(rows));
    });

    // The same for real, in a process of its own.
    for (final (name, number) in [('half way', 30), ('never', 0)]) {
      test(name, () async {
        final file = File('${newFolder().path}/rows.json')
          ..writeAsStringSync(textOf(rows));
        final done = await Process.run(Platform.resolvedExecutable, [
          'run',
          'test/killed_restore.dart',
          folder.path,
          file.path,
          '$number',
        ]);
        expect('${done.stdout}'.contains('whole'), number == 0);
        expect(
          await held(await opened()),
          number == 0 ? textOf(rows) : before,
          reason: '${done.stderr}',
        );
      }, timeout: const Timeout(Duration(minutes: 2)));
    }
  });
}

StoreDatabase _open(Directory folder, [QueryInterceptor? also]) {
  final executor = openEncrypted(
    File('${folder.path}/${LedgerFiles.database}'),
    keyOf(1),
    newestVersion: StoreDatabase.newestVersion,
    mayMigrate: false,
    mayCreate: false,
  );
  return StoreDatabase(also == null ? executor : executor.interceptWith(also));
}

/// Somebody else writes once the log was folded in, before the restore does.
final class _BeforeWriting extends QueryInterceptor {
  new(this._write);

  final void Function() _write;
  bool _isFolded = false;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final rows = await super.runSelect(executor, statement, args);
    if (statement.contains('wal_checkpoint') && !_isFolded) {
      _isFolded = true;
      _write();
    }
    return rows;
  }
}

/// Does something before each statement of a restore.
final class _BeforeEach extends EveryStatement {
  new(this._act);

  final void Function() _act;
  bool isWatching = false;

  @override
  void next() {
    if (isWatching) _act();
  }
}
