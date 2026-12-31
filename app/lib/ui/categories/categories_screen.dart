import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/categories/category_form.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The groups of categories, or the categories of one group (`SCR-020`). A long
/// press moves a line.
class CategoriesScreen extends ConsumerWidget {
  const new({this.groupId, super.key});

  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final language = context.language;
    final list = ref.watch(categoriesProvider);
    final all = list.value ?? const <Category>[];
    final group = all.where((one) => one.id == groupId).firstOrNull;
    final shown = [
      for (final category in all)
        if (category.parentId == groupId && !category.isArchived) category,
    ];
    final archived = [
      for (final category in all)
        if (category.parentId == groupId && category.isArchived) category,
    ];
    final kinds = [
      for (final kind in CategoryKind.values)
        if (shown.any((category) => category.kind == kind)) kind,
    ];
    List<Category> of(CategoryKind kind) => [
      for (final category in shown)
        if (category.kind == kind) category,
    ];
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(group?.nameIn(language) ?? texts.categoriesTitle),
        actions: [
          if (group != null)
            IconButton(
              tooltip: texts.categoryEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final close = closing(context);
                await openCategoryForm(context, category: group);
                if (!context.mounted) return;
                final List<Category> now;
                try {
                  now = await ref.read(storeProvider).categories.watch().first;
                } on StoreFailure {
                  // The list below says it.
                  return;
                }
                // Archived or merged: there is nothing left to show here.
                if (context.mounted &&
                    !now.any((one) => one.id == groupId && !one.isArchived)) {
                  close();
                }
              },
            ),
          // Nothing goes under a transfer.
          if (all.isNotEmpty && group?.kind != CategoryKind.transfer)
            IconButton(
              tooltip: group == null
                  ? texts.categoryNewGroup
                  : texts.categoryNew,
              icon: const Icon(Icons.add),
              onPressed: () => openCategoryForm(context, group: group),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: list.hasError
          ? Message(sentence: texts.notRead)
          : all.isEmpty && list.hasValue
          ? Message(sentence: texts.categoriesEmpty)
          : group != null && shown.isEmpty && archived.isEmpty
          ? Message(
              sentence: texts.categoryGroupEmpty,
              actions: [
                if (group.kind != CategoryKind.transfer)
                  FilledButton(
                    onPressed: () => openCategoryForm(context, group: group),
                    child: Text(texts.categoryNew),
                  ),
              ],
            )
          : CustomScrollView(
              slivers: [
                for (final kind in kinds) ...[
                  if (groupId == null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: FormTitle(switch (kind) {
                          CategoryKind.expense => texts.kindExpenses,
                          CategoryKind.income => texts.kindIncomes,
                          CategoryKind.transfer => texts.kindTransfers,
                        }),
                      ),
                    ),
                  SliverReorderableList(
                    itemCount: of(kind).length,
                    itemBuilder: (context, index) {
                      final category = of(kind)[index];
                      return ReorderableDelayedDragStartListener(
                        key: ValueKey(category.id),
                        index: index,
                        child: _Tile(category),
                      );
                    },
                    onReorderItem: (from, to) {
                      final moved = of(kind);
                      moved.insert(to, moved.removeAt(from));
                      final ids = [
                        for (final other in kinds)
                          for (final category
                              in other == kind ? moved : of(other))
                            category.id!,
                      ];
                      unawaited(
                        tryToSave(
                          context,
                          () => ref
                              .read(storeProvider)
                              .categories
                              .reorder(ids, ref.read(changeProvider)()),
                        ),
                      );
                    },
                  ),
                ],
                if (archived.isNotEmpty)
                  SliverToBoxAdapter(
                    child: ExpansionTile(
                      title: Text(texts.categoriesArchived),
                      shape: const Border(),
                      children: [
                        for (final category in archived) _Tile(category),
                      ],
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
    );
  }
}

class _Tile extends StatelessWidget {
  const new(this.category);

  final Category category;

  @override
  Widget build(BuildContext context) => LedgerTile(
    leading: LookBadge(
      icon: LookIcon.of(category.icon),
      colour: LookColour.of(category.colour),
    ),
    title: category.nameIn(context.language),
    subtitle: category.kind == CategoryKind.expense
        ? natureName(context.texts, category.nature)
        : null,
    onTap: () => category.parentId == null && !category.isArchived
        ? openPage(context, CategoriesScreen(groupId: category.id))
        : openCategoryForm(context, category: category),
  );
}
