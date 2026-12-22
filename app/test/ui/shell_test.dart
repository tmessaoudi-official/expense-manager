import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../phone.dart';
import 'screens.dart';

void main() {
  testWidgets('each tab shows its sentence, and one button at most', (
    tester,
  ) async {
    await showApp(tester);
    const sentences = {
      'Accueil': 'Ajoutez un compte pour voir ce que vous pouvez dépenser.',
      'Opérations': 'Rien d’enregistré pour l’instant.',
      'Prévoir':
          'Votre loyer, vos abonnements et votre salaire apparaîtront ici '
          'avant leur date.',
      'Conseils':
          'Rien à signaler pour l’instant. Les conseils arrivent quand '
          'l’application connaît votre mois habituel.',
    };
    for (final MapEntry(key: tab, value: sentence) in sentences.entries) {
      await tapAndSettle(tester, find.text(tab).last);
      expect(find.text(sentence), findsOneWidget);
      // The plan has none until there are bills.
      expect(
        find.byType(FilledButton),
        tab == 'Prévoir' ? findsNothing : findsOneWidget,
      );
    }
  });

  testWidgets('the add button opens the form from every tab', (tester) async {
    await showApp(tester);
    for (final tab in ['Accueil', 'Opérations', 'Prévoir', 'Conseils']) {
      await tapAndSettle(tester, find.text(tab).last);
      await tapAndSettle(tester, find.byTooltip('Ajouter'));
      expect(find.byType(EntryScreen), findsOneWidget, reason: tab);
      await tapAndSettle(tester, find.byType(CloseButton));
      expect(find.byType(EntryScreen), findsNothing, reason: tab);
    }
  });

  for (final (view, name) in [
    (StartView.ready, 'open'),
    (StartView.keyAbsent, 'closed'),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets('the buttons of the phone stay visible: $name, $brightness', (
        tester,
      ) async {
        await showApp(tester, view: view, brightness: brightness);
        final style = SystemChrome.latestStyle!;
        final opposite = brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light;
        expect(style.systemNavigationBarIconBrightness, opposite);
        expect(style.statusBarIconBrightness, opposite);
      });
    }
  }

  testWidgets('a screen reader hears which tab is open', (tester) async {
    final handle = tester.ensureSemantics();
    await showApp(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Accueil, Onglet 1 sur 4')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Conseils, Onglet 4 sur 4')),
      isSemantics(isButton: true, isSelected: false, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('a language chosen in the settings applies at once', (
    tester,
  ) async {
    await showApp(tester);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await tapAndSettle(tester, find.text('English'));
    expect(find.text('Settings'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(
      find.text('Add an account to see what you can spend.'),
      findsOneWidget,
    );
  });

  testWidgets('the theme follows the phone', (tester) async {
    for (final brightness in Brightness.values) {
      await showApp(tester, brightness: brightness);
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(context).brightness, brightness);
    }
  });

  testWidgets('nothing of the app is shown while the data is closed', (
    tester,
  ) async {
    for (final view in StartView.values) {
      if (view == StartView.ready) continue;
      await showApp(tester, view: view);
      expect(find.byTooltip('Ajouter'), findsNothing, reason: view.name);
    }
  });

  group('starting over', () {
    testWidgets('needs the word, in any case', (tester) async {
      await showApp(tester, view: StartView.keyAbsent);
      await tapAndSettle(tester, find.text('Repartir de zéro'));
      TextButton button() =>
          tester.widget(find.widgetWithText(TextButton, 'Effacer'));
      expect(button().onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'effacé');
      await tester.pump();
      expect(button().onPressed, isNull);
      await tester.enterText(find.byType(TextField), ' effacer ');
      await tester.pump();
      expect(button().onPressed, isNotNull);
    });

    testWidgets('is offered only where a ledger is lost for good', (
      tester,
    ) async {
      const offered = {
        StartView.keyAbsent,
        StartView.keyUnreadable,
        StartView.doesNotOpen,
        StartView.halfRestored,
      };
      for (final view in StartView.values) {
        await showApp(tester, view: view);
        expect(
          find.text('Repartir de zéro'),
          offered.contains(view) ? findsOneWidget : findsNothing,
          reason: view.name,
        );
      }
    });
  });

  test('the language of the phone, or the nearest one', () {
    String of(List<String> phone) => resolveLocale([
      for (final code in phone) Locale(code),
    ], []).languageCode;
    expect(of(['fr']), 'fr');
    expect(of(['en']), 'en');
    expect(of(['de', 'fr', 'en']), 'fr');
    expect(of(['ar']), 'fr');
    expect(of(['ar', 'en']), 'en');
    expect(of(['de']), 'en');
    expect(resolveLocale(null, []), const Locale('en'));
  });

  test('an unknown preference follows the phone', () {
    expect(Language.ofSetting(null), Language.system);
    expect(Language.ofSetting('klingon'), Language.system);
    for (final language in Language.values) {
      expect(Language.ofSetting(language.name), language);
    }
  });
}
