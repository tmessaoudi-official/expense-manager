import 'dart:async';
import 'dart:io';

import 'package:engines/engines.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/secure_key_vault.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/card_use.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/accounts/limits_fields.dart';
import 'package:expense_manager/ui/accounts/passed.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/budget/limit_view.dart';
import 'package:expense_manager/ui/categories/merge_limits.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/events/events_screen.dart';
import 'package:expense_manager/ui/foresight/afford_screen.dart';
import 'package:expense_manager/ui/foresight/horizon_chart.dart';
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:expense_manager/ui/foresight/safe_figure.dart';
import 'package:expense_manager/ui/insights/insights_card.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/pin_pad.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/receipts/already_paid.dart';
import 'package:expense_manager/ui/receipts/paper_outline.dart';
import 'package:expense_manager/ui/receipts/receipt_parts.dart';
import 'package:expense_manager/ui/receipts/receipt_photo.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import '../backup/fake_drive.dart';
import '../backup/fake_files.dart';
import '../ledger_fixture.dart';
import '../lock/fake_lock.dart';
import '../moving/former.dart';
import '../phone.dart';
import '../receipts/fake_receipts.dart';
import '../reminders/bills.dart';
import '../reminders/fake_reminders.dart';

/// Every screen and sheet there is, and how to reach it from the start. A new
/// screen is added here, and all the checks of the layout then cover it.
typedef ScreenUnderTest = ({
  String name,
  StartView view,
  Future<void> Function(WidgetTester) open,

  /// The ledger is empty without it.
  Future<void> Function(Store)? ledger,
});

Future<void> _stay(WidgetTester _) async {}

/// Moves the page only when a user would have to: what is in view is tapped
/// where it is, or a line can end up half under the bar.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
  // An icon of its button may say no too, and its middle is the place all the
  // same.
  if (finder.hitTestable().evaluate().isEmpty &&
      tester.getSize(finder).height > 200) {
    // Too tall for the page: its middle is under the bar.
    await tester.tapAt(tester.getTopLeft(finder) + const Offset(40, 24));
  } else {
    await tester.tap(finder);
  }
  await letLedgerWork(tester);
  await tester.pumpAndSettle();
}

Future<void> Function(WidgetTester) _tab(IconData icon) =>
    (tester) => tapAndSettle(tester, find.byIcon(icon));

/// Taps one thing after the other. Icons and invented names are the same in
/// every language. A `(typed: …)` goes in the last field.
Future<void> Function(WidgetTester) _path(List<Object> steps) =>
    (tester) async {
      for (final step in steps) {
        final finder = switch (step) {
          final IconData icon => find.byIcon(icon),
          final Type type => find.byType(type),
          (typed: final String _) => find.byType(TextField),
          (last: final Type type) => find.byType(type).last,
          // A name in French and in English.
          (inSheet: final List<String> names) => find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byWidgetPredicate(
              (widget) => widget is Text && _holds(widget, names),
            ),
          ),
          (named: final List<String> names) => find.byWidgetPredicate(
            (widget) => widget is Text && _holds(widget, names),
          ),
          (reached: final Type type) => find.byType(type),
          (inAppBar: final IconData icon) => find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(icon),
          ),
          (top: final Type type) => find.byType(type),
          (topOf: final List<String> names) =>
            find
                .ancestor(
                  of: find.byWidgetPredicate(
                    (widget) => widget is Text && _holds(widget, names),
                  ),
                  matching: find.byType(ListTile),
                )
                .first,
          (lastText: final String text) => find.text(text).last,
          (series: final String name) => find.widgetWithText(SeriesTile, name),
          (nth: final int nth, of: final Type type) =>
            find.byType(type).at(nth),
          (key: final String key) => find.descendant(
            of: find.byType(Keypad),
            matching: find.byWidgetPredicate(
              // The point is the one of the language.
              (widget) =>
                  widget is Text &&
                  (widget.data == key || key == ',' && widget.data == '.'),
            ),
          ),
          _ => find.text(step as String),
        };
        // A list builds what is near only.
        // An index in an empty list, or its last, throws instead of finding
        // nothing.
        bool isMissing() => switch (step) {
          (nth: final int nth, of: final Type type) =>
            find.byType(type).evaluate().length <= nth,
          (last: final Type type) => find.byType(type).evaluate().isEmpty,
          _ => finder.evaluate().isEmpty,
        };
        for (var tries = 0; tries < 90 && isMissing(); tries++) {
          await tester.drag(
            find
                .byElementPredicate(
                  (element) =>
                      element is StatefulElement &&
                      switch (element.state) {
                        final ScrollableState list =>
                          list.position.maxScrollExtent > 0,
                        _ => false,
                      },
                )
                .hitTestable()
                .last,
            const Offset(0, -120),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
        }
        if (step case (reached: Type _)) {
          expect(finder, findsOneWidget);
        } else if (step case (top: Type _) || (topOf: List<String> _)) {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
        } else if (step case (:final String typed)) {
          await tester.enterText(finder.last, typed);
          await tester.pumpAndSettle();
        } else {
          await tapAndSettle(tester, finder.first);
        }
      }
    };

/// Looks for [text] among the transactions, and for the amounts from 1 on.
Future<void> _search(WidgetTester tester, String text) async {
  await _path([_transactions, Icons.tune, TextField])(tester);
  await tester.enterText(find.byType(TextField).first, '1');
  await tapAndSettle(tester, find.byType(FilledButton));
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 300));
  await letLedgerWork(tester);
  await tester.pumpAndSettle();
}

/// Money that comes back from a shop where something was bought.
Future<void> _typeRefund(WidgetTester tester) async {
  await _path([
    Icons.add,
    (nth: 1, of: ChoiceChip),
    (key: '9'),
    (typed: 'Épicerie Barbès'),
  ])(tester);
  await tester.pump(const Duration(milliseconds: 300));
  await letLedgerWork(tester);
  await tester.pumpAndSettle();
}

/// The same for a dinner that was paid back in part.
Future<void> _searchPaidBack(WidgetTester tester) async {
  await _path([_transactions])(tester);
  await tester.enterText(find.byType(TextField), 'nadia');
  await tester.pump(const Duration(milliseconds: 300));
  await letLedgerWork(tester);
  await tester.pumpAndSettle();
}

/// The form of a purchase at [payee], a name that the ledger does not know.
ScreenUnderTest _newName(
  String name,
  String payee, {
  Future<void> Function(Store) ledger = fillLedger,
  String keys = '9',
}) => (
  name: name,
  view: StartView.ready,
  ledger: ledger,
  open: (tester) async {
    await _path([
      Icons.add,
      for (final key in keys.split('')) (key: key),
      (typed: payee),
    ])(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await letLedgerWork(tester);
    await tester.pumpAndSettle();
  },
);

const ({List<String> named}) _ok = (named: ['OK', 'Done']);
const ({List<String> named}) _amount = (named: ['Montant', 'Amount']);
const _statement = <Object>['Compte courant', Icons.fact_check_outlined];

const _checks = <Object>[_profile, Icons.account_balance_outlined, ChecksTile];

const _count = <Object>['Espèces', Icons.calculate_outlined];

/// An amount typed in the sheet that asks for one.
List<Object> _keys(String amount) => [
  for (final key in amount.split('')) (key: key),
  (last: FilledButton),
];

const IconData _profile = Icons.account_circle_outlined;
const Object _zakat = (named: ['Zakat', 'Zakat']);
const IconData _transactions = Icons.receipt_long_outlined;
const _people = <Object>[
  Icons.bar_chart,
  (named: ['Pour qui', 'For whom']),
];
const _loans = <Object>[
  _profile,
  Icons.account_balance_outlined,
  (named: ['Prêts et emprunts', 'Lent and borrowed']),
];
const Object _events = (named: ['Événements', 'Events']);
const Object _loan = (named: ['Prêt', 'Loan']);
const IconData _plan = Icons.event_note_outlined;
const IconData _advice = Icons.lightbulb_outline;
const ({List<String> named}) _answer = (named: ['Répondre', 'Answer']);
const IconData _bell = Icons.notifications_outlined;

ScreenUnderTest _filled(
  String name,
  List<Object> path, {
  Future<void> Function(Store) ledger = fillLedger,
}) => (name: name, view: StartView.ready, open: _path(path), ledger: ledger);

/// The app with a lock on it, whose PIN is 2580.
ScreenUnderTest _locked(
  String name,
  List<Object> path, {
  bool usesFinger = false,
  bool hasBackup = false,
  int wrong = 0,
}) => _filled(
  name,
  path,
  ledger: (store) async {
    _lock.biometrics.isKnown = usesFinger;
    await _lock.on(
      ledger: fillLedger,
      usesFinger: usesFinger,
      passphrase: hasBackup ? backupWords : null,
    )(store);
    for (var i = 0; i < wrong; i++) {
      _lock.uptime += const Duration(hours: 1);
      await _lock.keeper.tryPin(store, '0000');
    }
  },
);

const _pin = ['2', '5', '8', '0'];
const _wrongPin = ['2', '5', '8', '1'];

/// The lock of the app: closed, forgotten, erased, and its settings.
final List<ScreenUnderTest> _lockScreens = [
  _locked('locked', []),
  _locked('locked, with a finger, some digits', ['2', '5'], usesFinger: true),
  _locked('locked, a wrong PIN', [..._wrongPin, FilledButton]),
  _locked('locked, a long wait', [], usesFinger: true, wrong: 9),
  _locked('forgotten', [(last: TextButton)], usesFinger: true, hasBackup: true),
  _locked('forgotten, a wait', [(last: TextButton)], hasBackup: true, wrong: 5),
  _locked('forgotten, no other way', [(last: TextButton)]),
  _locked('erase the app, a backup', [
    (last: TextButton),
    OutlinedButton,
  ], hasBackup: true),
  _locked('erase the app, no backup', [(last: TextButton), OutlinedButton]),
  for (final (name, path) in <(String, List<Object>)>[
    ('the lock, on', []),
    ('who is there', [OutlinedButton]),
    ('another PIN', [OutlinedButton, ..._pin, FilledButton]),
  ])
    _locked(name, [
      ..._pin,
      FilledButton,
      _profile,
      Icons.lock_outline,
      ...path,
    ]),
  _filled('the lock, off', [_profile, Icons.lock_outline]),
  _filled('a PIN, again', [
    _profile,
    Icons.lock_outline,
    FilledButton,
    ..._pin,
    FilledButton,
  ]),
  _filled('a PIN, two that differ', [
    _profile,
    Icons.lock_outline,
    FilledButton,
    ..._pin,
    FilledButton,
    ..._wrongPin,
    FilledButton,
    (reached: PinPad),
  ]),
  (
    name: 'a backup that came back, no lock',
    view: StartView.ready,
    ledger: null,
    open: (tester) async {
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).last))
          .read(restoreNewsProvider.notifier)
          .tell(const BackupCameBack(12));
      await tester.pumpAndSettle();
    },
  ),
];

