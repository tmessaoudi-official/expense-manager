import 'package:expense_manager/start/start.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../phone.dart';

/// Every screen and sheet there is, and how to reach it from the start. A new
/// screen is added here, and all the checks of the layout then cover it.
typedef ScreenUnderTest = ({
  String name,
  StartView view,
  Future<void> Function(WidgetTester) open,
});

Future<void> _stay(WidgetTester _) async {}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> Function(WidgetTester) _tab(IconData icon) =>
    (tester) => tapAndSettle(tester, find.byIcon(icon));

final List<ScreenUnderTest> screens = [
  (name: 'home', view: StartView.ready, open: _stay),
  (
    name: 'transactions',
    view: StartView.ready,
    open: _tab(Icons.receipt_long_outlined),
  ),
  (name: 'plan', view: StartView.ready, open: _tab(Icons.event_note_outlined)),
  (
    name: 'insights',
    view: StartView.ready,
    open: _tab(Icons.lightbulb_outline),
  ),
  (name: 'add sheet', view: StartView.ready, open: _tab(Icons.add)),
  (
    name: 'settings',
    view: StartView.ready,
    open: _tab(Icons.account_circle_outlined),
  ),
  for (final view in StartView.values)
    if (view != StartView.ready)
      (name: 'start: ${view.name}', view: view, open: _stay),
  (
    name: 'start over',
    view: StartView.keyAbsent,
    open: (tester) => tapAndSettle(tester, find.byType(TextButton)),
  ),
];

/// Opens [screen] on a phone set as asked.
Future<void> showScreen(
  WidgetTester tester,
  ScreenUnderTest screen, {
  TestLanguage language = TestLanguage.french,
  Brightness brightness = Brightness.light,
  Size phone = ordinaryPhone,
  double textScale = 1,
}) async {
  await showApp(
    tester,
    view: screen.view,
    language: language,
    brightness: brightness,
    phone: phone,
    textScale: textScale,
  );
  await screen.open(tester);
}
