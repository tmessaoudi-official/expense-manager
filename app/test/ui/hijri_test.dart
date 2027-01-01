import 'package:engines/engines.dart';
import 'package:expense_manager/ui/hijri.dart';
import 'package:expense_manager/ui/hijri_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// `SET-006`: the Hijri date beside the one of every day.
void main() {
  Future<void> openPage(WidgetTester tester) async {
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await findAndTap(tester, find.text('Dates affichées'));
  }

  Future<String?> kept(WidgetTester tester, Store store) =>
      readLedger(tester, store.settings.read(.hijriStarts));

  testWidgets('stands beside each day of the list, small, in one '
      'header', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Opérations'));
    expect(says('12 rajab 1448'), findsOneWidget);
    final header = tester.getSemantics(says('12 rajab 1448'));
    expect(header.label, contains('Aujourd’hui'));
    expect(header.flagsCollection.isHeader, isTrue);
  });

  testWidgets('stands beside the date of an entry, and follows it', (
    tester,
  ) async {
    await showApp(tester, ledger: fillLedger);
    await add(tester);
    expect(says('12 rajab 1448'), findsOneWidget);
  });

  testWidgets('stands beside each date to come', (tester) async {
    await showApp(tester, ledger: fillSeries);
    await tapAndSettle(tester, find.text('Prévoir'));
    expect(says('rajab 1448'), findsWidgets);
  });

  testWidgets('can be switched off, and nothing of it is left', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openPage(tester);
    expect(says('La lune ou une autorité'), findsOneWidget);
    expect(find.text('Rajab 1448'), findsOneWidget);
    await tapAndSettle(tester, find.text('Normales seulement'));
    expect(find.text('Rajab 1448'), findsNothing);
    expect(await readLedger(tester, store.settings.read(.hijriDates)), 'no');
    // Zakat shows it all the same.
    expect(find.text('Mois hégiriens en arabe'), findsOneWidget);
    expect(says('Seule la page de la zakat'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Opérations'));
    expect(says('1448'), findsNothing);
    expect(find.text('Aujourd’hui'), findsOneWidget);
    await add(tester);
    expect(says('1448'), findsNothing);
    expect(find.text('Aujourd’hui'), findsOneWidget);
  });

  testWidgets('comes with the date of every day, today and yesterday '
      'too', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await tapAndSettle(tester, find.text('Opérations'));
    expect(find.text('Aujourd’hui, mardi 22 décembre'), findsOneWidget);
    expect(says('Hier, lundi 21 décembre'), findsOneWidget);
    expect(says('11 rajab 1448'), findsOneWidget);
    await add(tester);
    expect(says('Aujourd’hui, 22 déc.'), findsOneWidget);
    expect(says('12 rajab 1448'), findsOneWidget);
  });

  testWidgets('can be written in Arabic, wherever it stands', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openPage(tester);
    // What it gives is seen before it is chosen, and it goes from right to
    // left within its line.
    const today = '\u206712\u00a0رجب\u00a01448\u2069';
    expect(find.text(today), findsOneWidget);
    await findAndTap(tester, find.text('Mois hégiriens en arabe'));
    expect(
      await readLedger(tester, store.settings.read(.hijriLetters)),
      'arabic',
    );
    expect(find.text('\u2067رجب 1448\u2069'), findsOneWidget);
    expect(says('ajab'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Opérations'));
    expect(find.text(today), findsOneWidget);
    await add(tester);
    expect(find.text(today), findsOneWidget);
  });

  testWidgets('each of its months has its Arabic name', (tester) async {
    await showApp(tester, ledger: fillLedger);
    final context = tester.element(find.byType(Scaffold).first);
    expect(
      [
        for (var month = 1; month <= 12; month++)
          context.hijriMonth(HijriMonth(1448, month), isArabic: true),
      ],
      [
        for (final name in [
          'محرم',
          'صفر',
          'ربيع الأول',
          'ربيع الثاني',
          'جمادى الأولى',
          'جمادى الثانية',
          'رجب',
          'شعبان',
          'رمضان',
          'شوال',
          'ذو القعدة',
          'ذو الحجة',
        ])
          '\u2067$name 1448\u2069',
      ],
    );
  });

  testWidgets('comes with it on what is to come', (tester) async {
    await showApp(tester, ledger: fillSeries);
    await tapAndSettle(tester, find.text('Prévoir'));
    expect(
      find.textContaining(RegExp(r'\d{1,2} (décembre|janvier) · \d+.*1448')),
      findsWidgets,
    );
  });

  testWidgets('can stand alone above the days of a list, never where a day is '
      'picked or paid', (tester) async {
    final store = await showApp(tester, ledger: fillLedger);
    await openPage(tester);
    await tapAndSettle(tester, find.text('Hégiriennes seulement'));
    expect(await readLedger(tester, store.settings.read(.hijriDates)), 'only');
    expect(find.text('Rajab 1448'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Opérations'));
    expect(says('Aujourd’hui, mardi 12 rajab 1448'), findsOneWidget);
    expect(says('Hier, lundi 11 rajab 1448'), findsOneWidget);
    expect(says('décembre'), findsNothing);
    await add(tester);
    expect(says('Aujourd’hui, 22 déc.'), findsOneWidget);
    expect(says('12 rajab 1448'), findsOneWidget);
  });

  testWidgets('each choice shows what it gives today', (tester) async {
    await showApp(tester, ledger: fillLedger);
    await openPage(tester);
    expect(
      says('Aujourd’hui, mardi 22 décembre · 12 rajab 1448'),
      findsOneWidget,
    );
    expect(find.text('Aujourd’hui'), findsOneWidget);
    expect(says('Aujourd’hui, mardi 12 rajab 1448'), findsOneWidget);
  });

  group('the start of a month', () {
    Future<void> pick(WidgetTester tester, String month, String start) async {
      await findAndTap(tester, find.text(month));
      await tapAndSettle(tester, find.text(start));
    }

    testWidgets('is moved by a day, the month before with it when it '
        'must', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await openPage(tester);
      await pick(tester, 'Ramadan 1448', 'Dimanche 7 février 2027');
      expect(find.byType(BottomSheet), findsNothing);
      expect(await kept(tester, store), '1448-09:-1');
      expect(
        says('dimanche 7 février 2027 · 1 jour plus tôt, déplacé par vous'),
        findsOneWidget,
      );
      expect(says('1 jour plus tôt, à cause d’un mois voisin'), findsOneWidget);
      // Back to what is calculated.
      await pick(tester, 'Ramadan 1448', 'Lundi 8 février 2027');
      expect(await kept(tester, store), isNull);
      expect(says('plus tôt'), findsNothing);
    });

    testWidgets('that would break a month cannot be taken, and says '
        'why', (tester) async {
      final store = await showApp(tester, ledger: fillLedger);
      await openPage(tester);
      await pick(tester, 'Ramadan 1448', 'Dimanche 7 février 2027');
      await findAndTap(tester, find.text('Chawwal 1448'));
      expect(says('Impossible'), findsWidgets);
      // The reason can be read, though the day cannot be taken.
      final why = says('Impossible').first;
      expect(
        tester.renderObject<RenderParagraph>(why).text.style?.color,
        Theme.of(tester.element(why)).colorScheme.onSurfaceVariant,
      );
      await tapAndSettle(tester, says('Impossible').first);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(await kept(tester, store), '1448-09:-1');
    });

    testWidgets('changes the dates that are shown', (tester) async {
      await showApp(
        tester,
        ledger: (store) async {
          await fillLedger(store);
          await store.settings.write(
            .hijriStarts,
            '1448-07:1',
            now: DateTime.utc(2026, 12, 22),
          );
        },
      );
      await tapAndSettle(tester, find.text('Opérations'));
      expect(says('11 rajab 1448'), findsOneWidget);
    });

    testWidgets('of any month can be reached', (tester) async {
      await showApp(tester, ledger: fillLedger);
      await openPage(tester);
      await findAndTap(tester, find.text('Mois plus anciens'));
      await tester.scrollUntilVisible(
        find.text('Joumada ath-thania 1447'),
        -200,
        scrollable: find.byType(Scrollable).last,
      );
      await findAndTap(tester, find.text('Mois suivants'));
      expect(const HijriMonth(1448, 7).after.month, 8);
      await findAndTap(tester, find.text('Rajab 1450'));
      expect(find.byType(BottomSheet), findsOneWidget);
    });
  });

  testWidgets('a start kept by another version changes nothing', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await store.settings.write(
          .hijriStarts,
          'demain',
          now: DateTime.utc(2026, 12, 22),
        );
      },
    );
    await openPage(tester);
    expect(find.byType(HijriScreen), findsOneWidget);
    expect(find.text('Rajab 1448'), findsOneWidget);
  });
}
