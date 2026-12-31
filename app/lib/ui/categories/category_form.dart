import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/categories/merge_limits.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/look_names.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

String natureName(AppLocalizations texts, CategoryNature nature) =>
    switch (nature) {
      CategoryNature.fixed => texts.natureFixed,
      CategoryNature.essential => texts.natureEssential,
      CategoryNature.discretionary => texts.natureDiscretionary,
    };

/// Opens [category], or the form of a new one in [group].
Future<void> openCategoryForm(
  BuildContext context, {
  Category? category,
  Category? group,
}) => openPage(
  context,
  CategoryForm(category: category, group: group),
  isForm: true,
);

class CategoryForm extends ConsumerStatefulWidget {
  const new({this.category, this.group, super.key});

  final Category? category;
  final Category? group;

  @override
  ConsumerState<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<CategoryForm> with SavingForm {
  final _name = TextEditingController();

  /// The language the name was filled in with. The phone can change its own
  /// while the form is open.
  String? _language;
  late CategoryKind _kind =
      (widget.category ?? widget.group)?.kind ?? CategoryKind.expense;
  late CategoryNature _nature =
      (widget.category ?? widget.group)?.nature ?? CategoryNature.discretionary;
  late LookIcon _icon = LookIcon.of((widget.category ?? widget.group)?.icon);
  late LookColour _colour = LookColour.of(
    (widget.category ?? widget.group)?.colour,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_language != null) return;
    final language = _language = context.language;
    _name.text = widget.category?.nameIn(language) ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _write() async {
    final category = widget.category;
    await ref
        .read(storeProvider)
        .categories
        .save(
          Category(
            id: category?.id,
            parentId: category?.parentId ?? widget.group?.id,
            name: _name.text,
            kind: _kind,
            nature: _nature,
            icon: _icon.name,
            colour: _colour.name,
          ),
          _change(),
          language: _language!,
        );
  }

  Future<void> _archive() async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final Category(:id!, :isArchived) = widget.category!;
    final (categories, change) = (
      ref.read(storeProvider).categories,
      ref.read(changeProvider),
    );
    final canWrite = _name.text.trim().isNotEmpty;
    final isDone = await saveAndClose(
      asks: canWrite ? null : mayLeave,
      () async {
        if (isTouched && canWrite) await _write();
        await (isArchived
            ? categories.bringBack(id, change())
            : categories.archive(id, change()));
      },
    );
    if (!isDone || isArchived) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.categoryArchived,
      onUndo: () => categories.bringBack(id, change()),
    );
  }

  Future<void> _merge() async {
    final category = widget.category!;
    final texts = context.texts;
    final from = category.nameIn(context.language);
    final all = ref.read(categoriesProvider).value ?? const <Category>[];
    final hasChildren = all.any((one) => one.parentId == category.id);
    final into = await pickCategory(
      context,
      kinds: [category.kind],
      without: {
        for (final one in all)
          if (one.id == category.id ||
              one.parentId == category.id ||
              // Two levels: a group that has categories goes into a group.
              (hasChildren && one.parentId != null))
            one.id!,
      },
    );
    if (into == null || !mounted) return;
    var hasLimits = false;
    var clashes = const <LimitClash>[];
    final isKnown = await tryToSave(context, () async {
      final budgets = ref.read(storeProvider).budgets;
      hasLimits = await budgets.hasLimits(category.id!);
      clashes = await budgets.clashes(
        from: category.id!,
        into: into,
        today: ref.read(todayProvider),
      );
    });
    if (!isKnown || !mounted) return;
    final name = all
        .firstWhere((one) => one.id == into)
        .nameIn(context.language);
    var limits = const <LineKey, JoinedLimit>{};
    if (clashes.isNotEmpty) {
      final chosen = await askJoinedLimits(
        context,
        from: from,
        into: name,
        clashes: clashes,
      );
      if (chosen == null) return;
      limits = chosen;
    } else if (!await confirm(
      context,
      title: texts.mergeTitle(from, name),
      body: [
        texts.categoryMergeBody(from, name),
        if (hasLimits)
          if (category.parentId == into)
            texts.categoryMergeInside(from, name)
          else
            texts.categoryMergeLimits(from, name),
      ].join('\n\n'),
      action: texts.merge,
    )) {
      return;
    }
    await saveAndClose(
      () => ref
          .read(storeProvider)
          .categories
          .merge(
            from: category.id!,
            into: into,
            change: _change(),
            limits: limits,
          ),
    );
  }

  Change _change() => ref.read(changeProvider)();

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final category = widget.category;
    final isGroup = category == null
        ? widget.group == null
        : category.parentId == null;
    return guarded(
      Scaffold(
        appBar: AppBar(
          title: PageTitle(
            category != null
                ? texts.categoryEdit
                : isGroup
                ? texts.categoryNewGroup
                : texts.categoryNew,
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: texts.categoryName,
                      ),
                      onChanged: (_) => touch(() {}),
                    ),
                    if (category == null && isGroup) ...[
                      FormTitle(texts.categoryKind),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (kind, name) in [
                            (CategoryKind.expense, texts.kindExpense),
                            (CategoryKind.income, texts.kindIncome),
                          ])
                            ChoiceChip(
                              showCheckmark: false,
                              label: Text(name),
                              selected: kind == _kind,
                              onSelected: (_) => touch(() => _kind = kind),
                            ),
                        ],
                      ),
                    ],
                    if (_kind == CategoryKind.expense) ...[
                      FormTitle(texts.categoryNature),
                      RadioGroup<CategoryNature>(
                        groupValue: _nature,
                        onChanged: (nature) => touch(() => _nature = nature!),
                        child: Column(
                          children: [
                            for (final nature in CategoryNature.values)
                              RadioListTile(
                                contentPadding: EdgeInsets.zero,
                                value: nature,
                                title: Text(natureName(texts, nature)),
                                subtitle: Text(switch (nature) {
                                  CategoryNature.fixed => texts.natureFixedHelp,
                                  CategoryNature.essential =>
                                    texts.natureEssentialHelp,
                                  CategoryNature.discretionary =>
                                    texts.natureDiscretionaryHelp,
                                }),
                              ),
                          ],
                        ),
                      ),
                    ],
                    FormTitle(texts.categoryPicture),
                    Wrap(
                      children: [
                        for (final icon in LookIcon.values)
                          _Choice(
                            isSelected: icon == _icon,
                            name: iconName(texts, icon),
                            position: icon.index + 1,
                            count: LookIcon.values.length,
                            onTap: () => touch(() => _icon = icon),
                            child: LookBadge(
                              icon: icon,
                              colour: icon == _icon ? _colour : LookColour.grey,
                            ),
                          ),
                      ],
                    ),
                    FormTitle(texts.categoryColour),
                    Wrap(
                      children: [
                        for (final colour in LookColour.values)
                          _Choice(
                            isSelected: colour == _colour,
                            name: colourName(texts, colour),
                            position: colour.index + 1,
                            count: LookColour.values.length,
                            onTap: () => touch(() => _colour = colour),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colour.on(theme.brightness),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (category != null && category.system == null) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: isSaving ? null : _merge,
                            child: Text(texts.mergeInto),
                          ),
                          TextButton(
                            onPressed: isSaving ? null : _archive,
                            child: Text(
                              category.isArchived
                                  ? texts.bringBack
                                  : texts.archive,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (category?.system != null) ...[
                      const SizedBox(height: 16),
                      Text(texts.categorySystem),
                    ],
                  ],
                ),
              ),
              SaveBar(
                onSave: _name.text.trim().isEmpty || isSaving
                    ? null
                    : () => saveAndClose(_write),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const new({
    required this.isSelected,
    required this.name,
    required this.position,
    required this.count,
    required this.onTap,
    required this.child,
  });

  final bool isSelected;
  final String name;
  final int position;
  final int count;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    label: context.texts.choicePosition(name, position, count),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : null,
        ),
        child: child,
      ),
    ),
  );
}
