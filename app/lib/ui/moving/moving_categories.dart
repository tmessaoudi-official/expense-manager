import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_name.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:expense_manager/ui/moving/moving_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What each old category becomes. Those that may be wrong come first, and what
/// was removed last.
class MovingCategoriesPage extends ConsumerWidget {
  const new({super.key});

  static String _idOf(CategoryUse one) {
    final (:categoryId, :isIncome) = one.proposal.use;
    return '$isIncome:$categoryId';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => MovingPage(
    title: context.texts.categoriesTitle,
    several: (context, draft, chosen) => _several(context, ref, draft, chosen),
    parts: (context, draft, say) {
      final texts = context.texts;
      final all = draft.categories;
      if (all.isEmpty) return [Message(sentence: texts.movingNoCategories)];
      final removed = [
        for (final one in all)
          if (one.target is ToStart) one,
      ];
      final first = [
        for (final one in all)
          if (one.isToLookAt && one.target is! ToStart) one,
      ];
      final rest = <String, List<CategoryUse>>{};
      for (final one in all) {
        if (one.isToLookAt || one.target is ToStart) continue;
        (rest[context.targetName(draft, one.target)] ??= []).add(one);
      }
      Widget line(
        CategoryUse one, {
        bool saysTarget = false,
        VoidCallback? onTap,
      }) => MovingLine(
        id: one.target is ToStart ? null : _idOf(one),
        title: context.formerCategoryName(one.proposal),
        said: [
          if (saysTarget)
            texts.movingBecomes(context.targetName(draft, one.target)),
          if (one.proposal.use.isIncome) texts.movingIn,
          texts.foundCount(one.proposal.count),
          if (one.proposal.totals.length > 1) context.sums(one.proposal.totals),
        ],
        money: one.proposal.totals.length == 1
            ? one.proposal.totals.values.single
            : null,
        onTap:
            onTap ??
            () => openPage(context, MovingCategoryPage(one.proposal.use)),
      );
      return [
        if (first.isNotEmpty) ...[
          MovingHeading(texts.movingLookFirst),
          for (final one in first) line(one, saysTarget: true),
          if (!isChoosing(context))
            MovingAction(
              texts.movingAllSeen,
              onPressed: () => say(draft.withAllSeen()),
            ),
        ],
        for (final MapEntry(:key, :value) in rest.entries) ...[
          MovingHeading(key),
          for (final one in value) line(one),
        ],
        if (removed.isNotEmpty) ...[
          MovingHeading(texts.movingRemoved),
          MovingNote(texts.movingRemovedHelp),
          for (final one in removed)
            line(
              one,
              onTap: () => say(draft.withTargets([one.proposal.use], null)),
            ),
        ],
      ];
    },
  );

  static List<MovingDeed> _several(
    BuildContext context,
    WidgetRef ref,
    MovingDraft draft,
    Set<String> chosen,
  ) {
    final texts = context.texts;
    final some = [
      for (final one in draft.categories)
        if (chosen.contains(_idOf(one))) one,
    ];
    final uses = [for (final one in some) one.proposal.use];
    return [
      (
        name: texts.movingJoin,
        atLeast: 2,
        refusal: {for (final use in uses) use.isIncome}.length > 1
            ? texts.movingJoinWay
            : null,
        make: () async {
          final picked = await pickTarget(
            context,
            ref,
            draft,
            title: texts.movingTargetOf(some.length),
            isIncome: uses.first.isIncome,
            newNames: {
              for (final one in some)
                if (one.proposal.name.trim() case final name
                    when name.isNotEmpty)
                  name,
            }.toList(),
            chosen: null,
          );
          return picked == null ? null : draft.withTargets(uses, picked.target);
        },
      ),
      (
        name: texts.removeAction,
        atLeast: 1,
        refusal: null,
        make: () async => draft.withTargets(uses, const ToStart()),
      ),
    ];
  }
}

/// What one old category becomes, and each text that is in it.
class MovingCategoryPage extends ConsumerWidget {
  const new(this.use, {super.key});

