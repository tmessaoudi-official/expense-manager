import 'package:engines/engines.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_categories.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:expense_manager/ui/moving/moving_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

enum _About { settled, owed, name, separate }

/// Whose the loans of the file are, and what is still owed.
class MovingPeoplePage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MovingPage(
    title: context.texts.movingPeople,
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.loans.isEmpty) return [Message(sentence: texts.movingNobody)];
      return [
        MovingNote(texts.movingPeopleHelp),
        for (final (one, other) in draft.alike)
          _Alike(
            texts.movingAlike(one, other),
            onSaid: ({required isOne}) =>
                say(draft.withAlike(one, other, isOne: isOne)),
          ),
        if (draft.unnamed.isNotEmpty) ...[
          MovingHeading(texts.movingUnnamedPeople),
          for (final one in draft.unnamed)
            _unnamed(context, ref, draft, say, one),
        ],
        if (draft.people.isNotEmpty) ...[
          MovingHeading(texts.movingPeople),
          for (final one in draft.people)
            _person(context, ref, draft, say, one),
        ],
      ];
    },
  );

  Widget _unnamed(
    BuildContext context,
    WidgetRef ref,
    MovingDraft draft,
    MovingSay say,
    FormerPayment one,
  ) {
    final name = draft.personOf(one);
    return LedgerTile(
      title: context.formerTitle(draft, one.row),
      subtitle: [
        name ?? context.texts.movingWho,
        context.dayInside(one.day, today: draft.today),
      ].join(' · '),
      money: one.amount,
      onTap: () async {
        final picked = await pickPersonAmong(
          context,
          names: knownNames(ref, draft),
          chosen: name,
        );
        if (picked != null) say(draft.withRowPerson(one.row.id, picked));
      },
    );
  }

  Widget _person(
    BuildContext context,
    WidgetRef ref,
    MovingDraft draft,
    MovingSay say,
    MovedPerson one,
  ) {
    final texts = context.texts;
    return LedgerTile(
      title: one.name,
      subtitle: [
        for (final given in one.given.values)
          texts.loanGivenSum(context.money(given.abs())),
        for (final taken in one.taken.values)
          texts.loanReceivedSum(context.money(taken)),
        if (one.isOwed)
          ..._owed(context, draft, one.name)
        else
          texts.movingSettled,
      ].join(' · '),
      onTap: () async {
        final about = await pickOption<_About>(
          context,
          title: one.name,
          options: [
            (
              value: .settled,
              name: texts.movingSettled,
              more: null,
              isChosen: !one.isOwed,
            ),
            (
              value: .owed,
              name: texts.movingStillOwed,
              more: null,
              isChosen: one.isOwed,
            ),
            (
              value: .name,
              name: texts.movingRename,
              more: null,
              isChosen: false,
            ),
            if (draft.namesOf(one) case final names when names.isNotEmpty)
              (
                value: .separate,
                name: texts.movingSeparate,
                more: names.join(' · '),
                isChosen: false,
              ),
          ],
        );
        switch (about) {
          case null:
            return;
          case .settled || .owed:
            say(draft.withOwed(one.name, isOwed: about == .owed));
          case .separate:
            say(draft.withSeparated(one));
          case .name:
            if (!context.mounted) return;
            final name = await pickPersonAmong(
              context,
              names: knownNames(ref, draft),
              chosen: one.name,
            );
            if (name != null) say(draft.withName(one, name));
        }
      },
    );
  }

  /// What is between the user and [name], in each currency.
  List<String> _owed(BuildContext context, MovingDraft draft, String name) {
    final texts = context.texts;
    final sums = [
      for (final MapEntry(:key, :value) in draft.plan.owed.entries)
        if (formerKey(key) == formerKey(name)) ...value.values,
    ];
    final open = [
      for (final sum in sums)
        if (sum.isNegative)
          texts.movingYouOwe(context.money(sum.abs()))
        else if (!sum.isZero)
          texts.movingOwesYou(context.money(sum)),
    ];
    return open.isEmpty ? [texts.movingStillOwed] : open;
  }
}

/// Asks whether two names are one person.
class _Alike extends StatelessWidget {
  const new(this.question, {required this.onSaid});

  final String question;
  final void Function({required bool isOne}) onSaid;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => onSaid(isOne: true),
                child: Text(context.texts.movingSame),
              ),
              TextButton(
                onPressed: () => onSaid(isOne: false),
                child: Text(context.texts.movingTwo),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
