import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/counted.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/reminders/ask_for_reminders.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Changes something of a series, and offers to take it back. False when it was
/// not done.
Future<bool> changeSeries(
  BuildContext context,
  WidgetRef ref, {
  required String done,
  required Future<SeriesUndo> Function(SeriesRepository, Change) change,
}) async {
  final messenger = undoMessenger(context);
  final over = Navigator.of(context, rootNavigator: true);
  final texts = context.texts;
  // Read now: the row that asked may be gone when the user changes their mind.
  final (series, newChange) = (
    ref.read(storeProvider).series,
    ref.read(changeProvider),
  );
  late final SeriesUndo undo;
  var isAgain = false;
  final isDone = await tryToSave(context, () async {
    isAgain = await _isAgain(() async {
      undo = await change(series, newChange());
    });
  });
  if (!isDone || isAgain) return false;
  offerUndo(
    messenger,
    texts,
    over: over,
    done: (_) => done,
    entryId: undo.entryId,
    onUndo: () => series.undo(undo, newChange()),
  );
  return true;
}

/// Whether what [act] says was said already, by a first touch that is not on
/// the screen yet: the undo of that one stays.
Future<bool> _isAgain(Future<void> Function() act) async {
  try {
    await act();
    return false;
  } on SeriesRefused catch (refused) {
    if (refused.problem != .alreadySaid) rethrow;
    return true;
  }
}

/// The price that was charged is the agreed one from now on (`INS-004`).
Future<void> keepPrice(BuildContext context, WidgetRef ref, Followed of) =>
    changeSeries(
      context,
      ref,
      done: context.texts.seriesPriceKept,
      change: (series, change) => series.keepPrice(of.id, change),
    );

/// The usual amount is what the last ones say, from the next date on
/// (`OBL-009` acceptance 7).
Future<void> keepUsual(BuildContext context, WidgetRef ref, Followed of) =>
    changeSeries(
      context,
      ref,
      done: context.texts.usualKept,
      change: (series, change) => series.keepUsual(of.id, change),
    );

/// The usual amount of a date that is asked about is the real one, on its own
/// day (`ENG-035` rule 5).
Future<void> sayRight(BuildContext context, WidgetRef ref, Coming coming) =>
    _pay(context, ref, coming, on: coming.date.day);

/// Writes what was paid [on] a day. When a count of the cash may hold it
/// already, that is asked first: a question that is closed writes nothing.
Future<void> _pay(
  BuildContext context,
  WidgetRef ref,
  Coming coming, {
  required Day on,
}) async {
  final (id, day) = (coming.of.id, coming.date.day);
  final (store, newChange) = (
    ref.read(storeProvider),
    ref.read(changeProvider),
  );
  final today = ref.read(todayProvider);
  List<ExplainedCount>? explained;
  final isAsked = await tryToSave(context, () async {
    var held = const <ExplainedCount>[];
    if (await _isAgain(() async {
      held = await store.series.explainedBy(
        id,
        day,
        on: on,
        change: newChange(),
      );
    })) {
      return;
    }
    if (context.mounted) {
      explained = await askWhichCounted(context, held, today: today);
    }
  });
  if (!isAsked || !context.mounted) return;
  if (explained case final counts?) {
    await changeSeries(
      context,
      ref,
      done: context.settleName(coming.of),
      change: (series, change) =>
          series.pay(id, day, on: on, change: change, explained: counts),
    );
  }
}

/// Nothing came, or nothing was paid: it is asked again tomorrow.
Future<void> askTomorrow(BuildContext context, WidgetRef ref, Coming coming) =>
    putOffDate(
      context,
      ref,
      coming,
      until: ref.read(todayProvider).addDays(1),
      done: context.texts.checkAgain,
    );

/// Says that a date was paid (`OBL-006`). What was paid is written when
/// everything of it is known, and typed otherwise.
Future<void> payDate(BuildContext context, WidgetRef ref, Coming coming) async {
  final (:of, :date) = coming;
  final texts = context.texts;
  final today = ref.read(todayProvider);
  final accounts = ref.read(accountsProvider).value ?? const <AccountBalance>[];
  final terms = date.terms;
  final from = accountOf(accounts, terms.accountId);
  final to = accountOf(accounts, terms.toAccountId);
  final code = date.price.currency.code;
  final isKnown =
      !terms.isAmountVariable &&
      from?.currency.code == code &&
      (terms.toAccountId == null || to?.currency.code == code);
  if (!isKnown) {
    return await openPage(
      context,
      EntryScreen(
        form: _formOf(coming, from, to, today: today),
        after: (store, entryId, change) async =>
            await store.series.link(of.id, date.day, entryId, change),
      ),
      isForm: true,
    );
  }
  final Day? on;
  if (date.day >= today) {
    on = today;
  } else if (of.facts.isAutopay) {
    on = date.day;
  } else {
    on = await askDay(
      context,
      title: of.isIncome ? texts.seriesWhenReceived : texts.seriesWhenPaid,
      days: [date.day, today],
      today: today,
    );
  }
  if (on == null || !context.mounted) return;
  await _pay(context, ref, coming, on: on);
}

