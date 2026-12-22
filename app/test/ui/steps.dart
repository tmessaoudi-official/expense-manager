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
