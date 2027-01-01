import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/card_use.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import '../reminders/bills.dart';
import 'screens.dart';
import 'steps.dart';

/// Room for a whole form.
const _tall = Size(412, 2400);

const _bank = 'Banque en ligne';

/// A card that must be used each month, and which card to pay with (`LED-018`,
/// `LED-019`).
void main() {
  Finder tile(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(SwitchListTile),
  );
  bool isOn(WidgetTester tester, String title) =>
      tester.widget<SwitchListTile>(tile(title)).value;
  const byCard = 'Payé par carte';

  Future<Store> open(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillCards,
  }) => showApp(tester, ledger: ledger, phone: _tall);

  Future<void> openAccounts(WidgetTester tester) =>
      openSetting(tester, Icons.account_balance_outlined);

  String lineOf(WidgetTester tester, String name) => tester
      .widget<LedgerTile>(
        find.descendant(
          of: find.byType(AccountTile),
          matching: find.widgetWithText(LedgerTile, name),
        ),
      )
      .subtitle!
      .replaceAll(RegExp('[\u00a0\u202f]'), ' ');

  /// The current account, which pays what the meal card does not, asks for a
  /// payment by card each month too.
  Future<void> bothAsk(Store store) async {
    await fillCards(store);
    final current = (await store.accounts.watch().first).firstWhere(
      (one) => one.name == 'Compte courant',
    );
    await store.accounts.save(
      Account(
        id: current.id,
        name: current.name,
        type: current.type,
        country: current.country,
        opening: current.opening,
        openingDay: current.openingDay,
        monthlyUse: MonthlyUse.purchase,
      ),
      testChange(),
    );
  }

  /// The meal card does too.
  Future<void> eachAsks(Store store) async {
    await bothAsk(store);
    final meals = (await store.accounts.watch().first).firstWhere(
      (one) => one.name == 'Carte resto',
    );
    await store.accounts.save(
      Account(
        id: meals.id,
        name: meals.name,
        type: meals.type,
        country: meals.country,
        opening: meals.opening,
        openingDay: meals.openingDay,
        limits: meals.limits,
        monthlyUse: MonthlyUse.purchase,
      ),
      testChange(),
    );
  }

  Future<Account> saved(WidgetTester tester, Store store, String name) async =>
      (await accounts(tester, store)).firstWhere((one) => one.name == name);

  /// A new expense on the account [name].
  Future<void> expenseOn(WidgetTester tester, String name) async {
    await add(tester);
    await tapAndSettle(tester, chip('Compte courant'));
    await tapAndSettle(tester, find.text(name).last);
  }

  Future<Payment> paidTo(WidgetTester tester, Store store, String payee) async {
    final all = await entries(tester, store);
    return all.whereType<Payment>().firstWhere((one) => one.payee == payee);
  }

  group('the form of an account', () {
    Future<Store> openForm(WidgetTester tester) async {
      final store = await open(tester, ledger: fillLedger);
      await openAccounts(tester);
      await tapAndSettle(tester, find.text('Compte courant'));
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      return store;
    }

    const rule = 'Demande un paiement par carte chaque mois';

    testWidgets('asks for the rule, a withdrawal, and the cost', (
      tester,
    ) async {
      final store = await openForm(tester);
      expect(find.text('Un retrait compte aussi'), findsNothing);
      await tapAndSettle(tester, tile(rule));
      expect(find.text('Non indiqué'), findsOneWidget);
      await tapAndSettle(tester, tile('Un retrait compte aussi'));
      await tapAndSettle(tester, find.text('Ce que coûte un mois sans'));
      await answer(tester, '3');
      await save(tester);
      var account = await saved(tester, store, 'Compte courant');
      expect(
        (account.monthlyUse, account.monthlyFee?.minor),
        (MonthlyUse.purchaseOrWithdrawal, 300),
      );
      // Opened again, it shows what was said, and it can be taken off.
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined));
      expect(isOn(tester, 'Un retrait compte aussi'), isTrue);
      expect(amount('3,00 €'), findsOneWidget);
      await tapAndSettle(tester, tile(rule));
      await save(tester);
      account = await saved(tester, store, 'Compte courant');
      expect((account.monthlyUse, account.monthlyFee), (null, null));
    });

    testWidgets('an account of savings has no card', (tester) async {
      final store = await openForm(tester);
      await tapAndSettle(tester, tile(rule));
      await tapAndSettle(tester, chip('Épargne'));
      expect(tile(rule), findsNothing);
      await save(tester);
      final account = await saved(tester, store, 'Compte courant');
      expect((account.type, account.monthlyUse), (AccountType.savings, null));
    });
  });

  group('the account', () {
    const wanted =
        'un paiement par carte à faire ce mois-ci (sinon 9,00 € de frais)';

    testWidgets('says it until it is done, and how', (tester) async {
      await open(tester);
      await openAccounts(tester);
      expect(lineOf(tester, _bank), contains(wanted));
      expect(lineOf(tester, 'Compte courant'), isNot(contains('carte')));
      await tapAndSettle(tester, find.text(_bank));
      expect(
        says('Un paiement par carte à faire ce mois-ci (sinon 9,00 €'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Déjà fait ce mois-ci'));
      expect(find.text('Fait ce mois-ci, vous l’avez dit'), findsOneWidget);
      // Nothing is asked about payments any more.
      expect(find.text('Par carte'), findsNothing);
      await tapAndSettle(tester, find.byType(BackButton));
      expect(lineOf(tester, _bank), isNot(contains(wanted)));
    });

    testWidgets('what was said without a payment is taken back', (
      tester,
    ) async {
      await open(tester);
      await openAccounts(tester);
      await tapAndSettle(tester, find.text(_bank));
      await tapAndSettle(tester, find.text('Déjà fait ce mois-ci'));
      await tapAndSettle(tester, find.text('Annuler'));
      expect(find.text('Déjà fait ce mois-ci'), findsOneWidget);
      await tapAndSettle(tester, find.text('Déjà fait ce mois-ci'));
      await tapAndSettle(tester, find.text('Pas encore fait'));
      expect(find.text('Déjà fait ce mois-ci'), findsOneWidget);
    });

    testWidgets('asks about the payments that nobody told', (tester) async {
      final store = await open(tester);
      await openAccounts(tester);
      await tapAndSettle(tester, find.text(_bank));
      final asked = find.byType(CardUseView);
      Finder inIt(String text) =>
          find.descendant(of: asked, matching: find.text(text));
      expect(inIt('Monoprix'), findsOneWidget);
      // The train was answered.
      expect(inIt('Train'), findsNothing);
      await tapAndSettle(tester, inIt('Pas par carte'));
      expect(inIt('Monoprix'), findsNothing);
      expect((await paidTo(tester, store, 'Monoprix')).isByCard, isFalse);
      await tapAndSettle(tester, find.text('Annuler'));
      expect((await paidTo(tester, store, 'Monoprix')).isByCard, isNull);
      await tapAndSettle(tester, inIt('Par carte'));
      expect(
        says('Paiement par carte du mois fait : Monoprix, 18 déc.'),
        findsOneWidget,
      );
      expect(find.text('Déjà fait ce mois-ci'), findsNothing);
    });

    testWidgets('the undo of an answer goes once the answer is another one', (
      tester,
    ) async {
      final store = await open(tester);
      await openAccounts(tester);
      await tapAndSettle(tester, find.text(_bank));
      await tapAndSettle(tester, find.text('Pas par carte'));
      expect(find.text('Annuler'), findsOneWidget);
      while (find.byType(BackButton).evaluate().isNotEmpty) {
        await tapAndSettle(tester, find.byType(BackButton));
      }
      await tapAndSettle(tester, find.text('Opérations'));
      await findAndTap(tester, find.text('Monoprix'));
      await tapAndSettle(tester, tile(byCard));
      await save(tester);
      expect((await paidTo(tester, store, 'Monoprix')).isByCard, isTrue);
      expect(find.text('Annuler'), findsNothing);
    });
  });

  group('the form of an expense', () {
    testWidgets('asks only for an account with the rule, and says yes first', (
      tester,
    ) async {
      final store = await open(tester);
      await add(tester);
      await type(tester, '12');
      expect(tile(byCard), findsNothing);
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text(_bank).last);
      expect(isOn(tester, byCard), isTrue);
      // Money that comes in is paid by nobody.
      await tapAndSettle(tester, find.text('Revenu'));
      expect(tile(byCard), findsNothing);
      await tapAndSettle(tester, find.text('Dépense'));
      await save(tester);
      expect((await newest<Payment>(tester, store)).isByCard, isTrue);
      await openAccounts(tester);
      expect(lineOf(tester, _bank), isNot(contains('carte à faire')));
    });

    testWidgets('starts as the last answer for the same name', (tester) async {
      final store = await open(tester);
      await expenseOn(tester, _bank);
      await type(tester, '9');
      await tester.enterText(find.byType(TextField).first, 'Train');
      await tester.pumpAndSettle();
      expect(isOn(tester, byCard), isFalse);
      await save(tester);
      expect((await newest<Payment>(tester, store)).isByCard, isFalse);
    });

    for (final isAutopay in [true, false]) {
      testWidgets('a bill ${isAutopay ? 'taken by the bank' : 'paid by hand'} '
          'starts as such', (tester) async {
        final store = await open(
          tester,
          ledger: (store) async {
            await fillCards(store);
            final bank = (await store.accounts.watch().first)
                .firstWhere((one) => one.name == _bank)
                .id!;
            await remindedBill(
              store,
              bank,
              testDay.addDays(1),
              isAutopay: isAutopay,
              isVariable: true,
            );
          },
        );
        await tapAndSettle(tester, find.byIcon(Icons.event_note_outlined));
        await tapAndSettle(tester, find.text('Énergie').first);
        await tapAndSettle(tester, find.text('Payé'));
        expect(isOn(tester, byCard), !isAutopay);
        await save(tester);
        final paid = await newest<Payment>(tester, store);
        expect((paid.payee, paid.isByCard), ('Énergie', !isAutopay));
      });
    }

    testWidgets('bank fees are no purchase', (tester) async {
      final store = await open(tester);
      await expenseOn(tester, _bank);
      await type(tester, '9');
      await tapAndSettle(tester, find.text('Toutes les catégories'));
      await findAndTap(tester, find.text('Frais bancaires'));
      expect(isOn(tester, byCard), isFalse);
      await tapAndSettle(tester, tile(byCard));
      expect(isOn(tester, byCard), isTrue);
      await save(tester);
      expect((await newest<Payment>(tester, store)).isByCard, isTrue);
    });

    testWidgets('the answer alone asks nothing about a statement', (
      tester,
    ) async {
      final store = await open(
        tester,
        ledger: (store) async {
          await fillCards(store);
          final bank = (await store.accounts.watch().first)
              .firstWhere((one) => one.name == _bank)
              .id!;
          final gap = await store.accounts.reconcile(
            bank,
            day: testDay,
            stated: Money(80000 - 2450 - 8640, Currency.of('EUR')),
            change: testChange(),
          );
          expect(gap.isZero, isTrue);
        },
      );
      await tapAndSettle(tester, find.text('Opérations'));
      await findAndTap(tester, find.text('Monoprix'));
      await tapAndSettle(tester, chip('Pas par carte'));
      await save(tester);
      // No question came, and the page is closed.
      expect(chip('Pas par carte'), findsNothing);
      expect((await paidTo(tester, store, 'Monoprix')).isByCard, isFalse);
      // Once answered, it is the switch.
      await findAndTap(tester, find.text('Monoprix'));
      expect(isOn(tester, byCard), isFalse);
    });

    testWidgets('an old one that nobody told is asked about, and never '
        'answered by itself', (tester) async {
      final store = await open(tester);
      await tapAndSettle(tester, find.text('Opérations'));
      await findAndTap(tester, find.text('Monoprix'));
      expect(tile(byCard), findsNothing);
      bool isPicked(String text) => tester.widget<RawChip>(chip(text)).selected;
      expect(
        (isPicked('Par carte'), isPicked('Pas par carte')),
        (false, false),
      );
      await tapAndSettle(tester, chip('À revoir'));
      await save(tester);
      var now = await paidTo(tester, store, 'Monoprix');
      expect((now.isToReview, now.isByCard), (true, null));
      // Nor by a change of something else.
      await findAndTap(tester, find.text('Monoprix'));
      // 24,50 becomes 24.
      for (var i = 0; i < 2; i++) {
        await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined).last);
      }
      await save(tester);
      now = await paidTo(tester, store, 'Monoprix');
      expect((now.amount.minor == -2450, now.isByCard), (false, null));
      await findAndTap(tester, find.text('Monoprix'));
      await tapAndSettle(tester, chip('Par carte'));
      expect((isPicked('Par carte'), isPicked('Pas par carte')), (true, false));
      await save(tester);
      expect((await paidTo(tester, store, 'Monoprix')).isByCard, isTrue);
    });

    testWidgets('the button says what is written of the card, when the switch '
        'is out of sight', (tester) async {
      await open(tester);
      await expenseOn(tester, _bank);
      await type(tester, '9');
      await save(tester);
      // The next one is on the same account.
      tester.view.physicalSize =
          const Size(320, 568) * tester.view.devicePixelRatio;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      await add(tester);
      await type(tester, '12');
      Finder onButton(String text) =>
          find.descendant(of: find.byType(SaveBar), matching: find.text(text));
      expect(tile(byCard).hitTestable(), findsNothing);
      expect(onButton('payé par carte'), findsOneWidget);
      await findAndTap(tester, tile(byCard));
      expect(onButton('pas payé par carte'), findsOneWidget);
    });

    testWidgets('what was said of one account is not said of another', (
      tester,
    ) async {
      final store = await open(tester);
      await expenseOn(tester, 'Carte resto');
      await type(tester, '32');
      expect(tile(byCard), findsNothing);
      Future<void> restOn(String from, String to) async {
        await tapAndSettle(tester, chip('Le reste sur $from'));
        await tapAndSettle(tester, find.text(to).last);
      }

      await restOn('Compte courant', _bank);
      expect(isOn(tester, byCard), isTrue);
      await tapAndSettle(tester, tile(byCard));
      expect(isOn(tester, byCard), isFalse);
      await restOn(_bank, 'Compte courant');
      expect(tile(byCard), findsNothing);
      // It is of the same one again.
      await restOn('Compte courant', _bank);
      expect(isOn(tester, byCard), isFalse);
      await save(tester);
      expect((await newest<Payment>(tester, store)).isByCard, isFalse);
    });

    testWidgets('nor when the limits choose again who pays the rest', (
      tester,
    ) async {
      final store = await open(tester, ledger: bothAsk);
      await expenseOn(tester, 'Carte resto');
      await type(tester, '32');
      await tapAndSettle(tester, chip('Le reste sur Compte courant'));
      await tapAndSettle(tester, find.text(_bank).last);
      await tapAndSettle(tester, tile(byCard));
      expect(isOn(tester, byCard), isFalse);
      await type(tester, '5');
      expect(chip('Le reste sur Compte courant'), findsOneWidget);
      expect(isOn(tester, byCard), isTrue);
      await save(tester);
      expect((await newest<Payment>(tester, store)).isByCard, isTrue);
    });

    testWidgets('nor when the one that paid the rest pays it all', (
      tester,
    ) async {
      final store = await open(tester, ledger: eachAsks);
      await expenseOn(tester, 'Carte resto');
      await type(tester, '32');
      // It is asked of the one that pays first.
      await tapAndSettle(tester, tile(byCard));
      await save(tester);
      expect((await newest<Payment>(tester, store)).isByCard, isFalse);
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.byType(EntryTile).first);
      await tapAndSettle(tester, chip('Carte resto'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await save(tester);
      final paid = await newest<Payment>(tester, store);
      expect((paid.cover, paid.isByCard), (null, null));
    });

    testWidgets('nor on a day when the other one pays it all', (tester) async {
      final store = await open(
        tester,
        ledger: (store) async {
          await eachAsks(store);
          final ids = {
            for (final one in await store.accounts.watch().first)
              one.name: one.id!,
          };
          final eur = Currency.of('EUR');
          await store.entries.save([
            Payment(
              accountId: ids['Carte resto']!,
              day: testDay,
              amount: Money(-3200, eur),
              splits: [Split(amount: Money(-3200, eur))],
              payee: 'Chez Zoubida',
              isByCard: true,
              cover: (
                accountId: ids['Compte courant']!,
                amount: Money(700, eur),
              ),
            ),
          ], testChange());
        },
      );
      await tapAndSettle(tester, find.text('Opérations'));
      await findAndTap(tester, find.text('Chez Zoubida'));
      // A Sunday: the meal card pays nothing.
      await tapAndSettle(tester, find.byIcon(Icons.event_outlined));
      await tapAndSettle(tester, find.text('20'));
      await tapAndSettle(tester, find.text('OK'));
      await save(tester);
      final paid = await paidTo(tester, store, 'Chez Zoubida');
      expect((paid.cover, paid.isByCard), (null, null));
    });

    testWidgets(
      'an old answer is still there after a look at another account',
      (tester) async {
        final store = await open(tester);
        await tapAndSettle(tester, find.text('Opérations'));
        await findAndTap(tester, find.text('Train'));
        expect(isOn(tester, byCard), isFalse);
        await tapAndSettle(tester, chip(_bank));
        await tapAndSettle(tester, find.text('Compte courant').last);
        expect(tile(byCard), findsNothing);
        await tapAndSettle(tester, chip('Compte courant'));
        await tapAndSettle(tester, find.text(_bank).last);
        expect(isOn(tester, byCard), isFalse);
        await tapAndSettle(tester, chip('À revoir'));
        await save(tester);
        final train = await paidTo(tester, store, 'Train');
        expect((train.isToReview, train.isByCard), (true, false));
      },
    );

    testWidgets(
      'the answer about an account that asks no more is of no other',
      (tester) async {
        await open(
          tester,
          ledger: (store) async {
            await fillCards(store);
            final current = (await store.accounts.watch().first).firstWhere(
              (one) => one.name == 'Compte courant',
            );
            await store.entries.save([
              Payment(
                accountId: current.id!,
                day: testDay,
                amount: Money(-1000, Currency.of('EUR')),
                splits: [Split(amount: Money(-1000, Currency.of('EUR')))],
                payee: 'Épicerie',
                isByCard: false,
              ),
            ], testChange());
          },
        );
        await tapAndSettle(tester, find.text('Opérations'));
        await findAndTap(tester, find.text('Épicerie'));
        expect(tile(byCard), findsNothing);
        await tapAndSettle(tester, chip('Compte courant'));
        await tapAndSettle(tester, find.text(_bank).last);
        expect(isOn(tester, byCard), isTrue);
      },
    );

    testWidgets('nor once it was saved', (tester) async {
      final store = await open(tester, ledger: bothAsk);
      await expenseOn(tester, 'Carte resto');
      await type(tester, '32');
      await tapAndSettle(tester, chip('Le reste sur Compte courant'));
      await tapAndSettle(tester, find.text(_bank).last);
      await tapAndSettle(tester, tile(byCard));
      await findAndTap(tester, find.byType(TextField).first);
      await tester.enterText(find.byType(TextField).first, 'Zoubida');
      await tester.pumpAndSettle();
      await save(tester);
      expect((await paidTo(tester, store, 'Zoubida')).isByCard, isFalse);
      await tapAndSettle(tester, find.text('Opérations'));
      await findAndTap(tester, find.text('Zoubida'));
      expect(isOn(tester, byCard), isFalse);
      await tapAndSettle(tester, chip('Le reste sur $_bank'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      expect(isOn(tester, byCard), isTrue);
    });

    testWidgets('it is kept when the limits choose the same one again', (
      tester,
    ) async {
      await open(tester, ledger: bothAsk);
      await expenseOn(tester, 'Carte resto');
      await type(tester, '32');
      await tapAndSettle(tester, tile(byCard));
      expect(isOn(tester, byCard), isFalse);
      await tapAndSettle(tester, chip('Le reste sur Compte courant'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await tapAndSettle(tester, chip('Suivre les limites'));
      expect(chip('Suivre les limites'), findsNothing);
      expect(isOn(tester, byCard), isFalse);
    });

    testWidgets('the button says it of an old one too, once it was answered', (
      tester,
    ) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Opérations'));
      await findAndTap(tester, find.text('Monoprix'));
      Finder onButton(String text) =>
          find.descendant(of: find.byType(SaveBar), matching: find.text(text));
      expect(onButton('pas payé par carte'), findsNothing);
      await tapAndSettle(tester, chip('Pas par carte'));
      expect(onButton('pas payé par carte'), findsOneWidget);
    });

    testWidgets('an old one of bank fees is asked nothing', (tester) async {
      await open(
        tester,
        ledger: (store) async {
          await fillCards(store);
          final bank = (await store.accounts.watch().first)
              .firstWhere((one) => one.name == _bank)
              .id!;
          final fees = (await store.categories.watch().first)
              .firstWhere((one) => one.nameKey == 'money.bank_fees')
              .id;
          await store.entries.save([
            Payment(
              accountId: bank,
              day: testDay,
              amount: Money(-300, Currency.of('EUR')),
              splits: [
                Split(
                  amount: Money(-300, Currency.of('EUR')),
                  categoryId: fees,
                  source: CategorySource.user,
                ),
              ],
              payee: 'Tenue de compte',
            ),
          ], testChange());
        },
      );
      await tapAndSettle(tester, find.text('Opérations'));
      await findAndTap(tester, find.text('Tenue de compte'));
      expect(find.byType(SaveBar), findsOneWidget);
      expect(chip('Pas par carte'), findsNothing);
      expect(tile(byCard), findsNothing);
    });

    testWidgets('a draft brought to its own day keeps who pays', (
      tester,
    ) async {
      await open(tester);
      await expenseOn(tester, 'Carte resto');
      await type(tester, '32');
      await tapAndSettle(tester, chip('Le reste sur Compte courant'));
      await tapAndSettle(tester, find.text(_bank).last);
      await tapAndSettle(tester, find.byType(CloseButton));
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Calendrier'));
      await tapAndSettle(tester, find.text('22'));
      await findAndTap(tester, find.text('Ajouter une dépense ce jour-là'));
      expect(chip('Le reste sur $_bank'), findsOneWidget);
    });
  });

  group('which card', () {
    testWidgets('lists them with their reasons, and takes the one touched', (
      tester,
    ) async {
      final store = await open(tester);
      await add(tester);
      await type(tester, '12');
      await tapAndSettle(tester, chip('Quelle carte\u00a0?'));
      expect(
        says('Un paiement par carte à faire ce mois-ci (sinon 9,00 €'),
        findsOneWidget,
      );
      final names = [
        for (final one in tester.widgetList<ListTile>(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(ListTile),
          ),
        ))
          (one.title! as Text).data,
      ];
      expect(names.first, _bank);
      expect(names, containsAll(['Compte courant', 'Carte resto']));
      await tapAndSettle(tester, find.text(_bank).last);
      expect(chip(_bank), findsOneWidget);
      expect(isOn(tester, byCard), isTrue);
      await save(tester);
      expect(
        (await newest<Payment>(tester, store)).accountId,
        (await saved(tester, store, _bank)).id,
      );
    });

    testWidgets('is not offered while none has a reason to come first', (
      tester,
    ) async {
      await open(tester, ledger: fillLedger);
      await add(tester);
      await type(tester, '12');
      expect(chip('Quelle carte\u00a0?'), findsNothing);
    });

    testWidgets('a gift card comes first at its shop only', (tester) async {
      await open(
        tester,
        ledger: (store) async {
          await fillGiftCard(store);
          final card = (await store.accounts.watch().first)
              .firstWhere((one) => one.name == 'Amazon')
              .id!;
          final paid = Money(-500, Currency.of('EUR'));
          await store.entries.save([
            Payment(
              accountId: card,
              day: Day(2026, 12, 20),
              amount: paid,
              splits: [Split(amount: paid)],
              payee: 'Amazon',
            ),
          ], testChange());
        },
      );
      await add(tester);
      expect(chip('Quelle carte\u00a0?'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'amazon');
      await tester.pumpAndSettle();
      await tapAndSettle(tester, chip('Quelle carte\u00a0?'));
      expect(says('ne sait pas quels magasins'), findsOneWidget);
      expect(says('Utilisable seulement : Amazon'), findsOneWidget);
      // The one that is taken already can be touched again.
      await tapAndSettle(tester, find.text('Compte courant').last);
      expect(chip('Compte courant'), findsOneWidget);
    });
  });
}
