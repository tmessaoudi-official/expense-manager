import 'package:engines/engines.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_name.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:expense_manager/ui/moving/moving_words.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:material_ui/material_ui.dart';

/// Something that is ticked or not.
class _Tick extends StatelessWidget {
  const new({
    required this.title,
    required this.said,
    required this.isOn,
    required this.onChanged,
    this.onMore,
  });

  final String title;
  final List<String> said;
  final bool isOn;

  /// Null for one that cannot be.
  final ValueChanged<bool>? onChanged;

  /// Opens what else can be said of it.
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final tick = CheckboxListTile(
      controlAffinity: ListTileControlAffinity.leading,
      value: isOn,
      title: Text(title),
      subtitle: Text(said.join(' · ')),
      onChanged: switch (onChanged) {
        final onChanged? => (isOn) => onChanged(isOn ?? false),
        null => null,
      },
    );
    final onMore = this.onMore;
    if (onMore == null) return tick;
    // Beside the line: inside it, a screen reader would not find it.
    final more = Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: IconButton(
        icon: const Icon(Icons.edit_outlined),
        tooltip: context.texts.movingRenameOf(title),
        onPressed: onMore,
      ),
    );
    // Large letters need the whole width.
    if (MediaQuery.textScalerOf(context).scale(10) > 15) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [tick, more],
      );
    }
    return Row(
      children: [
        Expanded(child: tick),
        more,
      ],
    );
  }
}

/// Which loans were gifts.
class MovingGiftsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.movingGifts,
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.gifts.isEmpty) return [Message(sentence: texts.movingNoGifts)];
      return [
        MovingNote(
          draft.isClean ? texts.movingGiftsHelpClean : texts.movingGiftsHelp,
        ),
        if (!draft.isClean && draft.isGiftLeft)
          MovingNote(texts.movingGiftsLeft),
        for (final GiftProposal(payment: one) in draft.gifts)
          _Tick(
            title: draft.personOf(one) ?? context.formerTitle(draft, one.row),
            said: [
              if (one.amount.isNegative)
                texts.loanGivenSum(context.money(one.amount.abs()))
              else
                texts.loanReceivedSum(context.money(one.amount)),
              context.dayInside(one.day, today: draft.today),
              if (one.row.text.trim() case final text when text.isNotEmpty)
                text,
            ],
            isOn: draft.choices.gifts.contains(one.row.id),
            onChanged: (isOn) => say(draft.withGift(one.row.id, isOn: isOn)),
          ),
      ];
    },
  );
}

enum _OfEvent { name, separate }

/// Which old categories were a trip or a party.
class MovingEventsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.movingEvents,
    hasAmounts: false,
    several: _several,
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.events.isEmpty) {
        return [Message(sentence: texts.movingNoEvents)];
      }
      return [
        MovingNote(texts.movingEventsHelp),
        for (final one in draft.events)
          if (isChoosing(context))
            MovingLine(
              id: _idOf(one),
              title: one.name,
              said: _said(context, draft, one),
              onTap: () {},
            )
          else
            _Tick(
              title: one.name,
              said: _said(context, draft, one),
              isOn: one.isOn,
              onChanged: (isOn) => say(draft.withEvent(one, isOn: isOn)),
              onMore: () => _ask(context, draft, say, one),
            ),
      ];
    },
  );

  static String _idOf(EventUse one) => (one.rowIds.toList()..sort()).first;

  static List<String> _said(
    BuildContext context,
    MovingDraft draft,
    EventUse one,
  ) => [
    eventKindName(context.texts, one.kind),
    context.texts.movingSpan(
      context.dayInside(one.first, today: draft.today),
      context.dayInside(one.last, today: draft.today),
    ),
    context.texts.foundCount(one.rowIds.length),
  ];

  static List<MovingDeed> _several(
    BuildContext context,
    MovingDraft draft,
    Set<String> chosen,
  ) {
    final some = [
      for (final one in draft.events)
        if (chosen.contains(_idOf(one))) one,
    ];
    return [
      (
        name: context.texts.movingJoin,
        atLeast: 2,
        refusal: null,
        make: () async {
          final name = await askName(
            context,
            title: context.texts.movingJoinName,
            names: {for (final one in some) one.name}.toList(),
          );
          return name == null ? null : draft.withEventsJoined(some, name);
        },
      ),
      (
        name: context.texts.removeAction,
        atLeast: 1,
        refusal: null,
        make: () async => draft.withEventsOff(some),
      ),
    ];
  }

  static Future<void> _ask(
    BuildContext context,
    MovingDraft draft,
    MovingSay say,
    EventUse one,
  ) async {
    final texts = context.texts;
    // One that was never joined has only its name to change.
    final about = one.of.length < 2
        ? _OfEvent.name
        : await pickOption<_OfEvent>(
            context,
            title: one.name,
            options: [
              (
                value: .name,
                name: texts.movingRename,
                more: null,
                isChosen: false,
              ),
              (
                value: .separate,
                name: texts.movingSeparateEvents,
                more: [for (final each in one.of) each.name].join(' · '),
                isChosen: false,
              ),
            ],
          );
    if (about == null || !context.mounted) return;
    if (about == .separate) return say(draft.withEventSeparated(one));
    final name = await askName(
      context,
      title: texts.movingRename,
      start: one.name,
    );
    if (name != null) say(draft.withEventName(one, name));
  }
}