EntryForm _formOf(
  Coming coming,
  Account? from,
  Account? to, {
  required Day today,
}) {
  final (:of, :date) = coming;
  final terms = date.terms;
  final price = date.price;
  final typed = terms.isAmountVariable
      ? TypedAmount.guess(price)
      : TypedAmount.of(price);
  final day = date.day < today ? date.day : null;
  if (terms.toAccountId != null) {
    // What is sent and what arrives are not in the same currency.
    final isSent = from?.currency.code == price.currency.code;
    final arrives = to?.currency.code == price.currency.code;
    return EntryForm(
      kind: EntryKind.transfer,
      accountId: terms.accountId,
      toAccountId: terms.toAccountId,
      amount: isSent ? typed : const TypedAmount(),
      other: !isSent && arrives ? typed : const TypedAmount(),
      day: day,
    );
  }
  return EntryForm(
    kind: of.isIncome ? EntryKind.income : EntryKind.expense,
    accountId: terms.accountId,
    amount: typed,
    currency: from?.currency.code == price.currency.code
        ? null
        : price.currency,
    categoryId: of.facts.categoryId,
    payee: of.payee ?? '',
    day: day,
  );
}

Future<void> skipDate(BuildContext context, WidgetRef ref, Coming coming) =>
    changeSeries(
      context,
      ref,
      done: context.texts.seriesSkipped,
      change: (series, change) =>
          series.skip(coming.of.id, coming.date.day, change),
    );

/// The date is announced again another day (`OBL-003`). Nothing of the date
/// itself changes.
Future<void> putOffDate(
  BuildContext context,
  WidgetRef ref,
  Coming coming, {
  required Day until,
  String? done,
}) async {
  final messenger = undoMessenger(context);
  final over = Navigator.of(context, rootNavigator: true);
  final texts = context.texts;
  final said =
      done ??
      texts.reminderPutOff(
        context.dayInside(until, today: ref.read(todayProvider)),
      );
  final (reminders, newChange) = (
    ref.read(storeProvider).reminders,
    ref.read(changeProvider),
  );
  final (id, day) = (coming.of.id, coming.date.day);
  Day? before;
  final isDone = await tryToSave(context, () async {
    before = await reminders.putOff(id, day, until: until, change: newChange());
  });
  if (!isDone) return;
  offerUndo(
    messenger,
    texts,
    over: over,
    done: (_) => said,
    onUndo: () => reminders.putOff(id, day, until: before, change: newChange()),
  );
}

Future<void> _askLater(
  BuildContext context,
  WidgetRef ref,
  Coming coming,
) async {
  final today = ref.read(todayProvider);
  final until = await askDay(
    context,
    title: context.texts.reminderLater,
    days: [
      for (final days in const [1, 3, 7]) today.addDays(days),
    ],
    today: today,
    first: today.addDays(1),
    last: today.addDays(366),
  );
  if (until == null || !context.mounted) return;
  await putOffDate(context, ref, coming, until: until);
}

/// The day before which the user means to leave it, or null.
Future<Day?> askWhenToLeave(BuildContext context, Followed of) => pickDay(
  context,
  start: of.cancelBefore ?? of.today,
  first: of.today,
  last: Day(of.today.year + 5, 12, 31),
);

/// Notes that the user means to leave it, and before which day.
Future<void> planToLeave(
  BuildContext context,
  WidgetRef ref,
  Followed of,
) async {
  final texts = context.texts;
  final day = await askWhenToLeave(context, of);
  if (day == null || !context.mounted) return;
  final (navigator, container) = (
    Navigator.of(context),
    ProviderScope.containerOf(context, listen: false),
  );
  final isKept = await changeSeries(
    context,
    ref,
    done: texts.seriesPlanKept,
    change: (series, change) => series.planEnd(of.id, day, change),
  );
  // That day is announced.
  if (isKept) await askForReminders(navigator, container);
}

