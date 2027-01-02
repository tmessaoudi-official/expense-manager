import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/month/month_bars.dart';
import 'package:expense_manager/ui/month/month_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

extension on String {
  /// As an amount is written, with spaces that do not break.
  String get shown => replaceAll('_', '\u202f').replaceAll(' ', '\u00a0');
}

/// The first life, with a wedding of 100,00 € on 12 December that is
/// occasional, and what came [back] for it on the 14th.
Future<void> Function(Store) _wedding({required int back}) => (store) async {
  await fillLedger(store);
  final eur = Currency.of('EUR');
  final current = (await store.accounts.watch().first).singleWhere(
    (account) => account.name == 'Compte courant',
  );
  final [wedding, gift] = await store.entries.save([
    for (final (day, payee, minor) in [
      (12, 'Noces', -10000),
      (14, 'Leïla', back),
    ])
      Payment(
        accountId: current.id!,
        day: Day(2026, 12, day),
        amount: Money(minor, eur),
        splits: [Split(amount: Money(minor, eur))],
        payee: payee,
        isOccasional: minor < 0,
      ),
  ], testChange());
  await store.repayments.link(wedding, gift, testChange());
};

/// The whole page at once.
const _tall = Size(412, 4000);

/// The result of a month (`ENG-029`), as the user meets it.
void main() {
  Future<Store> open(WidgetTester tester, {int back = 0}) async {
    final store = await showApp(tester, ledger: fillMonths, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    for (var i = 0; i < back; i++) {
      await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    }
    return store;
  }

  /// The amount beside [title], the [nth] of its kind from the top.
  String? beside(WidgetTester tester, String title, {int nth = 0}) {
    final money = tester
        .widgetList<LedgerTile>(
          find.byWidgetPredicate(
            (widget) => widget is LedgerTile && widget.title == title,
          ),
        )
        .elementAtOrNull(nth)
        ?.money;
    return money == null ? null : '${money.minor} ${money.currency.code}';
  }

  Finder tile(String title) => find.byWidgetPredicate(
    (widget) => widget is LedgerTile && widget.title == title,
  );

  /// The line of a month in the bars of the first currency.
  Finder line(String month) => find.descendant(
    of: find.byType(MonthBars).first,
    matching: find.text(month),
  );

  Set<String?> listed(WidgetTester tester) => {
    for (final one in tester.widgetList<EntryTile>(find.byType(EntryTile)))
      if (one.entry case Payment(:final payee)) payee else null,
  };

  final switched = find.byType(SwitchListTile);

  testWidgets('home says what the month comes to so far, pocket by pocket', (
    tester,
  ) async {
    await showApp(tester, ledger: fillMonths, phone: _tall);
    const title = 'Décembre, jusqu’ici';
    expect(tile(title), findsNWidgets(2));
    expect(beside(tester, title), '199295 EUR');
    expect(beside(tester, title, nth: 1), '-38750 TND');
    await tapAndSettle(tester, tile(title).first);
    expect(find.byType(MonthScreen), findsOneWidget);
    expect(find.text('Décembre 2026'), findsWidgets);
  });

  testWidgets('home is silent while the month holds nothing', (tester) async {
    await showApp(
      tester,
      ledger: fillLedger,
      phone: _tall,
      clock: () => DateTime(2027, 1, 2, 9),
    );
    expect(find.byIcon(Icons.bar_chart), findsNothing);
    // The other way in is always there.
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.text('Résultat de chaque mois'));
    expect(find.text('Rien pour l’instant en janvier 2027'), findsOneWidget);
  });

  testWidgets('the month that runs is not judged, and none comes after it', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Entrées moins sorties, jusqu’ici'), findsNWidgets(2));
    expect(says('Économisé'), findsNothing);
    expect(says('de plus'), findsNothing);
    expect(find.byTooltip('Mois suivant'), findsNothing);
    expect(beside(tester, 'Entrées'), '231400 EUR');
    expect(beside(tester, 'Sorties'), '32105 EUR');
    expect(beside(tester, 'Dont dépenses occasionnelles'), '20000 EUR');
  });

  testWidgets('a month that is over is told in words, with its figures', (
    tester,
  ) async {
    await open(tester, back: 1);
    expect(says('Économisé : 1 021,70 €'), findsOneWidget);
    expect(beside(tester, 'Entrées'), '231400 EUR');
    expect(beside(tester, 'Sorties'), '129230 EUR');
    expect(beside(tester, 'Différence'), '102170 EUR');
    expect(
      beside(tester, 'Parti vers vos comptes en dinar tunisien'),
      isNotNull,
    );
    expect(
      says('Remboursé, et déjà déduit des sorties : 60,00 €'),
      findsOneWidget,
    );
    // In the figures, and on the line of the month.
    expect(says('Une opération sans taux'), findsNWidgets(2));
    // The other currency has its own result, and is never added.
    expect(find.text('Rien n’est entré'), findsOneWidget);
    expect(beside(tester, 'Sorties', nth: 1), '120500 TND');
    expect(beside(tester, 'Venu de vos comptes en euro'), '655000 TND');
  });

  testWidgets('a figure opens its entries, under what it comes to', (
    tester,
  ) async {
    await open(tester, back: 1);
    await tapAndSettle(tester, tile('Sorties').first);
    expect(listed(tester), {'Loyer', 'Chez Nadia', 'Primeur'});
    expect(says('1 292,30 €'), findsOneWidget);
    // What they add up to is more, and would contradict the figure.
    expect(says('1 352,30 €'), findsNothing);
    expect(says('60,00 €'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, tile('Entrées').first);
    expect(listed(tester), {'Employeur'});
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, tile('Venu de vos comptes en euro'));
    expect(find.byType(EntryTile), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(
      tester,
      tile('Une opération sans taux n’est pas comptée'),
    );
    expect(listed(tester), {'Taxi Yoff'});
  });

  testWidgets('an entry that is changed from a figure changes it', (
    tester,
  ) async {
    final store = await open(tester, back: 1);
    await tapAndSettle(tester, tile('Sorties').first);
    final rent = tester
        .widgetList<EntryTile>(find.byType(EntryTile))
        .map((tile) => tile.entry)
        .whereType<Payment>()
        .singleWhere((entry) => entry.payee == 'Loyer');
    await readLedger(tester, store.entries.delete(rent.id!, testChange()));
    await tester.pumpAndSettle();
    expect(listed(tester), {'Chez Nadia', 'Primeur'});
    expect(says('442,30 €'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(says('Économisé : 1 871,70 €'), findsOneWidget);
  });

  testWidgets('without the occasional expenses, each figure says so', (
    tester,
  ) async {
    await open(tester, back: 2);
    expect(says('Il est sorti 404,00 € de plus'), findsOneWidget);
    expect(says('laissées de côté'), findsNothing);
    await tapAndSettle(tester, switched);
    expect(says('Économisé : 1 076,00 €'), findsOneWidget);
    expect(beside(tester, 'Sorties'), '123800 EUR');
    expect(beside(tester, 'Dont dépenses occasionnelles'), isNull);
    // Under the figure, and at each month of the bars that leaves some out.
    expect(says('laissées de côté : 1 480,00 €'), findsNWidgets(2));
    expect(says('laissées de côté : 200,00 €'), findsOneWidget);
    // The bars and their differences follow, December too.
    expect(line('+1_076,00 €'.shown), findsOneWidget);
    expect(line('+2_192,95 €'.shown), findsOneWidget);
    await tapAndSettle(tester, tile('Sorties').first);
    expect(listed(tester), {'Loyer d’octobre', 'Marché'});
    expect(says('1 238,00 €'), findsOneWidget);
    expect(says('laissées de côté : 1 480,00 €'), findsOneWidget);
  });

  testWidgets('what came back for an occasional expense is said where it was '
      'taken off', (tester) async {
    await showApp(tester, ledger: _wedding(back: 4000), phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    const note = 'déjà déduit des sorties : 40,00 €';
    expect(says(note), findsOneWidget);
    await tapAndSettle(tester, tile('Dont dépenses occasionnelles'));
    // 60,00 € over an entry of 100,00 €: this is why.
    expect(says('60,00 €'), findsOneWidget);
    expect(listed(tester), {'Noces'});
    expect(says(note), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, switched);
    expect(says('laissées de côté : 60,00 €'), findsNWidgets(2));
    expect(says(note), findsNothing);
    await tapAndSettle(tester, tile('Sorties').first);
    expect(says(note), findsNothing);
    expect(listed(tester), isNot(contains('Noces')));
  });

  testWidgets('an occasional expense that came back whole is not left out in '
      'silence', (tester) async {
    await showApp(tester, ledger: _wedding(back: 10000), phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await tapAndSettle(tester, switched);
    expect(says('laissées de côté : 0,00 €'), findsNWidgets(2));
  });

  testWidgets('the settings say how the months are first shown', (
    tester,
  ) async {
    await showApp(tester, ledger: fillMonths, phone: _tall);
    await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
    await tapAndSettle(
      tester,
      find.text('Les laisser hors du résultat du mois'),
    );
    await tapAndSettle(tester, find.byType(BackButton));
    // Home shows money that is gone, whatever it was for.
    expect(beside(tester, 'Décembre, jusqu’ici'), '199295 EUR');
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    expect(tester.widget<SwitchListTile>(switched).value, isTrue);
    expect(beside(tester, 'Sorties'), '12105 EUR');
    // It can be put back here, for this view only.
    await tapAndSettle(tester, switched);
    expect(beside(tester, 'Sorties'), '32105 EUR');
    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    expect(tester.widget<SwitchListTile>(switched).value, isTrue);
  });

  testWidgets('a month with nothing to judge says why', (tester) async {
    await open(tester, back: 3);
    expect(find.text('Rien n’est entré'), findsOneWidget);
    Future<void> back() =>
        tapAndSettle(tester, find.byTooltip('Mois précédent'));
    await back();
    expect(says('En août 2026, il n’y a que des virements'), findsOneWidget);
    expect(find.text('Ajouter une dépense'), findsNothing);
    await back();
    expect(find.text('Rien n’est noté en juillet 2026'), findsOneWidget);
    expect(find.text('Ajouter une dépense'), findsOneWidget);
    // What was forgotten in July is added in July.
    await tapAndSettle(tester, find.text('Ajouter une dépense'));
    expect(says('31 juil'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));
    await back();
    expect(find.text('À peu près à l’équilibre'), findsOneWidget);
  });

  /// An entry of the current account, in euros, or in francs without a rate.
  Future<void> put(Store store, Day day, int minor, {int? francs}) async {
    final amount = Money(francs == null ? minor : 0, Currency.of('EUR'));
    await store.entries.save([
      Payment(
        accountId: (await store.accounts.watch().first)
            .singleWhere((account) => account.name == 'Compte courant')
            .id!,
        day: day,
        amount: amount,
        splits: [Split(amount: amount)],
        foreign: francs == null
            ? null
            : ForeignAmount(
                original: Money(francs, Currency.of('XOF')),
                status: FxStatus.unconverted,
              ),
      ),
    ], testChange());
  }

  testWidgets('money that waits for a rate came in all the same', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await put(store, Day(2026, 11, 9), -6420);
        await put(store, Day(2026, 11, 20), 0, francs: 90000);
        await put(store, Day(2026, 12, 20), 0, francs: 90000);
      },
      phone: _tall,
    );
    // Home does not pass its figure for a whole one either.
    expect(
      tester.widget<LedgerTile>(tile('Décembre, jusqu’ici').first).subtitle,
      'Une opération sans taux n’est pas comptée',
    );
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    expect(beside(tester, 'Sorties'), '6420 EUR');
    expect(find.text('Rien n’est entré'), findsNothing);
  });

  testWidgets('a repayment that waits for a rate is not told as nothing', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final accounts = await store.accounts.watch().first;
        Future<String> pay(String account, Money money, Day day) async =>
            (await store.entries.save([
              Payment(
                accountId: accounts
                    .singleWhere((one) => one.name == account)
                    .id!,
                day: day,
                amount: money,
                splits: [Split(amount: money)],
              ),
            ], testChange())).single;
        // Two days that have no rate.
        final lunch = await pay(
          'Compte courant',
          Money(-5000, Currency.of('EUR')),
          Day(2025, 3, 25),
        );
        final back = await pay(
          'Compte à Tunis',
          Money(335000, Currency.of('TND')),
          Day(2025, 4, 3),
        );
        await store.repayments.link(lunch, back, testChange());
      },
      phone: _tall,
    );
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await tapAndSettle(tester, line('Janvier 2026'));
    while (find.text('Avril 2025').evaluate().isEmpty) {
      await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    }
    if (line('Avril 2025').evaluate().isNotEmpty) {
      await tapAndSettle(tester, line('Avril 2025'));
    }
    expect(find.textContaining('que des virements'), findsNothing);
    expect(find.text('Rien n’est entré'), findsNothing);
    // In the figures, and on the lines of both months.
    expect(says('Une opération sans taux'), findsNWidgets(3));
  });

  testWidgets('a month without an entry has its line, once there was one '
      'before', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await put(store, Day(2025, 6, 9), -6420);
      },
      phone: _tall,
    );
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    // The first of the twelve.
    expect(line('Janvier 2026'), findsOneWidget);
    await tapAndSettle(tester, line('Janvier 2026'));
    await tapAndSettle(tester, find.byTooltip('Mois précédent'));
    expect(line('Juin 2025'), findsOneWidget);
    expect(line('Mai 2025'), findsNothing);
  });

  testWidgets(
    'a draft that is left for a month that is over is started over in '
    'that month',
    (tester) async {
      await showApp(tester, ledger: fillMonths, phone: _tall);
      await add(tester);
      await type(tester, '9');
      await tapAndSettle(tester, find.byType(CloseButton));
      await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
      await tapAndSettle(tester, line('Juillet 2026'));
      await tapAndSettle(tester, find.text('Ajouter une dépense'));
      expect(says('31 juil'), findsNothing);
      await tapAndSettle(tester, find.text('Recommencer'));
      expect(says('31 juil'), findsOneWidget);
    },
  );

  testWidgets('a figure left open over midnight counts the new day with its '
      'entries', (tester) async {
    var now = DateTime(2026, 12, 22, 23, 59);
    await showApp(
      tester,
      ledger: (store) async {
        await fillMonths(store);
        await put(store, Day(2026, 12, 23), -1000);
      },
      phone: _tall,
      clock: () => now,
    );
    await tapAndSettle(tester, find.byIcon(Icons.bar_chart).first);
    await tapAndSettle(tester, tile('Sorties').first);
    final before = find.byType(EntryTile).evaluate().length;
    expect(says('321,05 €'), findsOneWidget);
    now = DateTime(2026, 12, 23);
    await tester.pump(const Duration(minutes: 1));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(says('331,05 €'), findsOneWidget);
    expect(find.byType(EntryTile), findsNWidgets(before + 1));
  });

  testWidgets('a month whose only entry is dated later says nothing so far', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        final amount = Money(-85000, Currency.of('EUR'));
        await store.entries.save([
          Payment(
            accountId: (await store.accounts.watch().first).first.id!,
            day: Day(2027, 1, 20),
            amount: amount,
            splits: [Split(amount: amount)],
          ),
        ], testChange());
      },
      phone: _tall,
      clock: () => DateTime(2027, 1, 2, 9),
    );
    await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
    await tapAndSettle(tester, find.text('Résultat de chaque mois'));
    expect(find.text('Rien pour l’instant en janvier 2027'), findsOneWidget);
  });

  testWidgets('one line for each month since the first entry, and a touch '
      'chooses it', (tester) async {
    await open(tester);
    expect(line('Juin 2026'), findsOneWidget);
    expect(line('Mai 2026'), findsNothing);
    await tapAndSettle(tester, line('Octobre 2026'));
    expect(says('Il est sorti 404,00 € de plus'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Mois suivant'));
    expect(says('Économisé : 1 021,70 €'), findsOneWidget);
    expect(find.byType(MonthBars), findsNWidgets(2));
  });

  testWidgets('the bars of all the months are drawn on one scale', (
    tester,
  ) async {
    await open(tester);

    /// The money in, then the money out, of the line of a month.
    List<Size> bars(String month) => [
      for (final colour in const [Color(0xFF1B5A94), Color(0xFFA84C06)])
        for (final box
            in find
                .descendant(
                  of: find
                      .ancestor(of: line(month), matching: find.byType(InkWell))
                      .first,
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is DecoratedBox &&
                        (widget.decoration as BoxDecoration).color == colour,
                  ),
                )
                .evaluate())
          box.size!,
    ];

    final [came, went] = bars('Octobre 2026');
    expect((came.height, went.height), (6, 6));
    // The repair makes it the longest of all.
    expect(went.width, greaterThan(300));
    expect(came.width / went.width, closeTo(2314 / 2718, 0.01));
    final [more, less] = bars('Novembre 2026');
    expect(more.width, came.width);
    expect(less.width / went.width, closeTo(1292.3 / 2718, 0.01));
    // Nothing came in, and 64,20 € went out: short, and there.
    final [short] = bars('Septembre 2026');
    expect(short.width, inInclusiveRange(1, 15));
  });

  testWidgets('a screen reader is told the figures of the bars', (
    tester,
  ) async {
    final reader = tester.ensureSemantics();
    await open(tester, back: 2);
    final node = tester.getSemantics(line('Octobre 2026'));
    expect(
      node.label.replaceAll(RegExp('[\u00a0\u202f]'), ' '),
      'Octobre 2026 : entrées 2 314,00 €, sorties 2 718,00 €, '
      'différence -404,00 €',
    );
    expect(node, isSemantics(isButton: true, isSelected: true));
    // A month with an amount nobody knows does not pass for a whole one.
    expect(
      tester.getSemantics(line('Novembre 2026')).label,
      endsWith('Une opération sans taux n’est pas comptée'),
    );
    reader.dispose();
  });

  testWidgets('more than a year back, the months of then are shown', (
    tester,
  ) async {
    await open(tester, back: 12);
    expect(find.text('Rien n’est noté en décembre 2025'), findsOneWidget);
    expect(find.byType(MonthBars), findsNothing);
    await tapAndSettle(tester, find.byTooltip('Mois suivant'));
    expect(line('Juin 2026'), findsOneWidget);
  });

  testWidgets('an expense is marked occasional, and money that comes in is '
      'not', (tester) async {
    final store = await showApp(tester, ledger: fillLedger, phone: _tall);
    Future<bool> mark() async => [
      for (final entry in await entries(tester, store))
        if (entry case Payment(payee: 'Noces', :final isOccasional))
          isOccasional,
    ].single;
    await add(tester);
    await type(tester, '20');
    await tester.enterText(find.byType(TextField), 'Noces');
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, chip('Dépense occasionnelle'));
    await save(tester);
    expect(await mark(), isTrue);

    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    expect(says('occasionnel'), findsOneWidget);
    await tapAndSettle(tester, find.text('Noces'));
    // What is marked is in view without a touch.
    expect(
      tester.widget<RawChip>(chip('Dépense occasionnelle')).selected,
      isTrue,
    );
    await tapAndSettle(tester, chip('Revenu'));
    expect(chip('Dépense occasionnelle'), findsNothing);
    // Who only looked at it finds the mark again.
    await tapAndSettle(tester, chip('Dépense'));
    expect(
      tester.widget<RawChip>(chip('Dépense occasionnelle')).selected,
      isTrue,
    );
    await tapAndSettle(tester, chip('Revenu'));
    await save(tester);
    expect(await mark(), isFalse);
  });
}
