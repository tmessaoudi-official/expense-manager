import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/moved.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// How money is written in [language] on a phone set to [phone].
String moneyLocaleOf(String language, List<Locale> phone) {
  for (final one in phone) {
    final locale = '$language-${one.countryCode}';
    if (supportedLocales.contains(locale)) return locale;
  }
  return language;
}

/// "jeudi 1er janvier", for where nobody knows what day it will be read.
String dayAlone(AppLocalizations texts, Day day) {
  final text = DateFormat.MMMMEEEEd(texts.localeName)
      .format(DateTime(day.year, day.month, day.day));
  return day.day == 1
      ? text.replaceFirst(RegExp(r'\b1\b'), texts.firstOfMonth)
      : text;
}

extension Formats on BuildContext {
  /// "09:00", or as the phone shows its own hours.
  String timeOf(int minute) => MaterialLocalizations.of(this).formatTimeOfDay(
    TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
  );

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
  String get moneyLocale =>
      moneyLocaleOf(language, View.of(this).platformDispatcher.locales);

  /// An amount inside a sentence. Among words read from right to left it is
  /// held together, or its sign would go to the other side. One that the user
  /// has just typed is never hidden from them.
  String money(Money money, {bool isTyped = false}) => together(
    !isTyped && AmountsScope.hides(this)
        ? _masked(money)
        : formatMoney(money, locale: moneyLocale),
  );

  /// What stands for [money] while it is hidden: its currency, and not which
  /// way it went.
  String _masked(Money money) =>
      CurrencyFormat.of(moneyLocale, money.currency).around(AmountsScope.mask);

  /// Figures inside a sentence, held together from left to right.
  String together(String written) =>
      Directionality.of(this) == TextDirection.rtl
      ? '\u2066$written\u2069'
      : written;

  /// "Aujourd'hui", "Hier", or the day in words. The year only when it is not
  /// this one.
  String day(Day day, {required Day today}) {
    if (_wordOf(day, today) case final word?) return word;
    return toBeginningOfSentenceCase(_inWords(day, today));
  }

  String _inWords(Day day, Day today) {
    final date = DateTime(day.year, day.month, day.day);
    final written = day.year == today.year
        ? DateFormat.MMMMEEEEd(language)
        : DateFormat.yMMMMEEEEd(language);
    final text = written.format(date);
    // In French the first day of a month is not a plain number.
    return day.day == 1 ? text.replaceFirst('1', texts.firstOfMonth) : text;
  }

  String? _wordOf(Day day, Day today) => day == today
      ? texts.today
      : day == today.addDays(-1)
      ? texts.yesterday
      : null;

  /// The same, with the date of today and of yesterday too: for where another
  /// date stands beside it.
  String dayAndDate(Day day, {required Day today}) =>
      withWord(day, _inWords(day, today), today: today);

  /// [date], after the word for today or yesterday when [day] is one of them.
  String withWord(Day day, String date, {required Day today}) =>
      switch (_wordOf(day, today)) {
        final word? => texts.wordAndDate(word, date),
        null => toBeginningOfSentenceCase(date),
      };

  /// A short form for a button.
  String shortDay(Day day, {required Day today}) {
    if (_wordOf(day, today) case final word?) return word;
    return dayInside(day, today: today);
  }

  /// The same, with the date of today and of yesterday too.
  String shortDayAndDate(Day day, {required Day today}) =>
      withWord(day, dayInside(day, today: today), today: today);

  /// The same in the middle of a sentence, where "today" would not fit.
  String dayInside(Day day, {required Day today}) {
    final date = DateTime(day.year, day.month, day.day);
    final text = day.year == today.year
        ? DateFormat.MMMd(language).format(date)
        : DateFormat.yMMMd(language).format(date);
    // In French the first day of a month is not a plain number.
    return day.day == 1 ? text.replaceFirst('1', texts.firstOfMonth) : text;
  }

  /// "décembre 2026", to stand in the middle of a sentence.
  String monthInside(Month month) =>
      DateFormat.yMMMM(language).format(DateTime(month.year, month.month));

  /// The same at the start of a line.
  String month(Month month) => toBeginningOfSentenceCase(monthInside(month));

  /// "Décembre", for the month that runs.
  String monthName(Month month) => toBeginningOfSentenceCase(
    DateFormat.MMMM(language).format(DateTime(month.year, month.month)),
  );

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
      currencyNameIn(language, currency);
}

/// The name of a currency in the middle of a sentence.
String currencyNameIn(String language, Currency currency) =>
    language == 'fr' ? currency.nameFr : currency.nameEn; // not shown: a code

/// [style] as the phone draws it: the user can ask for every letter in bold,
/// and what is measured must be what `Text` will draw.
TextStyle? asDrawn(BuildContext context, TextStyle? style) =>
    MediaQuery.boldTextOf(context)
    ? (style ?? const TextStyle()).copyWith(fontWeight: FontWeight.bold)
    : style;

