import 'package:expense_manager/ledger/hidden_amounts.dart';
import 'package:expense_manager/platform/screen_privacy.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/home_screen.dart';
import 'package:expense_manager/ui/look.dart';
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

Set<Color?> _coloursOfHidden(WidgetTester tester) => {
  for (final element in find.textContaining('•••').evaluate())
    if (element.renderObject case RenderParagraph(:final text))
      text.style?.color,
};

/// What the test types on a screen, or on the page behind it: that stays
/// readable while it is typed.
const _typed = {
  'a purchase for two accounts': '32 €',
  'a purchase for two accounts, the rest': '32 €',
  'a purchase above what the card holds': '20 €',
  'a purchase beyond a limit': '32 €',
  'a purchase beyond a limit, asked': '32 €',
  'a purchase by card': '12 €',
  'which card': '12 €',
  'new entry': '0 €',
  // Its amount, and what arrives, which is the same until it is corrected.
  'a gift card to buy': '38 € | 38,00 €',
  'a part of it was kept': '0 €',
  'new entry, more': '0 €',
  'for whom': '0 €',
  'a loan': '40 €',
  'a new expense in an event': '9 €',
  'a loan for nobody yet': '0 €',
  'a first name': '0 €',
  'names to offer': '0 €',
  'a category for a new name': '9 €',
  'categories that are not sure': '9 €',
  'categories to pick': '0 €',
  'accounts to pick': '0 €',
  'a day of the calendar': '0 €',
  'a day that is typed': '0 €',
  'an income that could pay back': '45 €',
  'money back from a shop': '9 €',
  'an income that pays back': '45 €',
  'a statement that agrees': '3 937,75 €',
  'a statement that differs': '3 969,90 €',
  'a difference that nobody can explain': '3 925,75 €',
  'an entry that the statement held': '5 €',
  'a count that agrees': '157,50 €',
  'a count that differs': '150,00 €',
  'a count of a purse nobody opened': '40,00 €',
  'an entry of a day that was counted': '2 €',
  'two limits to join, another amount': '0 €',
  'what can be spent, a reserve': '0 €',
  'a purchase to try, the amount': '1 €',
  'a purchase that was tried': '120,00 €',
  'a purchase that was tried, one day': '120,00 €',
  'a purchase that cannot be paid': '90,00 €',
  'a purchase that the least of a salary does not cover': '2 800,00 €',
  'a purchase without any rate': '120,00 £GB',
  'a purchase to plan': '120,00 €',
  'new entry, within a limit': '1 €',
  'new entry, over a limit': '10 €',
  'new entry, much more than usual': '300 €',
  // What was read is compared to the paper that the user holds.
  'receipt: where from': '0 €',
  'receipt: read': '18 € | 5,00 € | 15,00 € | -2,00 €',
  'receipt: read, some lines ticked': '5,00 € | 15,00 € | -2,00 €',
  'receipt: read, without its shop': '18 €',
  'receipt: read, with weights':
      '11,59 € | 1,22 € | 7,40 € | 2,97 € | 0,175 kg × 6,99 €/kg '
      '| 3 × 0,99 €',
  'receipt: a line to put right':
      '5,00 € | Lu sur le ticket : « PAIN », 5,00 €',
  'receipt: read, with discounts':
      '5,00 € | 15,00 € | -2,00 € | 4,00 € | -1,00 €',
  'receipt: two ways to pay':
      '18 € | « TITRES RESTAURANT » : 8,00 € | « CB » : 10,00 € '
      '| Quel compte pour « TITRES RESTAURANT » (8,00 €) ?',
  'receipt: two cards of one name, and no day':
      '18 € | « CB » : 8,00 € | « CB » : 10,00 € '
      '| Quel compte pour « CB » (8,00 €) ?',
  'receipt: of a PDF': '18 €',
  'receipt: not read': '0 €',
  'receipt: there already':
      'Ce ticket de 18,00 € ressemble à un paiement déjà noté. Touchez-le pour '
      'lui joindre le ticket.',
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

void _leaveNow(WidgetTester tester) => [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
].forEach(tester.binding.handleAppLifecycleStateChanged);

Future<void> _leave(WidgetTester tester) async {
  _leaveNow(tester);
  await tester.pumpAndSettle();
}

final class _View extends Notifier<StartView> {
  @override
  StartView build() => .ready;

  // A test says what the app shows.
  // ignore: use_setters_to_change_properties
  void now(StartView view) => state = view;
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
          {...?_typed[screen.name]?.split(' | ')},
        );
        if (!_isHidden(tester)) return;
        // The one of the page is behind a sheet or a dialog.
        final inReach = find.textContaining('•••').hitTestable();
        if (inReach.evaluate().isNotEmpty) {
          expect(find.byType(AmountsEye).hitTestable(), findsWidgets);
        }
        expect(
          _coloursOfHidden(tester),
          isNot(
            contains(isIn(Brightness.values.map<Color>(LookColour.green.on))),
          ),
          reason: 'green is for what came in',
        );
        final hadEye = find.byType(AmountsEye).hitTestable().evaluate();
        app.read(amountsShownProvider.notifier).toggle();
        await _settle(tester);
        expect(_figures(tester), isNotEmpty);
        // Where it showed them, it hides them again.
        expect(
          find.byType(AmountsEye).hitTestable(),
          hadEye.isEmpty ? anything : findsWidgets,
        );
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

  testWidgets('they are hidden again when it is left as a backup comes back', (
    tester,
  ) async {
    final view = NotifierProvider<_View, StartView>(_View.new);
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await _hide(store);
      },
      views: view,
    );
    await tapAndSettle(tester, eye);
    final app = ProviderScope.containerOf(
      tester.element(find.byType(AmountsScope)),
    );
    app.read(view.notifier).now(.opening);
    await tester.pump();
    _leaveNow(tester);
    await tester.pump();
    app.read(view.notifier).now(.ready);
    await _settle(tester);
    expect(_figures(tester), isEmpty);
  });

  testWidgets('a second amount and a fee are read while they are typed', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillTravels(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '100');
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    await tapAndSettle(tester, find.text('À compléter'));
    await answer(tester, '330');
    expect(says('330,000 TND'), findsOneWidget);
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, find.text('Ajouter des frais'));
    await answer(tester, '2');
    expect(says('Frais : 2,00 €'), findsWidgets);
    // What it cost comes from these, and from a rate that anyone can read.
    expect(says('Coût : 3,530 TND'), findsOneWidget);
    expect(says('•••'), findsNothing);
  });

  testWidgets('what an exchange cost is not, once one amount was kept', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillTravels(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tester.drag(find.text('Libreria'), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byIcon(Icons.swap_horiz).first);
    expect(_figures(tester), isEmpty);
    expect(says('Taux obtenu'), findsOneWidget);
    // A key begins anew: with the old one, it would show the whole of it.
    await type(tester, '1');
    expect(_figures(tester), {'1\u00a0€'});
    // With it, the rate would tell the other one.
    expect(says('Taux obtenu'), findsNothing);
    expect(says('•••'), findsWidgets);
    // Both are typed now. Only the fee is still a secret.
    await type(tester, '00');
    await tapAndSettle(tester, find.text('Arrivé sur Compte à Tunis'));
    await answer(tester, '330');
    expect(says('Taux obtenu : 1 € = 3,3000 TND'), findsOneWidget);
    expect(says('Coût : 3,530 TND'), findsOneWidget);
    expect(says('Frais : •••'), findsWidgets);
    expect(says('3,00 €'), findsNothing);
  });

  testWidgets('with amounts that are shown, a rate stays while one is typed', (
    tester,
  ) async {
    await showApp(tester, ledger: fillTravels);
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tester.drag(find.text('Libreria'), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byIcon(Icons.swap_horiz).first);
    expect(says('Taux obtenu'), findsOneWidget);
    await type(tester, '1');
    expect(
      _figures(tester).any((one) => RegExp(r'^2\D?001\D').hasMatch(one)),
      isTrue,
    );
    expect(says('Taux obtenu'), findsOneWidget);
    expect(says('Coût : '), findsOneWidget);
  });

  testWidgets('no amount of the bank leaves what was paid abroad hidden', (
    tester,
  ) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillTravels(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, find.byIcon(Icons.receipt_long_outlined));
    await tapAndSettle(tester, find.text('Libreria').first);
    expect(_figures(tester), isEmpty);
    await tapAndSettle(tester, find.text('Débité de Compte courant'));
    await answer(tester, '0');
    expect(says('Estimé à '), findsOneWidget);
    expect(_figures(tester), isEmpty);
  });

  testWidgets('what a rate makes of a typed amount is read', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillTravels(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '100');
    await tapAndSettle(tester, find.text('Virement'));
    await tapAndSettle(tester, find.textContaining('Vers quel compte'));
    await tapAndSettle(tester, find.text('Compte à Tunis').last);
    await tapAndSettle(tester, find.text('Calculer avec un taux'));
    await tester.enterText(find.byType(TextField).last, '3,3');
    await tester.pump();
    await tapAndSettle(tester, find.text('OK'));
    expect(says('330,000 TND'), findsOneWidget);
  });

  testWidgets('equal parts of a typed amount are read', (tester) async {
    await showApp(
      tester,
      ledger: (store) async {
        await fillLedger(store);
        await _hide(store);
      },
    );
    await tapAndSettle(tester, find.byTooltip('Ajouter'));
    await type(tester, '90');
    await tapAndSettle(tester, find.text('Plus'));
    await tapAndSettle(tester, find.text('Répartir'));
    await tapAndSettle(tester, find.byTooltip('Retirer la part 1'));
    expect(says('Reste 90,00 € à répartir'), findsOneWidget);
    await tapAndSettle(tester, find.text('Ajouter une part'));
    await tapAndSettle(tester, find.text('Parts égales'));
    expect(says('45 €'), findsNWidgets(2));
    await tapAndSettle(tester, find.byType(BackButton));
    await type(tester, '1');
    expect(says('Reste 811,00 € à répartir'), findsOneWidget);
    await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
    await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
    expect(says('81,00 € de trop'), findsOneWidget);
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
    // Not one digit of it: the keys begin anew, the one that erases too.
    await tapAndSettle(tester, find.byIcon(Icons.backspace_outlined));
    expect(_figures(tester), {'0\u00a0€'});
    await type(tester, '7');
    expect(_figures(tester), {'7\u00a0€'});
  });
}