/// The screens of a ledger that holds several currencies.
final List<ScreenUnderTest> _currencyScreens = [
  for (final (name, path) in <(String, List<Object>)>[
    ('home, travels', []),
    ('what can be spent, travels', [SafeFigure]),
    ('transactions, travels', [_transactions]),
    ('a purchase abroad', [_transactions, 'Libreria']),
    ('a purchase without a rate', [_transactions, 'Taxi Yoff']),
    ('an exchange', [_transactions, Icons.swap_horiz]),
    ('an exchange, rate', [_transactions, Icons.swap_horiz, TextButton]),
    (
      'accounts, combined',
      [_profile, Icons.account_balance_outlined, SwitchListTile],
    ),
    ('rates', [_profile, Icons.currency_exchange]),
    ('a rate', [_profile, Icons.currency_exchange, Icons.add]),
    for (final typed in ['150', '1,2,3']) ...[
      (
        'a rate, $typed',
        [_profile, Icons.currency_exchange, Icons.add, (typed: typed)],
      ),
      (
        'an exchange, rate of $typed',
        [_transactions, Icons.swap_horiz, TextButton, (typed: typed)],
      ),
    ],
    ('conversions', [_profile, Icons.sync_alt]),
    ('contacts', [_profile, Icons.public]),
  ])
    _filled(name, path, ledger: fillTravels),
];

const IconData _calendar = Icons.calendar_month_outlined;

/// The month as a calendar (`FOR-008`).
final List<ScreenUnderTest> _calendarScreens = [
  for (final (name, path, ledger)
      in <(String, List<Object>, Future<void> Function(Store))>[
        ('calendar', [], fillAhead),
        ('calendar, two currencies', [], fillTravels),
        ('calendar, a day', ['21'], fillLedger),
        ('calendar, today', ['22'], fillSeries),
        ('calendar, a day to come', ['23'], fillSeries),
        ('calendar, a day with nothing', ['2'], fillLedger),
        ('calendar, the next month', [Icons.chevron_right], fillAhead),
        (
          'calendar, known in part',
          [Icons.chevron_right, Icons.chevron_right],
          fillLedger,
        ),
        ('calendar, an empty month', [Icons.chevron_left], fillLedger),
      ])
    _filled(name, [_transactions, _calendar, ...path], ledger: ledger),
];

