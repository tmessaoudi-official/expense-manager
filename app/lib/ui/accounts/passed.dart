import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/passed.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/date_what_is_there.dart';
import 'package:expense_manager/ui/accounts/last_day.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Money whose last day has passed, and that is still in the balance: a touch
/// opens the answers (`LED-015` acceptance 9).
class PassedTile extends ConsumerWidget {
  const new(this.passed, {this.withAccount = false, super.key});

  final Passed passed;

  /// The account is not in view.
  final bool withAccount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:of, :left) = passed;
    return LedgerTile(
      leading: LookBadge(
        icon: accountIcon(of.account.type),
        colour: LookColour.blue,
      ),
      title: of.account.title,
      subtitle: context.texts.passedOn(
        context.dayInside(left.on, today: ref.watch(todayProvider)),
      ),
      money: left.left,
      onTap: () =>
          unawaited(openPassed(context, ref, passed, withAccount: withAccount)),
    );
  }
}

/// Asks what became of it. [withAccount] is for where the account is not in
/// view.
Future<void> openPassed(
  BuildContext context,
  WidgetRef ref,
  Passed passed, {
  bool withAccount = false,
}) async {
  final (messenger, texts) = (undoMessenger(context), context.texts);
  final chosen = await showSheet<Future<void> Function()>(
    context,
    _PassedSheet(
      passed,
      withAccount: withAccount,
      // What is chosen runs once the sheet is gone, over the page under it.
      onKept: (until) => _answer(context, ref, passed, until: until),
      onOther: () => _keepUntilOther(context, ref, passed),
      onPart: () => _keepPart(context, ref, passed),
      onRemoved: () => _answer(context, ref, passed),
      onEntry: (id) => _nameEntry(context, ref, passed, id),
      onWeek: () => _askInAWeek(context, ref, passed),
      onAccount: () => openPage(context, AccountScreen(passed.of.account.id!)),
    ),
  );
  if (chosen == null) return;
  // Its line is gone: it was answered, or used, while this was asked.
  if (!context.mounted) return _say(messenger, texts.passedChanged);
  await chosen();
}

void _say(UndoPlace messenger, String sentence) =>
    messenger.say((_) => sentence);

/// The day that is proposed for what was kept, when the account has a rule.
Day? _proposed(Passed passed, Day today) =>
    passed.of.account.limits?.expiry?.next(passed.left.on, today: today);

/// Runs a change of what has passed and offers to take it back.
Future<void> _change(
  BuildContext context,
  WidgetRef ref, {
  required String Function(BuildContext) done,
  required Future<PassedUndo> Function(ExpiryRepository, Change) change,
}) async {
  final messenger = undoMessenger(context);
  final texts = context.texts;
  final (expiries, newChange) = (
    ref.read(storeProvider).expiries,
    ref.read(changeProvider),
  );
  PassedUndo? undo;
  await tryToSave(context, () async {
    try {
      undo = await change(expiries, newChange());
    } on PassedChanged {
      _say(messenger, texts.passedChanged);
    }
  });
  if (undo case final undo?) {
    offerUndo(
      messenger,
      texts,
      done: done,
      entryId: undo.entryId,
      onUndo: () => expiries.undo(undo, newChange()),
    );
  }
}

/// All of it was kept [until] a day, or [kept] of it, and the rest is gone.
/// Without a day all of it is gone.
Future<void> _answer(
  BuildContext context,
  WidgetRef ref,
  Passed passed, {
  Day? until,
  Money? kept,
}) {
  final today = ref.read(todayProvider);
  final (:of, :left) = passed;
  final note = context.texts.notUsedInTime;
  return _change(
    context,
    ref,
    done: (context) => until == null
        ? context.texts.passedDoneRemoved(context.money(left.left))
        : context.texts.passedDoneKept(
            context.money(kept ?? left.left),
            context.dayInside(until, today: today),
          ),
    change: (expiries, change) => expiries.answer(
      of.account.id!,
      left.on,
      kept: until == null ? Money.zero(left.left.currency) : kept,
      until: until,
      note: note,
      change: change,
    ),
  );
}

/// A day that is not the one of the rule.
Future<Day?> _pickUntil(BuildContext context, WidgetRef ref, Passed passed) {
  final today = ref.read(todayProvider);
  return pickLastDay(
    context,
    day: _proposed(passed, today),
    first: today,
    today: today,
  );
}