/// An amount in digits of equal width, so that a column of them lines up.
class MoneyText extends StatelessWidget {
  const new(
    this.money, {
    this.style,
    this.withSign = false,
    this.isTyped = false,
    super.key,
  });

  final Money money;
  final TextStyle? style;

  /// Shows "+" before money that came in.
  final bool withSign;

  /// The user typed it a moment ago: it stays readable.
  final bool isTyped;

  /// How wide it is on one line.
  double widthIn(BuildContext context) => TextPainter.computeWidth(
    text: TextSpan(
      text: _said(context),
      style: asDrawn(context, _style(context)),
    ),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  );

  @override
  Widget build(BuildContext context) {
    final isHidden = _isHidden(context);
    return Touchable(
      isHidden: isHidden,
      child: Text(
        _said(context),
        semanticsLabel: isHidden ? context.texts.amountIsHidden : null,
        textDirection: TextDirection.ltr,
        style: _style(context),
      ),
    );
  }

  bool _isHidden(BuildContext context) =>
      !isTyped && AmountsScope.hides(context);

  String _said(BuildContext context) => _isHidden(context)
      ? context._masked(money)
      : '${withSign && money.minor > 0 ? '+' : ''}'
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
}) => Navigator.of(context, rootNavigator: true).push(
  _routeOf(switch (ModalRoute.of(context)) {
    PageRoute(fullscreenDialog: true) when isForm => _Part(child: page),
    _ => page,
  }, isForm: isForm),
);

/// A form that was opened from another one: what it saved is seen there, and
/// needs no word over it.
final class _Part extends InheritedWidget {
  const new({required super.child});

  @override
  bool updateShouldNotify(_Part old) => false;
}

/// Opens [form] in the place of the page of [context], and of nothing else: the
/// user may have closed that one, or another may have opened above it.
Future<void> replaceForm(BuildContext context, Widget form) async {
  final navigator = Navigator.of(context);
  final route = ModalRoute.of(context)!;
  if (!route.isActive) return;
  final next = _routeOf(form, isForm: true);
  if (route.isCurrent) {
    return await navigator.pushReplacement<void, void>(next);
  }
  navigator.replace(oldRoute: route, newRoute: next);
}

Route<void> _routeOf(Widget page, {required bool isForm}) => MaterialPageRoute(
  fullscreenDialog: isForm,
  builder: (context) => isForm ? ScaffoldMessenger(child: page) : page,
);

/// Where an undo is offered: at the bottom of what is left once a form is
/// closed, or over the form that is open there.
final class UndoPlace {
  const new _(this._messenger, this._over, {required this._isPart});

  final ScaffoldMessengerState _messenger;
  final NavigatorState _over;
  final bool _isPart;

  bool get _isUnder => !_isPart && _over.mounted && _isCovered(_over);

  void say(String Function(BuildContext) words) {
    if (_isUnder) return _inform(_over, words);
    _messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Builder(builder: (context) => Text(words(context)))),
      );
  }
}

UndoPlace undoMessenger(BuildContext context) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return UndoPlace._(
    ScaffoldMessenger.of(navigator.context),
    navigator,
    isPart: context.getInheritedWidgetOfExactType<_Part>() != null,
  );
}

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
    final sentence = switch (error) {
      EntryRefused() => texts.notAccepted,
      NoLoan() => texts.loanRefused,
      SeriesRefused() => texts.seriesMovedOn,
      BalanceMoved() => texts.balanceMoved,
      EntryMoved() => texts.entryMovedOn,
      FormMoved() => texts.formMovedOn,
      _ => texts.notSaved,
    };
    if (context.mounted && _isApart(context)) {
      _inform(Navigator.of(context, rootNavigator: true), (_) => sentence);
      return false;
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(sentence),
          // The button to try again is under it.
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
        ),
      );
    return false;
  }
}

/// Says [sentence] on the page, or over what is open above it.
void tell(BuildContext context, String sentence) {
  if (_isApart(context)) {
    _inform(Navigator.of(context, rootNavigator: true), (_) => sentence);
    return;
  }
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(sentence)));
}

/// Says [sentence] over everything, until the user closes it: what they have to
/// know does not go by itself.
void tellOver(NavigatorState navigator, String sentence) =>
    _inform(navigator, (_) => sentence);

/// Whether what is said at the bottom of the page would not be seen: [context]
/// is of a sheet or a dialog, or something else was opened above it, from a
/// reminder say.
bool _isApart(BuildContext context) => switch (ModalRoute.of(context)) {
  PopupRoute(isActive: true) => true,
  final route? => route.isActive && !route.isCurrent,
  // Of no page: what asked is closed by now.
  null => _isCovered(Navigator.of(context, rootNavigator: true)),
};

/// Whether a form, a sheet or a dialog is what the user sees: what is said on
/// the pages would be under it, and gone when they come back.
bool _isCovered(NavigatorState navigator) {
  Route<void>? top;
  navigator.popUntil((route) {
    top = route;
    return true;
  });
  return switch (top) {
    PopupRoute() || PageRoute(fullscreenDialog: true) => true,
    _ => false,
  };
}

