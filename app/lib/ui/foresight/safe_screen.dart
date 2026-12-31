import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/foresight/afford_screen.dart';
import 'package:expense_manager/ui/foresight/flow_tile.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
            : !read.hasValue
            ? const SizedBox.shrink()
            : safe == null
            ? Message(sentence: texts.pocketGone)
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
    final asking = ref
        .watch(askedProvider)
        .of(
          safe.balance.currency,
          ref.watch(accountsProvider).value ?? const [],
        )
        .length;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        LedgerTile(
          title: texts.safeOnAccounts,
          subtitle: asking > 0 ? texts.toCheckWithout(asking) : null,
          money: safe.balance,
          onTap: null,
        ),
        if (safe.toCheck.isNotEmpty) ...[
          FlowsTitle(texts.safeAdded),
          for (final one in safe.toCheck)
            FlowTile(one, today: safe.today, isCareful: true),
        ],
        if (safe.counted.isNotEmpty) ...[
          FlowsTitle(texts.safeIncomeAdded),
          for (final one in safe.counted)
            FlowTile(one, today: safe.today, isCareful: true),
        ],
        // What has no rate is to be paid too: it is told below.
        if (safe.taken.isNotEmpty || safe.withoutRate.isEmpty)
          FlowsTitle(
            texts.safeTaken(context.dayInside(safe.lastDay, today: safe.today)),
          ),
        if (safe.taken.isEmpty && safe.withoutRate.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(texts.safeNothing),
          ),
        for (final one in safe.taken)
          FlowTile(one, today: safe.today, isCareful: true),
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
        // What is short leaves nothing for a day, as the first page says.
        if (safe.state != .short) ...[
          LedgerTile(
            title: texts.safeEachDay,
            subtitle: [
              texts.safeDays(safe.pace.days),
              // Otherwise it is one of the lines below.
              if (!spent.isZero && !safe.isPaceLonger)
                texts.safeDaySpent(context.money(spent)),
            ].join('\n'),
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
        ],
        AffordTile(safe.balance.currency),
        if (safe.isPaceLonger && safe.state != .short) ...[
          FlowsTitle(
            texts.safeThen(
              context.dayInside(safe.paceLastDay, today: safe.today),
            ),
          ),
          LedgerTile(title: texts.safeResult, money: safe.safe, onTap: null),
          for (final one in safe.pace.also)
            FlowTile(one, today: safe.today, isCareful: true),
          if (!spent.isZero)
            LedgerTile(
              title: texts.safeTodayBack,
              money: spent,
              withSign: true,
              onTap: null,
            ),
          LedgerTile(
            title: texts.safeThenLeft(safe.pace.days),
            money: safe.pace.left + spent,
            onTap: null,
          ),
        ],
        if (safe.withoutRate.isNotEmpty) ...[
          FlowsTitle(texts.safeNoRate),
          for (final one in safe.withoutRate) FlowTile(one, today: safe.today),
        ],
        if (safe.incomeWithoutRate.isNotEmpty) ...[
          FlowsTitle(texts.safeIncomeNoRate),
          for (final one in safe.incomeWithoutRate)
            FlowTile(one, today: safe.today),
        ],
        if (safe.moves.isNotEmpty) ...[
          FlowsTitle(texts.safeMoves),
          for (final one in safe.moves) FlowTile(one, today: safe.today),
        ],
        if (safe.lateIncome.isNotEmpty) ...[
          FlowsTitle(texts.safeLateIncome),
          for (final one in safe.lateIncome) FlowTile(one, today: safe.today),
        ],
      ],
    );
  }
}