/// What may be there twice.
class MovingDoublesPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.movingDoubles,
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.doubles.isEmpty) {
        return [Message(sentence: texts.movingNoDoubles)];
      }
      final out = draft.choices.takenOut;
      return [
        MovingNote(texts.movingDoublesHelp),
        for (final reason in DoubleReason.values)
          if ([
                for (final one in draft.doubles)
                  if (one.reason == reason) one.payment,
              ]
              case final held when held.isNotEmpty) ...[
            MovingHeading(switch (reason) {
              .same => texts.movingDoubleSame,
              .alsoMoved => texts.movingDoubleMoved,
            }),
            MovingTickAll(
              isAll: held.every((one) => out.contains(one.row.id)),
              onChanged: (isOn) => say(
                draft.withTakenOut(held.map((one) => one.row.id), isOn: isOn),
              ),
            ),
            for (final one in held)
              _Tick(
                title: context.formerTitle(draft, one.row),
                said: [
                  context.money(one.amount),
                  context.dayInside(one.day, today: draft.today),
                  context.formerAccountName(draft, one.row.accountId),
                ],
                isOn: out.contains(one.row.id),
                onChanged: (isOn) =>
                    say(draft.withTakenOut([one.row.id], isOn: isOn)),
              ),
          ],
      ];
    },
  );
}