/// The screens of a ledger with something in it.
final List<ScreenUnderTest> _ledgerScreens = [
  _filled('home, filled', []),
  _filled('transactions, filled', [_transactions]),
  _filled('purchases from nobody', [_transactions], ledger: fillUnnamed),
  _filled('filters', [_transactions, Icons.tune]),
  (
    name: 'transactions, found',
    view: StartView.ready,
    ledger: fillTravels,
    open: (tester) => _search(tester, 'dar'),
  ),
  (
    name: 'transactions, paid back',
    view: StartView.ready,
    ledger: fillPaidBack,
    open: _searchPaidBack,
  ),
  (
    name: 'transactions, nothing found',
    view: StartView.ready,
    ledger: fillLedger,
    open: (tester) => _search(tester, 'introuvable'),
  ),
  _filled('new entry', [Icons.add]),
  _filled('new entry, more', [Icons.add, Icons.expand_more]),
  _newName('a category for a new name', 'Pharmacie du port'),
  _newName('categories that are not sure', 'Boulangerie pharmacie'),
  for (final (name, path) in <(String, List<Object>)>[
    ('transactions to confirm', []),
    ('an entry the app gave a category', [Icons.bakery_dining_outlined]),
    ('to confirm', [Icons.auto_awesome_outlined]),
    (
      'settings, proposals kept',
      [Icons.auto_awesome_outlined, FilledButton, BackButton, _profile],
    ),
    (
      'always this category',
      [Icons.auto_awesome_outlined, TextButton, Icons.home_outlined],
    ),
    (
      'always, said',
      [
        Icons.auto_awesome_outlined,
        TextButton,
        Icons.home_outlined,
        (last: FilledButton),
      ],
    ),
  ])
    _filled(name, [_transactions, ...path], ledger: fillGuesses),
  for (final (name, path) in <(String, List<Object>)>[
    ('transactions, one transfer?', []),
    ('to confirm, one transfer?', [Icons.auto_awesome_outlined]),
    (
      'to confirm, under the pairs',
      // It is only looked for: nothing opens.
      [
        Icons.auto_awesome_outlined,
        (named: ['Chez Nadia']),
      ],
    ),
    (
      'a transfer of two entries',
      [Icons.auto_awesome_outlined, FilledButton, BackButton, Icons.swap_horiz],
    ),
  ])
    _filled(name, [_transactions, ...path], ledger: fillAllToConfirm),
  for (final (name, path) in <(String, List<Object>)>[
    ('the month that runs', []),
    ('a month of saving', [Icons.chevron_left]),
    ('a month with a repair', [Icons.chevron_left, Icons.chevron_left]),
    (
      'a month without the occasional',
      [Icons.chevron_left, Icons.chevron_left, SwitchListTile],
    ),
    ('a month of transfers', [for (var i = 0; i < 4; i++) Icons.chevron_left]),
    ('a month of nothing', [for (var i = 0; i < 5; i++) Icons.chevron_left]),
  ])
    _filled(name, [Icons.bar_chart, ...path], ledger: fillMonths),
  (
    name: 'what went out in a month',
    view: StartView.ready,
    ledger: fillMonths,
    open: (tester) async {
      await _path([Icons.bar_chart, Icons.chevron_left])(tester);
      await tapAndSettle(tester, find.byType(LedgerTile).at(1));
    },
  ),
  _filled('home, months', [], ledger: fillMonths),
  _filled('data health', [_profile, Icons.fact_check_outlined]),
  for (final (name, path) in <(String, List<Object>)>[
    ('settings, something wrong', []),
    ('data health, something wrong', [Icons.error_outline]),
  ])
    _filled(name, [_profile, ...path], ledger: _fillBroken),
  for (final (name, ledger) in [
    ('never made', fillLedger),
    ('an old one', _fillSaved),
    ('something wrong', _fillBroken),
  ])
    _filled('backup, $name', [_profile, Icons.save_outlined], ledger: ledger),
  for (final (name, view) in [
    ('on the first page', StartView.ready),
    ('nothing opens', StartView.failed),
  ])
    (
      name: 'a backup that did not come back, $name',
      view: view,
      ledger: null,
      open: (tester) async {
        ProviderScope.containerOf(tester.element(find.byType(Scaffold).last))
            .read(restoreNewsProvider.notifier)
            .tell(const BackupDidNotComeBack());
        await tester.pumpAndSettle();
      },
    ),
  (
    name: 'a backup that came back, nothing opens',
    view: StartView.failed,
    ledger: null,
    open: (tester) async {
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).last))
          .read(restoreNewsProvider.notifier)
          .tell(const BackupCameBack(12));
      await tester.pumpAndSettle();
    },
  ),
  _filled('a day of the calendar', [Icons.add, Icons.event_outlined]),
  _filled('a day that is typed', [
    Icons.add,
    Icons.event_outlined,
    Icons.edit_outlined,
  ]),
  _filled('first day of the week', [
    _profile,
    Icons.calendar_view_week_outlined,
  ]),
  _filled('settings, an old backup', [_profile], ledger: _fillSaved),
  _filled('settings, never a backup', [_profile], ledger: _fillLastYear),
  _filled(
    'data health, with a backup',
    [_profile, Icons.error_outline],
    ledger: (store) async {
      await _fillSaved(store);
      await breakLedger(
        store,
        'UPDATE transaction_split SET deleted_at = 1 WHERE sort_order = 1',
      );
    },
  ),
  _filled('a new backup', [_profile, Icons.save_outlined, FilledButton]),
  _filled('export', [_profile, Icons.save_outlined, Icons.table_view_outlined]),
  _filled('export, of a category', [
    _profile,
    Icons.save_outlined,
    Icons.table_view_outlined,
    Icons.add,
    (inSheet: ['Alimentation', 'Food']),
  ]),
  for (final (name, words) in [
    ('too short', 'Sfax'),
    ('ending with a space', '1234567890123 '),
    ('ready', backupWords),
    ('at work', backupWords),
    ('not kept', backupWords),
  ])
    (
      name: 'a new backup, $name',
      view: StartView.ready,
      ledger: fillLedger,
      open: (tester) => _seal(tester, words, name),
    ),
  for (final (name, view, ledger, steps) in [
    ('its passphrase', StartView.ready, fillLedger, 0),
    ('a wrong passphrase', StartView.ready, fillLedger, 1),
    ('what is in it', StartView.ready, fillLedger, 2),
    ('the question', StartView.ready, fillLedger, 3),
    ('done', StartView.ready, null, 3),
    ('nothing opens', StartView.doesNotOpen, null, 2),
  ])
    (
      name: 'a backup that comes back, $name',
      view: view,
      ledger: ledger,
      open: (tester) => _restore(tester, steps, hasLedger: ledger != null),
    ),
  for (final (name, ledger, steps)
      in <(String, Future<void> Function(Store), List<Object>)>[
        ('not connected', fillLedger, []),
        ('without a passphrase', _connectDrive, []),
        ('its passphrase', _connectDrive, [FilledButton]),
        ('on', _switchDriveOn, []),
        ('asks for the user', _loseDrive, []),
        ('is full', _fillDrive, []),
        ('another passphrase', _switchDriveOn, [Icons.key_outlined]),
        ('to disconnect', _switchDriveOn, [Icons.link_off]),
        ('nothing there', _connectDrive, [Icons.cloud_outlined]),
        ('the list', _listDrive, [Icons.cloud_outlined]),
        (
          'one to delete',
          _listDrive,
          [Icons.cloud_outlined, Icons.delete_outline],
        ),
      ])
    _filled('Google Drive, $name', [
      _profile,
      Icons.save_outlined,
      Icons.cloud_outlined,
      ...steps,
    ], ledger: ledger),
  _filled('backup, Google Drive on', [
    _profile,
    Icons.save_outlined,
  ], ledger: _switchDriveOn),
  _filled('settings, Google Drive asks for the user', [
    _profile,
  ], ledger: _loseDrive),
  _filled('where a backup is', [_profile, Icons.save_outlined, OutlinedButton]),
  _filled('categories to pick', [Icons.add, Icons.apps]),
  _filled('accounts to pick', [Icons.add, Icons.account_balance_outlined]),
  _filled('tag', [Icons.add, Icons.expand_more, Icons.sell_outlined]),
  _filled('an expense', [_transactions, 'Épicerie Barbès']),
  _filled('a transfer', [_transactions, Icons.swap_horiz]),
  for (final (name, path) in <(String, List<Object>)>[
    ('for whom', [Icons.add, Icons.person_outline]),
    ('names to offer', [Icons.add]),
    ('an expense for someone', [_transactions, 'Chausseur']),
    ('another name', [_transactions, 'Chausseur', Icons.person_outline]),
    ('an expense for two', [_transactions, 'Bazar']),
    ('parts, each for someone', [_transactions, 'Bazar', Icons.call_split]),
    ('what was paid for each', _people),
    ('a name', [..._people, Icons.edit_outlined]),
    ('a name to remove', [..._people, Icons.edit_outlined, (last: TextButton)]),
  ])
    _filled(name, path, ledger: fillPeople),
  for (final (name, path) in <(String, List<Object>)>[
    ('loans', _loans),
    ('loans, those who are even', [..._loans, Icons.expand_more]),
    ('the loans of a person', [..._loans, 'Sami']),
    ('the loans of a person, one to come', [..._loans, 'Inès']),
    ('the loans of a person, before the app', [..._loans, 'Karim']),
    ('loans to settle', [..._loans, 'Léa', Icons.done_all]),
    ('loans that were gifts', [..._loans, 'Sami', Icons.card_giftcard]),
    ('what was owed before', [..._loans, 'Sami', Icons.history]),
    (
      'a loan',
      [
        Icons.add,
        (key: '4'),
        (key: '0'),
        _loan,
        (named: ['À Sami', 'To Sami']),
      ],
    ),
    ('a loan for nobody yet', [Icons.add, _loan]),
    ('a loan that is saved', [_transactions, 'Léa']),
    ('a name that is in a loan', [..._people, Icons.edit_outlined]),
    ('loans in the list', [_transactions]),
  ])
    _filled(name, path, ledger: fillLoans),
  _filled('a purchase that cannot be a loan', [
    _transactions,
    'Chez Nadia',
    _loan,
  ], ledger: fillPaidBack),
  for (final (name, path) in <(String, List<Object>)>[
    ('entries of another app', [_transactions]),
    ('an entry of another app', [_transactions, 'JARDINERIE']),
    (
      'a correction of another app',
      [
        _transactions,
        const (named: ['Non expliqué', 'Not explained']),
      ],
    ),
    (
      'what is not explained in a month',
      [
        Icons.bar_chart,
        const (named: ['Non expliqué', 'Not explained']),
      ],
    ),
  ])
    _filled(name, path, ledger: fillMoved),
  _filled('no loan', _loans),
  for (final (name, path) in <(String, List<Object>)>[
    ('events', [_plan, _events]),
    ('an event that goes on', [_plan, _events, 'Tunis en famille']),
    ('an event above its plan', [_plan, _events, 'Déménagement']),
    ('an event to come', [_plan, _events, 'Mariage de Leïla']),
    ('a new event', [_plan, _events, Icons.add]),
    (
      'an event to change',
      [_plan, _events, 'Tunis en famille', Icons.edit_outlined],
    ),
    (
      'expenses for an event',
      [_plan, _events, 'Tunis en famille', Icons.playlist_add],
    ),
    ('home, an event that goes on', []),
    ('an expense in an event', [_transactions, 'Hôtel Carthage']),
    (
      'events to pick',
      [_transactions, 'Épicerie Barbès', Icons.luggage_outlined],
    ),
    ('a new expense in an event', [Icons.add, (key: '9')]),
    ('events in the list', [_transactions]),
  ])
    _filled(name, path, ledger: fillEvents),
  _filled('no event', [_plan, _events]),
  _filled('insights, a stay', [_advice], ledger: fillStay),
  _filled('a first name', [Icons.add, Icons.person_outline]),
  _filled('what was paid for each, no name', _people),
  _filled('money to get back', [_transactions, 'Chez Nadia'], ledger: fillLent),
  _filled('money that came in', [
    _transactions,
    'Chez Nadia',
    Icons.hourglass_empty,
  ], ledger: fillLent),
  _filled('a purchase paid back', [
    _transactions,
    'Chez Nadia',
    Icons.hourglass_empty,
    (last: EntryTile),
  ], ledger: fillLent),
  _filled('a purchase paid back in part', [
    _transactions,
    'Chez Nadia',
  ], ledger: fillPaidBack),
  _filled('an income that pays back a part', [
    _transactions,
    'Samir',
  ], ledger: fillPaidBack),
  _filled('an income that could pay back', [
    Icons.add,
    (nth: 1, of: ChoiceChip),
    (key: '4'),
    (key: '5'),
  ], ledger: fillLent),
  (
    name: 'money back from a shop',
    view: StartView.ready,
    ledger: fillLedger,
    open: _typeRefund,
  ),
  _filled('an income that pays back', [
    Icons.add,
    (nth: 1, of: ChoiceChip),
    (key: '4'),
    (key: '5'),
    Checkbox,
  ], ledger: fillLent),
  _filled('a divided expense', [_transactions, 'Le Marché du coin']),
  _filled('parts', [_transactions, 'Le Marché du coin', Icons.call_split]),
  _filled('accounts', [_profile, Icons.account_balance_outlined]),
  _filled('an account', [Icons.account_balance_outlined]),
  _filled('a statement', _statement),
  _filled('a statement of nobody', [
    'Compte à Tunis',
    Icons.fact_check_outlined,
  ], ledger: fillUnnamed),
  _filled('a statement that agrees', [
    ..._statement,
    Icons.chevron_right,
    ..._keys('3937,75'),
  ]),
  _filled('a statement that differs', [
    ..._statement,
    Icons.chevron_right,
    ..._keys('3969,90'),
  ]),
  _filled('an account with a statement', [
    ..._statement,
    Icons.chevron_right,
    ..._keys('3937,75'),
    FilledButton,
  ]),
  _filled('an expense on a statement', [
    ..._statement,
    Icons.chevron_right,
    ..._keys('3937,75'),
    FilledButton,
    'Épicerie Barbès',
    FilledButton,
  ]),
  _filled('a difference that nobody can explain', [
    ..._statement,
    Icons.chevron_right,
    ..._keys('3925,75'),
    (last: TextButton),
  ]),
  _filled('an entry that the statement held', [
    ..._statement,
    Icons.chevron_right,
    ..._keys('3925,75'),
    (last: TextButton),
    (last: FilledButton),
    BackButton,
    Icons.add,
    (key: '5'),
    FilledButton,
  ]),
  _filled('home, accounts to check', [(top: ChecksCard)], ledger: fillChecks),
  for (final (name, path) in <(String, List<Object>)>[
    ('accounts to check', []),
    ('accounts to check, put off', [OutlinedButton]),
    ('the check of a bank', ['Banque']),
    ('the check of a wallet', ['Poche']),
    ('the check of a card', ['Carte du midi']),
    ('the check of a wallet below zero', ['Tirelire']),
    ('the check of a bank, done', ['Banque', Icons.check]),
  ])
    _filled(name, [..._checks, ...path], ledger: fillChecks),
  _filled('no account to check', _checks),
  _filled('the check of a bank, amounts to check', [
    ..._checks,
    'Banque',
  ], ledger: fillToCheck),
  _filled('a count', _count),
  _filled('a count that agrees', [
    ..._count,
    Icons.chevron_right,
    ..._keys('157,5'),
  ]),
  _filled('a count that differs', [
    ..._count,
    Icons.chevron_right,
    ..._keys('150'),
  ]),
  _filled('a count of a purse nobody opened', [
    'Tirelire',
    Icons.calculate_outlined,
    Icons.chevron_right,
    ..._keys('40'),
  ], ledger: fillPurse),
  _filled('an account that was counted', [
    ..._count,
    Icons.chevron_right,
    ..._keys('150'),
    FilledButton,
  ]),
  _filled('an entry of a day that was counted', [
    ..._count,
    Icons.chevron_right,
    ..._keys('150'),
    FilledButton,
    BackButton,
    Icons.add,
    (key: '2'),
    'Compte courant',
    (lastText: 'Espèces'),
    FilledButton,
  ]),
  _filled('new account', [_profile, Icons.account_balance_outlined, Icons.add]),
  _filled('new account, currency', [
    _profile,
    Icons.account_balance_outlined,
    Icons.add,
    Icons.chevron_right,
  ]),
  _filled('an account changed', ['Compte à Tunis', Icons.edit_outlined]),
  _filled('accounts of a family', [
    _profile,
    Icons.account_balance_outlined,
  ], ledger: fillOwned),
  _filled('an account of someone else', [
    _profile,
    Icons.account_balance_outlined,
    'Compte courant · Femme',
    Icons.edit_outlined,
  ], ledger: fillOwned),
  _filled('an account with limits', [
    'Carte resto',
    Icons.edit_outlined,
    (top: LimitsFields),
  ], ledger: fillMealCard),
  for (final (name, ledger, last) in [
    ('a purchase for two accounts', fillMealCard, const <Object>[]),
    (
      'a purchase for two accounts, the rest',
      fillMealCard,
      const [
        (named: ['Payé par deux comptes', 'Paid by two accounts']),
      ],
    ),
    ('a purchase beyond a limit', fillMealCardStopped, const <Object>[]),
    (
      'a purchase beyond a limit, asked',
      fillMealCardStopped,
      const [
        (named: ['Enregistrer', 'Save']),
      ],
    ),
  ])
    _filled(name, [
      Icons.add,
      Icons.account_balance_outlined,
      const (inSheet: ['Carte resto']),
      const (key: '3'),
      const (key: '2'),
      ...last,
    ], ledger: ledger),
  _filled(
    'a purchase above what the card holds',
    [
      Icons.add,
      Icons.account_balance_outlined,
      const (inSheet: ['Carte resto']),
      const (key: '2'),
      const (key: '0'),
    ],
    ledger: (store) =>
        fillMealCard(store, beyond: BeyondLimit.stop, spent: 0, held: 1200),
  ),
  _filled('accounts, a card to use', [
    _profile,
    Icons.account_balance_outlined,
  ], ledger: fillCards),
  _filled('an account whose card is to be used', [
    _profile,
    Icons.account_balance_outlined,
    'Banque en ligne',
  ], ledger: fillCards),
  _filled('an account whose card was used', [
    _profile,
    Icons.account_balance_outlined,
    'Banque en ligne',
  ], ledger: (store) => fillCards(store, isDone: true)),
  _filled('an account whose card is to be used, its form', [
    _profile,
    Icons.account_balance_outlined,
    'Banque en ligne',
    Icons.edit_outlined,
    (top: CardUseFields),
  ], ledger: fillCards),
  _filled('an expense of which nobody told the card', [
    _transactions,
    'Monoprix',
  ], ledger: fillCards),
  for (final (name, last) in [
    (
      'a purchase by card',
      const <Object>[
        Icons.account_balance_outlined,
        (inSheet: ['Banque en ligne']),
      ],
    ),
    (
      'which card',
      const <Object>[
        (named: ['Quelle carte\u00a0?', 'Which card?']),
      ],
    ),
  ])
    _filled(name, [
      Icons.add,
      const (key: '1'),
      const (key: '2'),
      ...last,
    ], ledger: fillCards),
  _filled('entries, some to review', [_transactions], ledger: fillToReview),
  _filled('entries to review', [
    _transactions,
    const (named: ['2 opérations à revoir', '2 transactions to review']),
  ], ledger: fillToReview),
  _filled('accounts, one with limits', [
    _profile,
    Icons.account_balance_outlined,
  ], ledger: fillMealCard),
  _filled('a purchase that two accounts paid', [
    Icons.receipt_long_outlined,
    'Chez Zoubida',
  ], ledger: fillCovered),
  _filled('an account that paid a part', ['Carte resto'], ledger: fillCovered),
  _filled('accounts, one for one shop', [
    _profile,
    Icons.account_balance_outlined,
  ], ledger: fillGiftCard),
  _filled('an account for one shop', [
    _profile,
    Icons.account_balance_outlined,
    'Amazon',
  ], ledger: fillGiftCard),
  _filled('an account for one shop, its form', [
    _profile,
    Icons.account_balance_outlined,
    'Amazon',
    Icons.edit_outlined,
    (top: LimitsFields),
  ], ledger: fillGiftCard),
  for (final (name, ledger) in [
    ('money that nobody used in time', fillGiftCard),
    ('money that nobody used in time, with a rule', fillPassed),
    ('money that was kept once already', fillKeptOnce),
  ])
    _filled(name, [PassedTile], ledger: ledger),
  _filled('a part of it was kept', [
    PassedTile,
    (named: ['Une partie seulement a été gardée', 'Only a part was kept']),
  ], ledger: fillPassed),
  _filled('an account whose money ends', [
    _profile,
    Icons.account_balance_outlined,
    'Carte resto',
  ], ledger: fillKept),
  for (final (name, more) in <(String, List<Object>)>[
    ('the rule of what arrives', []),
    (
      'the rule of what arrives, each year',
      [
        (named: ['Un jour de l’année', 'A day of the year']),
      ],
    ),
    (
      'the rule of what arrives, a time after',
      [
        (named: ['Une durée après l’arrivée', 'Some time after it arrives']),
      ],
    ),
    (
      'the rule of what arrives, what is there',
      [
        (named: ['Une durée après l’arrivée', 'Some time after it arrives']),
        (named: ['Choisir', 'Choose']),
        (named: ['Enregistrer', 'Save']),
      ],
    ),
  ])
    _filled(name, [
      _profile,
      Icons.account_balance_outlined,
      'Carte resto',
      Icons.edit_outlined,
      (named: ['Date limite de ce qui arrive', 'Last day for what arrives']),
      ...more,
    ], ledger: fillPassed),
  _filled('a gift card to buy', [
    Icons.add,
    (named: ['Virement', 'Transfer']),
    (named: ['Vers quel compte\u202f?', 'To which account?']),
    (inSheet: ['Amazon']),
    (key: '3'),
    (key: '8'),
  ], ledger: fillGiftCard),
  _filled('categories', [_profile, Icons.category_outlined]),
  _filled('a group', [_profile, Icons.category_outlined, Icons.restaurant]),
  _filled('a category', [
    _profile,
    Icons.category_outlined,
    Icons.restaurant,
    Icons.edit_outlined,
  ]),
  for (final (name, more) in <(String, List<Object>)>[
    ('two limits to join', []),
    ('two limits to join, another amount', [(nth: 2, of: ListTile)]),
  ])
    _filled(name, [
      _profile,
      Icons.category_outlined,
      Icons.restaurant,
      Icons.local_cafe_outlined,
      TextButton,
      (inSheet: ['Courses', 'Groceries']),
      (reached: MergeLimitsForm),
      ...more,
    ], ledger: fillBudget),
  _filled('payees', [_profile, Icons.storefront_outlined]),
  _filled('a payee', [_profile, Icons.storefront_outlined, 'Dar El Marsa']),
  _filled('home, with limits', [], ledger: fillBudget),
  _filled('new entry, within a limit', [
    Icons.add,
    (key: '1'),
    Icons.local_cafe_outlined,
  ], ledger: fillBudget),
  _filled('new entry, over a limit', [
    Icons.add,
    (key: '1'),
    (key: '0'),
    Icons.local_cafe_outlined,
  ], ledger: fillBudget),
  _filled('a limit that was just crossed', [
    Icons.add,
    (key: '1'),
    (key: '0'),
    Icons.local_cafe_outlined,
    (last: FilledButton),
  ], ledger: fillBudget),
  _filled('plan, with limits', [_plan], ledger: fillBudget),
  for (final (name, path) in <(String, List<Object>)>[
    ('home, with insights', []),
    ('insights, some', [_advice]),
    ('insights, what they rest on', ['Marché des Capucins']),
    ('insights, what is pointed out', [_advice, Icons.tune]),
  ])
    _filled(name, path, ledger: fillInsights),
  _filled('insights, none', [_advice]),
  for (final (name, path) in <(String, List<Object>)>[
    ('insights, what is missing', [_advice]),
    (
      'insights, conversions',
      [
        _advice,
        (named: ['Voir les conversions', 'See the conversions']),
      ],
    ),
    (
      'insights, without a category',
      [
        _advice,
        (named: ['Voir les opérations', 'See the transactions']),
      ],
    ),
  ])
    _filled(name, path, ledger: fillMissing),
  for (final (name, path) in <(String, List<Object>)>[
    ('home, with suggestions', [(top: InsightsCard)]),
    ('suggestions', [_advice]),
    ('a suggestion, its menu', [_advice, Icons.more_vert]),
    (
      'a suggestion, why',
      [
        _advice,
        Icons.more_vert,
        (named: ['Pourquoi cette suggestion\u00a0?', 'Why this suggestion?']),
      ],
    ),
  ])
    _filled(name, path, ledger: fillSuggestions),
  _filled('insights, a kind on pause', [
    _advice,
    Icons.tune,
  ], ledger: fillPaused),
  _filled('suggestions, the charge of a year', [_advice], ledger: fillYearly),
  _filled('something set aside', [
    _advice,
    (last: FilledButton),
  ], ledger: fillYearly),
  _filled('insights, charged again', [_advice], ledger: fillSavings),
  _filled('what came of it', [
    _advice,
    Icons.fact_check_outlined,
  ], ledger: fillSavings),
  _filled('what came of it, nothing', [_advice, Icons.fact_check_outlined]),
  _newName(
    'new entry, much more than usual',
    'Marché des Capucins',
    ledger: fillInsights,
    keys: '300',
  ),
  for (final (name, path) in <(String, List<Object>)>[
    ('home, with bills', []),
    ('reminders', [_profile, _bell]),
    ('reminders, their hour', [_profile, _bell, Icons.schedule]),
    ('home, bills, due soon', [Icons.event_outlined]),
    ('what can be spent', [SafeFigure]),
    ('what can be spent, a reserve', [SafeFigure, Icons.savings_outlined]),
    ('the days ahead, bills', [HorizonGlance]),
    ('insights, bills', [_advice]),
    (
      'insights, bills, subscriptions',
      [_advice, Icons.event_repeat_outlined, (last: TextButton)],
    ),
  ])
    _filled(name, path, ledger: fillSeries),
  for (final (name, path) in <(String, List<Object>)>[
    ('home, the days ahead', []),
    ('the days ahead', [HorizonGlance]),
    ('the days ahead, one of them', [HorizonGlance, HorizonChart]),
  ])
    _filled(name, path, ledger: fillAhead),
  _filled('home, a bill that waits', [], ledger: fillLate),
  for (final (name, payee) in [
    ('the prices of a bill that varies', 'Énergie'),
    ('the prices of a bill', 'Fibre'),
  ])
    _filled(name, [_plan, (series: payee)], ledger: fillPrices),
  _filled('a bill that was written down late', [
    _plan,
    (series: 'Volta'),
  ], ledger: fillLateBill),
  for (final (name, held) in [
    ('home, out of the reserve', 80000),
    ('home, more than the reserve', 5000),
  ])
    _filled(
      name,
      [],
      ledger: (store) async {
        await (held > 50000 ? fillAhead(store) : fillShort(store));
        await store.foresight.keepAside(
          Money(held, Currency.of('EUR')),
          testChange(),
        );
      },
    ),
  _filled('what can be spent, two incomes', [
    SafeFigure,
  ], ledger: fillTwoIncomes),
  _filled('what can be spent, a day', [
    SafeFigure,
    (named: ['À répartir sur 40 jours', 'To divide over 40 days']),
  ], ledger: fillSeries),
  for (final (name, path) in <(String, List<Object>)>[
    ('a month and a year to come', []),
    (
      'the year at the usual pace',
      [
        (
          named: [
            'Résultat de 2026 au rythme habituel',
            'Result of 2026 at the usual pace',
          ],
        ),
      ],
    ),
    (
      'the year if the limits are kept',
      [
        (
          named: [
            'Résultat de 2026 si les limites sont tenues',
            'Result of 2026 if the limits are kept',
          ],
        ),
      ],
    ),
  ])
    _filled(name, [Icons.bar_chart, ...path], ledger: fillYear),
  _filled('a year that is not estimated', [Icons.bar_chart], ledger: fillAhead),
  for (final (name, path) in <(String, List<Object>)>[
    ('a purchase to try', []),
    ('a purchase to try, the amount', [_amount, '1']),
    ('a purchase that was tried', [_amount, '1', '2', '0', _ok]),
    (
      'a purchase that was tried, one day',
      [_amount, '1', '2', '0', _ok, HorizonChart],
    ),
  ])
    _filled(name, [SafeFigure, AffordTile, ...path], ledger: fillAhead),
  _filled('a purchase that cannot be paid', [
    SafeFigure,
    AffordTile,
    _amount,
    '9',
    '0',
    _ok,
  ], ledger: fillShort),
  _filled('a purchase that the least of a salary does not cover', [
    SafeFigure,
    AffordTile,
    _amount,
    ...['2', '8', '0', '0'],
    _ok,
  ], ledger: fillUnsure),
  _filled('a purchase without any rate', [
    SafeFigure,
    AffordTile,
    _amount,
    ...['1', '2', '0'],
    _ok,
    (named: ['Devise', 'Currency']),
    (typed: 'GBP'),
    (lastText: 'GBP'),
  ], ledger: fillAhead),
  _filled('a purchase to plan', [
    SafeFigure,
    AffordTile,
    _amount,
    '1',
    '2',
    '0',
    _ok,
    (named: ['Prévoir cet achat', 'Plan this purchase']),
  ], ledger: fillAhead),
  for (final (name, path) in <(String, List<Object>)>[
    ('home, money will be missing', []),
    (
      'money will be missing',
      [
        (named: ['Voir quoi faire', 'See what to do']),
      ],
    ),
    ('the days ahead, money will be missing', [HorizonGlance]),
    ('reminders, money will be missing', [_profile, _bell]),
  ])
    _filled(name, path, ledger: fillShort),
  for (final (name, path) in <(String, List<Object>)>[
    ('what is upcoming', []),
    ('what comes back', [(series: 'Salle Vauban'), BackButton]),
    ('a date that is open', ['Mobile Nord']),
    ('a date paid on which day', ['Mobile Nord', Icons.check]),
    ('a date and its payments', ['Mobile Nord', Icons.link]),
    ('a bill', [(series: 'Loyer')]),
    ('a date that is paid', [(series: 'Loyer'), (nth: 1, of: DateTile)]),
    ('a price that rose', [(series: 'Ciné+')]),
    ('how to cancel', [(series: 'Ciné+'), Icons.edit_note]),
    ('a trial', [(series: 'Dessins en ligne')]),
    ('a price that is not watched', [(series: 'Nuage')]),
    ('a bill that is over', [(series: 'Salle Vauban')]),
    ('a bill changed', [(series: 'Loyer'), Icons.edit_outlined]),
    ('a trial changed', [(series: 'Dessins en ligne'), Icons.edit_outlined]),
  ])
    _filled(name, [_plan, ...path], ledger: fillSeries),
  for (final (name, path) in <(String, List<Object>)>[
    ('home, amounts to check', []),
    ('an amount to check', [(lastText: 'Employeur')]),
    ('a bill to check', [(lastText: 'Énergie')]),
    (
      'an amount to check, typed',
      [(lastText: 'Employeur'), Icons.edit_outlined],
    ),
    ('accounts, amounts to check', [_profile, Icons.account_balance_outlined]),
    (
      'an account, amounts to check',
      [_profile, Icons.account_balance_outlined, 'Banque'],
    ),
    ('what can be spent, amounts to check', [SafeFigure]),
    (
      'what is upcoming, amounts to check',
      // What the edge cuts in two shows too little to judge its contrast.
      [_plan, (top: EventsTile)],
    ),
    (
      'a salary that changes',
      [_plan, (series: 'Employeur'), Icons.edit_outlined],
    ),
  ])
    _filled(name, path, ledger: fillToCheck),
  _filled('an amount to check, maybe an entry', [
    (lastText: 'Employeur'),
  ], ledger: fillMaybeIt),
  _filled('a usual amount to look at again', [
    _plan,
    (series: 'Bureau'),
  ], ledger: fillUsual),
  _filled('suggestions, a usual amount', [_advice], ledger: fillUsual),
  for (final (name, path) in <(String, List<Object>)>[
    ('insights, with the weekly review', [_advice]),
    ('the weekly review', [_advice, _answer]),
    (
      'the weekly review, how many times',
      [
        _advice,
        _answer,
        (named: ['Un nombre de fois', 'A number of times']),
      ],
    ),
  ])
    _filled(name, path, ledger: fillReview),
  _filled('suggestions, a subscription that is not used', [
    _advice,
  ], ledger: fillUnused),
  _filled('a new bill', [_plan, FilledButton]),
  for (final (name, ledger) in [
    ('reminders, the next ones', fillSeries),
    ('reminders, a limit', _remindOfLimits),
  ])
    (
      name: name,
      view: StartView.ready,
      ledger: ledger,
      open: (tester) async {
        await _path([_profile, _bell])(tester);
        await tester.fling(find.byType(ListView), const Offset(0, -9000), 9000);
        await tester.pumpAndSettle();
      },
    ),
  for (final (name, path, ledger)
      in <(String, List<Object>, Future<void> Function(Store))>[
        ('reminders, none', [_profile, _bell], fillLedger),
        ('reminders, refused', [_profile, _bell], _refuseReminders),
        ('reminders, late', [_profile, _bell], _delayReminders),
        ('reminders, chosen', [_profile, _bell], _chooseReminders),
        ('home, reminders missed', [], _missReminders),
        ('home, more reminders missed', [(last: TextButton)], _missReminders),
        ('what comes back, reminders refused', [_plan], _refuseReminders),
        (
          'why the phone asks for reminders',
          [
            _plan,
            (series: 'Loyer'),
            Icons.edit_outlined,
            (named: ['7 jours avant', '7 days before']),
            (last: FilledButton),
          ],
          _refuseReminders,
        ),
      ])
    _filled(name, path, ledger: ledger),
  _filled('a new bill, more', [_plan, FilledButton, Icons.expand_more]),
  _filled('a bill from a purchase', [
    _transactions,
    'Épicerie Barbès',
    Icons.event_repeat_outlined,
  ]),
  _filled('no limit yet', [_plan, Icons.speed]),
  for (final (name, path) in <(String, List<Object>)>[
    ('the budget', []),
    ('the budget without the occasional', [SwitchListTile]),
    ('the budget in one currency', [(last: SwitchListTile)]),
    (
      'a rate for the budget',
      [(last: SwitchListTile), (nth: 0, of: TextButton)],
    ),
    ('the budget of a month that is over', [Icons.chevron_left]),
    ('the periods before', [Icons.history]),
    ('a limit that is exceeded', [(nth: 0, of: LimitView)]),
    ('a limit changed', [(nth: 0, of: LimitView), Icons.edit_outlined]),
    (
      'a limit changed, more',
      [(nth: 0, of: LimitView), Icons.edit_outlined, Icons.expand_more],
    ),
    ('new limit', [Icons.add]),
    ('other periods', [Icons.date_range, (nth: 1, of: ChoiceChip)]),
  ])
    _filled(name, [_plan, Icons.speed, ...path], ledger: fillBudget),
  for (final (name, path) in <(String, List<Object>)>[
    ('the budget, with weeks to come', []),
    ('weeks to come', [Icons.date_range]),
    ('weeks to come, taken back', [Icons.date_range, TextButton]),
  ])
    _filled(name, [_plan, Icons.speed, ...path], ledger: fillWeeksToCome),
  _filled('new limit, by the week', [
    _plan,
    Icons.speed,
    Icons.add,
    ChoiceChip,
  ], ledger: fillWeeks),
  _filled('periods', [_plan, Icons.speed, Icons.date_range]),
  _filled('periods, no payday', [
    _plan,
    Icons.speed,
    Icons.date_range,
    (last: ChoiceChip),
  ]),
  _filled('periods, a payday', [
    _plan,
    Icons.speed,
    Icons.date_range,
    (last: ChoiceChip),
  ], ledger: fillSeries),
  _filled('periods, the payday there is', [
    _plan,
    Icons.speed,
    Icons.date_range,
  ], ledger: fillPaydays),
  _filled('the income of the budget changed', [
    _plan,
    (series: 'Atelier Moreau'),
    Icons.edit_outlined,
    (named: ['Une semaine sur deux', 'Every two weeks']),
  ], ledger: fillPaydays),
  _filled('periods, first day', [
    _plan,
    Icons.speed,
    Icons.date_range,
    Icons.chevron_right,
  ]),
];

