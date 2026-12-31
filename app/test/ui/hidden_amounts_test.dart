import 'package:expense_manager/ledger/hidden_amounts.dart';
import 'package:expense_manager/platform/screen_privacy.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/home_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';
import 'screens.dart';
import 'steps.dart';

/// A figure beside a currency, on either side of it.
final _figure = RegExp(
  r'(?:€|\$|£|DT|DA|DH|F|TND|EUR|USD)[\s\u00a0\u202f]*[-−+]?\d'
  r'|\d[\d\s\u00a0\u202f.,]*(?:€|\$|£|DT|DA|DH|F|TND|EUR|USD)',
);

/// "1 EUR = 3,3500 TND" is a rate: it says nothing of the user.
final _rate = RegExp(
  r'\b1[\s\u00a0\u202f](?:\S+ = [\d\s\u00a0\u202f.,]+\S*|[A-Z]{3}\b)',
);

/// All that is written on the screen, or told to a screen reader. What another
/// page covers is not.
Set<String> _written(WidgetTester tester) {
  final all = <String>{};
  void visit(Element element) {
    switch (element.renderObject) {
      case RenderParagraph(:final text) when element is RenderObjectElement:
        all.add(text.toPlainText());
      case RenderEditable(:final plainText) when element is RenderObjectElement:
        all.add(plainText);
      case _:
    }
    switch (element.widget) {
      case Tooltip(:final message?):
        all.add(message);
      case Semantics(:final properties):
        all.addAll([?properties.label, ?properties.value, ?properties.hint]);
      case _:
    }
    element.debugVisitOnstageChildren(visit);
  }

  tester.binding.rootElement!.debugVisitOnstageChildren(visit);
  return all;
}

Set<String> _figures(WidgetTester tester) => {
  for (final text in _written(tester))
    if (_figure.hasMatch(text.replaceAll(_rate, ''))) text,
};

/// A hidden one. A code is told by dots too, without a currency.
final _hidden = RegExp(r'•••[\s\u00a0\u202f](?:€|\$|£|\p{L})', unicode: true);

bool _isHidden(WidgetTester tester) => _written(tester).any(_hidden.hasMatch);

/// What the test types on a screen, or on the page behind it: that stays
/// readable while it is typed.
const _typed = {
  'new entry': '0 €',
  'new entry, more': '0 €',
  'a category for a new name': '9 €',
  'categories that are not sure': '9 €',
  'categories to pick': '0 €',
  'accounts to pick': '0 €',
  'tag': '0 €',
  'an income that could pay back': '45 €',
  'money back from a shop': '9 €',
  'an income that pays back': '45 €',
  'a statement that agrees': '3 937,75 €',
  'a statement that differs': '3 969,90 €',
  'a count that agrees': '157,50 €',
  'a count that differs': '150,00 €',
  'a count of a purse nobody opened': '40,00 €',
  'an entry of a day that was counted': '2 €',
  'two limits to join, another amount': '0 €',
  'new entry, within a limit': '1 €',
  'new entry, over a limit': '10 €',
  'new entry, much more than usual': '300 €',
};

final class _Screen implements ScreenPrivacy {
  final asked = <bool>[];

  @override
  Future<Screenshots> get screenshots async => .asAsked;

  @override
  Future<void> blockScreenshots({required bool isOn}) async => asked.add(isOn);
}

Future<void> _hide(Store store) =>
    store.settings.write(.amountsHidden, 'yes', now: testNow);

/// Something may turn for ever on the screen.
Future<void> _settle(WidgetTester tester) async {
  await letLedgerWork(tester);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _leave(WidgetTester tester) async {
  [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await tester.pumpAndSettle();
}

void main() {
  final eye = find.byTooltip('Afficher les montants');

  group('no figure is read until it is asked for', () {
    for (final screen in screens) {
      if (screen.view != StartView.ready) continue;
      testWidgets(screen.name, (tester) async {
        await showScreen(tester, screen);
        final app = ProviderScope.containerOf(
          tester.element(find.byType(AmountsScope)),
        );
        // Hidden once it is open: the way to it reads the amounts.
        await tester.runAsync(() => _hide(app.read(storeProvider)));
        await _settle(tester);
        expect(
          {
            for (final figure in _figures(tester))
              figure.replaceAll(RegExp(r'[\s\u00a0\u202f]'), ' '),
          },
          {?_typed[screen.name]},
        );
        if (!_isHidden(tester)) return;
        // A sheet or a dialog leaves the button of its page behind it.
        expect(find.byType(AmountsEye), findsWidgets);
        app.read(amountsShownProvider.notifier).toggle();
        await _settle(tester);
        expect(_figures(tester), isNotEmpty);
      });
    }
  });

  testWidgets('the eye shows them, and hides them again', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await _hide(store);
      },
    );
    expect(_figures(tester), isEmpty);
    expect(find.text('•••\u00a0€'), findsWidgets);
    await tapAndSettle(tester, eye);
    expect(_figures(tester), isNotEmpty);
    await tapAndSettle(tester, find.byTooltip('Masquer les montants'));
    expect(_figures(tester), isEmpty);
  });

  testWidgets('they are hidden again once the app was left', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, eye);
    expect(_figures(tester), isNotEmpty);
    await _leave(tester);
    expect(_figures(tester), isEmpty);
  });

  testWidgets('a touch on a hidden figure shows it, and opens nothing', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, find.byType(MoneyText).first);
    expect(_figures(tester), isNotEmpty);
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('a screen reader hears that an amount is hidden', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await _hide(store);
      },
    );
    expect(find.bySemanticsLabel(RegExp('montant masqué')), findsWidgets);
  });

  testWidgets('the switch is off at first, and screenshots follow it', (
    tester,
  ) async {
    final screen = _Screen();
    await showApp(
      tester,
      ledger: fillLedger,
      overrides: [screenPrivacyProvider.overrideWithValue(screen)],
    );
    expect(eye, findsNothing);
    expect(_figures(tester), isNotEmpty);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await findAndTap(tester, find.text('Masquer les montants'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(screen.asked, [false, true]);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(eye, findsWidgets);
    expect(_figures(tester), isEmpty);
    await tapAndSettle(tester, find.byTooltip('Réglages'));
    await findAndTap(tester, find.text('Masquer les montants'));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
    expect(screen.asked, [false, true, false]);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(eye, findsNothing);
    expect(_figures(tester), isNotEmpty);
  });

  testWidgets('what is typed now is read, what was kept is not', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '9');
    expect(find.text('9\u00a0€'), findsWidgets);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Opérations'));
    await tapAndSettle(tester, find.text('Épicerie Barbès').first);
    expect(_figures(tester), isEmpty);
    // Its two decimals are there: this key changes nothing.
    await type(tester, '7');
    expect(_figures(tester), isEmpty);
    await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
    expect(_figures(tester), hasLength(1));
  });
}