/// What comes again, and goes on here.
class MovingRepeatsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.movingRepeats,
    several: _several,
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.repeats.isEmpty) {
        return [Message(sentence: texts.movingNoRepeats)];
      }
      return [
        MovingNote(texts.movingRepeatsHelp),
        for (final one in draft.repeats)
          if (isChoosing(context))
            MovingLine(
              id: one.repeat.id,
              title: _nameOf(context, draft, one),
              said: _said(context, draft, one),
              onTap: () {},
            )
          else
            _Tick(
              title: _nameOf(context, draft, one),
              said: _said(context, draft, one),
              isOn: draft.choices.repeats.contains(one.repeat.id),
              onChanged: one.fault == null
                  ? (isOn) => say(draft.withRepeat(one.repeat.id, isOn: isOn))
                  : null,
              onMore: one.fault == null
                  ? () async {
                      final name = await askName(
                        context,
                        title: texts.movingRename,
                        start: draft.repeatName(one.repeat),
                      );
                      if (name == null) return;
                      say(draft.withRepeatName(one.repeat.id, name));
                    }
                  : null,
            ),
      ];
    },
  );

  static String _nameOf(
    BuildContext context,
    MovingDraft draft,
    RepeatProposal one,
  ) => switch (draft.repeatName(one.repeat)) {
    '' => context.repeatTitle(draft, one.repeat),
    final name => name,
  };

  static List<String> _said(
    BuildContext context,
    MovingDraft draft,
    RepeatProposal one,
  ) => [
    if (one.amount case final amount?) context.money(amount),
    if ((one.repeat.pace, one.next) case (final pace?, final next?)) ...[
      context.scheduleName(formerRecurrence(pace, next)),
      context.texts.seriesNext(context.dayInside(next, today: draft.today)),
    ],
    if (one.fault case final fault?)
      context.repeatFault(fault)
    else if (one.isHere)
      context.texts.movingRepeatHere,
  ];

  static List<MovingDeed> _several(
    BuildContext context,
    MovingDraft draft,
    Set<String> chosen,
  ) {
    final texts = context.texts;
    final some = [
      for (final one in draft.repeats)
        if (chosen.contains(one.repeat.id)) one,
    ];
    return [
      (
        name: texts.movingJoin,
        atLeast: 2,
        refusal: some.any((one) => one.fault == null)
            ? null
            : texts.movingJoinFaulty,
        make: () async {
          final name = await askName(
            context,
            title: texts.movingJoinName,
            names: {for (final one in some) _nameOf(context, draft, one)}
                .toList(),
          );
          return name == null ? null : draft.withRepeatsJoined(chosen, name);
        },
      ),
      (
        name: texts.removeAction,
        atLeast: 1,
        refusal: null,
        make: () async => draft.withRepeatsOff(chosen),
      ),
    ];
  }
}

enum _Habits { all, since, none }

/// From which day on the history says what is usual.
class MovingHabitsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.movingHabits,
    hasAmounts: false,
    parts: (context, draft, say) {
      final texts = context.texts;
      final since = draft.choices.habitsSince;
      final taught = draft.choices.learnsNothing
          ? _Habits.none
          : since == null
          ? _Habits.all
          : _Habits.since;
      Future<void> pick() async {
        final picked = await pickDay(
          context,
          start: since ?? proposeHabits(draft.reading) ?? draft.today,
          last: draft.today,
        );
        if (picked != null) say(draft.withHabits(picked));
      }

      return [
        MovingNote(texts.movingHabitsHelp),
        RadioGroup<_Habits>(
          groupValue: taught,
          onChanged: (picked) => switch (picked) {
            .since => pick().ignore(),
            .all => say(draft.withHabits(null)),
            .none => say(draft.withNothingLearned()),
            null => null,
          },
          child: Column(
            children: [
              RadioListTile(
                value: _Habits.all,
                title: Text(texts.movingHabitsAll),
              ),
              RadioListTile(
                value: _Habits.since,
                title: Text(
                  since == null
                      ? texts.movingHabitsFrom
                      : texts.movingHabitsSince(
                          context.dayInside(since, today: draft.today),
                        ),
                ),
              ),
              RadioListTile(
                value: _Habits.none,
                title: Text(texts.movingHabitsNone),
                subtitle: Text(texts.movingHabitsNoneHelp),
              ),
            ],
          ),
        ),
        if (taught == .since)
          MovingAction(texts.movingHabitsPick, onPressed: pick),
      ];
    },
  );
}

/// What does not come, and why.
class MovingLeftOutPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.movingLeftOut,
    hasAmounts: false,
    parts: (context, draft, say) {
      final held = <String, List<FormerRow>>{};
      for (final (:row, :reason) in draft.reading.leftOut) {
        (held[context.leftOutName(reason)] ??= []).add(row);
      }
      if (held.isEmpty) {
        return [Message(sentence: context.texts.movingLeftNone)];
      }
      return [
        for (final MapEntry(:key, :value) in held.entries) ...[
          MovingHeading(key),
          for (final one in value)
            ListTile(
              title: Text(context.formerTitle(draft, one)),
              subtitle: Text(
                [
                  switch (formerDay(one.day)) {
                    final day? => context.dayInside(day, today: draft.today),
                    null => one.day,
                  },
                  context.formerAccountName(draft, one.accountId),
                ].where((each) => each.isNotEmpty).join(' · '),
              ),
            ),
        ],
      ];
    },
  );
}