/// From a photo to a page of the receipts, in the form of a new entry.
ScreenUnderTest _photographed(
  String name,
  Finder page, {
  List<String>? lines = someReceipt,
  bool isPaperFound = true,
  bool isOfPdf = false,
  bool isPdfLocked = false,
  Future<void> Function(Store) ledger = fillLedger,
  List<Object> then = const [],
}) => (
  name: 'receipt: $name',
  view: StartView.ready,
  ledger: ledger,
  open: (tester) async {
    _receipts
      ..lines = lines
      ..photo = isOfPdf ? somePdfFile : somePhoto
      ..isPdfLocked = isPdfLocked
      ..isPaperFound = isPaperFound;
    await _path([Icons.add, (inAppBar: Icons.photo_camera_outlined)])(tester);
    final way = find.byIcon(
      isOfPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
    );
    await tester.ensureVisible(way);
    await tester.pumpAndSettle();
    await tester.tap(way);
    await tester.pump();
    await waitFor(tester, page, isOnce: false);
    await tester.pumpAndSettle();
    await _path(then)(tester);
  },
);

const ({List<String> named}) _lines = (
  named: ['3 lignes lues', '3 lines read'],
);

const ({List<String> named}) _toShare = (
  named: ['Partager pour vérifier', 'Share to have it checked'],
);

