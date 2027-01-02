import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/platform/receipt_pictures.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
import 'package:expense_manager/ui/receipts/already_paid.dart';
import 'package:expense_manager/ui/receipts/entry_receipt.dart';
import 'package:expense_manager/ui/receipts/paper_outline.dart';
import 'package:expense_manager/ui/receipts/receipt_parts.dart';
import 'package:expense_manager/ui/receipts/receipt_photo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../lock/fake_lock.dart';
import '../phone.dart';
import '../rates/network.dart';
import '../receipts/fake_receipts.dart';
import 'screens.dart';
import 'steps.dart';

const _tall = Size(412, 2000);

const _inDinars = [
  'CHEZ LEA', '21/12/2026', 'PAIN 2,500', 'VIN ROUGE 3,000', //
  'TOTAL 5,500 DT', 'CB 5,500',
];

/// From the photo of a receipt to its expense (`CAP-007`, `CAP-011`).
void main() {
  late FakeReceipts receipts;

  setUp(() {
    final folder = Directory.systemTemp.createTempSync('receipts');
    addTearDown(() => folder.deleteSync(recursive: true));
    receipts = FakeReceipts(folder, lines: someReceipt, photo: somePhoto);
  });

  Future<Store> show(
    WidgetTester tester, {
    Future<void> Function(Store) ledger = fillLedger,
    Store? store,
    Size phone = _tall,
    double textScale = 1,
    RecordingNetwork? network,
    DateTime Function()? clock,
  }) => showApp(
    tester,
    clock: clock,
    network: network,
    ledger: store == null ? ledger : null,
    store: store,
    phone: phone,
    textScale: textScale,
    overrides: receipts.overrides,
  );

  /// Takes a photo from the form of a new entry, until [page] is there.
  Future<void> photograph(WidgetTester tester, Finder page) async {
    await add(tester);
    await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
    await tester.tap(find.text('Photographier le ticket'));
    await tester.pump();
    await waitFor(tester, page);
    await tester.pumpAndSettle();
  }

  final form = find.byType(ReceiptTop);

  Future<void> saveIt(WidgetTester tester) async {
    await tester.tap(find.text('Enregistrer'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  }

  Future<List<KeptReceipt>> drafts(WidgetTester tester, Store store) =>
      readLedger(tester, store.receipts.watchDrafts().first);

  group('a receipt', () {
    testWidgets('is saved in two taps after the photo', (tester) async {
      final store = await show(tester);
      final before = await entries(tester, store);
      await photograph(tester, form);
      // Nothing is written before the user says yes.
      expect(await entries(tester, store), hasLength(before.length));
      expect(says('18 €'), findsWidgets);
      expect(find.text('Chez Lea'), findsOneWidget);
      expect(find.byType(Keypad), findsNothing);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount.minor, -1800);
      expect(paid.day, Day(2026, 12, 21));
      expect(paid.source, EntrySource.receipt);
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      expect(kept!.photo, isNotNull);
      expect(receipts.files, hasLength(1));
      expect(await drafts(tester, store), isEmpty);
    });

    testWidgets('comes back when its expense is undone', (tester) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      await tester.tap(find.text('Annuler'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await drafts(tester, store), hasLength(1));
      expect(receipts.files, hasLength(1));
    });

    testWidgets('waits when the page is closed, without a question', (
      tester,
    ) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(form, findsNothing);
      expect(await drafts(tester, store), hasLength(1));
      // It is opened again without another photo.
      receipts.photo = null;
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tester.tap(find.textContaining('Ajouté'));
      await tester.pump();
      await waitFor(tester, form);
      expect(says('18 €'), findsWidgets);
      expect(receipts.timesRead, 1);
    });

    testWidgets('is thrown away with its photo, after a question', (
      tester,
    ) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, find.byTooltip('Jeter ce ticket'));
      await tester.tap(find.text('Jeter ce ticket').last);
      await waitUntil(tester, () => receipts.files.isEmpty);
      // The page closes a moment after the file is gone.
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(form, findsNothing);
      expect(await drafts(tester, store), isEmpty);
      expect(receipts.files, isEmpty);
    });

    testWidgets('leaves no photo when the user keeps none', (tester) async {
      final store = await show(tester);
      await photograph(tester, form);
      expect(find.text('Chiffrée, sur ce téléphone.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Garder la photo'));
      expect(
        find.text('La photo sera supprimée une fois la dépense enregistrée.'),
        findsOneWidget,
      );
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      await waitUntil(tester, () => receipts.files.isEmpty);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      expect(kept!.photo, isNull);
      expect(receipts.files, isEmpty);
    });

    testWidgets('leaves none either when the settings say so', (tester) async {
      final store = await show(tester);
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await findAndTap(
        tester,
        find.text('Garder les photos et les PDF des tickets'),
      );
      await letLedgerWork(tester);
      await tapAndSettle(tester, find.byType(BackButton));
      await photograph(tester, form);
      expect(
        find.text('La photo sera supprimée une fois la dépense enregistrée.'),
        findsOneWidget,
      );
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      await waitUntil(tester, () => receipts.files.isEmpty);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(
        (await readLedger(
          tester,
          store.receipts.watchOf(paid.id!).first,
        ))!.photo,
        isNull,
      );
    });

    testWidgets('without its total asks for it, on the keys', (tester) async {
      receipts.lines = ['CHEZ LEA', '21/12/2026'];
      await show(tester);
      await photograph(tester, form);
      expect(
        find.text('Le total n’a pas été trouvé. Écrivez-le.'),
        findsOneWidget,
      );
      expect(find.byType(Keypad), findsOneWidget);
      await type(tester, '12');
      await tester.pumpAndSettle();
      expect(find.byType(Keypad), findsOneWidget);
      expect(
        find.text('Le total n’a pas été trouvé. Écrivez-le.'),
        findsNothing,
      );
    });

    testWidgets('without its day says so, until the user gives it', (
      tester,
    ) async {
      receipts.lines = [...someReceipt]..removeAt(1);
      await show(tester);
      await photograph(tester, form);
      final note = says('La date n’a pas été trouvée');
      expect(note, findsOneWidget);
      await tapAndSettle(tester, says('Aujourd’hui, 22 déc.'));
      await tapAndSettle(tester, find.text('OK'));
      expect(note, findsNothing);
      expect(says('Aujourd’hui, 22 déc.'), findsOneWidget);
    });

    testWidgets('keeps its day when it is saved the next morning', (
      tester,
    ) async {
      var now = DateTime(2026, 12, 22, 23, 50);
      receipts.lines = [...someReceipt]..[1] = '22/12/2026';
      final store = await show(tester, clock: () => now);
      await photograph(tester, form);
      now = DateTime(2026, 12, 23, 8);
      await tester.pump(const Duration(hours: 8, minutes: 10));
      await tester.pumpAndSettle();
      expect(says('Aujourd’hui'), findsNothing);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.day, Day(2026, 12, 22));
    });

    testWidgets('without its shop says so, until it is typed', (tester) async {
      receipts.lines = [...someReceipt]..removeAt(0);
      await show(tester);
      await photograph(tester, form);
      final note = says('Le magasin n’a pas été trouvé');
      expect(note, findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Chez Lea');
      await tester.pumpAndSettle();
      expect(note, findsNothing);
    });

    testWidgets('opened again after another account keeps what it shows', (
      tester,
    ) async {
      receipts.lines = const [
        'CHEZ LEA', '21/12/2026', 'PAIN 2,500', 'VIN ROUGE 3,000', //
        'TOTAL 5,500', 'CB 5,500',
      ];
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, find.byType(CloseButton));
      final tunis = (await accounts(
        tester,
        store,
      )).firstWhere((one) => one.name == 'Compte à Tunis');
      await tester.runAsync(
        () => store.settings.write(.lastAccount, tunis.id!, now: testNow),
      );
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tester.tap(find.textContaining('Ajouté'));
      await tester.pump();
      await waitFor(tester, form);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount.currency, Currency.of('TND'));
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      final lines = await tester.runAsync(
        () => store.receipts.linesOf(kept!.id),
      );
      expect([for (final line in lines!) line.label], ['PAIN', 'VIN ROUGE']);
    });

    testWidgets('that is closed while it is read closes nothing else', (
      tester,
    ) async {
      receipts.holds = Completer();
      final store = await show(tester);
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tester.tap(find.text('Photographier le ticket'));
      await tester.pump();
      await waitUntil(tester, () => receipts.timesRead == 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(CloseButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      receipts.holds!.complete();
      // It is read whole while the page goes away.
      await letLedgerWork(tester);
      expect(find.byType(CloseButton), findsOneWidget);
      await tester.pumpAndSettle();
      expect(form, findsNothing);
      expect(find.text('Accueil'), findsWidgets);
      expect(await drafts(tester, store), hasLength(1));
    });

    testWidgets('whose picture does not come is told', (tester) async {
      receipts.isAway = true;
      await show(tester);
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tapAndSettle(tester, find.text('Une photo déjà faite'));
      expect(says('Cette image n’a pas pu être ouverte.'), findsOneWidget);
      receipts.isAway = false;
      await tester.tap(find.text('Une photo déjà faite'));
      await tester.pump();
      await waitFor(tester, form);
    });

    testWidgets('shows what is typed, on a small phone and in large letters', (
      tester,
    ) async {
      receipts.lines = null;
      await show(tester, phone: smallPhone, textScale: 2);
      await photograph(tester, form);
      await type(tester, '12');
      await tester.pumpAndSettle();
      final typed = tester.getRect(says('12 €').first);
      expect(typed.bottom, lessThan(tester.getRect(find.byType(Keypad)).top));
      expect(typed.top, greaterThan(kToolbarHeight));
    });

    testWidgets('that nobody could read is typed, with its photo', (
      tester,
    ) async {
      receipts.lines = null;
      final store = await show(tester);
      await photograph(tester, form);
      expect(
        find.text('Ce ticket n’a pas pu être lu. Écrivez le total.'),
        findsOneWidget,
      );
      await type(tester, '12');
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = await newest<Payment>(tester, store);
      expect(paid.amount.minor, -1200);
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      expect(kept!.photo, isNotNull);
    });

    testWidgets('whose paper is not found asks where it is', (tester) async {
      receipts.isPaperFound = false;
      await show(tester);
      await photograph(tester, find.byType(PaperOutline));
      expect(receipts.timesRead, 0);
      await tester.tap(find.text('Lire ce ticket'));
      await waitFor(tester, form);
      expect(receipts.timesRead, 1);
      // It is cut again from the same photo, in its place.
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byTooltip('Recadrer le papier'));
      await tester.tap(find.text('Lire ce ticket'));
      await waitFor(tester, form);
      expect(receipts.timesRead, 2);
      expect(receipts.files, hasLength(1));
    });

    testWidgets('that is no picture is refused, and nothing is kept', (
      tester,
    ) async {
      receipts.isPicture = false;
      await show(tester);
      await photograph(
        tester,
        find.text('Cette image n’a pas pu être ouverte.'),
      );
      expect(receipts.files, isEmpty);
    });

    testWidgets('that is too large is told what to do', (tester) async {
      receipts.isTooLarge = true;
      final store = await show(tester);
      await photograph(tester, find.text('Reprendre la photo'));
      expect(says('Cette image est trop grande'), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
      expect(await drafts(tester, store), isEmpty);
    });

    testWidgets('is kept once when the phone gives its key at last', (
      tester,
    ) async {
      receipts.isLocked = true;
      final store = await show(tester);
      await photograph(tester, find.text('Réessayer'));
      expect(await drafts(tester, store), isEmpty);
      receipts.isLocked = false;
      await tester.tap(find.text('Réessayer'));
      await waitFor(tester, form);
      expect(await drafts(tester, store), hasLength(1));
    });

    testWidgets('photographed while the app was closed is opened', (
      tester,
    ) async {
      receipts.before = somePhoto;
      await show(tester);
      final phone = ProviderScope.containerOf(
        tester.element(find.byType(ExpenseManagerApp)),
      );
      await tester.runAsync(phone.read(photoWaitingProvider.notifier).find);
      await tester.pump();
      await waitFor(tester, form);
      expect(says('18 €'), findsWidgets);
      expect(phone.read(photoWaitingProvider), isNull);
    });

    testWidgets('that never came back from the camera is told', (tester) async {
      receipts.isLost = true;
      await show(tester);
      final phone = ProviderScope.containerOf(
        tester.element(find.byType(ExpenseManagerApp)),
      );
      await tester.runAsync(phone.read(photoWaitingProvider.notifier).find);
      await tester.pumpAndSettle();
      expect(says('La photo d’un ticket n’est pas arrivée'), findsOneWidget);
      expect(phone.read(photoLostProvider), isNull);
    });

    testWidgets('each reason why a file did not come is told', (tester) async {
      await show(tester);
      final phone = ProviderScope.containerOf(
        tester.element(find.byType(ExpenseManagerApp)),
      );
      final lost = phone.read(photoLostProvider.notifier)..say(.shared);
      while (phone.read(photoLostProvider) != null) {
        await tester.pump();
      }
      // The same again, before anybody saw that it was told.
      lost.say(.shared);
      await tester.pumpAndSettle();
      lost.say(.tooLarge);
      await tester.pumpAndSettle();
      expect(phone.read(photoLostProvider), isNull);
    });

    testWidgets('that could not be written down waits only once', (
      tester,
    ) async {
      final store = await show(tester);
      receipts.isIll = true;
      await photograph(tester, find.text('Réessayer'));
      expect(await drafts(tester, store), hasLength(1));
      receipts.isIll = false;
      await tester.tap(find.text('Réessayer'));
      await waitFor(tester, form);
      expect(await drafts(tester, store), hasLength(1));
    });

    testWidgets('that is taken again goes in the place of the first', (
      tester,
    ) async {
      final store = await show(tester);
      receipts.isIll = true;
      await photograph(tester, find.text('Réessayer'));
      receipts.isIll = false;
      await tapAndSettle(tester, find.text('Reprendre la photo'));
      // It is read at once, and a bar moves for as long as that lasts.
      await tester.tap(find.text('Photographier le ticket'));
      await waitFor(tester, form);
      expect(await drafts(tester, store), hasLength(1));
    });

    testWidgets('shared by another app is opened', (tester) async {
      await show(tester);
      receipts.share(somePdfFile);
      await waitFor(tester, form);
      expect(says('18 €'), findsWidgets);
    });

    testWidgets('shared by another app that does not come is told', (
      tester,
    ) async {
      await show(tester);
      receipts.share(const PhotoNotRead());
      await tester.pumpAndSettle();
      expect(says('Ce fichier n’a pas pu être ouvert.'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      receipts.share(const FileTooLarge());
      await tester.pumpAndSettle();
      expect(find.textContaining('trop lourd'), findsOneWidget);
    });

    testWidgets('shared before there is an account asks for one', (
      tester,
    ) async {
      receipts.share(somePdfFile);
      await showApp(
        tester,
        ledger: (_) async {},
        phone: _tall,
        overrides: receipts.overrides,
      );
      await waitFor(tester, says('Ajoutez d’abord un compte'));
      expect(receipts.timesRead, 0);
      await tapAndSettle(tester, find.text('Ajouter un compte').last);
      await tester.enterText(find.byType(TextField).first, 'Banque');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await waitFor(tester, form);
      expect(says('18 €'), findsWidgets);
    });

    testWidgets('waits until the lock is open', (tester) async {
      receipts.before = somePhoto;
      final lock = TestLock();
      await showApp(
        tester,
        ledger: lock.on(ledger: fillLedger),
        phone: _tall,
        overrides: [...receipts.overrides, ...lock.overrides],
      );
      final phone = ProviderScope.containerOf(
        tester.element(find.byType(ExpenseManagerApp)),
      );
      await tester.runAsync(phone.read(photoWaitingProvider.notifier).find);
      await letLedgerWork(tester);
      expect(receipts.timesRead, 0);
      await tapPin(tester, 'Ouvrir');
      await waitFor(tester, form);
      expect(receipts.timesRead, 1);
    });

    testWidgets('keeps its currency when another account paid', (tester) async {
      receipts.lines = _inDinars;
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Compte à Tunis'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.foreign?.original, Money(-5500, Currency.of('TND')));
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      expect(
        await readLedger(tester, store.receipts.linesOf(kept!.id)),
        hasLength(2),
      );
    });

    testWidgets('without a sign has the currency of the account', (
      tester,
    ) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Compte à Tunis').last);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount, Money(-18000, Currency.of('TND')));
      expect(paid.foreign, isNull);
    });

    testWidgets('without a sign is read again for another account', (
      tester,
    ) async {
      // In euros, a comma before three digits parts the thousands.
      receipts.lines = ['CHEZ LEA', '21/12/2026', 'TOTAL 12,345'];
      final store = await show(tester);
      await photograph(tester, form);
      for (final (from, to) in const [
        ('Compte courant', 'Compte à Tunis'),
        ('Compte à Tunis', 'Compte courant'),
        ('Compte courant', 'Compte à Tunis'),
      ]) {
        await tapAndSettle(tester, chip(from));
        await tapAndSettle(tester, find.text(to).last);
        await letLedgerWork(tester);
        expect(says('Comparez le total'), findsOneWidget);
      }
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount, Money(-12345, Currency.of('TND')));
    });

    testWidgets('read again keeps the amount that was typed', (tester) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, find.byType(TypedAmountText).first);
      await type(tester, '9');
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Compte à Tunis').last);
      await letLedgerWork(tester);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount, Money(-189000, Currency.of('TND')));
    });

    testWidgets('read again keeps what was typed, there and back', (
      tester,
    ) async {
      // 12 000 euros, or 12 dinars: what was typed is what is read there.
      receipts.lines = ['CHEZ LEA', '21/12/2026', 'TOTAL 12,000'];
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, find.byType(TypedAmountText).first);
      for (var i = 0; i < 3; i++) {
        await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      }
      for (final (from, to) in const [
        ('Compte courant', 'Compte à Tunis'),
        ('Compte à Tunis', 'Compte courant'),
      ]) {
        await tapAndSettle(tester, chip(from));
        await tapAndSettle(tester, find.text(to).last);
        await letLedgerWork(tester);
      }
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount, Money(-1200, Currency.of('EUR')));
    });

    testWidgets('read again waits for nobody who left', (tester) async {
      await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('EUR'));
      await tester.tap(find.textContaining('TND').last);
      Navigator.of(tester.element(form)).popUntil((page) => page.isFirst);
      // The page is gone before the ledger answers.
      await tester.pumpAndSettle();
      await letLedgerWork(tester);
      expect(form, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('read again shows the two ways that paid', (tester) async {
      receipts.lines = someReceiptOfTwo;
      await show(
        tester,
        ledger: (store) async {
          await fillReceiptPaid(store, minor: 100);
          final there = (await store.accounts.watch().first).firstWhere(
            (one) => one.name == 'Compte à Tunis',
          );
          await store.settings.write(.lastAccount, there.id!, now: testNow);
        },
      );
      // Read in dinars, whose accounts have no meal card.
      await photograph(tester, form);
      expect(says('TITRES RESTAURANT'), findsNothing);
      await tapAndSettle(tester, chip('Compte à Tunis'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await letLedgerWork(tester);
      expect(says('TITRES RESTAURANT'), findsWidgets);
    });

    testWidgets('keeps its currency when only its lines were read', (
      tester,
    ) async {
      receipts.lines = [
        'CHEZ LEA', '21/12/2026', 'PAIN 2,500 DT', 'VIN ROUGE 3,000 DT', //
      ];
      final store = await show(tester);
      await photograph(tester, form);
      await type(tester, '5,5');
      await tapAndSettle(tester, chip('Compte à Tunis'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.foreign?.original, Money(-5500, Currency.of('TND')));
    });

    testWidgets('that another account paid asks for its rate', (tester) async {
      receipts.lines = _inDinars;
      final network = RecordingNetwork();
      await show(tester, network: network);
      await photograph(tester, form);
      network.asked.clear();
      await tapAndSettle(tester, chip('Compte à Tunis'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await letLedgerWork(tester);
      expect(network.asked, isNotEmpty);
    });

    testWidgets('needs no camera', (tester) async {
      receipts.hasCamera = false;
      await show(tester);
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tapAndSettle(tester, find.text('Photographier le ticket'));
      expect(
        find.textContaining('L’appareil photo ne s’est pas ouvert.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Une photo déjà faite'));
      await waitFor(tester, form);
    });
  });

  group('two ways to pay', () {
    testWidgets('are one purchase of two accounts, asked once', (tester) async {
      receipts.lines = someReceiptOfTwo;
      final store = await show(tester, ledger: fillMealCard);
      await photograph(tester, form);
      expect(find.byType(ReceiptWays), findsOneWidget);
      await tapAndSettle(tester, chip('Courses'));
      expect(
        says('Quel compte pour « TITRES RESTAURANT » (8,00 €) ?'),
        findsOneWidget,
      );
      await tapAndSettle(tester, says('Quel compte ?').first);
      await tapAndSettle(tester, find.text('Carte resto').last);
      await tapAndSettle(tester, says('Quel compte ?').last);
      await tapAndSettle(tester, find.text('Compte courant').last);
      await saveIt(tester);
      final ids = {
        for (final one in await accounts(tester, store)) one.name: one.id,
      };
      Future<List<Payment>> paid() async => [
        for (final one in await entries(tester, store))
          if (one is Payment && one.payee == 'Chez Lea') one,
      ];
      final first = (await paid()).single;
      expect(first.accountId, ids['Carte resto']);
      expect(first.amount.minor, -1800);
      expect(first.cover!.accountId, ids['Compte courant']);
      expect(first.cover!.amount.minor, 1000);

      // The next receipt knows both.
      receipts.lines = [...someReceiptOfTwo]..[1] = '20/12/2026';
      await photograph(tester, form);
      expect(says('Quel compte ?'), findsNothing);
      expect(find.text('Enregistrer'), findsOneWidget);
    });

    testWidgets('that print the same name are two all the same', (
      tester,
    ) async {
      receipts.lines = [...someReceiptOfTwo]..[6] = 'CB 8,00';
      final store = await show(tester, ledger: fillMealCard);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      expect(says('Quel compte pour « CB » (8,00 €) ?'), findsOneWidget);
      await tapAndSettle(tester, says('Quel compte ?').first);
      await tapAndSettle(tester, find.text('Carte resto').last);
      expect(says('Quel compte pour « CB » (10,00 €) ?'), findsOneWidget);
      await tapAndSettle(tester, says('Quel compte ?').last);
      await tapAndSettle(tester, find.text('Compte courant').last);
      // A name that is that of both is of no use the next time.
      expect(says('Votre réponse est retenue'), findsNothing);
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount.minor, -1800);
      expect(paid.cover!.amount.minor, 1000);
      receipts.lines = [...receipts.lines!]..[1] = '20/12/2026';
      await photograph(tester, form);
      expect(says('Quel compte ?'), findsNWidgets(2));
    });

    testWidgets('can be one account after all', (tester) async {
      receipts.lines = someReceiptOfTwo;
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, find.text('Tout sur un seul compte'));
      expect(find.byType(ReceiptWays), findsNothing);
      await tapAndSettle(tester, find.text('Répartir entre deux comptes'));
      await tapAndSettle(tester, find.text('Tout sur un seul compte'));
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.cover, isNull);
      expect(paid.amount.minor, -1800);
    });
  });

  group('the lines', () {
    Future<void> tick(WidgetTester tester, String label) =>
        tapAndSettle(tester, find.text(label));

    Future<void> moveTo(WidgetTester tester, String category) async {
      await tapAndSettle(tester, find.textContaining('Choisir la catégorie'));
      await tapAndSettle(tester, find.text(category).last);
    }

    testWidgets('go to another category', (tester) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await tapAndSettle(tester, find.text('3 lignes lues'));
      await tick(tester, 'VIN ROUGE');
      expect(find.text('Catégorie des lignes cochées'), findsOneWidget);
      await moveTo(tester, 'Restaurants');
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect([for (final one in paid.splits) one.amount.minor], [-300, -1500]);
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      final lines = await readLedger(tester, store.receipts.linesOf(kept!.id));
      expect(
        [for (final one in lines) one.categoryId],
        [null, paid.splits.last.categoryId, null],
      );
    });

    testWidgets('stay where they are when it is an income after all', (
      tester,
    ) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, find.text('3 lignes lues'));
      await tick(tester, 'VIN ROUGE');
      await tapAndSettle(tester, find.text('Revenu'));
      // Nothing of the lines is asked, for nothing of them is shown.
      expect(find.text('Catégorie des lignes cochées'), findsNothing);
      await tapAndSettle(tester, find.text('Dépense'));
      await moveTo(tester, 'Restaurants');
      await tapAndSettle(tester, find.text('Revenu'));
      await tapAndSettle(tester, chip('Salaire'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount.minor, 1800);
      expect(paid.splits, hasLength(1));
    });

    testWidgets('of a purchase that no rate converts ask what was taken', (
      tester,
    ) async {
      receipts.lines = _inDinars;
      await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await tapAndSettle(tester, chip('Compte à Tunis'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await tapAndSettle(tester, find.text('2 lignes lues'));
      expect(find.text('Enregistrer'), findsOneWidget);
      await tick(tester, 'VIN ROUGE');
      await moveTo(tester, 'Restaurants');
      expect(find.text('Enregistrer'), findsNothing);
      expect(find.text('Entrez le montant débité'), findsOneWidget);
    });

    testWidgets('never leave a discount alone', (tester) async {
      await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await tapAndSettle(tester, find.text('3 lignes lues'));
      await tick(tester, 'VIN ROUGE');
      await tick(tester, 'REMISE');
      await moveTo(tester, 'Restaurants');
      await tick(tester, 'VIN ROUGE');
      expect(find.text('Enregistrer'), findsOneWidget);
      expect(
        tester
            .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
            .map((line) => line.value),
        everyElement(isFalse),
      );
    });

    testWidgets('take their own discount along', (tester) async {
      receipts.lines = someReceiptOfDiscounts;
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      // A discount of one article is no line of its own.
      await tapAndSettle(tester, find.text('4 lignes lues'));
      expect(find.byType(CheckboxListTile), findsNWidgets(4));
      expect(find.text('Suit l’article au-dessus.'), findsOneWidget);
      expect(
        find.text(
          'Reste dans la catégorie principale : son article n’est pas certain.',
        ),
        findsOneWidget,
      );
      await tick(tester, 'VIN ROUGE');
      expect(find.text('Choisir la catégorie de cette ligne'), findsOneWidget);
      await moveTo(tester, 'Restaurants');
      // It comes back whole, and goes again.
      await tick(tester, 'VIN ROUGE');
      await tick(tester, 'VIN ROUGE');
      await moveTo(tester, 'Restaurants');
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect([for (final one in paid.splits) one.amount.minor], [-800, -1300]);
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      final lines = await readLedger(tester, store.receipts.linesOf(kept!.id));
      final moved = paid.splits.last.categoryId;
      expect(
        [for (final one in lines) one.categoryId],
        [null, moved, moved, null, null],
      );
    });

    testWidgets('are worth no more than the total', (tester) async {
      await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await tapAndSettle(tester, find.text('3 lignes lues'));
      await tick(tester, 'PAIN');
      await tick(tester, 'VIN ROUGE');
      await moveTo(tester, 'Restaurants');
      expect(
        says('Ces lignes valent 20,00 €, plus que le total de 18,00 €.'),
        findsOneWidget,
      );
      await tick(tester, 'REMISE');
      await moveTo(tester, 'Restaurants');
      expect(find.text('Enregistrer'), findsOneWidget);
    });
  });

  /// `CAP-007` acceptance 13.
  group('a line put right', () {
    Finder pencil(String name) => find.byTooltip('Corriger $name');

    final name = find.widgetWithText(TextField, 'Nom');

    /// The names and the prices that are shown, from the top.
    List<String> shown(WidgetTester tester) =>
        linesOf(tester, find.byType(CheckboxListTile));

    Future<void> keep(WidgetTester tester) async {
      await tester.tap(find.text('Enregistrer'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Corriger cette ligne'), findsNothing);
    }

    Future<void> price(WidgetTester tester, String keys) async {
      await tapAndSettle(
        tester,
        find.textContaining(RegExp('^(Prix|Montant de la remise)')),
      );
      await type(tester, keys);
      await tapAndSettle(tester, find.text('OK'));
    }

    Future<void> openLines(WidgetTester tester, {int count = 3}) =>
        tapAndSettle(
          tester,
          find.text(count == 1 ? '1 ligne lue' : '$count lignes lues'),
        );

    /// Opens the receipt that waits.
    Future<void> openDraft(WidgetTester tester) async {
      await letLedgerWork(tester);
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Ajouté'));
      await tester.pump();
      await waitFor(tester, form);
      await tester.pumpAndSettle();
    }

    testWidgets('says how much was taken, and for how much', (tester) async {
      receipts.lines = someReceiptOfWeights;
      await show(tester);
      await photograph(tester, form);
      await openLines(tester);
      expect(says('0,175 kg × 6,99 €/kg'), findsOneWidget);
      expect(says('3 × 0,99 €'), findsOneWidget);
      // What is clearly misread is repaired.
      expect(find.text('HUILE'), findsOneWidget);
    });

    testWidgets('keeps its name and its price, once it was closed too', (
      tester,
    ) async {
      final store = await show(tester);
      await photograph(tester, form);
      await openLines(tester);
      await tapAndSettle(tester, pencil('PAIN'));
      expect(says('Lu sur le ticket : « PAIN », 5,00 €'), findsOneWidget);
      await tester.enterText(name, 'Pain complet');
      await price(tester, '4');
      await keep(tester);
      expect(find.text('Pain complet'), findsOneWidget);
      expect(find.text('PAIN'), findsNothing);
      expect(shown(tester).join('|'), contains('4'));
      await tapAndSettle(tester, find.byType(CloseButton));
      // It is kept already: nothing would be lost.
      expect(form, findsNothing);
      await openDraft(tester);
      await openLines(tester);
      expect(find.text('Pain complet'), findsOneWidget);
      // The total is what was paid: a line does not change it.
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount.minor, -1800);
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      final lines = await readLedger(tester, store.receipts.linesOf(kept!.id));
      expect(lines.first.label, 'Pain complet');
      expect(lines.first.read, 'PAIN');
      expect(lines.first.amount.minor, 400);
      expect(lines.first.amountRead!.minor, 500);
    });

    testWidgets('is not lost without a word for another photo', (tester) async {
      await show(tester);
      await photograph(tester, form);
      await openLines(tester);
      await tapAndSettle(tester, pencil('PAIN'));
      await tester.enterText(name, 'Pain complet');
      await keep(tester);
      await tapAndSettle(tester, find.byTooltip('Reprendre la photo'));
      expect(says('Quitter sans enregistrer ?'), findsOneWidget);
    });

    testWidgets('has its name on the next receipt of that shop', (
      tester,
    ) async {
      await show(tester);
      await photograph(tester, form);
      await openLines(tester);
      await tapAndSettle(tester, pencil('PAIN'));
      await tester.enterText(name, 'Pain complet');
      await keep(tester);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      // Another day: it is another purchase.
      receipts.lines = [
        for (final line in someReceipt) line.replaceAll('21/12', '20/12'),
      ];
      await photograph(tester, form);
      await openLines(tester);
      expect(find.text('Pain complet'), findsOneWidget);
      expect(find.text('VIN ROUGE'), findsOneWidget);
      // It can be refused for this one, and stays so.
      for (final shown in ['Pain complet', 'Brioche']) {
        await tapAndSettle(tester, pencil(shown));
        await tester.tap(find.text('Remettre comme sur le ticket'));
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
        expect(find.text('PAIN'), findsOneWidget);
        await tapAndSettle(tester, pencil('PAIN'));
        expect(find.text('Remettre comme sur le ticket'), findsNothing);
        await tester.enterText(name, 'Brioche');
        await keep(tester);
      }
    });

    testWidgets('is put back as it was read', (tester) async {
      await show(tester);
      await photograph(tester, form);
      await openLines(tester);
      await tapAndSettle(tester, pencil('PAIN'));
      expect(find.text('Remettre comme sur le ticket'), findsNothing);
      await tester.enterText(name, 'Brioche');
      await price(tester, '4');
      await keep(tester);
      await tapAndSettle(tester, pencil('Brioche'));
      await tester.tap(find.text('Remettre comme sur le ticket'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('PAIN'), findsOneWidget);
      expect(shown(tester).join('|'), contains('5,00'));
    });

    testWidgets('needs a name and a price', (tester) async {
      await show(tester);
      await photograph(tester, form);
      await openLines(tester);
      await tapAndSettle(tester, pencil('PAIN'));
      await tester.enterText(name, ' ');
      await tester.pump();
      expect(find.text('Donnez un nom à cette ligne'), findsOneWidget);
      await tester.enterText(name, 'Pain');
      await price(tester, '0');
      expect(find.text('Donnez un montant à cette ligne'), findsOneWidget);
    });

    testWidgets('never takes more off than its article cost', (tester) async {
      receipts.lines = someReceiptOfDiscounts;
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await openLines(tester, count: 4);
      await tapAndSettle(tester, pencil('REMISE IMMEDIATE'));
      await price(tester, '16');
      expect(find.text('Remise plus grande que l’article'), findsOneWidget);
      await tapAndSettle(tester, find.textContaining('Montant de la remise'));
      await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
      await tapAndSettle(tester, find.text('OK'));
      await keep(tester);
      await tapAndSettle(tester, find.text('VIN ROUGE'));
      await tapAndSettle(tester, find.textContaining('Choisir la catégorie'));
      await tapAndSettle(tester, find.text('Restaurants').last);
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      // What is moved is worth the article less what was taken off.
      expect([for (final one in paid.splits) one.amount.minor], [-700, -1400]);
    });

    testWidgets('takes its new price to its category', (tester) async {
      final store = await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await openLines(tester);
      await tapAndSettle(tester, find.text('VIN ROUGE'));
      await tapAndSettle(tester, find.textContaining('Choisir la catégorie'));
      await tapAndSettle(tester, find.text('Restaurants').last);
      await tapAndSettle(tester, pencil('VIN ROUGE'));
      await price(tester, '12');
      await keep(tester);
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect([for (final one in paid.splits) one.amount.minor], [-600, -1200]);
    });

    testWidgets('loses its price when it is read in another currency', (
      tester,
    ) async {
      receipts.lines = [
        'CHEZ LEA', '21/12/2026', 'PAIN 5,00', 'VIN ROUGE 15,00', //
        'TOTAL 20,00', 'CB 20,00',
      ];
      await show(tester);
      await photograph(tester, form);
      await openLines(tester, count: 2);
      await tapAndSettle(tester, pencil('PAIN'));
      await tester.enterText(name, 'Pain complet');
      await price(tester, '4');
      await keep(tester);
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Compte à Tunis').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      // Not one of its lines is an amount in dinars: back to the first one.
      expect(find.text('Pain complet'), findsNothing);
      await tapAndSettle(tester, chip('Compte à Tunis'));
      await tapAndSettle(tester, find.text('Compte courant').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      if (find.byType(CheckboxListTile).evaluate().isEmpty) {
        await openLines(tester, count: 2);
      }
      expect(find.text('Pain complet'), findsOneWidget);
      expect(
        says('Les prix que vous aviez corrigés sont de nouveau ceux du ticket'),
        findsOneWidget,
      );
    });

    testWidgets('has its name back among others, and says its price is lost', (
      tester,
    ) async {
      receipts.lines = [
        'CHEZ LEA', '21/12/2026', 'PAIN 5,00', 'VIN ROUGE 14,000', //
        'TOTAL 20,00', 'CB 20,00',
      ];
      final store = await show(tester);
      await photograph(tester, form);
      await openLines(tester, count: 1);
      await tapAndSettle(tester, pencil('PAIN'));
      await tester.enterText(name, 'Pain complet');
      await price(tester, '4');
      await keep(tester);
      await tapAndSettle(tester, find.byType(CloseButton));
      final all = await accounts(tester, store);
      String of(String name) => all.firstWhere((one) => one.name == name).id!;
      // In dinars another line is one, and this one is not.
      for (final name in ['Compte à Tunis', 'Compte courant']) {
        await tester.runAsync(
          () => store.settings.write(.lastAccount, of(name), now: testNow),
        );
        await openDraft(tester);
        if (name == 'Compte courant') break;
        expect(find.text('Pain complet'), findsNothing);
        await openLines(tester, count: 1);
        expect(
          says('Les prix que vous aviez corrigés sont de nouveau ceux'),
          findsOneWidget,
        );
        await tapAndSettle(tester, find.byType(CloseButton));
      }
      await openLines(tester, count: 1);
      expect(find.text('Pain complet'), findsOneWidget);
    });

    testWidgets('says that its price is lost where no line is left', (
      tester,
    ) async {
      receipts.lines = [
        'CHEZ LEA', '21/12/2026', 'PAIN 5,00', 'VIN ROUGE 15,00', //
        'TOTAL 20,00', 'CB 20,00',
      ];
      final store = await show(tester);
      await photograph(tester, form);
      await openLines(tester, count: 2);
      await tapAndSettle(tester, pencil('PAIN'));
      await price(tester, '4');
      await keep(tester);
      await tapAndSettle(tester, find.byType(CloseButton));
      final tunis = (await accounts(
        tester,
        store,
      )).firstWhere((one) => one.name == 'Compte à Tunis');
      await tester.runAsync(
        () => store.settings.write(.lastAccount, tunis.id!, now: testNow),
      );
      await openDraft(tester);
      expect(find.byType(ReceiptLines), findsNothing);
      expect(
        says('Les prix que vous aviez corrigés sont de nouveau ceux'),
        findsOneWidget,
      );
    });

    testWidgets(
      'has its name of before on a saved receipt, and may refuse it',
      (tester) async {
        await show(tester);
        for (final day in ['21/12', '20/12']) {
          receipts.lines = [
            for (final line in someReceipt) line.replaceAll('21/12', day),
          ];
          await photograph(tester, form);
          if (day == '21/12') {
            await tapAndSettle(tester, chip('Courses'));
            await openLines(tester);
            await tapAndSettle(tester, pencil('PAIN'));
            await tester.enterText(name, 'Pain complet');
            await keep(tester);
          }
          await saveIt(tester);
        }
        await tapAndSettle(tester, find.text('Opérations'));
        await tapAndSettle(tester, find.text('Chez Lea').last);
        await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
        final asRead = find.text('Remettre comme sur le ticket');
        for (final shown in ['Pain complet', 'Brioche']) {
          await findAndTap(tester, find.text(shown));
          await tester.tap(asRead);
          await letLedgerWork(tester);
          await tester.pumpAndSettle();
          expect(find.text('PAIN'), findsOneWidget);
          expect(find.text('Pain complet'), findsNothing);
          // It is as the paper has it: there is nothing to put back.
          await findAndTap(tester, find.text('PAIN'));
          expect(asRead, findsNothing);
          await tester.enterText(name, 'Brioche');
          await keep(tester);
        }
      },
    );

    testWidgets('of an expense that is saved changes nothing of it', (
      tester,
    ) async {
      final store = await show(tester, ledger: receipts.fillKept);
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await findAndTap(tester, find.text('PAIN'));
      expect(
        find.textContaining('Le total de l’opération ne change pas.'),
        findsOneWidget,
      );
      await tester.enterText(name, 'Pain complet');
      await price(tester, '4');
      await keep(tester);
      expect(find.text('Pain complet'), findsOneWidget);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect(paid.amount.minor, -1800);
      expect(paid.splits, hasLength(1));
    });

    testWidgets('keeps its price when it has a category of its own', (
      tester,
    ) async {
      await show(tester);
      await photograph(tester, form);
      await tapAndSettle(tester, chip('Courses'));
      await openLines(tester);
      await tapAndSettle(tester, find.text('VIN ROUGE'));
      await tapAndSettle(tester, find.textContaining('Choisir la catégorie'));
      await tapAndSettle(tester, find.text('Restaurants').last);
      await saveIt(tester);
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await findAndTap(tester, find.text('VIN ROUGE'));
      expect(
        says('Cette ligne a sa propre catégorie : son prix se change dans'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Prix'));
      expect(find.byType(Keypad), findsNothing);
      await tester.enterText(name, 'Vin');
      await keep(tester);
      expect(find.text('Vin'), findsOneWidget);
    });
  });

  testWidgets('a shop that the user named is known by its number', (
    tester,
  ) async {
    receipts.lines = someReceiptOfWeights;
    await show(tester);
    await photograph(tester, form);
    await tester.enterText(find.widgetWithText(TextField, 'Chez Lea'), 'Léa');
    await tester.pumpAndSettle();
    await tapAndSettle(tester, chip('Courses'));
    await saveIt(tester);
    // Its name is misread this time, and it is another purchase.
    receipts.lines = [
      'GHEZ IEA',
      for (final line in someReceiptOfWeights.skip(1))
        line.replaceAll('21/12', '20/12'),
    ];
    await photograph(tester, form);
    expect(find.widgetWithText(TextField, 'Léa'), findsOneWidget);
  });

  /// `CAP-007` acceptance 14.
  group('a receipt that is shared', () {
    Map<String, List<int>> opened(Uint8List zip) => {
      for (final file in ZipDecoder().decodeBytes(zip)) file.name: file.content,
    };

    Future<void> openShare(WidgetTester tester) async {
      await findAndTap(tester, find.text('Partager pour vérifier'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Partager ce ticket'), findsOneWidget);
    }

    final send = find.text('Choisir à qui l’envoyer');

    testWidgets('is shown before it goes, as one file', (tester) async {
      await show(tester);
      await photograph(tester, form);
      await openShare(tester);
      expect(find.byType(ReceiptStrip), findsOneWidget);
      expect(find.textContaining('VIN ROUGE 15,00'), findsOneWidget);
      expect(receipts.given, isEmpty);
      await tapAndSettle(tester, send);
      final given = receipts.given.single;
      expect(given.name, 'ticket.zip');
      final files = opened(given.bytes);
      expect(files.keys, ['photo-1.jpg', 'texte.txt']);
      expect(files['photo-1.jpg'], somePhoto);
      expect(utf8.decode(files['texte.txt']!), someReceipt.join('\n'));
    });

    testWidgets('goes with its text alone when no photo was kept', (
      tester,
    ) async {
      await show(tester, ledger: receipts.fillKept);
      receipts.files.single.deleteSync();
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await openShare(tester);
      expect(find.byType(ReceiptStrip), findsNothing);
      await tapAndSettle(tester, send);
      expect(opened(receipts.given.single.bytes).keys, ['texte.txt']);
    });

    testWidgets('of a PDF goes as its pictures, not as the file', (
      tester,
    ) async {
      receipts
        ..photo = somePdfFile
        ..pages = 2;
      await show(tester);
      await photograph(tester, form);
      await openShare(tester);
      await tapAndSettle(tester, send);
      final files = opened(receipts.given.single.bytes);
      expect(files.keys, ['photo-1.jpg', 'photo-2.jpg', 'texte.txt']);
      expect(files['photo-1.jpg'], somePhoto);
    });

    testWidgets('that was saved is covered while amounts are hidden', (
      tester,
    ) async {
      final store = await show(tester, ledger: receipts.fillKept);
      await readLedger(
        tester,
        store.settings.write(.amountsHidden, 'yes', now: testNow),
      );
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      final cover = find.text('Photo cachée avec les montants');
      expect(cover, findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Agrandir'), findsNothing);
      // A touch shows it with all the amounts, and opens nothing.
      await tapAndSettle(tester, cover);
      expect(cover, findsNothing);
      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(PhotoScreen), findsNothing);
      await tapAndSettle(tester, find.text('Agrandir'));
      expect(find.byType(PhotoScreen), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      // The app is left while the whole photo is there.
      <AppLifecycleState>[
        .inactive, .hidden, .paused, .hidden, .inactive, .resumed, //
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(cover, findsOneWidget);
      await tapAndSettle(tester, cover);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('that is being read stays with its photo', (tester) async {
      final store = await show(tester);
      await readLedger(
        tester,
        store.settings.write(.amountsHidden, 'yes', now: testNow),
      );
      await photograph(tester, form);
      expect(find.byType(ReceiptStrip), findsOneWidget);
      expect(find.text('Photo cachée avec les montants'), findsNothing);
      await tapAndSettle(tester, find.text('Agrandir'));
      expect(find.byType(PhotoScreen), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('hides its text with the amounts', (tester) async {
      final store = await show(tester, ledger: receipts.fillKept);
      await readLedger(
        tester,
        store.settings.write(.amountsHidden, 'yes', now: testNow),
      );
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await openShare(tester);
      expect(find.textContaining('VIN ROUGE'), findsNothing);
      expect(find.textContaining('Masqué avec les montants'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Photo cachée avec les montants'), findsOneWidget);
    });

    testWidgets('asks who is there first', (tester) async {
      final lock = TestLock();
      await showApp(
        tester,
        ledger: lock.on(ledger: fillLedger),
        phone: _tall,
        overrides: [...receipts.overrides, ...lock.overrides],
      );
      await tapPin(tester, 'Ouvrir');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await photograph(tester, form);
      await openShare(tester);
      await tapAndSettle(tester, send);
      expect(find.byType(PinPad), findsOneWidget);
      expect(receipts.given, isEmpty);
      await tapPin(tester, 'Continuer');
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(receipts.given, hasLength(1));
    });

    testWidgets('that the phone does not take is told', (tester) async {
      receipts.givesNothing = true;
      await show(tester);
      await photograph(tester, form);
      await openShare(tester);
      await tester.tap(send);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(says('Le fichier n’a pas pu être partagé'), findsOneWidget);
    });
  });

  group('a purchase that is there already', () {
    testWidgets('takes the receipt, and is not counted twice', (tester) async {
      final store = await show(tester, ledger: fillReceiptPaid);
      final before = await entries(tester, store);
      await photograph(tester, find.byType(AlreadyPaid));
      await tester.tap(
        find.descendant(
          of: find.byType(AlreadyPaid),
          matching: find.text('Chez Lea'),
        ),
      );
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('Ticket joint à l’opération'), findsOneWidget);
      expect(await entries(tester, store), hasLength(before.length));
      expect(await drafts(tester, store), isEmpty);
      // The list says it, and the entry shows it.
      await tapAndSettle(tester, find.text('Opérations'));
      expect(find.textContaining('avec ticket'), findsOneWidget);
      await tapAndSettle(tester, find.textContaining('avec ticket'));
      await tester.tap(find.text('Ticket'));
      await waitFor(tester, find.text('Agrandir'));
      expect(find.text('VIN ROUGE'), findsOneWidget);
      // And lets it go.
      await tapAndSettle(tester, find.byTooltip('Détacher ce ticket'));
      await tester.tap(find.text('Détacher ce ticket').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await drafts(tester, store), hasLength(1));
      expect(find.byType(KeptReceiptScreen), findsNothing);
      expect(find.text('Ajouter un ticket'), findsOneWidget);
    });

    testWidgets('can be another one', (tester) async {
      final store = await show(tester, ledger: fillReceiptPaid);
      final before = await entries(tester, store);
      await photograph(tester, find.byType(AlreadyPaid));
      await tapAndSettle(tester, find.text('C’est une autre dépense'));
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      expect(await entries(tester, store), hasLength(before.length + 1));
    });

    testWidgets('of one card becomes the whole purchase', (tester) async {
      receipts.lines = someReceiptOfTwo;
      final store = await show(
        tester,
        ledger: (store) => fillReceiptPaid(store, minor: 1000),
      );
      final before = await entries(tester, store);
      await photograph(tester, find.byType(AlreadyPaid));
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(AlreadyPaid),
          matching: find.text('Chez Lea'),
        ),
      );
      expect(says('Il devient l’achat entier.'), findsOneWidget);
      await tapAndSettle(tester, says('Quel compte ?').first);
      await tapAndSettle(tester, find.text('Carte resto').last);
      await saveIt(tester);
      final after = await entries(tester, store);
      expect(after, hasLength(before.length));
      final paid = after.whereType<Payment>().firstWhere(
        (one) => one.payee == 'Chez Lea',
      );
      expect(paid.amount.minor, -1800);
      expect(paid.cover!.amount.minor, 800);
      expect(
        await readLedger(tester, store.receipts.watchOf(paid.id!).first),
        isNotNull,
      );
    });

    /// Both cards are in the ledger, 10,00 and 8,00.
    Future<Store> showBoth(
      WidgetTester tester, {
      bool isOneAccount = false,
      bool isTwice = false,
    }) async {
      receipts.lines = someReceiptOfTwo;
      final store = await show(
        tester,
        ledger: (store) async {
          await fillReceiptPaid(store, minor: 1000);
          final held = await store.accounts.watch().first;
          await store.entries.save([
            for (final (text, day) in [
              if (isTwice) ('SWILE MIDI', 21),
              ('SWILE LEA', isTwice ? 22 : 21),
            ])
              Payment(
                accountId: held
                    .firstWhere(
                      (one) =>
                          one.name ==
                          (isOneAccount ? 'Compte courant' : 'Carte resto'),
                    )
                    .id!,
                day: Day(2026, 12, day),
                amount: Money(-800, Currency.of('EUR')),
                rawText: text,
                splits: [Split(amount: Money(-800, Currency.of('EUR')))],
              ),
          ], testChange());
        },
      );
      await photograph(tester, find.byType(AlreadyPaid));
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byType(AlreadyPaid),
          matching: find.text('Chez Lea'),
        ),
      );
      expect(says('est-ce l’autre partie de ce ticket ?'), findsOneWidget);
      return store;
    }

    testWidgets('by both cards is not counted twice', (tester) async {
      final store = await showBoth(tester);
      final before = await entries(tester, store);
      await tester.tap(find.text('Oui, les deux'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(says('Les deux paiements restent tels quels'), findsOneWidget);
      expect(await entries(tester, store), hasLength(before.length));
      expect(await drafts(tester, store), isEmpty);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect((paid.amount.minor, paid.cover), (-1000, null));
    });

    testWidgets('by one card, and another purchase of the other', (
      tester,
    ) async {
      await showBoth(tester);
      await tapAndSettle(tester, find.text('Non'));
      expect(says('Il devient l’achat entier.'), findsOneWidget);
    });

    testWidgets('by the other card, among two of that amount, is found', (
      tester,
    ) async {
      final store = await showBoth(tester, isTwice: true);
      final before = await entries(tester, store);
      await tapAndSettle(tester, find.text('Non'));
      expect(says('est-ce l’autre partie de ce ticket ?'), findsOneWidget);
      await tester.tap(find.text('Oui, les deux'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await entries(tester, store), hasLength(before.length));
      expect(await drafts(tester, store), isEmpty);
    });

    testWidgets('by two cards of one account is not counted twice', (
      tester,
    ) async {
      final store = await showBoth(tester, isOneAccount: true);
      final before = await entries(tester, store);
      await tester.tap(find.text('Oui, les deux'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await entries(tester, store), hasLength(before.length));
      expect(await drafts(tester, store), isEmpty);
    });

    testWidgets('by one of two cards of its account becomes the whole', (
      tester,
    ) async {
      final store = await showBoth(tester, isOneAccount: true);
      await tapAndSettle(tester, find.text('Non'));
      await tapAndSettle(tester, find.text('Tout sur un seul compte'));
      await saveIt(tester);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      expect((paid.amount.minor, paid.cover), (-1800, null));
    });

    testWidgets('is asked about again once the total was typed', (
      tester,
    ) async {
      receipts.lines = ['CHEZ LEA', '21/12/2026'];
      final store = await show(tester, ledger: fillReceiptPaid);
      final before = await entries(tester, store);
      await photograph(tester, form);
      await type(tester, '18');
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      expect(find.text('Déjà dans vos opérations ?'.nbsp), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await entries(tester, store), hasLength(before.length));
      await saveIt(tester);
      await tester.tap(find.text('C’est une autre dépense'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(await entries(tester, store), hasLength(before.length + 1));
    });

    testWidgets('is asked about again once it was read again', (tester) async {
      final store = await show(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          final there = (await store.accounts.watch().first).firstWhere(
            (one) => one.name == 'Compte à Tunis',
          );
          final amount = Money(-18000, Currency.of('TND'));
          await store.entries.save([
            Payment(
              accountId: there.id!,
              day: Day(2026, 12, 21),
              amount: amount,
              splits: [Split(amount: amount)],
              payee: 'Chez Lea',
            ),
          ], testChange());
        },
      );
      final before = await entries(tester, store);
      await photograph(tester, form);
      // Nobody paid 18 euros, but there it is in dinars.
      await tapAndSettle(tester, chip('Compte courant'));
      await tapAndSettle(tester, find.text('Compte à Tunis').last);
      await letLedgerWork(tester);
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      expect(find.text('Déjà dans vos opérations ?'.nbsp), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await entries(tester, store), hasLength(before.length));
    });

    testWidgets('twice is asked about twice once the total was typed', (
      tester,
    ) async {
      receipts.lines = ['CHEZ LEA', '21/12/2026'];
      final store = await show(
        tester,
        ledger: (store) async {
          await fillReceiptPaid(store);
          final paid = (await store.entries.watchLatest(limit: 99).first)
              .whereType<Payment>()
              .firstWhere((one) => one.payee == 'Chez Lea');
          await store.entries.save([
            Payment(
              accountId: paid.accountId,
              day: Day(2026, 12, 22),
              amount: paid.amount,
              rawText: 'LEA PARIS',
              splits: [Split(amount: paid.amount)],
            ),
          ], testChange());
        },
      );
      final before = await entries(tester, store);
      await photograph(tester, form);
      await type(tester, '18');
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      expect(says('Chez Lea'), findsWidgets);
      await tapAndSettle(tester, find.text('C’est une autre dépense'));
      expect(says('LEA PARIS'), findsOneWidget);
      await tapAndSettle(tester, find.text('Annuler'));
      expect(await entries(tester, store), hasLength(before.length));
    });

    testWidgets('is given its receipt from its own page', (tester) async {
      final store = await show(tester, ledger: fillReceiptPaid);
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      receipts.lines = ['CHEZ LEA', '21/12/2026', 'TOTAL 17,50', 'CB 17,50'];
      await findAndTap(tester, find.text('Ajouter un ticket'));
      await tester.tap(find.text('Une photo déjà faite'));
      await tester.pump();
      await waitFor(tester, says('Ticket joint'));
      expect(find.text('Voir le ticket et ses lignes'), findsOneWidget);
      expect(says('Il dit 17,50 €, l’opération 18,00 €.'), findsOneWidget);
      expect(await drafts(tester, store), isEmpty);
    });

    Future<void> openKept(
      WidgetTester tester, {
      bool isAway = false,
      bool isLocked = false,
    }) async {
      await show(tester, ledger: receipts.fillKept);
      if (isAway) receipts.files.single.deleteSync();
      receipts.isLocked = isLocked;
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(find.text('VIN ROUGE'), findsOneWidget);
    }

    testWidgets('shows its photo and its lines', (tester) async {
      await openKept(tester);
      expect(find.byType(ReceiptStrip), findsOneWidget);
    });

    testWidgets('keeps its photo out of a backup, and says so', (tester) async {
      final stay = says(
        'Les photos et les PDF des tickets ne sont pas dans le fichier',
      );
      Future<void> openBackups(Future<void> Function(Store) ledger) async {
        await show(tester, ledger: ledger);
        await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
        await findAndTap(tester, find.text('Sauvegarde'));
        await letLedgerWork(tester);
        await tester.pumpAndSettle();
      }

      await openBackups(fillLedger);
      expect(stay, findsNothing);
      await tester.pumpWidget(const SizedBox());
      await openBackups(receipts.fillKept);
      expect(stay, findsOneWidget);
      await findAndTap(tester, find.text('Exporter'));
      await tester.pumpAndSettle();
      expect(stay, findsOneWidget);
    });

    testWidgets('has no photo to keep out once restored elsewhere', (
      tester,
    ) async {
      await show(tester, ledger: receipts.fillKept);
      receipts.files.single.deleteSync();
      await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
      await findAndTap(tester, find.text('Sauvegarde'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      expect(
        says('Les photos et les PDF des tickets ne sont pas'),
        findsNothing,
      );
    });

    testWidgets('keeps the photo that was kept, on another entry', (
      tester,
    ) async {
      final store = await show(tester, ledger: receipts.fillKept);
      await readLedger(
        tester,
        store.settings.write(SettingKey.receiptPhotos, 'no', now: testNow),
      );
      await tapAndSettle(tester, find.text('Opérations'));
      await tapAndSettle(tester, find.text('Chez Lea').first);
      await tapAndSettle(tester, find.text('Voir le ticket et ses lignes'));
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byTooltip('Détacher ce ticket'));
      await tester.tap(find.text('Détacher ce ticket').last);
      await letLedgerWork(tester);
      await tester.pumpAndSettle();
      await findAndTap(tester, find.text('Ajouter un ticket'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Ajouté'));
      await waitFor(tester, says('Ticket joint'));
      expect(receipts.files, hasLength(1));
    });

    testWidgets('that nobody could read keeps the photo it kept', (
      tester,
    ) async {
      receipts.lines = null;
      final store = await show(
        tester,
        ledger: (store) => receipts.fillKept(store, isRead: false),
      );
      await readLedger(
        tester,
        store.settings.write(SettingKey.receiptPhotos, 'no', now: testNow),
      );
      final desk = ProviderScope.containerOf(
        tester.element(find.byType(ExpenseManagerApp)),
      ).read(receiptDeskProvider);
      final paid = (await entries(
        tester,
        store,
      )).whereType<Payment>().firstWhere((one) => one.payee == 'Chez Lea');
      final kept = await readLedger(
        tester,
        store.receipts.watchOf(paid.id!).first,
      );
      await readLedger(tester, desk.detach(kept!.id));
      final hand = await readLedger(tester, desk.open(kept.id));
      expect(hand!.draft, isNull);
      expect(hand.isPhotoKept, isTrue);
    });

    testWidgets('says that its photo is not on this phone', (tester) async {
      await openKept(tester, isAway: true);
      expect(find.byType(ReceiptStrip), findsNothing);
      expect(find.text('La photo n’est pas sur ce téléphone.'), findsOneWidget);
    });

    testWidgets('never says it is gone when the key is late', (tester) async {
      await openKept(tester, isLocked: true);
      expect(find.byType(ReceiptStrip), findsNothing);
      expect(says('n’a pas donné la clé'), findsOneWidget);
    });
  });

  group('a PDF', () {
    /// Picks it among the files of the phone, until [page] is there.
    Future<void> pick(WidgetTester tester, Finder page) async {
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tester.tap(find.text('Un fichier PDF ou une image'));
      await tester.pump();
      await waitFor(tester, page);
      await tester.pumpAndSettle();
    }

    setUp(() => receipts.photo = somePdfFile);

    /// What is kept of the only draft.
    Future<KeptReceipt> draft(WidgetTester tester, Store store) async =>
        (await drafts(tester, store)).single;

    testWidgets('gives its words, and is kept as it is', (tester) async {
      final store = await show(tester);
      await pick(tester, form);
      expect(says('18 €'), findsWidgets);
      expect(find.text('Chez Lea'), findsOneWidget);
      // No paper to find, nothing to guess.
      expect(receipts.cuts, isEmpty);
      expect(receipts.timesRead, 0);
      expect(find.byTooltip('Recadrer le papier'), findsNothing);
      expect(find.byTooltip('Choisir un autre ticket'), findsOneWidget);
      final kept = await draft(tester, store);
      expect(kept.source, ReceiptSource.pdf);
      expect(kept.photo!.mime, 'application/pdf');
      expect(find.text('Garder le PDF'), findsOneWidget);
      await tapAndSettle(tester, find.byType(ReceiptStrip));
      expect(find.text('PDF du ticket'), findsOneWidget);
      expect(find.bySemanticsLabel('PDF du ticket'), findsWidgets);
    });

    testWidgets('that holds a picture is read as a photo', (tester) async {
      receipts.words = const [];
      final store = await show(tester);
      await pick(tester, form);
      expect(says('18 €'), findsWidgets);
      expect(receipts.timesRead, 1);
      expect((await draft(tester, store)).source, ReceiptSource.tesseract);
    });

    testWidgets('keeps its own words when its picture says no more', (
      tester,
    ) async {
      receipts
        ..words = const ['CHEZ LEA', '21/12/2026']
        ..lines = const ['CHFZ IEA'];
      final store = await show(tester);
      await pick(tester, form);
      expect(find.text('Chez Lea'), findsOneWidget);
      final kept = await draft(tester, store);
      expect(kept.source, ReceiptSource.pdf);
      expect(kept.lines, receipts.words);
    });

    testWidgets('that nothing could be read of is read at the next opening', (
      tester,
    ) async {
      receipts
        ..words = const []
        ..lines = null;
      final store = await show(tester);
      await pick(tester, form);
      expect(says('n’a pas pu être lu'), findsOneWidget);
      expect((await draft(tester, store)).source, ReceiptSource.none);
      receipts.lines = someReceipt;
      final desk = ProviderScope.containerOf(
        tester.element(find.byType(ExpenseManagerApp)),
      ).read(receiptDeskProvider);
      final hand = await readLedger(
        tester,
        desk.open((await draft(tester, store)).id),
      );
      expect(hand!.draft!.total!.minor, 1800);
      expect(hand.isOfPdf, isTrue);
      expect(hand.opened, isNull);
    });

    testWidgets('that fails at each opening can be thrown away', (
      tester,
    ) async {
      receipts
        ..words = const []
        ..lines = null;
      final store = await show(tester);
      await pick(tester, form);
      await tapAndSettle(tester, find.byType(CloseButton));
      receipts
        ..lines = someReceipt
        ..isIll = true;
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tester.tap(find.textContaining('Ajouté'));
      await tester.pump();
      await waitFor(tester, find.text('Jeter ce ticket'));
      expect(find.text('Réessayer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Jeter ce ticket'));
      await tapAndSettle(tester, find.text('Jeter ce ticket').last);
      await letLedgerWork(tester);
      expect(await drafts(tester, store), isEmpty);
      expect(receipts.files, isEmpty);
    });

    testWidgets('of many pages draws only those that are looked at', (
      tester,
    ) async {
      receipts.pages = 40;
      await show(tester);
      await pick(tester, form);
      await tapAndSettle(tester, find.byType(ReceiptStrip));
      final drawn = find.descendant(
        of: find.byType(InteractiveViewer),
        matching: find.byType(Image),
      );
      final atFirst = drawn.evaluate().length;
      // Three times this very tall screen, at the most.
      expect(atFirst, inInclusiveRange(1, 11));
      await tester.fling(
        find.byType(InteractiveViewer),
        const Offset(0, -500),
        3000,
      );
      await tester.pumpAndSettle();
      expect(drawn.evaluate().length, inInclusiveRange(1, 11));
      expect(find.bySemanticsLabel('PDF du ticket'), findsWidgets);
    });

    testWidgets('that asks for a password says what to do', (tester) async {
      receipts.isPdfLocked = true;
      final store = await show(tester);
      await pick(tester, find.text('Choisir un autre ticket'));
      expect(says('Ce PDF demande un mot de passe'), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
      expect(await drafts(tester, store), isEmpty);
      expect(receipts.files, isEmpty);
    });

    // It would close the app at each opening of its draft.
    testWidgets('that says its total is not kept before it is drawn', (
      tester,
    ) async {
      receipts.isDrawn = false;
      final store = await show(tester);
      await pick(tester, find.text('Choisir un autre ticket'));
      expect(says('Ce fichier n’a pas pu être ouvert.'), findsOneWidget);
      expect(await drafts(tester, store), isEmpty);
      expect(receipts.files, isEmpty);
    });

    testWidgets('whose page is closed while it is drawn is not kept', (
      tester,
    ) async {
      final drawing = receipts.drawing = Completer<void>();
      final store = await show(tester);
      await add(tester);
      await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
      await tester.tap(find.text('Un fichier PDF ou une image'));
      await tester.pump(const Duration(seconds: 1));
      await waitFor(tester, find.byType(LinearProgressIndicator));
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      drawing.complete();
      await letLedgerWork(tester);
      expect(await drafts(tester, store), isEmpty);
      expect(receipts.files, isEmpty);
    });

    testWidgets('that is short comes back whole after two fingers', (
      tester,
    ) async {
      await show(tester);
      await pick(tester, form);
      await tapAndSettle(tester, find.byType(ReceiptStrip));
      final view = find.byType(InteractiveViewer);
      final page = find.descendant(of: view, matching: find.byType(Image));
      final before = tester.getRect(page);
      expect(before.height, lessThan(tester.getSize(view).height));
      final middle = tester.getCenter(view);
      final one = await tester.startGesture(middle - const Offset(0, 40));
      final two = await tester.startGesture(middle + const Offset(0, 40));
      await one.moveBy(const Offset(0, -10));
      await two.moveBy(const Offset(0, 10));
      await one.moveBy(const Offset(0, 30));
      await two.moveBy(const Offset(0, -30));
      await one.up();
      await two.up();
      await tester.pumpAndSettle();
      expect(tester.getSize(page), before.size);
      expect(tester.getRect(page).width, closeTo(before.width, 0.01));
    });

    testWidgets('that is broken is refused, and nothing is kept', (
      tester,
    ) async {
      receipts.words = null;
      final store = await show(tester);
      await pick(tester, find.text('Choisir un autre ticket'));
      expect(says('Ce fichier n’a pas pu être ouvert.'), findsOneWidget);
      expect(await drafts(tester, store), isEmpty);
      // Another one is chosen from there.
      receipts.words = someReceipt;
      await tapAndSettle(tester, find.text('Choisir un autre ticket'));
      await tester.tap(find.text('Un fichier PDF ou une image'));
      await waitFor(tester, form);
      expect(await drafts(tester, store), hasLength(1));
    });

    testWidgets('that is too large is told where it was picked', (
      tester,
    ) async {
      receipts.isTooLarge = true;
      await show(tester);
      await pick(tester, says('Ce fichier est trop lourd'));
      receipts
        ..isTooLarge = false
        ..isAway = true;
      await tapAndSettle(tester, find.text('Un fichier PDF ou une image'));
      expect(says('Ce fichier n’a pas pu être ouvert.'), findsOneWidget);
    });

    testWidgets('is deleted with its expense saved, when the user wants so', (
      tester,
    ) async {
      final store = await show(tester);
      await pick(tester, form);
      await tapAndSettle(tester, find.text('Garder le PDF'));
      expect(
        find.text('Le PDF sera supprimé une fois la dépense enregistrée.'),
        findsOneWidget,
      );
      await tapAndSettle(tester, chip('Courses'));
      await saveIt(tester);
      expect(receipts.files, isEmpty);
      expect(await drafts(tester, store), isEmpty);
    });
  });

  testWidgets('a picture among the files is read as a photo', (tester) async {
    await show(tester);
    await add(tester);
    await tapAndSettle(tester, find.byTooltip('Ajouter un ticket'));
    await tester.tap(find.text('Un fichier PDF ou une image'));
    await tester.pump();
    await waitFor(tester, form);
    expect(receipts.cuts, hasLength(1));
    expect(says('18 €'), findsWidgets);
  });
}

extension on String {
  String get nbsp => replaceAll(' ?', '\u00a0?');
}
