import 'package:engines/engines.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

import '../phone.dart';
import 'screens.dart';

/// Types on the keypad: digits, and "," for the point.
Future<void> type(WidgetTester tester, String amount) async {
  for (final key in amount.split('')) {
    await tester.tap(
      find.descendant(of: find.byType(Keypad), matching: find.text(key)),
    );
    await tester.pump();
  }
}

Future<void> save(WidgetTester tester) =>
    tapAndSettle(tester, find.text('Enregistrer'));

/// The amounts on the screen carry spaces that do not break.
Finder amount(String text) =>
    find.text(text.replaceAll('_', '\u202f').replaceAll(' ', '\u00a0'));

Finder chip(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(RawChip));

Future<List<Entry>> entries(WidgetTester tester, Store store) =>
    readLedger(tester, store.entries.watchLatest(limit: 99).first);

Future<List<Account>> accounts(WidgetTester tester, Store store) async => [
  for (final held in await readLedger(
    tester,
    store.accounts.watchBalances(Day(2026, 12, 22)).first,
  ))
    held.account,
];

/// Goes down a list until [finder] is there, then taps it.
Future<void> findAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .hitTestable()
        .last,
  );
  await tapAndSettle(tester, finder);
}

/// Whatever the spaces: those of an amount do not break.
Finder says(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      (widget.data ?? '')
          .replaceAll(RegExp('[\u00a0\u202f]'), ' ')
          .contains(text),
  description: 'a text that holds "$text"',
);

Future<void> add(WidgetTester tester) =>
    tapAndSettle(tester, find.byTooltip('Ajouter'));

Future<void> pick(WidgetTester tester, String currency) async {
  await tapAndSettle(tester, chip('EUR'));
  await pickInList(tester, currency);
}

/// Searches a currency where one is picked, and takes it.
Future<void> pickInList(WidgetTester tester, String currency) async {
  await tester.enterText(find.byType(TextField).last, currency);
  await tester.pumpAndSettle();
  await tapAndSettle(tester, find.text(currency).last);
}

/// Types in the sheet that asks for one amount.
Future<void> answer(WidgetTester tester, String amount) async {
  for (final key in amount.split('')) {
    await tester.tap(find.text(key).last);
    await tester.pump();
  }
  await tapAndSettle(tester, find.text('OK'));
}

Future<T> newest<T extends Entry>(WidgetTester tester, Store store) async =>
    (await entries(tester, store)).whereType<T>().first;

/// Opens a page of the settings by its picture.
Future<void> openSetting(WidgetTester tester, IconData icon) async {
  await tapAndSettle(tester, find.byIcon(Icons.account_circle_outlined));
  await tapAndSettle(tester, find.byIcon(icon));
}

/// The lines of a tile, its title first, with ordinary spaces.
List<String> linesOf(WidgetTester tester, Finder tile) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: tile, matching: find.byType(Text)),
  ))
    ...?text.data?.replaceAll(RegExp('[\u00a0\u202f]'), ' ').split('\n'),
];

/// Types the PIN of `TestLock`, and says it.
Future<void> tapPin(WidgetTester tester, String action) async {
  for (final digit in ['2', '5', '8', '0']) {
    await tester.tap(
      find.descendant(of: find.byType(DigitPad), matching: find.text(digit)),
    );
    await tester.pump();
  }
  await tester.tap(find.text(action));
  await tester.pump();
}