final List<ScreenUnderTest> _receiptScreens = [
  _filled('receipt: where from', [
    Icons.add,
    (inAppBar: Icons.photo_camera_outlined),
  ]),
  _photographed(
    'where the paper is',
    find.byType(PaperOutline),
    isPaperFound: false,
  ),
  _photographed('read', find.byType(ReceiptTop), then: [_lines]),
  _photographed(
    'read, some lines ticked',
    find.byType(ReceiptTop),
    then: [_lines, 'VIN ROUGE'],
  ),
  _photographed(
    'read, with weights',
    find.byType(ReceiptTop),
    lines: someReceiptOfWeights,
    then: [_lines],
  ),
  _photographed(
    'a line to put right',
    find.byType(ReceiptTop),
    then: [_lines, Icons.edit_outlined],
  ),
  _photographed('to share', find.byType(ReceiptTop), then: [_toShare]),
  _photographed(
    'read, with discounts',
    find.byType(ReceiptTop),
    lines: someReceiptOfDiscounts,
    then: [
      (named: ['4 lignes lues', '4 lines read']),
      'VIN ROUGE',
    ],
  ),
  _photographed(
    'two ways to pay',
    find.byType(ReceiptTop),
    lines: someReceiptOfTwo,
    ledger: fillMealCard,
  ),
  _photographed(
    'two cards of one name, and no day',
    find.byType(ReceiptTop),
    lines: [
      for (final (at, line) in someReceiptOfTwo.indexed)
        if (at == 6) 'CB 8,00' else if (at != 1) line,
    ],
    ledger: fillMealCard,
    then: [
      (named: ['Courses', 'Groceries']),
    ],
  ),
  _photographed(
    'read, without its shop',
    find.byType(ReceiptTop),
    lines: [...someReceipt.skip(1)],
  ),
  _photographed('not read', find.byType(ReceiptTop), lines: null),
  _photographed(
    'there already',
    find.byType(AlreadyPaid),
    ledger: fillReceiptPaid,
  ),
  _photographed('its photo', find.byType(ReceiptTop), then: [ReceiptStrip]),
  _photographed('of a PDF', find.byType(ReceiptTop), isOfPdf: true),
  _photographed(
    'the pages of its PDF',
    find.byType(ReceiptTop),
    isOfPdf: true,
    then: [ReceiptStrip],
  ),
  _photographed(
    'a PDF that asks for a password',
    find.byType(Message),
    isOfPdf: true,
    isPdfLocked: true,
  ),
  _filled('receipt: of an entry', [
    _transactions,
    'Chez Lea',
    (named: ['Ticket', 'Receipt']),
  ], ledger: (store) => _receipts.fillKept(store)),
  _filled('receipt: of an entry, a line', [
    _transactions,
    'Chez Lea',
    (named: ['Ticket', 'Receipt']),
    'PAIN',
  ], ledger: (store) => _receipts.fillKept(store)),
];