/// Asks for the last date of it.
Future<void> endSeries(BuildContext context, WidgetRef ref, Followed of) async {
  final texts = context.texts;
  final day = await askDay(
    context,
    title: texts.seriesLastDate,
    days: [of.today],
    today: of.today,
    first: of.earliest ?? of.dates.first.day,
    last: Day(of.today.year + 5, 12, 31),
  );
  if (day == null || !context.mounted) return;
  await changeSeries(
    context,
    ref,
    done: texts.seriesEndKept,
    change: (series, change) => series.end(of.id, day, change),
  );
}

/// Asks for one of the [days], or for another one.
Future<Day?> askDay(
  BuildContext context, {
  required String title,
  required List<Day> days,
  required Day today,
  Day? first,
  Day? last,
}) async {
  final texts = context.texts;
  final picked = await showSheet<Day?>(
    context,
    Builder(
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          SheetTitle(title),
          for (final day in days)
            ListTile(
              title: Text(context.day(day, today: today)),
              onTap: () => Navigator.of(context).pop(day),
            ),
          ListTile(
            title: Text(texts.anotherDay),
            trailing: const Icon(Icons.event_outlined),
            onTap: () async {
              final navigator = Navigator.of(context);
              final day = await pickDay(
                context,
                start: days.first,
                first: first ?? Day(1990, 1, 1),
                last: last ?? today,
              );
              if (day != null) navigator.pop(day);
            },
          ),
        ],
      ),
    ),
  );
  return picked;
}

/// A day of the calendar, or null.
Future<Day?> pickDay(
  BuildContext context, {
  required Day start,
  required Day first,
  required Day last,
}) async {
  DateTime date(Day day) => DateTime(day.year, day.month, day.day);
  final picked = await showDatePicker(
    context: context,
    initialDate: date(
      start < first
          ? first
          : start > last
          ? last
          : start,
    ),
    firstDate: date(first),
    lastDate: date(last),
  );
  return picked == null ? null : dayOf(picked);
}

/// What a sheet is about.
class SheetTitle extends StatelessWidget {
  const new(this.title, {this.more, this.hasAmounts = false, super.key});

  final String title;
  final String? more;

  /// The sheet shows some: the eye of the page is behind it.
  final bool hasAmounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                if (more case final more?) Text(more),
              ],
            ),
          ),
          if (hasAmounts) const AmountsEye(),
        ],
      ),
    );
  }
}

/// All that can be said of one date, each with its own button. [withSeries] is
/// for where the series itself is not in view.
Future<void> openDate(
  BuildContext context,
  WidgetRef ref,
  Coming coming, {
  bool withSeries = false,
}) async {
  final (:of, :date) = coming;
  final maybe = of.askedOn(date.day)?.maybe;
  final chosen = await showSheet<Future<void> Function()>(
    context,
    _DateSheet(
      coming,
      withSeries: withSeries,
      // What is chosen runs once the sheet is gone, over the page under it.
      onPay: () => payDate(context, ref, coming),
      onRight: () => sayRight(context, ref, coming),
      onTomorrow: () => askTomorrow(context, ref, coming),
      onYes: () => changeSeries(
        context,
        ref,
        done: context.texts.seriesLinked,
        change: (series, change) =>
            series.link(of.id, date.day, maybe!.id, change),
      ),
      onNo: () => changeSeries(
        context,
        ref,
        done: context.texts.seriesRefused,
        change: (series, change) => series.refuse(of.id, maybe!.id, change),
      ),
      onSkip: () => skipDate(context, ref, coming),
      onLater: () => _askLater(context, ref, coming),
      onLink: () => _link(context, ref, coming),
      onRefuse: () => changeSeries(
        context,
        ref,
        done: context.texts.seriesRefused,
        change: (series, change) =>
            series.refuse(of.id, date.paidBy!.id, change),
      ),
      onUnskip: () => changeSeries(
        context,
        ref,
        done: context.texts.seriesUnskipped,
        change: (series, change) => series.unsay(of.id, date.day, change),
      ),
      onEntry: () => openPayment(context, ref, date.paidBy!.id),
      onSeries: () => openPage(context, SeriesScreen(of.id)),
    ),
  );
  if (chosen != null && context.mounted) await chosen();
}

/// Opens the entry [id], as it is now.
Future<void> openPayment(BuildContext context, WidgetRef ref, String id) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  try {
    final entry = await ref.read(storeProvider).entries.read(id);
    if (entry != null && context.mounted) await openEntry(context, entry);
  } on StoreFailure {
    messenger.showSnackBar(SnackBar(content: Text(texts.notRead)));
  }
}

