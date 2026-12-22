import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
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

class _CategoryFormState extends ConsumerState<CategoryForm> {
  final _name = TextEditingController();
  bool _isNamed = false;
  late CategoryKind _kind =
      (widget.category ?? widget.group)?.kind ?? CategoryKind.expense;
  late CategoryNature _nature =
      (widget.category ?? widget.group)?.nature ?? CategoryNature.discretionary;
  late LookIcon _icon = LookIcon.of((widget.category ?? widget.group)?.icon);
  late LookColour _colour = LookColour.of(
    (widget.category ?? widget.group)?.colour,
  );
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isNamed) return;
    _isNamed = true;
    _name.text = widget.category?.nameIn(context.language) ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() change) async {
    final navigator = Navigator.of(context);
    setState(() => _isSaving = true);
    if (await tryToSave(context, change)) return navigator.pop();
    if (mounted) setState(() => _isSaving = false);
  }

  Future<void> _save() {
    final category = widget.category;
    return _run(
      () => ref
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
            ref.read(changeProvider)(),
            language: context.language,
          ),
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
    final name = all
        .firstWhere((one) => one.id == into)
        .nameIn(context.language);
    final isSure = await confirm(
      context,
      title: texts.mergeTitle(from, name),
      body: texts.categoryMergeBody(from, name),
      action: texts.merge,
    );
    if (!isSure) return;
    await _run(
      () => ref
          .read(storeProvider)
          .categories
          .merge(from: category.id!, into: into, change: _change()),
    );
  }

  Change _change() => ref.read(changeProvider)();

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final category = widget.category;
    final categories = ref.read(storeProvider).categories;
    final isGroup = category == null
        ? widget.group == null
        : category.parentId == null;
    return Scaffold(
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
                    decoration: InputDecoration(labelText: texts.categoryName),
                    onChanged: (_) => setState(() {}),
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
                            onSelected: (_) => setState(() => _kind = kind),
                          ),
                      ],
                    ),
                  ],
                  if (_kind == CategoryKind.expense) ...[
                    FormTitle(texts.categoryNature),
                    RadioGroup<CategoryNature>(
                      groupValue: _nature,
                      onChanged: (nature) => setState(() => _nature = nature!),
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
                          position: icon.index + 1,
                          count: LookIcon.values.length,
                          onTap: () => setState(() => _icon = icon),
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
                          position: colour.index + 1,
                          count: LookColour.values.length,
                          onTap: () => setState(() => _colour = colour),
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
                          onPressed: _merge,
                          child: Text(texts.mergeInto),
                        ),
                        TextButton(
                          onPressed: () => _run(
                            () => category.isArchived
                                ? categories.bringBack(category.id!, _change())
                                : categories.archive(category.id!, _change()),
                          ),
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
              onSave: _name.text.trim().isEmpty || _isSaving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const new({
    required this.isSelected,
    required this.position,
    required this.count,
    required this.onTap,
    required this.child,
  });

  final bool isSelected;
  final int position;
  final int count;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    label: context.texts.choicePosition(position, count),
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
