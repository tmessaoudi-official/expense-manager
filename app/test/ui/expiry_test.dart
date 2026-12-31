import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ui/accounts/passed.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// Room for the whole form.
const _tall = Size(412, 2600);

const _february = ExpiresEachYear(month: 2, day: 31, yearsAfter: 1);

/// Until when what arrives on an account can be used, and what became of it
/// (`LED-015` acceptances 7 to 11).
void main() {
  Finder limits() => find.ancestor(
    of: find.text('Ce compte a des limites'),
    matching: find.byType(SwitchListTile),
  );

  Future<Account> saved(WidgetTester tester, Store store, String name) async =>
      (await accounts(tester, store)).firstWhere((one) => one.name == name);

  Future<int> held(WidgetTester tester, Store store, String name) async =>
      (await readLedger(
        tester,
        store.accounts.watchBalances(testDay).first,
      )).firstWhere((one) => one.account.name == name).balance.minor;

  Future<LimitedToday> limited(
    WidgetTester tester,
    Store store,
    String name,
  ) async => (await readLedger(
    tester,
    store.accounts.watchLimited(testDay).first,
  )).firstWhere((one) => one.account.name == name);

  /// The entry that took money off.
  Future<Payment> takenOff(WidgetTester tester, Store store) async =>
      (await entries(tester, store)).whereType<Payment>().singleWhere(
        (one) => one.note == 'Argent non utilisé à temps',
      );

  Future<void> openForm(WidgetTester tester, String name) async {
    await openSetting(tester, Icons.account_balance_outlined);
    await tapAndSettle(tester, find.text(name).first);
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined).first);
  }

  Future<void> pickRule(WidgetTester tester, String rule) async {
    await tapAndSettle(tester, find.text('Date limite de ce qui arrive'));
    await tapAndSettle(tester, find.text(rule).last);
  }

  Future<void> pickDate(WidgetTester tester, String date) async {
    await tapAndSettle(tester, find.byIcon(Icons.edit_outlined).last);
    await tester.enterText(find.byType(TextField).last, date);
    await tapAndSettle(tester, find.text('OK'));
  }

  Future<Store> openQuestion(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillPassed,
  }) async {
    final store = await showApp(tester, ledger: ledger, phone: _tall);
    await tapAndSettle(tester, find.byType(PassedTile));
    return store;
  }

  group('the rule', () {
    testWidgets('is enough by itself, and dates what is there once agreed', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger, phone: _tall);
      await openForm(tester, 'Compte courant');
      await tapAndSettle(tester, limits());
      expect(find.text('Indiquez au moins une limite'), findsOneWidget);
      await pickRule(tester, 'Fin février, l’année suivante');
      expect(
        find.text('Reçu aujourd’hui\u00a0: valable jusqu’au 28 févr. 2027'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Choisir'));
      expect(find.text('Fin février, l’année suivante'), findsOneWidget);
      expect(find.text('Indiquez au moins une limite'), findsNothing);
      await save(tester);
      expect(find.text('Dater ce qui est déjà là\u202f?'), findsOneWidget);
      await tapAndSettle(tester, find.text('Dater').last);
      expect(
        (await saved(tester, store, 'Compte courant')).limits!.expiry,
        _february,
      );
      var days = (await limited(tester, store, 'Compte courant')).days;
      expect(days.arrived.where((one) => one.until == null), isEmpty);
      expect(find.text('Dates ajoutées'), findsOneWidget);
      // On the page: nothing more to close.
      expect(find.byType(AlertDialog), findsNothing);
      await tapAndSettle(tester, find.text('Annuler'));
      days = (await limited(tester, store, 'Compte courant')).days;
      expect(days.arrived.where((one) => one.until != null), isEmpty);
    });

    testWidgets('dates what is there while the account is put away, and both '
        'are taken back', (tester) async {
      final store = await showApp(tester, ledger: fillLedger, phone: _tall);
      await openForm(tester, 'Compte courant');
      await tapAndSettle(tester, limits());
      await pickRule(tester, 'Fin février, l’année suivante');
      await tapAndSettle(tester, find.text('Choisir'));
      await findAndTap(tester, find.text('Archiver'));
      await tapAndSettle(tester, find.text('Dater').last);
      await letLedgerWork(tester);
      expect(find.text('Compte archivé · Dates ajoutées'), findsOneWidget);
      expect((await saved(tester, store, 'Compte courant')).isArchived, isTrue);
      await tapAndSettle(tester, find.text('Annuler'));
      await letLedgerWork(tester);
      final now = await limited(tester, store, 'Compte courant');
      expect(now.account.isArchived, isFalse);
      expect(now.days.arrived.where((one) => one.until != null), isEmpty);
    });

    testWidgets('dated, and not put away on a full phone, it can be put away '
        'again', (tester) async {
      final store = await showApp(tester, ledger: fillLedger, phone: _tall);
      await openForm(tester, 'Compte courant');
      await tapAndSettle(tester, limits());
      await pickRule(tester, 'Fin février, l’année suivante');
      await tapAndSettle(tester, find.text('Choisir'));
      await tester.runAsync(
        () => breakLedger(
          store,
          'CREATE TRIGGER full BEFORE UPDATE OF archived_at ON account '
          'WHEN NEW.archived_at IS NOT NULL '
          "BEGIN SELECT RAISE(ABORT, 'full'); END",
        ),
      );
      await findAndTap(tester, find.text('Archiver'));
      await tapAndSettle(tester, find.text('Dater').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(
        (await saved(tester, store, 'Compte courant')).isArchived,
        isFalse,
      );
      await tester.runAsync(() => breakLedger(store, 'DROP TRIGGER full'));
      await findAndTap(tester, find.text('Archiver'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect((await saved(tester, store, 'Compte courant')).isArchived, isTrue);
      expect(find.text('Compte archivé · Dates ajoutées'), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      await letLedgerWork(tester);
      final now = await limited(tester, store, 'Compte courant');
      expect(now.account.isArchived, isFalse);
      expect(now.days.arrived.where((one) => one.until != null), isEmpty);
    });

    testWidgets('leaves what is there when the user says so', (tester) async {
      final store = await showApp(tester, ledger: fillLedger, phone: _tall);
      await openForm(tester, 'Compte courant');
      await tapAndSettle(tester, limits());
      await pickRule(tester, 'Fin février, l’année suivante');
      await tapAndSettle(tester, find.text('Choisir'));
      await save(tester);
      await tapAndSettle(tester, find.text('Laisser ainsi'));
      final now = await limited(tester, store, 'Compte courant');
      expect(now.account.limits!.expiry, _february);
      expect(now.days.arrived.where((one) => one.until != null), isEmpty);
      // The page of the account keeps saying it, and offers it again.
      expect(find.textContaining('sans date limite'), findsOneWidget);
      await tapAndSettle(tester, find.text('Dater'));
      await tapAndSettle(tester, find.text('Dater').last);
      expect(find.textContaining('sans date limite'), findsNothing);
    });

    testWidgets('of an account that is put away is saved, and asks nothing', (
      tester,
    ) async {
      final store = await showApp(
        tester,
        ledger: (store) async {
          await fillPassed(store);
          final all = await store.accounts.watch().first;
          final card = all.firstWhere((one) => one.name == 'Carte resto');
          await store.accounts.archive(card.id!, testChange());
        },
        phone: _tall,
      );
      await openSetting(tester, Icons.account_balance_outlined);
      await tapAndSettle(tester, find.textContaining('rchivé').first);
      await tapAndSettle(tester, find.text('Carte resto').first);
      await tapAndSettle(tester, find.byIcon(Icons.edit_outlined).first);
      await tapAndSettle(tester, find.text('Fin février, l’année suivante'));
      await tapAndSettle(tester, find.text('Une durée après l’arrivée'));
      await tapAndSettle(tester, find.text('Choisir'));
      await save(tester);
      expect(find.textContaining('Rien n’a été enregistré'), findsNothing);
      expect(find.text('Dater ce qui est déjà là\u202f?'), findsNothing);
      expect(
        (await saved(tester, store, 'Carte resto')).limits!.expiry,
        const ExpiresAfter(1, .year),
      );
    });

    testWidgets('dates a balance that was zero', (tester) async {
      final store = await showApp(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          await store.accounts.save(
            Account(
              name: 'Carte resto',
              type: AccountType.card,
              country: 'FR',
              opening: Money(0, Currency.of('EUR')),
              openingDay: testDay,
              limits: const AccountLimits(
                beyond: BeyondLimit.stop,
                expiry: _february,
              ),
            ),
            testChange(),
          );
        },
        phone: _tall,
      );
      await openForm(tester, 'Carte resto');
      await tapAndSettle(tester, find.textContaining('Solde de départ, le'));
      await answer(tester, '100');
      await save(tester);
      final now = await saved(tester, store, 'Carte resto');
      expect(now.opening.minor, 10000);
      expect(now.openingExpiresOn, Day(2027, 2, 28));
    });

    testWidgets('a time after the arrival, or a day of the year', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillLedger, phone: _tall);
      await openForm(tester, 'Espèces');
      await tapAndSettle(tester, limits());
      await pickRule(tester, 'Une durée après l’arrivée');
      expect(find.textContaining('22 déc. 2027'), findsOneWidget);
      final count = find.widgetWithText(TextField, 'Combien');
      for (final nothing in ['', '0', '9999']) {
        await tester.enterText(count, nothing);
        await tester.pumpAndSettle();
        expect(find.textContaining('Reçu aujourd’hui'), findsNothing);
        expect(find.text('Entre 1 et 20'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Choisir'),
              )
              .onPressed,
          isNull,
          reason: nothing,
        );
      }
      await tester.enterText(count, '6');
      await tapAndSettle(tester, chip('mois'));
      expect(find.textContaining('22 juin 2027'), findsOneWidget);
      await tapAndSettle(tester, find.text('Choisir'));
      expect(find.text('6 mois après l’arrivée'), findsOneWidget);
      // Opened again, it shows what was chosen, and another kind takes over.
      await tapAndSettle(tester, find.text('Date limite de ce qui arrive'));
      expect(find.widgetWithText(TextField, '6'), findsOneWidget);
      await tapAndSettle(tester, find.text('Un jour de l’année'));
      expect(find.text('Fin décembre'), findsOneWidget);
      await tapAndSettle(tester, find.text('Quel jour'));
      await pickDate(tester, '30/06/2027');
      expect(find.text('Fin juin'), findsOneWidget);
      await tapAndSettle(tester, find.text('Quel jour'));
      await pickDate(tester, '15/06/2027');
      await tapAndSettle(tester, chip('L’année suivante'));
      expect(find.textContaining('15 juin 2027'), findsOneWidget);
      await tapAndSettle(tester, find.text('Choisir'));
      expect(find.text('15 juin, l’année suivante'), findsOneWidget);
      await save(tester);
      await tapAndSettle(tester, find.text('Laisser ainsi'));
      expect(
        (await saved(tester, store, 'Espèces')).limits!.expiry,
        const ExpiresEachYear(month: 6, day: 15, yearsAfter: 1),
      );
    });

    testWidgets('a meal card is given the one of February', (tester) async {
      await showApp(tester, ledger: fillLedger, phone: _tall);
      await openForm(tester, 'Compte courant');
      await tapAndSettle(tester, limits());
      await tapAndSettle(tester, find.text('Remplir pour un titre-restaurant'));
      expect(find.text('Fin février, l’année suivante'), findsOneWidget);
    });

    testWidgets('gives way to that of the next account, also when the first is '
        'put away', (tester) async {
      final store = await showApp(
        tester,
        ledger: (store) async {
          await fillPassed(store);
          final all = await store.accounts.watch().first;
          final card = all.firstWhere((one) => one.name == 'Carte resto');
          await store.accounts.save(
            Account(
              name: 'Smile',
              type: AccountType.card,
              country: 'FR',
              opening: Money(0, Currency.of('EUR')),
              openingDay: Day(2026, 1, 1),
              limits: const AccountLimits(
                beyond: BeyondLimit.stop,
                expiry: ExpiresAfter(1, .year),
              ),
            ),
            testChange(),
          );
          await store.accounts.archive(card.id!, testChange());
        },
        phone: _tall,
      );
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Club Employeur').first);
      await tapAndSettle(tester, chip('Carte resto'));
      await tapAndSettle(tester, find.text('Smile').last);
      expect(find.text('Valable jusqu’au 2 déc. 2027'), findsOneWidget);
      await save(tester);
      final moved = (await entries(tester, store))
          .whereType<Payment>()
          .singleWhere((one) => one.payee == 'Club Employeur');
      expect(moved.expiresOn, Day(2027, 12, 2));
    });

    testWidgets('fills in the day of an income, which can be changed', (
      tester,
    ) async {
      final store = await showApp(tester, ledger: fillPassed, phone: _tall);
      await add(tester);
      await tapAndSettle(tester, find.text('Revenu'));
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Carte resto').last);
      expect(find.text('Valable jusqu’au 28 févr. 2027'), findsOneWidget);
      await type(tester, '30');
      await save(tester);
      expect(
        (await newest<Payment>(tester, store)).expiresOn,
        Day(2027, 2, 28),
      );
      await add(tester);
      await tapAndSettle(tester, find.text('Revenu'));
      await tapAndSettle(tester, find.text('Valable jusqu’au 28 févr. 2027'));
      await pickDate(tester, '31/03/2027');
      await type(tester, '20');
      await save(tester);
      expect(
        (await newest<Payment>(tester, store)).expiresOn,
        Day(2027, 3, 31),
      );
    });
  });

  group('what has passed', () {
    testWidgets('is asked on the first page, and kept until the next day', (
      tester,
    ) async {
      final store = await openQuestion(tester);
      expect(find.text('Qu’est devenu cet argent\u202f?'), findsOneWidget);
      expect(find.textContaining('déjà gardés une fois'), findsNothing);
      await tapAndSettle(tester, find.text('Gardé, jusqu’au 28 févr. 2027'));
      expect(find.byType(PassedTile), findsNothing);
      expect(await held(tester, store, 'Carte resto'), 15000);
      final now = await limited(tester, store, 'Carte resto');
      expect(
        (now.kept.single.amount.minor, now.kept.single.until),
        (6000, Day(2027, 2, 28)),
      );
      await tapAndSettle(tester, find.text('Annuler'));
      expect(find.byType(PassedTile), findsOneWidget);
      expect((await limited(tester, store, 'Carte resto')).kept, isEmpty);
    });

    testWidgets('is taken off as one expense, and an undo gives it back', (
      tester,
    ) async {
      final store = await openQuestion(tester);
      await tapAndSettle(
        tester,
        find.text('Perdu\u00a0: le retirer du compte'),
      );
      expect(find.byType(PassedTile), findsNothing);
      expect(await held(tester, store, 'Carte resto'), 9000);
      final off = await takenOff(tester, store);
      expect(
        (off.amount.minor, off.expiresOn, off.note),
        (-6000, Day(2026, 2, 28), 'Argent non utilisé à temps'),
      );
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await held(tester, store, 'Carte resto'), 15000);
      expect(find.byType(PassedTile), findsOneWidget);
    });

    testWidgets('a part is kept, and the rest is taken off', (tester) async {
      final store = await openQuestion(tester);
      Future<void> part(String amount) async {
        await tapAndSettle(
          tester,
          find.text('Une partie seulement a été gardée'),
        );
        await answer(tester, amount);
      }

      // More than what is left keeps nothing.
      await part('61');
      expect(says('Il n’en reste que 60,00 €.'), findsOneWidget);
      expect((await limited(tester, store, 'Carte resto')).kept, isEmpty);
      await tapAndSettle(tester, find.byType(PassedTile));
      await part('0');
      expect(
        find.text('Aucun montant saisi\u00a0: rien n’a changé.'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.byType(PassedTile));
      await part('45');
      await tapAndSettle(tester, find.textContaining('28 février 2027'));
      expect(find.byType(PassedTile), findsNothing);
      expect(await held(tester, store, 'Carte resto'), 13500);
      final kept = (await limited(tester, store, 'Carte resto')).kept.single;
      expect((kept.amount.minor, kept.until), (4500, Day(2027, 2, 28)));
      expect((await takenOff(tester, store)).amount.minor, -1500);
    });

    testWidgets('says that an answer does not fit any more', (tester) async {
      final store = await openQuestion(tester);
      final card = (await limited(tester, store, 'Carte resto')).account.id!;
      // Said elsewhere while the question was open.
      await readLedger(
        tester,
        store.expiries.answer(
          card,
          Day(2026, 2, 28),
          kept: Money(0, Currency.of('EUR')),
          note: 'Argent non utilisé à temps',
          change: testChange(),
        ),
      );
      await tester.pumpAndSettle();
      await tapAndSettle(
        tester,
        find.text('Perdu\u00a0: le retirer du compte'),
      );
      expect(
        find.text('Quelque chose a changé depuis\u00a0: rien n’a été modifié.'),
        findsOneWidget,
      );
      expect(await held(tester, store, 'Carte resto'), 9000);
    });

    testWidgets('can wait a week', (tester) async {
      final store = await openQuestion(tester);
      await tapAndSettle(
        tester,
        find.text('Demander à nouveau dans une semaine'),
      );
      expect(find.byType(PassedTile), findsNothing);
      expect(find.text('La question reviendra le 29 déc.'), findsOneWidget);
      expect(await held(tester, store, 'Carte resto'), 15000);
      // The page of the account still shows it.
      await openSetting(tester, Icons.account_balance_outlined);
      await tapAndSettle(tester, find.text('Carte resto'));
      expect(find.byType(PassedTile), findsOneWidget);
    });

    testWidgets('without a rule, kept asks for the day', (tester) async {
      final store = await openQuestion(tester, ledger: fillGiftCard);
      expect(find.textContaining('Gardé, jusqu’au'), findsNothing);
      await tapAndSettle(tester, find.text('Gardé, avec une autre date'));
      await pickDate(tester, '30/09/2027');
      final kept = (await limited(tester, store, 'Amazon')).kept.single;
      expect((kept.amount.minor, kept.until), (1200, Day(2027, 9, 30)));
    });

    testWidgets('an entry of the same amount may be what took it off', (
      tester,
    ) async {
      final store = await openQuestion(
        tester,
        ledger: (store) async {
          await fillPassed(store);
          final card = (await store.accounts.watch().first).firstWhere(
            (one) => one.name == 'Carte resto',
          );
          final eur = Currency.of('EUR');
          await store.entries.save([
            // Without other money, that entry would have used what was kept.
            Payment(
              accountId: card.id!,
              day: Day(2026, 1, 5),
              amount: Money(8000, eur),
              splits: [Split(amount: Money(8000, eur))],
              payee: 'Recharge',
              expiresOn: Day(2027, 2, 28),
            ),
            Payment(
              accountId: card.id!,
              day: Day(2026, 3, 3),
              amount: Money(-6000, eur),
              splits: [Split(amount: Money(-6000, eur))],
              payee: 'Titres échus',
            ),
          ], testChange(later: const Duration(minutes: -1)));
        },
      );
      expect(find.text('Titres échus'), findsWidgets);
      await tapAndSettle(
        tester,
        find.text('C’est cette opération qui l’a retiré'),
      );
      expect(find.byType(PassedTile), findsNothing);
      expect(await held(tester, store, 'Carte resto'), 17000);
    });
  });

  group('the page of the account', () {
    Future<Store> openPage(WidgetTester tester) async {
      final store = await showApp(tester, ledger: fillPassed, phone: _tall);
      await openSetting(tester, Icons.account_balance_outlined);
      await tapAndSettle(tester, find.text('Carte resto'));
      await tapAndSettle(tester, find.byType(PassedTile));
      return store;
    }

    testWidgets('changes the day of what was kept, or takes it back', (
      tester,
    ) async {
      final store = await openPage(tester);
      await tapAndSettle(tester, find.text('Gardé, jusqu’au 28 févr. 2027'));
      final line = says('60,00 € gardés jusqu’au 28 févr. 2027');
      expect(line, findsWidgets);
      await tapAndSettle(tester, find.text('Changer la date'));
      await tapAndSettle(tester, find.text('Changer la date').last);
      await pickDate(tester, '31/05/2027');
      expect(says('60,00 € gardés jusqu’au 31 mai 2027'), findsOneWidget);
      expect(
        (await limited(tester, store, 'Carte resto')).kept.single.until,
        Day(2027, 5, 31),
      );
      await tapAndSettle(tester, find.text('Changer la date'));
      await tapAndSettle(tester, find.text('Finalement, ce n’était pas gardé'));
      expect(find.byType(PassedTile), findsOneWidget);
      expect((await limited(tester, store, 'Carte resto')).kept, isEmpty);
    });

    testWidgets('says what was taken off in excess, and corrects it', (
      tester,
    ) async {
      final store = await openPage(tester);
      await tapAndSettle(
        tester,
        find.text('Perdu\u00a0: le retirer du compte'),
      );
      expect(find.text('Corriger'), findsNothing);
      // A purchase of January is typed only now: it used a part of them.
      final card = await saved(tester, store, 'Carte resto');
      final eur = Currency.of('EUR');
      await readLedger(
        tester,
        store.entries.save([
          Payment(
            accountId: card.id!,
            day: Day(2026, 1, 15),
            amount: Money(-1000, eur),
            splits: [Split(amount: Money(-1000, eur))],
            payee: 'Boulangerie',
          ),
        ], testChange(later: const Duration(minutes: 1))),
      );
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('10,00 € retirés en trop'), findsOneWidget);
      expect(await held(tester, store, 'Carte resto'), 8000);
      await tapAndSettle(tester, find.text('Corriger'));
      expect(says('10,00 € retirés en trop'), findsNothing);
      expect(await held(tester, store, 'Carte resto'), 9000);
      await tapAndSettle(tester, find.text('Annuler').last);
      expect(await held(tester, store, 'Carte resto'), 8000);
    });
  });
}
