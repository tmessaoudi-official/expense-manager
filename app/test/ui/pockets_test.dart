import 'package:engines/engines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// What can leave Tunisia is never mixed up with what cannot (`CUR-001`).
void main() {
  Future<void> fill(Store store) async {
    await fillTravels(store);
    Future<String> dinars(String name, int opening) => store.accounts.save(
      Account(
        name: name,
        type: AccountType.current,
        country: 'TN',
        opening: Money(opening, Currency.of('TND')),
        openingDay: Day(2026, 12, 1),
        convertibility: Convertibility.convertible,
      ),
      testChange(),
    );
    await dinars('Compte en dinars convertibles', 100000);
    await store.accounts.archive(
      await dinars('Ancien compte', 10000000),
      testChange(),
    );
  }

  testWidgets('home says that a part of the dinars stays there', (
    tester,
  ) async {
    await showApp(tester, ledger: fill, phone: const Size(412, 1600));
    final card = find.ancestor(
      of: find.text('Compte à Tunis'),
      matching: find.byType(Card),
    );
    final lines = linesOf(tester, card);
    expect(lines.take(2), ['Dinar tunisien : à dépenser', '1 966,750 TND']);
    expect(lines, contains('Une partie reste en Tunisie'));
    // Said of the dinars only.
    expect(find.text('Une partie reste en Tunisie'), findsOneWidget);
  });

  testWidgets('what is archived does not make the rest look '
      'blocked', (tester) async {
    await showApp(
      tester,
      phone: const Size(412, 1600),
      ledger: (store) async {
        await fillTravels(store);
        final old = await store.accounts.save(
          Account(
            name: 'Ancien bloqué',
            type: AccountType.current,
            country: 'FR',
            // Beside the savings: their total is told, and what it holds.
            opening: Money(5000, Currency.of('EUR')),
            openingDay: Day(2026, 12, 1),
            convertibility: Convertibility.blocked,
          ),
          testChange(),
        );
        await store.accounts.archive(old, testChange());
      },
    );
    expect(says('en tout, épargne et dettes comprises'), findsOneWidget);
    expect(says('bloqué'), findsNothing);
  });

  testWidgets('home and the accounts together agree when all of it '
      'stays', (tester) async {
    await showApp(
      tester,
      phone: const Size(412, 1600),
      ledger: (store) async {
        await fillTravels(store);
        for (final held in await store.accounts.watchBalances(testDay).first) {
          if (held.account.currency.code != 'TND') {
            await store.accounts.archive(held.account.id!, testChange());
          }
        }
      },
    );
    expect(find.text('Tout reste en Tunisie'), findsOneWidget);
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.byType(SwitchListTile));
    expect(find.text('Tout reste en Tunisie'), findsOneWidget);
    expect(find.text('Une partie reste en Tunisie'), findsNothing);
  });

  testWidgets('without a single rate there is no total', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        for (final held in await store.accounts.watchBalances(testDay).first) {
          if (held.account.currency.code != 'TND') {
            await store.accounts.archive(held.account.id!, testChange());
          }
        }
      },
      phone: const Size(412, 1600),
    );
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.byType(SwitchListTile));
    expect(says('pas compté'), findsOneWidget);
    expect(find.text('0,00\u00a0€'), findsNothing);
  });

  testWidgets('the total of all accounts says it too, and leaves out those '
      'that are archived', (tester) async {
    await showApp(tester, ledger: fill);
    await openSetting(tester, Icons.account_balance_outlined);
    expect(find.text('Une partie reste en Tunisie'), findsNothing);
    await tapAndSettle(tester, find.byType(SwitchListTile));
    expect(find.text('Une partie reste en Tunisie'), findsOneWidget);
    // 9 011,75 €, then 1 866,750 and 100,000 dinars at 3,3353.
    expect(amount('9_601,42 €'), findsOneWidget);
  });
}
