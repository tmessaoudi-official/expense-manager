import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

extension Formats on BuildContext {
  String placeName(Place place) => switch (place) {
    Place.france => texts.countryFrance,
    Place.tunisia => texts.countryTunisia,
    Place.other => texts.countryOther,
  };

  AppLocalizations get texts => AppLocalizations.of(this);

  /// `fr` or `en`.
  String get language => Localizations.localeOf(this).languageCode;

  /// Where the phone is set, such as "TN".
  String? get phoneCountry =>
      View.of(this).platformDispatcher.locale.countryCode;

  /// The language of the app with the country of the phone, which decides how
  /// money is written: "14,500 DT" in Tunisia.
  String get moneyLocale {
    for (final phone in View.of(this).platformDispatcher.locales) {
      final locale = '$language-${phone.countryCode}';
      if (supportedLocales.contains(locale)) return locale;
    }
    return language;
  }

  /// An amount inside a sentence. Among words read from right to left it is
  /// held together, or its sign would go to the other side.
  String money(Money money) =>
      together(formatMoney(money, locale: moneyLocale));

  /// Figures inside a sentence, held together from left to right.
  String together(String written) =>
      Directionality.of(this) == TextDirection.rtl
      ? '\u2066$written\u2069'
      : written;

  /// "Aujourd'hui", "Hier", or the day in words. The year only when it is not
  /// this one.
  String day(Day day, {required Day today}) {
    if (day == today) return texts.today;
    if (day == today.addDays(-1)) return texts.yesterday;
    final date = DateTime(day.year, day.month, day.day);
    final written = day.year == today.year
        ? DateFormat.MMMMEEEEd(language)
        : DateFormat.yMMMMEEEEd(language);
    return toBeginningOfSentenceCase(written.format(date));
  }

  /// A short form for a button.
  String shortDay(Day day, {required Day today}) {
    if (day == today) return texts.today;
    if (day == today.addDays(-1)) return texts.yesterday;
    return dayInside(day, today: today);
  }

  /// The same in the middle of a sentence, where "today" would not fit.
  String dayInside(Day day, {required Day today}) {
    final date = DateTime(day.year, day.month, day.day);
    return day.year == today.year
        ? DateFormat.MMMd(language).format(date)
        : DateFormat.yMMMd(language).format(date);
  }

  /// A number that is not an amount of money, with the point of the language.
  String number(Decimal value) => together(
    '$value'.replaceFirst(
      '.',
      NumberFormat.decimalPattern(language).symbols.DECIMAL_SEP,
    ),
  );

  String currencyName(Currency currency) =>
      toBeginningOfSentenceCase(currencyInside(currency));

  /// Its name in the middle of a sentence.
  String currencyInside(Currency currency) =>
      language == 'fr' ? currency.nameFr : currency.nameEn; // not shown: a code
}

/// An amount in digits of equal width, so that a column of them lines up.
class MoneyText extends StatelessWidget {
  const new(this.money, {this.style, this.withSign = false, super.key});

  final Money money;
  final TextStyle? style;

  /// Shows "+" before money that came in.
  final bool withSign;

  /// How wide it is on one line.
  double widthIn(BuildContext context) => TextPainter.computeWidth(
    text: TextSpan(text: _said(context), style: _style(context)),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  );

  @override
  Widget build(BuildContext context) => Text(
    _said(context),
    textDirection: TextDirection.ltr,
    style: _style(context),
  );

  String _said(BuildContext context) =>
      '${withSign && money.minor > 0 ? '+' : ''}'
      '${formatMoney(money, locale: context.moneyLocale)}';

  TextStyle _style(BuildContext context) =>
      (style ?? DefaultTextStyle.of(context).style).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// Opens [page] over the tabs. A form closes instead of going back, and keeps
/// its messages: an undo that is still offered must not cover its button.
Future<void> openPage(
  BuildContext context,
  Widget page, {
  bool isForm = false,
}) => Navigator.of(
  context,
  rootNavigator: true,
).push(_routeOf(page, isForm: isForm));

/// Opens [form] in the place of the one that is open.
Future<void> replaceForm(BuildContext context, Widget form) =>
    Navigator.of(context).pushReplacement(_routeOf(form, isForm: true));

Route<void> _routeOf(Widget page, {required bool isForm}) => MaterialPageRoute(
  fullscreenDialog: isForm,
  builder: (context) => isForm ? ScaffoldMessenger(child: page) : page,
);

/// Where an undo is offered: over what is left once a form is closed.
ScaffoldMessengerState undoMessenger(BuildContext context) =>
    ScaffoldMessenger.of(Navigator.of(context, rootNavigator: true).context);

/// Runs a change of the ledger. A failure is said, never swallowed: the user
/// must not believe something was saved.
Future<bool> tryToSave(
  BuildContext context,
  Future<void> Function() change,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  try {
    await change();
    return true;
    // Every failure of the storage ends the same way for the user.
    // ignore: avoid_catches_without_on_clauses
  } catch (error) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            error is EntryRefused ? texts.notAccepted : texts.notSaved,
          ),
          // The button to try again is under it.
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
        ),
      );
    return false;
  }
}

/// Offers to undo what was just done, for ten seconds (docs/spec/05-ux.md §1).
/// With a screen reader it stays until something takes its place: hearing it,
/// then finding it, takes longer.
///
/// [entryId] is the entry it would change: see [withdrawUndo].
void offerUndo(
  ScaffoldMessengerState messenger,
  AppLocalizations texts, {
  required String done,
  required Future<void> Function() onUndo,
  String? entryId,
}) {
  Future<void> undo() async {
    try {
      await onUndo();
      // Every failure of the storage ends the same way for the user.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(texts.notSaved)));
    }
  }

  messenger.clearSnackBars();
  final shown = messenger.showSnackBar(
    SnackBar(
      content: Text(done),
      duration: const Duration(seconds: 10),
      persist: MediaQuery.accessibleNavigationOf(messenger.context),
      action: SnackBarAction(label: texts.undo, onPressed: undo),
    ),
  );
  if (entryId == null) return;
  final offer = _offers[messenger] = (entryId: entryId, close: shown.close);
  unawaited(
    shown.closed.then((_) {
      if (_offers[messenger] == offer) _offers[messenger] = null;
    }),
  );
}

final _offers = Expando<({String entryId, VoidCallback close})>();

/// Takes back the undo of what an entry was before it was changed. That of
/// another entry stays.
void withdrawUndo(ScaffoldMessengerState messenger, String entryId) {
  if (_offers[messenger] case (entryId: final about, :final close)
      when about == entryId) {
    close();
  }
}

/// Deletes an entry and offers to bring it back. False when it is still there.
Future<bool> deleteEntry(
  BuildContext context,
  WidgetRef ref,
  Entry entry,
) async {
  final messenger = undoMessenger(context);
  final texts = context.texts;
  // Read now: the row that asked may be gone when the user changes their mind.
  final (entries, change) = (
    ref.read(storeProvider).entries,
    ref.read(changeProvider),
  );
  if (!await tryToSave(context, () => entries.delete(entry.id!, change()))) {
    return false;
  }
  offerUndoOfDelete(messenger, texts, entries, change, entry);
  return true;
}

void offerUndoOfDelete(
  ScaffoldMessengerState messenger,
  AppLocalizations texts,
  EntryRepository entries,
  Change Function() change,
  Entry entry,
) => offerUndo(
  messenger,
  texts,
  done: texts.entryDeleted,
  entryId: entry.id,
  onUndo: () => entries.bringBack(entry.id!, change()),
);