  final FormerUse use;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    return MovingPage(
      title: texts.categoriesTitle,
      parts: (context, draft, say) {
        final one = draft.categories
            .where((one) => one.proposal.use == use)
            .firstOrNull;
        if (one == null) return const [];
        final proposal = one.proposal;
        final name = context.formerCategoryName(proposal);
        final held = draft.textsOf(use);
        return [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Semantics(
              header: true,
              child: Text(name, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          MovingNote(
            [
              if (use.isIncome) texts.movingIn else texts.movingOut,
              texts.foundCount(proposal.count),
              context.sums(proposal.totals),
            ].join(' · '),
          ),
          LedgerTile(
            title: texts.movingBecomes(context.targetName(draft, one.target)),
            onTap: () async {
              final picked = await pickTarget(
                context,
                ref,
                draft,
                title: texts.movingTarget(name),
                isIncome: use.isIncome,
                newNames: [proposal.name.trim()],
                chosen: one.target,
              );
              if (picked case (:final target?)) {
                say(draft.withTarget(use, target));
              }
            },
          ),
          if (one.isToLookAt)
            MovingAction(
              texts.movingRight,
              onPressed: () => say(draft.withTarget(use, one.target)),
            ),
          if (held.isNotEmpty) MovingNote(texts.movingTextsHelp),
          for (final text in held)
            _line(context, ref, draft, say, text, one.target),
        ];
      },
    );
  }

  Widget _line(
    BuildContext context,
    WidgetRef ref,
    MovingDraft draft,
    MovingSay say,
    FormerText text,
    MovingTarget usual,
  ) {
    final texts = context.texts;
    final key = (use: use, text: text.key);
    final own = draft.choices.texts[key];
    final name = text.text.isEmpty ? texts.movingNoText : text.text;
    return LedgerTile(
      title: name,
      subtitle: [
        if (own != null) texts.movingBecomes(context.targetName(draft, own)),
        texts.foundCount(text.count),
        if (text.totals.length > 1) context.sums(text.totals),
      ].join(' · '),
      money: text.totals.length == 1 ? text.totals.values.single : null,
      onTap: () async {
        final picked = await pickTarget(
          context,
          ref,
          draft,
          title: texts.movingTarget(name),
          isIncome: use.isIncome,
          newNames: [text.text.trim()],
          chosen: own,
          canFollow: true,
        );
        if (picked == null) return;
        say(draft.withText(key, picked.target));
      },
    );
  }
}

enum _Way {
  follow,
  mine,
  fresh,
  named,
  loans,
  someone,
  correction,
  nothing,
  start,
}

/// Where an old category goes, or one text of it. A null target follows the
/// category.
typedef PickedTarget = ({MovingTarget? target});

Future<PickedTarget?> pickTarget(
  BuildContext context,
  WidgetRef ref,
  MovingDraft draft, {
  required String title,
  required bool isIncome,
  required List<String> newNames,
  required MovingTarget? chosen,
  bool canFollow = false,
}) async {
  final texts = context.texts;
  final names = newNames.where((one) => one.isNotEmpty).toList();
  // Of several, which name is asked.
  final newName = names.length == 1 ? names.single : null;
  final isNamed = chosen is ToNewCategory && chosen.name != newName;
  MovingOption<_Way> option(_Way way, String name, {required bool isChosen}) =>
      (value: way, name: name, more: null, isChosen: isChosen);
  final way = await pickOption<_Way>(
    context,
    title: title,
    options: [
      if (canFollow)
        option(.follow, texts.movingLikeCategory, isChosen: chosen == null),
      (
        value: .mine,
        name: texts.movingToMine,
        more: chosen is ToCategory ? context.targetName(draft, chosen) : null,
        isChosen: chosen is ToCategory,
      ),
      if (newName != null)
        option(
          .fresh,
          texts.movingToNew(newName),
          isChosen: chosen is ToNewCategory && !isNamed,
        ),
      (
        value: .named,
        name: texts.movingToNamed,
        more: isNamed ? chosen.name : null,
        isChosen: isNamed,
      ),
      option(.loans, texts.movingToLoans, isChosen: chosen is ToLoans),
      // Money that came in was spent for nobody.
      if (!isIncome)
        (
          value: .someone,
          name: texts.movingToSomebody,
          more: chosen is ToSomeone ? chosen.name : null,
          isChosen: chosen is ToSomeone,
        ),
      option(
        .correction,
        texts.movingToCorrection,
        isChosen: chosen is ToCorrection,
      ),
      option(.nothing, texts.noCategory, isChosen: chosen is ToNothing),
      (
        value: .start,
        name: texts.movingToStart,
        more: texts.movingToStartMore,
        isChosen: chosen is ToStart,
      ),
    ],
  );
  if (way == null || !context.mounted) return null;
  switch (way) {
    case .follow:
      return (target: null);
    case .fresh:
      return (target: ToNewCategory(newName!));
    case .named:
      final name = await askName(
        context,
        title: texts.movingToNamed,
        start: isNamed ? chosen.name : '',
        names: names,
      );
      return name == null ? null : (target: ToNewCategory(name));
    case .loans:
      return (target: const ToLoans());
    case .correction:
      return (target: const ToCorrection());
    case .nothing:
      return (target: const ToNothing());
    case .start:
      return (target: const ToStart());
    case .mine:
      final id = await pickCategory(
        context,
        kinds: isIncome
            ? const [CategoryKind.income]
            : const [CategoryKind.expense],
        selected: chosen is ToCategory ? chosen.id : null,
      );
      return id == null ? null : (target: ToCategory(id));
    case .someone:
      final name = await pickPersonAmong(
        context,
        names: knownNames(ref, draft),
        chosen: chosen is ToSomeone ? chosen.name : null,
      );
      return name == null ? null : (target: ToSomeone(name));
  }
}

/// The people of this app, then those of the file.
List<String> knownNames(WidgetRef ref, MovingDraft draft) => [
  for (final one in ref.read(peopleProvider).value ?? const <PaidFor>[])
    one.name,
  for (final one in draft.people) one.name,
];