Future<void> _keepUntilOther(
  BuildContext context,
  WidgetRef ref,
  Passed passed,
) async {
  final (messenger, texts) = (undoMessenger(context), context.texts);
  final until = await _pickUntil(context, ref, passed);
  if (until == null) return;
  if (!context.mounted) return _say(messenger, texts.passedChanged);
  await _answer(context, ref, passed, until: until);
}

Future<void> _keepPart(
  BuildContext context,
  WidgetRef ref,
  Passed passed,
) async {
  final texts = context.texts;
  final messenger = undoMessenger(context);
  final today = ref.read(todayProvider);
  final left = passed.left.left;
  final typed = await askAmount(
    context,
    title: texts.passedPartAsk,
    currency: left.currency,
  );
  if (typed == null) return;
  if (!context.mounted) return _say(messenger, texts.passedChanged);
  final kept = typed.money(left.currency);
  if (kept.isZero) return _say(messenger, texts.passedPartNone);
  if (kept > left) {
    return messenger.say(
      (context) => texts.passedPartMost(context.money(left)),
    );
  }
  final proposed = _proposed(passed, today);
  final until = await (proposed == null
      ? _pickUntil(context, ref, passed)
      : askDay(
          context,
          title: texts.passedUntilAsk,
          days: [proposed],
          today: today,
          first: today,
          last: Day(today.year + 20, 12, 31),
        ));
  if (until == null) return;
  if (!context.mounted) return _say(messenger, texts.passedChanged);
  await _answer(context, ref, passed, until: until, kept: kept);
}

Future<void> _nameEntry(
  BuildContext context,
  WidgetRef ref,
  Passed passed,
  String id,
) => _change(
  context,
  ref,
  done: (context) => context.texts.passedDoneEntry,
  change: (expiries, change) =>
      expiries.nameTakenOff(id, passed.left.on, change),
);

Future<void> _askInAWeek(
  BuildContext context,
  WidgetRef ref,
  Passed passed,
) async {
  final messenger = undoMessenger(context);
  final texts = context.texts;
  final (reminders, newChange, today) = (
    ref.read(storeProvider).reminders,
    ref.read(changeProvider),
    ref.read(todayProvider),
  );
  final (:of, :left) = passed;
  final until = today.addDays(7);
  final said = texts.passedDoneLater(context.dayInside(until, today: today));
  Day? before;
  Future<Day?> putOff(Day? until) => reminders.putOffPassed(
    of.account.id!,
    left.on,
    until: until,
    change: newChange(),
  );
  final isDone = await tryToSave(context, () async {
    before = await putOff(until);
  });
  if (!isDone) return;
  offerUndo(messenger, texts, done: (_) => said, onUndo: () => putOff(before));
}

class _PassedSheet extends ConsumerWidget {
  const new(
    this.passed, {
    required this.withAccount,
    required this.onKept,
    required this.onOther,
    required this.onPart,
    required this.onRemoved,
    required this.onEntry,
    required this.onWeek,
    required this.onAccount,
  });