const _moving = <Object>[_profile, Icons.move_to_inbox_outlined];

/// The file of the other app is read, and the two ways in are there.
const _movingDoors = <Object>[..._moving, FilledButton];

/// The whole history: the lists that are put right first.
const _movingLists = <Object>[
  ..._movingDoors,
  (named: ['Mon historique', 'My history']),
];

/// Then the rest of it.
const _movingRest = <Object>[..._movingLists, (last: FilledButton)];

const _movingClean = <Object>[
  ..._movingDoors,
  (named: ['Nouveau départ', 'Clean start']),
];

/// The last page before it is written.
const _movingCheck = <Object>[..._movingRest, (last: FilledButton)];

Object _part(String french, String english) => (named: [french, english]);

/// A whole history that comes from another app (`SCR-012`).
final List<ScreenUnderTest> _movingScreens = [
  (
    name: 'moving, no account yet',
    view: StartView.ready,
    open: _path(_moving),
    ledger: null,
  ),
  (
    name: 'moving, a file that is not one',
    view: StartView.ready,
    ledger: fillLedger,
    open: (tester) async {
      _former.refuses = const MovingFileRefused(.broken);
      await _path(_movingDoors)(tester);
    },
  ),
  for (final (name, path) in <(String, List<Object>)>[
    ('where the file is', _moving),
    ('its two ways in', _movingDoors),
    ('its parts', _movingLists),
    ('its second step', _movingRest),
    ('accounts', [..._movingLists, _part('Comptes', 'Accounts')]),
    (
      'accounts, some chosen',
      [
        ..._movingLists,
        _part('Comptes', 'Accounts'),
        Icons.checklist,
        'Poche',
        'Ancien livret',
      ],
    ),
    (
      'accounts that cannot be one',
      [
        ..._movingLists,
        _part('Comptes', 'Accounts'),
        Icons.checklist,
        'Poche',
        'Caisse de Tunis',
      ],
    ),
    (
      'one name for two accounts',
      [
        ..._movingLists,
        _part('Comptes', 'Accounts'),
        Icons.checklist,
        'Poche',
        'Ancien livret',
        _part('Réunir', 'Make one'),
      ],
    ),
    ('an account', [..._movingLists, _part('Comptes', 'Accounts'), 'Poche']),
    ('categories', [..._movingLists, _part('Catégories', 'Categories')]),
    (
      'a category',
      [..._movingLists, _part('Catégories', 'Categories'), 'Potager'],
    ),
    (
      'where a text goes',
      [
        ..._movingLists,
        _part('Catégories', 'Categories'),
        'Potager',
        'graines',
      ],
    ),
    ('people', [..._movingLists, _part('Personnes', 'People')]),
    ('a person', [..._movingLists, _part('Personnes', 'People'), 'Omar']),
    ('gifts', [..._movingRest, _part('Cadeaux', 'Gifts')]),
    ('events', [..._movingRest, _part('Événements', 'Events')]),
    (
      'events, one chosen',
      [
        ..._movingRest,
        _part('Événements', 'Events'),
        Icons.checklist,
        'Voyage Lisbonne',
      ],
    ),
    (
      'doubles',
      [..._movingRest, _part('Doublons possibles', 'Possible doubles')],
    ),
    (
      'what comes again',
      [..._movingRest, _part('Ce qui revient', 'What comes back')],
    ),
    (
      'what comes again, one that cannot',
      [
        ..._movingRest,
        _part('Ce qui revient', 'What comes back'),
        Icons.checklist,
        'Musique',
      ],
    ),
    ('habits', [..._movingRest, _part('Vos habitudes', 'Your habits')]),
    (
      'what stays out',
      [..._movingRest, _part('Ce qui reste dehors', 'What stays out')],
    ),
    ('before it is written', _movingCheck),
    ('what an account holds', [..._movingCheck, 'Poche']),
    ('a clean start', _movingClean),
    (
      'a clean start, accounts',
      [..._movingClean, _part('Comptes', 'Accounts')],
    ),
    ('a clean start, people', [..._movingClean, _part('Personnes', 'People')]),
    ('a clean start, gifts', [..._movingClean, _part('Cadeaux', 'Gifts')]),
    (
      'a clean start, what comes back',
      [..._movingClean, _part('Ce qui revient', 'What comes back')],
    ),
    (
      'a clean start, before it is written',
      [..._movingClean, (last: FilledButton)],
    ),
  ])
    _filled('moving, $name', path),
  _filled('moving, what goes', _movingCheck, ledger: fillOwedBefore),
  _filled('moving, done', _moving, ledger: fillMoved),
];

