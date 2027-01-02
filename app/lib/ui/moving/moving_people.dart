import 'package:engines/engines.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_balance.dart';
import 'package:expense_manager/ui/moving/moving_categories.dart';
import 'package:expense_manager/ui/moving/moving_name.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:expense_manager/ui/moving/moving_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What is said of somebody. That of [_Sum] is in one currency.
sealed class _About {
  const new();
}

final class _Settled extends _About {
  const new();
}

final class _Owed extends _About {
  const new();
}

final class _Sum extends _About {
  const new(this.code);

  final String code;
}

final class _Rename extends _About {
  const new();
}

final class _Separate extends _About {
  const new();
}

final class _Leave extends _About {
  const new();
}

/// Whose the loans of the file are, and what is still owed.
class MovingPeoplePage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MovingPage(
    title: context.texts.movingPeople,
    several: _several,
    parts: (context, draft, say) {
      final texts = context.texts;
      if (draft.loans.isEmpty) return [Message(sentence: texts.movingNobody)];
      final left = draft.leftPeople;
      return [
        MovingNote(
          draft.isClean ? texts.movingPeopleHelpClean : texts.movingPeopleHelp,
        ),
        if (!isChoosing(context))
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
        if (left.isNotEmpty) ...[
          MovingHeading(texts.movingRemoved),
          MovingNote(texts.movingRemovedHelp),
          for (final one in left)
            MovingLine(
              title: one.name,
              said: _moved(context, one),
              onTap: () => say(draft.withPeopleLeft([one.name], isLeft: false)),
            ),
        ],
      ];
    },
  );

  static List<MovingDeed> _several(
    BuildContext context,
    MovingDraft draft,
    Set<String> chosen,
  ) {
    final texts = context.texts;
    final names = [
      for (final one in draft.people)
        if (chosen.contains(formerKey(one.name))) one.name,
    ];
    return [
      (
        name: texts.movingJoin,
        atLeast: 2,
        refusal: draft.canJoin(names) ? null : texts.movingPeopleHere,
        make: () async {
          // One that is here keeps the name that they have.
          final name =
              draft.nameOfHere(names) ??
              await askName(context, title: texts.movingJoinName, names: names);
          if (name == null) return null;
          var next = draft;
          for (final each in names) {
            final person = next.people
                .where((one) => formerKey(one.name) == formerKey(each))
                .firstOrNull;
            if (person != null) next = next.withName(person, name);
          }
          return next;
        },
      ),
      (
        name: texts.removeAction,
        atLeast: 1,
        refusal: null,
        make: () async => draft.withPeopleLeft(names, isLeft: true),
      ),
    ];
  }

  Widget _unnamed(
    BuildContext context,
    WidgetRef ref,
    MovingDraft draft,
    MovingSay say,
    FormerPayment one,
  ) {
    final name = draft.personOf(one);
    return MovingLine(
      title: context.formerTitle(draft, one.row),
      said: [
        name ?? context.texts.movingWho,
        context.dayInside(one.day, today: draft.today),
      ],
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

  static List<String> _moved(BuildContext context, MovedPerson one) => [
    for (final given in one.given.values)
      context.texts.loanGivenSum(context.money(given.abs())),
    for (final taken in one.taken.values)
      context.texts.loanReceivedSum(context.money(taken)),
  ];

  Widget _person(
    BuildContext context,
    WidgetRef ref,
    MovingDraft draft,
    MovingSay say,
    MovedPerson one,
  ) {
    final texts = context.texts;
    return MovingLine(
      id: formerKey(one.name),
      title: one.name,
      said: [
        ..._moved(context, one),
        if (draft.unsaid.any((each) => each.name == one.name))
          texts.movingOwedAsk
        else if (one.isOwed)
          ..._owed(context, draft, one.name)
        else
          texts.movingSettled,
        if (draft.isPartSettled(one)) texts.movingPartSettled,
      ],
      onTap: () => _ask(context, ref, draft, say, one),
    );
  }

  static Future<void> _ask(
    BuildContext context,
    WidgetRef ref,
    MovingDraft draft,
    MovingSay say,
    MovedPerson one,
  ) async {
    final texts = context.texts;
    final said = _sumsOf(draft, one.name);
    final inFile = draft.owedInFile(one.name);
    final here = draft.openWith(one.name);
    final codes = {...said.keys, ...inFile.keys, ...here.keys};
    MovingOption<_About> plain(_About about, String name, {String? more}) =>
        (value: about, name: name, more: more, isChosen: false);
    final about = await pickOption<_About>(
      context,
      title: one.name,
      hasAmounts: true,
      options: [
        (
          value: const _Settled(),
          name: texts.movingSettled,
          more: null,
          isChosen: !one.isOwed,
        ),
        (
          value: const _Owed(),
          name: texts.movingStillOwed,
          more: draft.isPartSettled(one) ? texts.movingPartSettledMore : null,
          isChosen: one.isOwed,
        ),
        if (draft.isClean && one.isOwed)
          for (final code in codes)
            plain(
              _Sum(code),
              texts.movingOwedInAll,
              more: switch (said[code]) {
                final sum? => context.owedSaid(sum),
                null when codes.length > 1 => context.currencyName(.of(code)),
                null => null,
              },
            ),
        plain(const _Rename(), texts.movingRename),
        if (draft.namesOf(one) case final names when names.isNotEmpty)
          plain(
            const _Separate(),
            texts.movingSeparate,
            more: names.join(' · '),
          ),
        plain(
          const _Leave(),
          texts.removeAction,
          more: texts.movingRemovePersonMore,
        ),
      ],
    );
    if (about == null || !context.mounted) return;
    switch (about) {
      case _Settled() || _Owed():
        say(draft.withOwed(one.name, isOwed: about is _Owed));
      case _Separate():
        say(draft.withSeparated(one));
      case _Leave():
        say(draft.withPeopleLeft([one.name], isLeft: true));
      case _Rename() when draft.isHere(one):
        tell(context, texts.movingPersonHere);
      case _Rename():
        final name = await pickPersonAmong(
          context,
          names: knownNames(ref, draft),
          chosen: one.name,
        );
        if (name != null) say(draft.withName(one, name));
      case _Sum(:final code):
        final nothing = Money.zero(Currency.of(code));
        await openPage(
          context,
          MovingSumForm(
            title: one.name,
            label: texts.movingOwedInAll,
            minus: texts.movingIOwe,
            help: here.containsKey(code)
                ? (context) => context.texts.movingOwedHelp(
                    context.owedSaid(inFile[code] ?? nothing),
                    context.owedSaid(here[code]!),
                  )
                : null,
            start: said[code] ?? inFile[code] ?? nothing,
            isSaid: (draft) =>
                draft.choices.owedInAll[formerKey(one.name)]?[code] != null,
            keep: (draft, sum) => draft.withOwedInAll(one.name, code, sum),
          ),
          isForm: true,
        );
    }
  }

  static Map<String, Money> _sumsOf(MovingDraft draft, String name) => {
    for (final MapEntry(:key, :value) in draft.plan.owed.entries)
      if (formerKey(key) == formerKey(name)) ...value,
  };

  /// What is between the user and [name], in each currency.
  List<String> _owed(BuildContext context, MovingDraft draft, String name) {
    final open = [
      for (final sum in _sumsOf(draft, name).values)
        if (!sum.isZero) context.owedSaid(sum),
    ];
    return open.isEmpty ? [context.texts.movingStillOwed] : open;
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
