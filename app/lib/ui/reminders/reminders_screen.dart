import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/hidden_amounts.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/reminders/ask_for_reminders.dart';
import 'package:expense_manager/ui/reminders/reminder_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Which reminders come, when, and the next ones (`OBL-003`).
class RemindersScreen extends ConsumerWidget {
  const new({super.key});

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    ReminderChoices Function(ReminderChoices kept) become,
  ) => tryToSave(
    context,
    () => ref
        .read(storeProvider)
        .reminders
        .change(become, now: ref.read(clockProvider)().toUtc()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(reminderChoicesProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.remindersTitle),
        actions: const [AmountsEye(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: switch (read.value) {
          _ when read.hasError => Message(sentence: texts.notRead),
          final choices? => _body(context, ref, choices),
          null => const SizedBox.shrink(),
        },
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, ReminderChoices choices) {
    final texts = context.texts;
    final (:rules, :showsAmounts) = choices;
    final ReminderRules(:minute, :quiet, :off) = rules;
    final isQuietOn = quiet.from != quiet.to;
    final today = ref.watch(todayProvider);
    final heldUntil = quiet.after((day: today, minute: minute)).minute;
    final coming = ref.watch(comingRemindersProvider);
    void save({
      int? at,
      QuietHours Function(QuietHours kept)? calm,
      Set<ReminderKind> Function(Set<ReminderKind> kept)? without,
      bool? withAmounts,
    }) => unawaited(
      // Another one may have been made just before.
      _choose(
        context,
        ref,
        (kept) => (
          rules: ReminderRules(
            minute: at ?? kept.rules.minute,
            quiet: calm?.call(kept.rules.quiet) ?? kept.rules.quiet,
            off: without?.call(kept.rules.off) ?? kept.rules.off,
          ),
          showsAmounts: withAmounts ?? kept.showsAmounts,
        ),
      ),
    );
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: child,
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const _Allowance(),
        _TimeLine(
          title: texts.reminderHour,
          minute: minute,
          note: heldUntil == minute
              ? null
              : texts.reminderHourQuiet(context.timeOf(heldUntil)),
          onChanged: (at) => save(at: at),
        ),
        SwitchListTile(
          title: Text(texts.quietHours),
          subtitle: Text(texts.quietHoursNote),
          value: isQuietOn,
          onChanged: (isOn) => save(
            calm: (_) =>
                isOn ? const QuietHours() : const QuietHours(from: 0, to: 0),
          ),
        ),
        if (isQuietOn) ...[
          _TimeLine(
            title: texts.quietFrom,
            minute: quiet.from,
            onChanged: (at) => save(
              calm: (kept) => QuietHours(from: at, to: kept.to),
            ),
          ),
          _TimeLine(
            title: texts.quietTo,
            minute: quiet.to,
            onChanged: (at) => save(
              calm: (kept) => QuietHours(from: kept.from, to: at),
            ),
          ),
        ],
        SwitchListTile(
          title: Text(texts.reminderAmounts),
          subtitle: Text(
            showsAmounts && ref.watch(hidesAmountsProvider)
                ? texts.reminderAmountsHidden
                : texts.reminderAmountsNote,
          ),
          value: showsAmounts,
          onChanged: (isOn) => save(withAmounts: isOn),
        ),
        padded(FormTitle(texts.reminderKinds)),
        for (final (kind, title, note) in [
          (ReminderKind.due, texts.reminderKindDue, texts.reminderKindDueNote),
          (
            ReminderKind.check,
            texts.reminderKindCheck,
            texts.reminderKindCheckNote,
          ),
          (
            ReminderKind.missed,
            texts.reminderKindMissed,
            texts.reminderKindMissedNote,
          ),
          (
            ReminderKind.trialEnds,
            texts.reminderKindTrial,
            texts.reminderKindTrialNote,
          ),
          (
            ReminderKind.lastDay,
            texts.reminderKindLastDay,
            texts.reminderKindLastDayNote,
          ),
          (
            ReminderKind.plannedEnd,
            texts.reminderKindPlanned,
            texts.reminderKindPlannedNote,
          ),
          (
            ReminderKind.shortfall,
            texts.reminderKindShortfall,
            texts.reminderKindShortfallNote(daysWarned),
          ),
          (
            ReminderKind.expires,
            texts.reminderKindExpires,
            texts.reminderKindExpiresNote,
          ),
          (
            ReminderKind.cardUse,
            texts.reminderKindCard,
            texts.reminderKindCardNote,
          ),
          (
            ReminderKind.lunarYear,
            texts.reminderKindLunar,
            texts.reminderKindLunarNote,
          ),
          (
            ReminderKind.accounts,
            texts.reminderKindAccounts,
            texts.reminderKindAccountsNote(dayToCheck),
          ),
          (
            ReminderKind.pace,
            texts.reminderKindPace,
            texts.reminderKindPaceNote,
          ),
        ])
          SwitchListTile(
            title: Text(title),
            subtitle: Text(note),
            value: !off.contains(kind),
            onChanged: (isOn) => save(
              without: (kept) =>
                  isOn ? kept.difference({kind}) : {...kept, kind},
            ),
          ),
        padded(FormTitle(texts.remindersNext)),
        ...switch (coming.value) {
          _ when coming.hasError => [padded(Text(texts.notRead))],
          [] => [padded(Text(texts.remindersNone(daysReminded)))],
          final all? => [_Coming(all)],
          null => const <Widget>[],
        },
      ],
    );
  }
}