class _DateSheet extends ConsumerWidget {
  const new(
    this.coming, {
    required this.withSeries,
    required this.onPay,
    required this.onRight,
    required this.onTomorrow,
    required this.onYes,
    required this.onNo,
    required this.onSkip,
    required this.onLater,
    required this.onLink,
    required this.onRefuse,
    required this.onUnskip,
    required this.onEntry,
    required this.onSeries,
  });

  final Coming coming;
  final bool withSeries;
  final Future<void> Function() onPay;
  final Future<void> Function() onRight;
  final Future<void> Function() onTomorrow;
  final Future<void> Function() onYes;
  final Future<void> Function() onNo;
  final Future<void> Function() onSkip;
  final Future<void> Function() onLater;
  final Future<void> Function() onLink;
  final Future<void> Function() onRefuse;
  final Future<void> Function() onUnskip;
  final Future<void> Function() onEntry;
  final Future<void> Function() onSeries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final (:of, :date) = coming;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final name = context.seriesName(of, accounts);
    final asked = of.askedOn(date.day);
    // The usual amount can be written as it is in the currency of the account.
    final isWritable =
        accountOf(accounts, date.terms.accountId)?.currency.code ==
        date.price.currency.code;
    final read = switch (asked?.maybe?.id) {
      final id? => ref.watch(datedProvider(id)),
      null => null,
    };
    final maybe = read?.value;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(
          name,
          more: [
            context.day(date.day, today: ref.watch(todayProvider)),
            context.money(date.price),
            ?context.stateOf(of, date),
          ].join(' · '),
          hasAmounts: true,
        ),
        if (maybe != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              texts.checkMaybe,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          EntryTile(
            maybe,
            first: [
              context.dayInside(maybe.day, today: ref.watch(todayProvider)),
            ],
          ),
        ],
        for (final (icon, label, action)
            in <(IconData, String, Future<void> Function())>[
              if (maybe != null) ...[
                (Icons.check, texts.checkYes, onYes),
                (Icons.close, texts.checkNo, onNo),
              ] else if (read?.isLoading ?? false) ...[
                // Nothing to touch that would be something else in a moment.
              ] else if (asked != null) ...[
                (Icons.edit_outlined, texts.checkReal, onPay),
                if (isWritable)
                  (
                    Icons.check,
                    texts.checkRight(context.money(date.price)),
                    onRight,
                  ),
                (
                  Icons.schedule,
                  of.isIncome ? texts.checkNotReceived : texts.checkNotPaid,
                  onTomorrow,
                ),
                (Icons.link, texts.checkOther, onLink),
                (Icons.redo, texts.seriesSkip, onSkip),
              ] else if (date.isOpen) ...[
                (Icons.check, context.settleName(of), onPay),
                (Icons.link, texts.seriesLink, onLink),
                if (of.facts.isReminderOn)
                  (Icons.snooze, texts.reminderLater, onLater),
                (Icons.redo, texts.seriesSkip, onSkip),
              ] else if (date.paidBy != null) ...[
                (Icons.receipt_long_outlined, texts.seriesSeeEntry, onEntry),
                (Icons.link_off, texts.seriesRefuse, onRefuse),
              ] else
                (Icons.undo, texts.seriesUnskip, onUnskip),
              if (withSeries)
                (Icons.event_repeat_outlined, texts.seriesSee, onSeries),
            ])
          ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () => Navigator.of(context).pop(action),
          ),
      ],
    );
  }
}

Future<void> _link(BuildContext context, WidgetRef ref, Coming coming) async {
  final (:of, :date) = coming;
  final texts = context.texts;
  final id = await showSheet<String>(
    context,
    _Candidates((id: of.id, day: date.day)),
  );
  if (id == null || !context.mounted) return;
  await changeSeries(
    context,
    ref,
    done: texts.seriesLinked,
    change: (series, change) => series.link(of.id, date.day, id, change),
  );
}

class _Candidates extends ConsumerWidget {
  const new(this.of);

  final OfSeries of;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(candidatesProvider(of));
    final today = ref.watch(todayProvider);
    if (read.hasError) return Message(sentence: texts.notRead);
    final entries = read.value;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(
          texts.seriesWhich,
          more: entries != null && entries.isEmpty
              ? texts.seriesNoneNear
              : null,
          hasAmounts: true,
        ),
        for (final entry in entries ?? const <Entry>[])
          EntryTile(
            entry,
            first: [context.dayInside(entry.day, today: today)],
            onTap: () => Navigator.of(context).pop(entry.id),
          ),
      ],
    );
  }
}
