import 'package:engines/engines.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_categories.dart';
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
  });

  final String title;
  final List<String> said;
  final bool isOn;

  /// Null for one that cannot be.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
    controlAffinity: ListTileControlAffinity.leading,
    value: isOn,
    title: Text(title),
    subtitle: Text(said.join(' · ')),
    onChanged: switch (onChanged) {
      final onChanged? => (isOn) => onChanged(isOn ?? false),
      null => null,
    },
  );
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
        MovingNote(texts.movingGiftsHelp),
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

/// Which old categories were a trip or a party.
class MovingEventsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.movingEvents,
    hasAmounts: false,
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.events.isEmpty) {
        return [Message(sentence: texts.movingNoEvents)];
      }
      return [
        MovingNote(texts.movingEventsHelp),
        for (final one in draft.events)
          _Tick(
            title: draft.eventOf(one)?.name ?? one.name,
            said: [
              eventKindName(texts, one.kind),
              texts.movingSpan(
                context.dayInside(one.first, today: draft.today),
                context.dayInside(one.last, today: draft.today),
              ),
              texts.foundCount(one.rowIds.length),
            ],
            isOn: draft.eventOf(one) != null,
            onChanged: (isOn) => say(draft.withEvent(one, isOn: isOn)),
          ),
      ];
    },
  );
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
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.repeats.isEmpty) {
        return [Message(sentence: texts.movingNoRepeats)];
      }
      return [
        MovingNote(texts.movingRepeatsHelp),
        for (final one in draft.repeats)
          _Tick(
            title: context.repeatTitle(draft, one.repeat),
            said: [
              if (one.amount case final amount?) context.money(amount),
              if ((one.repeat.pace, one.next) case (
                final pace?,
                final next?,
              )) ...[
                context.scheduleName(formerRecurrence(pace, next)),
                texts.seriesNext(context.dayInside(next, today: draft.today)),
              ],
              if (one.fault case final fault?)
                context.repeatFault(fault)
              else if (one.isHere)
                texts.movingRepeatHere,
            ],
            isOn: draft.choices.repeats.contains(one.repeat.id),
            onChanged: one.fault == null
                ? (isOn) => say(draft.withRepeat(one.repeat.id, isOn: isOn))
                : null,
          ),
      ];
    },
  );
}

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
        RadioGroup<bool>(
          groupValue: since != null,
          onChanged: (isSince) => switch (isSince) {
            true => pick().ignore(),
            false => say(draft.withHabits(null)),
            null => null,
          },
          child: Column(
            children: [
              RadioListTile(value: false, title: Text(texts.movingHabitsAll)),
              RadioListTile(
                value: true,
                title: Text(
                  since == null
                      ? texts.movingHabitsFrom
                      : texts.movingHabitsSince(
                          context.dayInside(since, today: draft.today),
                        ),
                ),
              ),
            ],
          ),
        ),
        if (since != null)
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