final List<ScreenUnderTest> screens = [
  ..._receiptScreens,
  ..._movingScreens,
  ..._lockScreens,
  ..._ledgerScreens,
  ..._currencyScreens,
  ..._calendarScreens,
  (name: 'home', view: StartView.ready, open: _stay, ledger: null),
  (
    name: 'transactions',
    view: StartView.ready,
    open: _tab(Icons.receipt_long_outlined),
    ledger: null,
  ),
  (
    name: 'plan',
    view: StartView.ready,
    open: _tab(Icons.event_note_outlined),
    ledger: null,
  ),
  (
    name: 'insights',
    view: StartView.ready,
    open: _tab(Icons.lightbulb_outline),
    ledger: null,
  ),
  (
    name: 'new entry, no account',
    view: StartView.ready,
    open: _tab(Icons.add),
    ledger: null,
  ),
  (
    name: 'settings',
    view: StartView.ready,
    open: _tab(Icons.account_circle_outlined),
    ledger: null,
  ),
  for (final (name, path) in <(String, List<Object>)>[
    ('hidden, home', []),
    ('hidden, transactions', [_transactions]),
    ('hidden, budget', [Icons.event_note_outlined]),
    ('hidden, insights', [Icons.lightbulb_outline]),
    ('hidden, an entry', [_transactions, 'Épicerie Barbès']),
    ('hidden, accounts', [_profile, Icons.account_balance_outlined]),
  ])
    _filled(
      name,
      path,
      ledger: (store) async {
        await fillLedger(store);
        await store.settings.write(.amountsHidden, 'yes', now: testNow);
      },
    ),
  _filled('hijri dates', [_profile, Icons.dark_mode_outlined]),
  for (final (name, path) in <(String, List<Object>)>[
    ('hijri dates alone', [_profile, Icons.dark_mode_outlined]),
    ('transactions, hijri dates alone', [_transactions]),
  ])
    _filled(
      name,
      path,
      ledger: (store) async {
        await fillLedger(store);
        await store.settings.write(.hijriDates, 'only', now: testNow);
      },
    ),
  for (final (name, path) in <(String, List<Object>)>[
    ('hijri dates in Arabic', [_profile, Icons.dark_mode_outlined]),
    ('transactions, hijri dates in Arabic', [_transactions]),
  ])
    _filled(
      name,
      path,
      ledger: (store) async {
        await fillLedger(store);
        await store.settings.write(.hijriLetters, 'arabic', now: testNow);
      },
    ),
  _filled('hijri dates, a month moved', [
    _profile,
    Icons.dark_mode_outlined,
    (named: ['Ramadan 1448', 'Ramadan 1448']),
    (named: ['Dimanche 7 février 2027', 'Sunday, February 7, 2027']),
  ]),
  _filled('hijri dates, the start of a month', [
    _profile,
    Icons.dark_mode_outlined,
    (named: ['Ramadan 1448', 'Ramadan 1448']),
  ]),
  _filled('zakat, first step', [_profile, _zakat]),
  _filled('zakat', [_profile, _zakat], ledger: fillZakat),
  _filled('zakat, kept', [_profile, _zakat], ledger: fillKeptZakat),
  _filled('zakat, below', [_profile, _zakat], ledger: fillPoorZakat),
  _filled('zakat, accounts', [
    _profile,
    _zakat,
    (named: ['Choisir les comptes', 'Choose the accounts']),
  ]),
  _filled('zakat, threshold', [
    _profile,
    _zakat,
    (named: ['Ajouter un seuil', 'Add a threshold']),
  ], ledger: fillZakat),
  _filled('zakat, outside the accounts', [
    _profile,
    _zakat,
    (named: ['Ajouter hors des comptes', 'Add from outside the accounts']),
  ], ledger: fillZakat),
  _filled('zakat, an item', [
    _profile,
    _zakat,
    Icons.remove_circle_outline,
  ], ledger: fillZakat),
  _filled('zakat, country', [
    _profile,
    _zakat,
    (named: ['Pays du seuil', 'Country of the threshold']),
  ], ledger: fillZakat),
  _filled('zakat, rule', [
    _profile,
    _zakat,
    (
      named: [
        'Sous le seuil en cours d’année',
        'Below the threshold during the year',
      ],
    ),
  ], ledger: fillZakat),
  _filled('zakat, a record', [
    _profile,
    _zakat,
    Icons.inventory_2_outlined,
  ], ledger: fillKeptZakat),
  _filled('zakat, converted', [_profile, _zakat], ledger: fillConvertedZakat),
  _filled('zakat, a converted record', [
    _profile,
    _zakat,
    Icons.inventory_2_outlined,
  ], ledger: fillKeptConvertedZakat),
  _filled('settings, amounts to hide', [
    _profile,
    (named: ['Masquer les montants', 'Hide the amounts']),
    // What the edge cuts in two shows too little to judge its contrast.
    (
      topOf: [
        'Oublier ce que l’application a appris',
        'Forget what the app learned',
      ],
    ),
  ]),
  _filled('settings, erase everything', [
    _profile,
    (named: ['Tout effacer', 'Erase everything']),
  ]),
  _filled('settings, erase everything, Google Drive', [
    _profile,
    (named: ['Tout effacer', 'Erase everything']),
  ], ledger: _loseDrive),
  for (final view in StartView.values)
    if (view != StartView.ready)
      (name: 'start: ${view.name}', view: view, open: _stay, ledger: null),
  (
    name: 'start over',
    view: StartView.keyAbsent,
    // The first one restores a backup.
    open: (tester) => tapAndSettle(tester, find.byType(TextButton).last),
    ledger: null,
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
  bool isBold = false,
}) async {
  _files
    ..picked = null
    ..refuses = null
    ..meanwhile = null;
  _google = FakeDrive();
  _access = FakeAccess();
  _secrets = FakeSecrets();
  _lock = TestLock();
  _reminders = FakeReminders();
  _former
    ..picked = formerFile()
    ..refuses = null;
  _receipts = FakeReceipts(
    Directory.systemTemp.createTempSync('screens'),
    lines: someReceipt,
    photo: somePhoto,
  );
  final folder = _receipts.folder;
  addTearDown(() => folder.deleteSync(recursive: true));
  await showApp(
    tester,
    reminders: _reminders,
    keepsReminders: false,
    network: _google,
    overrides: [
      ..._lock.overrides,
      ..._receipts.overrides,
      ...withFiles(_files),
      ...withFormer(_former),
      ...withDrive(_google, access: _access, secrets: _secrets),
    ],
    view: screen.view,
    language: language,
    brightness: brightness,
    phone: phone,
    textScale: textScale,
    isBold: isBold,
    ledger: screen.ledger,
  );
  await screen.open(tester);
}

