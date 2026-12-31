import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// How what can be spent was worked out: each amount that was taken off opens
/// what it comes from (`FOR-001` acceptance 2).
class SafeScreen extends ConsumerWidget {
  const new(this.currency, {super.key});

  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(aheadProvider);
    final safe = read.value
        ?.where((one) => one.safe.balance.currency.code == currency.code)
        .firstOrNull
        ?.safe;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.safeTitle(context.currencyName(currency))),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : safe == null
            ? const SizedBox.shrink()
            : _Calculation(safe),
      ),
    );
  }
}

class _Calculation extends ConsumerWidget {
  const new(this.safe);

  final SafeToSpend safe;

  Future<void> _changeReserve(BuildContext context, WidgetRef ref) async {
    final texts = context.texts;
    final before = safe.buffer;
    final messenger = undoMessenger(context);
    final (foresight, change) = (
      ref.read(storeProvider).foresight,
      ref.read(changeProvider),
    );
    final typed = await askAmount(
      context,
      title: texts.safeReserveAsk(context.currencyInside(before.currency)),
      currency: before.currency,
      start: before.isZero ? const TypedAmount() : TypedAmount.of(before),
    );
    if (typed == null || !context.mounted) return;
    // Nothing typed: no reserve.
    final after = typed.money(before.currency);
    if (after == before) return;
    if (!await tryToSave(context, () => foresight.keepAside(after, change()))) {
      return;
    }
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.safeReserveDone,
      onUndo: () => foresight.keepAside(before, change()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final spent = safe.perDay - safe.leftToday;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        LedgerTile(
          title: texts.safeOnAccounts,
          money: safe.balance,
          onTap: null,
        ),
        _Title(
          texts.safeTaken(context.dayInside(safe.lastDay, today: safe.today)),
        ),
        if (safe.taken.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(texts.safeNothing),
          ),
        for (final one in safe.taken) _FlowTile(one, today: safe.today),
        if (safe.buffer.isZero)
          LedgerTile(
            leading: const Icon(Icons.savings_outlined),
            title: texts.safeReserveAdd,
            subtitle: texts.safeReserveHelp,
            onTap: () => _changeReserve(context, ref),
          )
        else
          LedgerTile(
            leading: const Icon(Icons.savings_outlined),
            title: texts.safeReserve,
            subtitle: texts.safeReserveHelp,
            money: -safe.buffer,
            onTap: () => _changeReserve(context, ref),
          ),
        const Divider(),
        LedgerTile(
          title: texts.safeResult,
          subtitle: context.safeWindow(
            safe,
            ref.watch(seriesProvider).value ?? const [],
            ref.watch(accountsProvider).value ?? const [],
          ),
          money: safe.safe,
          onTap: null,
        ),
        LedgerTile(
          title: texts.safeEachDay,
          subtitle: texts.safeDays(safe.days),
          money: safe.perDay,
          onTap: null,
        ),
        if (!spent.isZero)
          LedgerTile(
            title: safe.leftToday.isNegative
                ? texts.safeTodayOver
                : texts.safeToday,
            subtitle: texts.safeTodaySpent(context.money(spent)),
            money: safe.leftToday.abs(),
            onTap: null,
          ),
        if (safe.withoutRate.isNotEmpty) ...[
          _Title(texts.safeNoRate),
          for (final one in safe.withoutRate) _FlowTile(one, today: safe.today),
        ],
        if (safe.lateIncome.isNotEmpty) ...[
          _Title(texts.safeLateIncome),
          for (final one in safe.lateIncome) _FlowTile(one, today: safe.today),
        ],
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: WholeWords(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// Money that is expected to move, and what a touch on it opens: the date of
/// its series, or the entry.
class _FlowTile extends ConsumerWidget {
  const new(this.flow, {required this.today});

  final PocketFlow flow;
  final Day today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final day = context.dayInside(flow.day, today: today);
    if (flow.entryId case final id?) {
      final entry = ref.watch(datedProvider(id)).value;
      return entry == null
          ? const SizedBox.shrink()
          : EntryTile(entry, first: [day]);
    }
    final all = ref.watch(seriesProvider).value ?? const <Followed>[];
    final coming = comingOf(flow, all);
    if (coming == null) return const SizedBox.shrink();
    final isOut = flow.kind == FlowKind.out;
    // Without a rate, what is known is its price.
    final amount = flow.amount ?? coming.date.price;
    return LedgerTile(
      leading: pictureOfSeries(
        coming.of,
        ref.watch(categoriesProvider).value ?? const [],
      ),
      title: context.seriesName(
        coming.of,
        ref.watch(accountsProvider).value ?? const [],
      ),
      subtitle: [
        day,
        if (flow.day < today) texts.safeLate,
        if (flow.isEstimate && flow.amount != null) texts.estimated,
      ].join(' · '),
      money: isOut ? -amount : amount,
      withSign: !isOut,
      onTap: () => openDate(context, ref, coming, withSeries: true),
    );
  }
}