/// What was said last over a sheet. The next one takes its place.
DialogRoute<void>? _said;

/// Says [words] over everything, with the way to [undo] what they tell and the
/// one to [other].
void _inform(
  NavigatorState navigator,
  String Function(BuildContext) words, {
  VoidCallback? undo,
  (String, VoidCallback)? other,
}) {
  if (_said case final before? when before.isActive) {
    before.navigator?.removeRoute(before);
  }
  final route = DialogRoute<void>(
    context: navigator.context,
    builder: (context) => AlertDialog(
      content: SingleChildScrollView(child: Text(words(context))),
      actions: [
        for (final (label, onPressed) in [
          if (undo != null) (context.texts.undo, undo),
          ?other,
        ])
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onPressed();
            },
            child: Text(label),
          ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.texts.done),
        ),
      ],
    ),
  );
  _said = route;
  navigator.push(route).ignore();
}

/// Thrown by an undo that finds something else than what it would take back.
final class UndoTooLate implements Exception {
  const new();
}

/// Offers to undo what was just done, for ten seconds (docs/spec/05-ux.md §1).
/// With a screen reader it stays until something takes its place: hearing it,
/// then finding it, takes longer.
///
/// [entryId] is the entry it would change: see [withdrawUndo].
///
/// [done] is asked again when the amounts are hidden while it is there.
///
/// It is said above the form or the sheet that is open there: a reminder is
/// answered whatever is on the screen.
///
/// With [onSeeBudget] a limit was crossed: the message is a warning, and has a
/// second button. [onUndo] is null when there is nothing to take back.
void offerUndo(
  UndoPlace place,
  AppLocalizations texts, {
  required String Function(BuildContext) done,
  required Future<void> Function()? onUndo,
  String? entryId,
  Set<String> entryIds = const {},
  VoidCallback? onSeeBudget,
}) {
  // The button stays while the message goes away: a second touch is no second
  // undo.
  var isUndone = false;
  Future<void> undo() async {
    if (isUndone) return;
    isUndone = true;
    try {
      await onUndo!();
      // Every failure of the storage ends the same way for the user.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      final sentence = switch (error) {
        SeriesRefused() ||
        UndoTooLate() ||
        BalanceMoved() ||
        PassedChanged() => texts.undoTooLate,
        _ => texts.notSaved,
      };
      place.say((_) => sentence);
    }
  }

  if (place._isUnder) {
    return _inform(
      place._over,
      done,
      undo: onUndo == null ? null : undo,
      other: onSeeBudget == null ? null : (texts.budgetSee, onSeeBudget),
    );
  }

  final messenger = place._messenger..clearSnackBars();
  final colors = Theme.of(messenger.context).colorScheme;
  final shown = messenger.showSnackBar(
    SnackBar(
      content: onSeeBudget == null
          ? Builder(builder: (context) => Text(done(context)))
          : _Warning(
              done,
              actions: [
                if (onUndo != null) (texts.undo, undo),
                (texts.budgetSee, onSeeBudget),
              ],
              onAction: messenger.hideCurrentSnackBar,
            ),
      backgroundColor: onSeeBudget == null ? null : colors.errorContainer,
      duration: const Duration(seconds: 10),
      persist: MediaQuery.accessibleNavigationOf(messenger.context),
      action: onUndo == null || onSeeBudget != null
          ? null
          : SnackBarAction(label: texts.undo, onPressed: undo),
    ),
  );
  final about = {?entryId, ...entryIds};
  if (about.isEmpty) return;
  final offer = _offers[messenger] = (entryIds: about, close: shown.close);
  unawaited(
    shown.closed.then((_) {
      if (_offers[messenger] == offer) _offers[messenger] = null;
    }),
  );
}

/// A message bar has room for one button only: this one brings its own.
class _Warning extends StatelessWidget {
  const new(this.words, {required this.actions, required this.onAction});

  final String Function(BuildContext) words;
  final List<(String, VoidCallback)> actions;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colour = Theme.of(context).colorScheme.onErrorContainer;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colour),
            const SizedBox(width: 12),
            Expanded(
              child: Text(words(context), style: TextStyle(color: colour)),
            ),
          ],
        ),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          children: [
            for (final (label, onPressed) in actions)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: colour),
                onPressed: () {
                  onAction();
                  onPressed();
                },
                child: Text(label),
              ),
          ],
        ),
      ],
    );
  }
}

final _offers = Expando<({Set<String> entryIds, VoidCallback close})>();

/// Takes back the undo of what an entry was before it was changed. That of
/// another entry stays.
void withdrawUndo(UndoPlace place, String entryId) {
  if (_offers[place._messenger] case (entryIds: final about, :final close)
      when about.contains(entryId)) {
    close();
  }
}
