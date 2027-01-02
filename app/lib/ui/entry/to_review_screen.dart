import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// How many transactions the user wants to come back to, while there are some
/// (`LED-017`).
class ToReviewTile extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(toReviewCountProvider).value) {
        final count? when count > 0 => LedgerTile(
          leading: const Icon(Icons.flag_outlined),
          leadingWidth: 24,
          title: context.texts.toReviewCount(count),
          onTap: () => openPage(context, const ToReviewScreen()),
        ),
        _ => const SizedBox.shrink(),
      };
}

/// Those transactions, and no other.
class ToReviewScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: PageTitle(context.texts.toReview),
      actions: const [AmountsEye(), SizedBox(width: 8)],
    ),
    body: EntryListView(
      filter: const EntryFilter(isToReview: true),
      whenNoneFound: Message(sentence: context.texts.toReviewNone),
    ),
  );
}