/// The next ones, by the moment they come at.
class _Coming extends StatefulWidget {
  const new(this.all);

  final List<ComingReminder> all;

  @override
  State<_Coming> createState() => _ComingState();
}

class _ComingState extends State<_Coming> {
  static const _few = 10;

  bool _showsAll = false;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final all = widget.all;
    final shown = _showsAll ? all : all.take(_few).toList();
    final style = Theme.of(context).textTheme.titleSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, (:reminder, :of)) in shown.indexed) ...[
          if (index == 0 || shown[index - 1].reminder.at != reminder.at)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                texts.reminderAt(
                  dayAlone(texts, reminder.at.day),
                  context.timeOf(reminder.at.minute),
                ),
                style: style,
              ),
            ),
          ReminderTile(
            key: ValueKey(reminder.same),
            kind: reminder.kind,
            about: reminder.about,
            of: of,
          ),
        ],
        if (shown.length < all.length)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton(
                onPressed: () => setState(() => _showsAll = true),
                child: Text(texts.missedOthers(all.length - shown.length)),
              ),
            ),
          ),
      ],
    );
  }
}

/// What the phone does not let the app do, with the way to change it.
class _Allowance extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final allowed = ref.watch(remindersAllowedProvider).value;
    if (allowed == null || (allowed.toShow && allowed.isExact)) {
      return const SizedBox.shrink();
    }
    final (title, why, allow) = allowed.toShow
        ? (texts.remindersLate, texts.remindersLateWhy, allowExactReminders)
        : (texts.remindersRefused, texts.remindersRefusedWhy, allowReminders);
    return Card.filled(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(why),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => unawaited(
                  allow(ProviderScope.containerOf(context, listen: false)),
                ),
                child: Text(texts.remindersAllow),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A time of the day, and the clock to change it.
class _TimeLine extends StatelessWidget {
  const new({
    required this.title,
    required this.minute,
    required this.onChanged,
    this.note,
  });

  /// Any larger, the hours of the clock lie over each other, and its boxes cut
  /// their words. The hour is typed then, in figures that are large by
  /// themselves.
  static const _clear = 1.3;

  final String title;
  final int minute;
  final String? note;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text([context.timeOf(minute), ?note].join('\n')),
    trailing: const Icon(Icons.schedule),
    onTap: () async {
      final isLarge = MediaQuery.textScalerOf(context).scale(10) > _clear * 10;
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
        initialEntryMode: isLarge ? .input : .dial,
        builder: (context, picker) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: _clear,
          child: picker!,
        ),
      );
      if (picked != null) onChanged(picked.hour * 60 + picked.minute);
    },
  );
}
