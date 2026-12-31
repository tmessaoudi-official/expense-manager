import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/passed.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/shares_tile.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Room for the whole form.
const _tall = Size(412, 2400);

/// Money that only works in some places, or until a day (`LED-015`).
void main() {
  Finder tile(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(SwitchListTile),
  );

  Future<Store> show(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillGiftCard,
  }) => showApp(tester, ledger: ledger, phone: _tall);

  Future<int> held(WidgetTester tester, Store store) async => (await readLedger(
    tester,
    store.accounts.watchBalances(testDay).first,
  )).firstWhere((one) => one.account.name == 'Amazon').balance.minor;

  /// The date that is typed in the calendar.
  Future<void> pickDate(WidgetTester tester, String date) async {
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined).last);
    await tester.enterText(find.byType(TextField).last, date);
    await tapAndSettle(tester, find.text('OK'));
  }

  testWidgets('any account can be told where its money works', (tester) async {
    final store = await show(tester, ledger: fillLedger);
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.text('Compte courant'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    expect(find.text('Dernier jour pour utiliser ce solde'), findsNothing);
    await tapAndSettle(tester, tile('Ce compte a des limites'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Seulement chez'),
      ' Amazon ',
    );
    await tester.pumpAndSettle();
    // The place is enough by itself.
    expect(find.text('Indiquez au moins une limite'), findsNothing);
    expect(find.text('Sans date limite'), findsNWidgets(2));
    await tapAndSettle(
      tester,
      find.text('Dernier jour pour utiliser ce solde'),
    );
    await pickDate(tester, '30/06/2027');
    expect(find.text('Valable jusqu’au 30 juin 2027'), findsOneWidget);
    await save(tester);
    Future<Account> saved() async => (await accounts(
      tester,
      store,
    )).firstWhere((one) => one.name == 'Compte courant');
    final account = await saved();
    expect(
      (
        account.limits!.onlyAt,
        account.limits!.beyond,
        account.isOnBudget,
        account.openingExpiresOn,
      ),
      ('Amazon', BeyondLimit.stop, false, Day(2027, 6, 30)),
    );
    // Another change keeps the day, and the cross takes it away.
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, find.byTooltip('Retirer la date limite'));
    expect(find.text('Sans date limite'), findsNWidgets(2));
    await save(tester);
    expect((await saved()).openingExpiresOn, isNull);
  });

  testWidgets('its money is in no total, and says so', (tester) async {
    final store = await show(tester);
    final all = await readLedger(
      tester,
      store.accounts.watchBalances(testDay).first,
    );
    final rest = Money.sum([
      for (final one in all)
        if (one.account.currency.code == 'EUR' && one.account.name != 'Amazon')
          one.balance,
    ], Currency.of('EUR'));
    final apart = says('À part : 52,00 € utilisables à certains endroits');
    expect(apart, findsOneWidget);
    await openSetting(tester, Icons.account_balance_outlined);
    Finder total(Money money) => find.byWidgetPredicate(
      (widget) =>
          widget is MoneyText && widget.style != null && widget.money == money,
    );
    expect(apart, findsOneWidget);
    expect(total(rest), findsOneWidget);
    // Counted in what can be spent, it is in the total again.
    final amazon = all.firstWhere((one) => one.account.name == 'Amazon');
    await tapAndSettle(tester, find.text('Amazon'));
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
    await tapAndSettle(tester, tile('Compter dans ce que je peux dépenser'));
    await save(tester);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(apart, findsNothing);
    expect(total(rest + amazon.balance), findsOneWidget);
  });

  testWidgets('says where it works, and what is to use by when', (
    tester,
  ) async {
    Future<void> ledger(Store store) => fillGiftCard(store, name: 'Bons');
    await show(tester, ledger: ledger);
    final line = linesOf(
      tester,
      find.widgetWithText(AccountTile, 'Bons'),
    ).join(' | ');
    expect(line, contains('utilisable seulement : Amazon'));
    expect(line, contains('40,00 € à utiliser jusqu’au 30 juin 2027'));
    expect(line, contains('12,00 € dont la date est passée'));
  });

  testWidgets('its own name is where it works: said once', (tester) async {
    await show(tester);
    final line = linesOf(
      tester,
      find.widgetWithText(AccountTile, 'Amazon'),
    ).join(' | ');
    expect(line, isNot(contains('utilisable seulement')));
    expect(line, contains('40,00 € à utiliser'));
  });

  testWidgets('what is past its day is taken off when the user says so', (
    tester,
  ) async {
    final store = await show(tester);
    await tapAndSettle(tester, find.text('Amazon').last);
    expect(
      linesOf(tester, find.byType(PassedTile)).join(' | '),
      contains('Date passée le 15 déc., à confirmer'),
    );
    expect(await held(tester, store), 5200);
    final day = Day(2026, 12, 15);
    await tapAndSettle(tester, find.byType(PassedTile));
    await tapAndSettle(tester, find.text('Perdu\u00a0: le retirer du compte'));
    expect(await held(tester, store), 4000);
    expect(find.byType(PassedTile), findsNothing);
    expect(says('40,00 € à utiliser jusqu’au 30 juin 2027'), findsOneWidget);
    Future<Payment> takenOff() async => (await entries(
      tester,
      store,
    )).whereType<Payment>().singleWhere((one) => one.amount.minor == -1200);
    final off = await takenOff();
    expect(
      (off.amount.minor, off.expiresOn, off.note),
      (-1200, day, 'Argent non utilisé à temps'),
    );
    // Its line says which money it was, and it can be opened again.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byType(EntryTile).first);
    expect(find.byType(SharesView), findsNothing);
    expect(find.text('Valable jusqu’au 15 déc.'), findsOneWidget);
    await save(tester);
    expect((await takenOff()).amount, off.amount);
  });

  testWidgets('a purchase above what it holds is stopped', (tester) async {
    await show(tester);
    await add(tester);
    await tapAndSettle(tester, chip('Compte courant'));
    await tapAndSettle(tester, find.text('Amazon').last);
    await type(tester, '60');
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(
      linesOf(tester, find.byType(SharesView)).join(),
      contains('Il reste 52,00 € sur Amazon'),
    );
  });

  testWidgets('a card bought for less than it holds', (tester) async {
    final store = await show(tester);
    final before = (await entries(tester, store)).length;
    await add(tester);
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Amazon').last);
    await type(tester, '38');
    expect(find.text('Arrivé sur Amazon'), findsOneWidget);
    await tapAndSettle(tester, find.text('Arrivé sur Amazon'));
    for (var key = 0; key < 2; key++) {
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined).last);
    }
    await answer(tester, '36');
    expect(find.textContaining('C’est moins que ce qui part'), findsOneWidget);
    expect(find.text('Le montant arrivé est trop petit'), findsOneWidget);
    await tapAndSettle(tester, find.text('Arrivé sur Amazon'));
    for (var key = 0; key < 2; key++) {
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined).last);
    }
    await answer(tester, '40');
    expect(says('dont 2,00 € de gagné'), findsOneWidget);
    await tapAndSettle(tester, find.text('Sans date limite'));
    await pickDate(tester, '31/12/2027');
    await save(tester);
    expect(await held(tester, store), 9200);
    expect((await entries(tester, store)).length, before + 2);
    final moved = await newest<Transfer>(tester, store);
    final gained = (await entries(
      tester,
      store,
    )).whereType<Payment>().firstWhere((one) => one.note == 'Remise gagnée');
    expect((moved.received.minor, gained.amount.minor), (3800, 200));
    expect(
      (moved.expiresOn, gained.expiresOn),
      (Day(2027, 12, 31), Day(2027, 12, 31)),
    );
    // Both go together.
    await tapAndSettle(tester, find.text('Annuler'));
    expect(await held(tester, store), 5200);
    expect((await entries(tester, store)).length, before);
  });

  testWidgets('an account like any other is asked for nothing more', (
    tester,
  ) async {
    await show(tester);
    await add(tester);
    await tapAndSettle(tester, find.text('Revenu'));
    expect(find.text('Sans date limite'), findsNothing);
    await tapAndSettle(tester, chip('Compte courant'));
    await tapAndSettle(tester, find.text('Amazon').last);
    expect(find.text('Sans date limite'), findsOneWidget);
  });
}