  final Passed passed;
  final bool withAccount;
  final Future<void> Function(Day until) onKept;
  final Future<void> Function() onOther;
  final Future<void> Function() onPart;
  final Future<void> Function() onRemoved;
  final Future<void> Function(String id) onEntry;
  final Future<void> Function() onWeek;
  final Future<void> Function() onAccount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final (:of, :left) = passed;
    final taken = ref.watch(
      takenOffProvider((accountId: of.account.id!, on: left.on)),
    );
    final entry = taken.value;
    final proposed = _proposed(passed, today);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(
          of.account.title,
          more: [
            context.money(left.left),
            texts.passedOn(context.dayInside(left.on, today: today)),
          ].join(' · '),
          hasAmounts: true,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(texts.passedAsk, style: theme.textTheme.titleSmall),
        ),
        if (!left.keptBefore.isZero)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(texts.passedKeptBefore(context.money(left.keptBefore))),
          ),
        // Without it the same money could be taken off twice.
        // While this closes it was answered, and that is no fault.
        if (taken.hasError && taken.error is! PassedChanged)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(texts.notRead),
          ),
        if (entry != null)
          EntryTile(entry, first: [context.dayInside(entry.day, today: today)]),
        for (final (icon, label, action)
            in <(IconData, String, Future<void> Function())>[
              if (entry?.id case final id?)
                (Icons.link, texts.passedEntry, () => onEntry(id)),
              if (proposed != null)
                (
                  Icons.check,
                  texts.passedKeptUntil(
                    context.dayInside(proposed, today: today),
                  ),
                  () => onKept(proposed),
                ),
              (Icons.event_outlined, texts.passedKeptOther, onOther),
              (Icons.call_split, texts.passedPart, onPart),
              (Icons.remove_circle_outline, texts.passedRemoved, onRemoved),
              (Icons.schedule, texts.passedWeek, onWeek),
              if (withAccount)
                (
                  Icons.account_balance_wallet_outlined,
                  texts.passedSee,
                  onAccount,
                ),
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

/// On the page of an account: what has no last day in spite of its rule, what
/// was kept after its day, and what was taken off in excess (`LED-015`
/// acceptances 8, 10 and 11).
class ExpiryLines extends ConsumerWidget {
  const new(this.of, {super.key});

  final LimitedToday of;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final account = of.account;
    final undated = Money.sum([
      for (final (day: _, :until, :left) in of.days.arrived)
        if (until == null) left,
    ], account.currency);
    final tooMuch = ref.watch(tooMuchProvider(account.id!)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (account.limits?.expiry != null && !undated.isZero)
          _Line(
            texts.expiryUndated(context.money(undated)),
            action: texts.expiryDate,
            onAction: () => unawaited(_date(context, ref)),
          ),
        for (final kept in of.kept)
          if (kept.until >= today) _KeptLine(kept, key: ValueKey(kept.id)),
        for (final one in tooMuch)
          _Line(
            texts.tooMuchOff(context.money(one.amount)),
            action: texts.tooMuchFix,
            onAction: () => unawaited(_giveBack(context, ref, one)),
          ),
      ],
    );
  }

  Future<void> _date(BuildContext context, WidgetRef ref) async {
    final (texts, messenger) = (context.texts, undoMessenger(context));
    Future<void> Function()? undate;
    final isDone = await tryToSave(context, () async {
      undate = await dateWhatIsThere(context, ref, of.account.id!);
    });
    if (!isDone || undate == null) return;
    offerUndo(messenger, texts, done: (_) => texts.expiryDated, onUndo: undate);
  }

  Future<void> _giveBack(
    BuildContext context,
    WidgetRef ref,
    TooMuch one,
  ) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (expiries, newChange) = (
      ref.read(storeProvider).expiries,
      ref.read(changeProvider),
    );
    Payment? was;
    await tryToSave(context, () async {
      try {
        was = await expiries.giveBack(of.account.id!, one, newChange());
      } on PassedChanged {
        _say(messenger, texts.passedChanged);
      }
    });
    if (was case final was?) {
      offerUndo(
        messenger,
        texts,
        done: (_) => texts.tooMuchFixed,
        entryId: was.id,
        onUndo: () => expiries.takeBack(was, newChange()),
      );
    }
  }
}

class _Line extends StatelessWidget {
  const new(this.text, {required this.action, required this.onAction});

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(text),
      TextButton(onPressed: onAction, child: Text(action)),
    ],
  );
}

class _KeptLine extends ConsumerWidget {
  const new(this.kept, {super.key});

  final KeptOn kept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    return _Line(
      texts.passedDoneKept(
        context.money(kept.amount),
        context.dayInside(kept.until, today: today),
      ),
      action: texts.keptChange,
      onAction: () => unawaited(_open(context, ref)),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final (messenger, texts) = (undoMessenger(context), context.texts);
    final chosen = await showSheet<Future<void> Function()>(
      context,
      Builder(
        // What is chosen runs over the page, once the sheet is gone.
        builder: (sheet) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            for (final (icon, label, action)
                in <(IconData, String, Future<void> Function())>[
                  (
                    Icons.event_outlined,
                    texts.keptChange,
                    () => _changeDay(context, ref),
                  ),
                  (
                    Icons.undo,
                    texts.keptForget,
                    () => _change(
                      context,
                      ref,
                      done: (context) => context.texts.keptForgotten,
                      change: (expiries, change) =>
                          expiries.forgetKept(kept.id, change),
                    ),
                  ),
                ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.of(sheet).pop(action),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    if (!context.mounted) return _say(messenger, texts.passedChanged);
    await chosen();
  }

  Future<void> _changeDay(BuildContext context, WidgetRef ref) async {
    final (messenger, texts) = (undoMessenger(context), context.texts);
    final today = ref.read(todayProvider);
    final day = await pickLastDay(
      context,
      day: kept.until,
      first: today,
      today: today,
    );
    if (day == null || day == kept.until) return;
    if (!context.mounted) return _say(messenger, texts.passedChanged);
    await _change(
      context,
      ref,
      done: (context) => context.texts.keptChanged,
      change: (expiries, change) => expiries.changeKept(kept.id, day, change),
    );
  }
}