final _files = FakeFiles();
final _former = FakeFormerFiles();
late FakeReceipts _receipts;
var _google = FakeDrive();
var _access = FakeAccess();
var _secrets = FakeSecrets();
var _lock = TestLock();
var _reminders = FakeReminders();

/// The phone shows none of them.
Future<void> _refuseReminders(Store store) async {
  await fillSeries(store);
  _reminders.allowance = (toShow: false, isExact: true);
}

/// They may be late.
Future<void> _delayReminders(Store store) async {
  await fillSeries(store);
  _reminders.allowance = (toShow: true, isExact: false);
}

/// The hours of some went by, and the phone showed nothing.
Future<void> _missReminders(Store store) async {
  await _refuseReminders(store);
  for (final at in [DateTime.utc(2026, 12, 9), testNow.toUtc()]) {
    await store.reminders.settle((
      waiting: const {},
      shown: const {},
    ), Change(at: at, today: dayOf(at), newId: testChange().newId));
  }
}

/// A quiet hour, the amounts, and a kind that is off.
Future<void> _chooseReminders(Store store) async {
  await fillSeries(store);
  await store.reminders.choose((
    rules: const ReminderRules(minute: 7 * 60, off: {.missed, .accounts}),
    showsAmounts: true,
  ), now: testNow.toUtc());
}

/// The limits too, and one that will not last.
Future<void> _remindOfLimits(Store store) async {
  await shortLimit(store, await oneBank(store));
  await askForLimits(store);
}

Future<DriveBackups> _connect(Store store) async {
  final drive = DriveBackups(
    access: _access,
    secrets: _secrets,
    network: _google,
    change: testChange,
    cost: cheap,
  );
  await drive.connect(store);
  return drive;
}

Future<void> _connectDrive(Store store) async {
  await fillLedger(store);
  await _connect(store);
}

/// The first one goes as soon as the app is open.
Future<void> _switchDriveOn(Store store) async {
  await fillLedger(store);
  final drive = await _connect(store);
  await drive.choosePassphrase(store, backupWords, .day);
}

Future<void> _loseDrive(Store store) async {
  await _switchDriveOn(store);
  _access.refuses = .needsUser;
}

Future<void> _fillDrive(Store store) async {
  await _switchDriveOn(store);
  _google.refuses = (asked) => asked.method == 'POST'
      ? Response(
          '{"error":{"errors":[{"reason":"storageQuotaExceeded"}]}}',
          403,
        )
      : null;
}

/// Those of two phones.
Future<void> _listDrive(Store store) async {
  await fillLedger(store);
  _google
    ..hold(phone: 'Samsung Galaxy S24 Ultra', madeAt: DateTime(2026, 9, 30, 8))
    ..hold(phone: '', madeAt: DateTime(2026, 11, 30, 23, 59))
    ..hold(phone: 'Marque Modèle 7', madeAt: DateTime(2026, 12, 21, 6, 12));
  _secrets.kept[Secret.driveAccount] = _google.address;
}

/// Types [words] twice for a new backup, and makes it when they will do. Then
/// it waits for a place, the phone asks for one, or it refuses.
Future<void> _seal(WidgetTester tester, String words, String name) async {
  if (name == 'not kept') _files.refuses = Exception('full');
  // The dialog of the phone stays open.
  _files.meanwhile = () => Completer<void>().future;
  await _path([_profile, Icons.save_outlined, FilledButton])(tester);
  await tester.enterText(find.byType(TextField).first, words);
  await tester.pumpAndSettle();
  if (words != backupWords) return;
  await tester.enterText(find.byType(TextField).last, words);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(FilledButton).last);
  await tester.pump();
  await waitFor(tester, find.byIcon(Icons.inventory_2_outlined));
  if (name == 'ready') return;
  await tester.tap(find.byType(FilledButton).last);
  await tester.pump();
  if (name == 'not kept') return await waitFor(tester, find.byType(Trouble));
  await letLedgerWork(tester);
  await tester.pump(const Duration(seconds: 1));
}

/// The language that the tests made up has another way to write each of them.
bool _holds(Text widget, List<String> names) =>
    names.any((name) => [name, pseudo(name)].contains(widget.data));

/// Picks a backup, then goes as far as [steps]: a wrong passphrase, the right
/// one, the button that puts it back.
Future<void> _restore(
  WidgetTester tester,
  int steps, {
  required bool hasLedger,
}) async {
  _files.picked = await sealedBackup(tester);
  if (hasLedger) {
    await _path([_profile, Icons.save_outlined, OutlinedButton])(tester);
  } else {
    await tapAndSettle(tester, find.byType(TextButton).first);
  }
  // Without a ledger, a file is the only way.
  if (find.byIcon(Icons.insert_drive_file_outlined).evaluate().isNotEmpty) {
    await tapAndSettle(tester, find.byIcon(Icons.insert_drive_file_outlined));
  }
  if (steps == 0) return;
  await tester.enterText(
    find.byType(TextField),
    steps == 1 ? 'un café' : backupWords,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byType(FilledButton).last);
  await tester.pump();
  if (steps == 1) return await waitFor(tester, find.byType(Trouble));
  await waitFor(tester, find.byIcon(Icons.settings_backup_restore));
  if (steps == 2) return;
  final app = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).last),
  );
  await tester.tap(find.byType(FilledButton).last);
  await tester.pump();
  await letLedgerWork(tester);
  // The ledger of a test is not opened again: what it holds is read again.
  app.invalidate(accountsProvider);
  await letLedgerWork(tester);
  await tester.pumpAndSettle();
}

/// The same life, begun long before today.
Future<void> _fillLastYear(Store store) async {
  await fillLedger(store);
  await store.accounts.save(
    Account(
      name: 'Livret',
      type: AccountType.savings,
      country: 'FR',
      opening: Money(100000, Currency.of('EUR')),
      openingDay: Day(2025, 12, 1),
    ),
    Change(
      at: DateTime.utc(2025, 12),
      today: Day(2025, 12, 1),
      newId: testChange().newId,
    ),
  );
}

/// A backup of the autumn, and one that nobody saw the end of.
Future<void> _fillSaved(Store store) async {
  await fillLedger(store);
  for (final (key, value) in [
    (SettingKey.backupAt, DateTime.utc(2026, 9, 30, 21, 5).toIso8601String()),
    (SettingKey.backupSize, '2084000'),
    (SettingKey.backupBegun, DateTime.utc(2026, 12, 1, 9).toIso8601String()),
  ]) {
    await store.settings.write(key, value, now: testNow.toUtc());
  }
}

/// A transfer that lost a side, and a division that lost a part.
Future<void> _fillBroken(Store store) async {
  await fillLedger(store);
  await breakLedger(
    store,
    'UPDATE "transaction" SET deleted_at = 1 '
    'WHERE transfer_peer_id IS NOT NULL AND amount_minor > 0',
  );
  await breakLedger(
    store,
    'UPDATE transaction_split SET deleted_at = 1 WHERE sort_order = 1',
  );
}
