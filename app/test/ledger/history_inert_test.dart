import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/suggestions.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

final Currency _eur = Currency.of('EUR');
final Currency _usd = Currency.of('USD');

/// Two years of a bank, brought in at once (`GRD-016`).
void main() {
  late Store store;
  late String bank;
  late String fun;

  StatementLine line(Day day, int minor, String label) => StatementLine(
    line: 1,
    day: day,
    amount: Money(-minor, _eur),
    label: label,
  );

  Future<void> bringIn(List<StatementLine> lines) async {
    final seen = await store.imports.judge(bank, lines);
    await store.imports.save(
      StatementImport(
        accountId: bank,
        fileName: 'releve.csv',
        sha256: 'the only file',
        lines: [
          for (final one in seen) (seen: one, choice: const CreateEntry()),
        ],
      ),
      testChange(),
    );
  }

  /// 2,000 lines, the last ones [ago] days before today. The oddest of them
  /// are the newest.
  List<StatementLine> years({required int ago}) {
    final last = testDay.addDays(-ago);
    return [
      // The same amount twice, one far above the others, a price that rose,
      // and purchases of choice.
      line(last, 1250, 'PARKING GAMBETTA'),
      line(last.addDays(-1), 1250, 'PARKING GAMBETTA'),
      line(last, 48000, 'EPICERIE DU PORT'),
      line(last, 1799, 'CINE PLUS'),
      // A price that fell, and an amount that varies and is no longer the one
      // that was counted on.
      for (final (month, gym, power) in [
        (0, 3000, 8000),
        (1, 4000, 8100),
        (2, 4000, 8200),
      ]) ...[
        line(last.addDays(-28 * month), gym, 'SALLE VAUBAN'),
        line(last.addDays(-28 * month), power, 'ENERGIE'),
        line(last.addDays(-28 * month), 1290, 'REVUE LUNE'),
      ],
      for (var month = 1; month < 20; month++)
        line(last.addDays(-28 * month), 1599, 'CINE PLUS'),
      for (var week = 0; week < 90; week++)
        line(last.addDays(-7 * week), 6400 + 13 * week, 'ZENITH BILLETS'),
      for (var i = 0; i < 1878; i++)
        line(
          last.addDays(-2 - i ~/ 3),
          1800 + 7 * (i % 89) + i % 3,
          'EPICERIE DU PORT',
        ),
    ];
  }

  /// A bill in dollars, typed all at once: the rate made its price.
  Future<void> typeAbroad({required int ago}) => store.entries.save([
    for (final (month, minor) in [(0, 990), (1, 920), (2, 920)])
      Payment(
        accountId: bank,
        day: testDay.addDays(-ago - 28 * month),
        amount: Money(-minor, _eur),
        splits: [Split(amount: Money(-minor, _eur), categoryId: fun)],
        payee: 'Serveur',
        foreign: ForeignAmount(original: Money(-1000, _usd), status: .realised),
      ),
  ], testChange());

  Future<String> payeeOf(String name) async =>
      (await store.payees.watch().first)
          .firstWhere((one) => one.name == name)
          .id;

  setUp(() async {
    store = memoryStore();
    addTearDown(store.close);
    await fillOwner(store);
    bank = await store.accounts.save(
      Account(
        name: 'Compte courant',
        type: .current,
        country: 'FR',
        opening: Money(900000000, _eur),
        openingDay: Day(2024, 1, 1),
      ),
      testChange(on: Day(2024, 1, 1)),
    );
    await store.rates.keep([
      for (final (at, value) in [
        (testDay.addDays(-120), '1.1'),
        (testDay.addDays(-20), '1.02'),
      ])
        DatedRate(
          day: at,
          rate: FxRate(
            base: _eur,
            quote: _usd,
            value: Decimal.parse(value),
            day: at,
            provider: .ecb,
          ),
        ),
    ], testChange());
    fun = (await store.categories.all())
        .firstWhere((one) => one.nature == CategoryNature.discretionary)
        .id!;
    // Whom the user paid once, and how the bank calls them.
    for (final (name, label, category) in [
      ('Zénith', 'ZENITH BILLETS', fun),
      ('Épicerie du port', 'EPICERIE DU PORT', null),
      ('Parking', 'PARKING GAMBETTA', null),
      ('Ciné+', 'CINE PLUS', fun),
      ('Salle Vauban', 'SALLE VAUBAN', null),
      ('Énergie', 'ENERGIE', null),
      ('Revue Lune', 'REVUE LUNE', null),
    ]) {
      await store.entries.save([
        Payment(
          accountId: bank,
          day: Day(2024, 6, 1),
          amount: Money(-1000, _eur),
          splits: [Split(amount: Money(-1000, _eur), categoryId: category)],
          payee: name,
        ),
      ], testChange(on: Day(2024, 6, 1)));
      final id = await payeeOf(name);
      await store.payees.claim(id, label, testChange());
      if (category != null) {
        await store.payees.setUsualCategory(id, category, testChange());
      }
    }
  });

  /// Everything that would be said.
  Future<List<Object>> said() async {
    final container = ProviderContainer(
      overrides: [
        storeProvider.overrideWithValue(store),
        todayProvider.overrideWithValue(testDay),
      ],
    );
    addTearDown(container.dispose);
    final insights = container.listen(everyInsightProvider, (_, _) {});
    final proposed = container.listen(proposedProvider, (_, _) {});
    final review = container.listen(reviewProvider, (_, _) {});
    final toCheck = container.listen(askedProvider, (_, _) {});
    bool isRead() =>
        insights.read().hasValue &&
        proposed.read().hasValue &&
        review.read().hasValue;
    for (var turn = 0; turn < 2000 && !isRead(); turn++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final change = testChange();
    final reminders = await store.reminders.settle((
      waiting: const {},
      shown: const {},
    ), change);
    return [
      ...insights.read().requireValue.map((one) => one.key),
      ...proposed.read().requireValue.shown.map((one) => one.kind),
      ...?review.read().requireValue?.purchases.map(
        (one) => one.payment.payee!,
      ),
      ...toCheck.read(),
      // What a followed bill will cost is about the days to come.
      for (final one in reminders.waiting)
        if (one.about < testDay) one.kind,
    ];
  }

  Future<void> follow({required int ago}) async {
    for (final (payee, price, months) in [
      ('Ciné+', Money(1599, _eur), 1),
      ('Salle Vauban', Money(4000, _eur), 2),
      ('Énergie', Money(6000, _eur), 2),
      ('Serveur', Money(1000, _usd), 2),
    ]) {
      await comesBack(
        store,
        // Three subscriptions are a card of their own, about the year to come.
        kind: .bill,
        accountId: bank,
        payee: payee,
        price: price,
        first: testDay.addDays(-ago - 28 * months),
        recurrence: Weekly(weekdays: [testDay.addDays(-ago).weekday], every: 4),
        isAmountVariable: payee == 'Énergie',
      );
    }
    // One that was over, and took the amount once more.
    final over = await comesBack(
      store,
      accountId: bank,
      payee: 'Revue Lune',
      price: Money(1290, _eur),
      first: testDay.addDays(-ago - 56),
      recurrence: Weekly(weekdays: [testDay.addDays(-ago).weekday], every: 4),
    );
    await store.series.end(over, testDay.addDays(-ago - 14), testChange());
  }

  test('guard_history_inert: it says nothing by itself, and teaches what is '
      'usual', () async {
    final lines = years(ago: 15);
    expect(lines, hasLength(2000));
    await bringIn(lines);
    await typeAbroad(ago: 15);
    expect(await said(), isEmpty);
    // The bill it holds is followed from now on: what it cost is no news.
    await follow(ago: 15);
    expect(await said(), isEmpty);
    // What took money again after its end is seen, and known too late to say.
    final saving = (await store.suggestions.watchSavings(testDay).first).single;
    expect(saving.kind, SavingKind.ended);
    expect(
      saving.proof.state,
      anyOf(ProofState.notConfirmed, ProofState.reversed),
    );
    expect(saving.proof.isBackKnownLate, isTrue);

    final usual = await store.insights
        .watchUsual(await payeeOf('Épicerie du port'), _eur, day: testDay)
        .first;
    expect(usual.charges, isNotEmpty);
    expect(usual.usual, isA<Typical>());
    Future<Categorised> somewhere() => store.guesses.suggest(
      RuleSubject(
        amount: Money(-5000, _eur),
        accountId: bank,
        day: testDay,
        source: .manual,
        payee: 'Zenith Toulouse',
      ),
      kind: .expense,
      today: testDay,
    );
    // What the user chose teaches its words, however old it is.
    expect((await somewhere()).words, isEmpty);
    await store.entries.save([
      for (var month = 1; month < 4; month++)
        Payment(
          accountId: bank,
          day: Day(2025, month, 2),
          amount: Money(-3100 - month, _eur),
          splits: [
            Split(
              amount: Money(-3100 - month, _eur),
              categoryId: fun,
              source: .user,
            ),
          ],
          payee: 'Zénith',
        ),
    ], testChange());
    expect(await said(), isEmpty);
    final found = await somewhere();
    expect(found.words, {'ZENITH'});
    expect(found.categoryId, fun);
  });

  test('guard_history_inert: the same lines of these days do speak', () async {
    await bringIn(years(ago: 2));
    await typeAbroad(ago: 2);
    await follow(ago: 2);
    final all = (await said()).join(' ');
    for (final one in [
      'unusual',
      'doubled',
      'SuggestionKind.price',
      'SuggestionKind.usual',
      'prices|',
      'rate|',
      'conversions|',
      'back|',
      'Zénith',
    ]) {
      expect(all, contains(one));
    }
  });
}
