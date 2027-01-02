import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/passed.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/accounts/card_use.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/accounts/count_screen.dart';
import 'package:expense_manager/ui/accounts/passed.dart';
import 'package:expense_manager/ui/accounts/reconcile_screen.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/loans/loans_screen.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/series/to_check_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The accounts, one list for each currency (`SCR-009`).
class AccountsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final all = ref.watch(accountsProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.accountsTitle),
        actions: [
          const AmountsEye(),
          IconButton(
            tooltip: texts.accountNew,
            icon: const Icon(Icons.add),
            onPressed: () => openAccountForm(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (all) {
        AsyncValue(:final value?) when value.isEmpty => Message(
          sentence: texts.homeEmpty,
          actions: [
            FilledButton(
              onPressed: () => openAccountForm(context),
              child: Text(texts.homeEmptyAction),
            ),
          ],
        ),
        AsyncValue(:final value?) => _List(value),
        AsyncValue(hasError: true) => Message(sentence: texts.notRead),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _List extends ConsumerWidget {
  const new(this.all);

  final List<AccountBalance> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final open = [
      for (final held in all)
        if (!held.account.isArchived) held,
    ];
    final archived = [
      for (final held in all)
        if (held.account.isArchived) held,
    ];
    final asked = ref.watch(askedProvider);
    final pockets = pocketsOf(statesOf(open, balanceOf: asked.shownOn));
    List<AccountBalance> of(Pocket pocket) => [
      for (final held in open)
        if (held.balance.currency.code == pocket.currency.code) held,
    ];
    final today = ref.watch(todayProvider);
    final common = ref.watch(ownerProvider).value?.reportingCurrency;
    // One currency, and it is the common one: there is nothing to put together.
    final canCombine =
        common != null &&
        pockets.any((pocket) => pocket.currency.code != common.code);
    final rates = canCombine && ref.watch(seesAllInOneProvider)
        ? ref.watch(ratesProvider(today)).known
        : null;
    return CustomScrollView(
      slivers: [
        if (canCombine)
          SliverToBoxAdapter(
            child: SwitchListTile(
              title: Text(texts.combinedSwitch(context.currencyInside(common))),
              value: ref.watch(seesAllInOneProvider),
              onChanged: (isOn) => unawaited(
                tryToSave(context, () => showAllInOne(ref, isOn: isOn)),
              ),
            ),
          ),
        if (rates != null && common != null)
          SliverToBoxAdapter(
            child: _Combined(
              open,
              asked: asked,
              into: common,
              rates: rates,
              day: today,
            ),
          ),
        for (final pocket in pockets) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      context.currencyName(pocket.currency),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MoneyText(
                        pocket.total,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (asked.of(pocket.currency, inTotal(open))
                          case final some when some.isNotEmpty)
                        Text(texts.toCheckCount(some.length)),
                    ],
                  ),
                  if (pocket.apart case final apart?)
                    Text(
                      [
                        texts.pocketApart(context.money(apart)),
                        if (asked.apart(pocket.currency, open) case final some
                            when some.isNotEmpty)
                          texts.toCheckCount(some.length),
                      ].join(' · '),
                    ),
                ],
              ),
            ),
          ),
          SliverReorderableList(
            itemCount: of(pocket).length,
            itemBuilder: (context, index) {
              final held = of(pocket)[index];
              return ReorderableDelayedDragStartListener(
                key: ValueKey(held.account.id),
                index: index,
                child: AccountTile(
                  held,
                  worth: rates == null || common == null
                      ? null
                      : convert(
                          asked.shownOn(held),
                          common,
                          rates: rates,
                          day: today,
                        ),
                ),
              );
            },
            onReorderItem: (from, to) {
              final moved = of(pocket);
              moved.insert(to, moved.removeAt(from));
              final ids = [
                for (final other in pockets)
                  for (final held in other == pocket ? moved : of(other))
                    held.account.id!,
              ];
              unawaited(
                tryToSave(
                  context,
                  () => ref
                      .read(storeProvider)
                      .accounts
                      .reorder(ids, ref.read(changeProvider)()),
                ),
              );
            },
          ),
        ],
        // Apart from what the accounts hold: it is in none of their sums.
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 16),
            child: Column(children: [ChecksTile(), LoansTile()]),
          ),
        ),
        if (archived.isNotEmpty)
          SliverToBoxAdapter(
            child: ExpansionTile(
              title: Text(texts.accountsArchived),
              shape: const Border(),
              children: [for (final held in archived) AccountTile(held)],
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

/// Every pocket seen in one currency, never without its rates (`CUR-001`).
class _Combined extends StatelessWidget {
  const new(
    this.held, {
    required this.asked,
    required this.into,
    required this.rates,
    required this.day,
  });

  final List<AccountBalance> held;
  final List<Asked> asked;
  final Currency into;
  final List<FxRate> rates;
  final Day day;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    Combined together(Iterable<AccountBalance> some) => combine(
      [for (final one in some) asked.shownOn(one)],
      into,
      rates: rates,
      day: day,
    );
    final counted = inTotal(held).toList();
    final all = together(counted);
    final others = held.where((one) => !counted.contains(one)).toList();
    final apart = together(others);
    final used = {...all.rates, ...apart.rates};
    final leftOut = all.leftOut + apart.leftOut;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final MapEntry(key: code, value: rate) in used.entries)
              Text(
                texts.combinedAt(
                  '${context.rate(Currency.of(code), into, rate)} '
                  '(${context.sourceAndDay(rate, today: day)})',
                ),
              ),
            if (used.isNotEmpty)
              FittedBox(
                child: MoneyText(
                  all.total,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
            if (used.isNotEmpty && apart.leftOut < others.length)
              Text(
                [
                  texts.pocketApart(context.money(apart.total)),
                  if (others.expand((one) => asked.on(one.account.id))
                      case final some when some.isNotEmpty)
                    texts.toCheckCount(some.length),
                ].join(' · '),
              ),
            if (leftOut > 0) Text(texts.combinedLeftOut(leftOut)),
            if (counted.expand((one) => asked.on(one.account.id))
                case final some when some.isNotEmpty)
              Text(texts.toCheckCount(some.length)),
            if (held.any(
              (one) => one.account.convertibility == Convertibility.localOnly,
            ))
              Text(
                held.every(
                      (one) =>
                          one.account.convertibility ==
                          Convertibility.localOnly,
                    )
                    ? texts.pocketAllLocalOnly
                    : texts.pocketLocalOnly,
              ),
          ],
        ),
      ),
    );
  }
}

class AccountTile extends ConsumerWidget {
  const new(this.held, {this.worth, super.key});

  final AccountBalance held;

  /// The balance in the common currency, when it was asked for.
  final Conversion? worth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final AccountBalance(:account) = held;
    final today = ref.watch(todayProvider);
    final asked = ref.watch(askedProvider);
    final toCheck = asked.on(account.id).length;
    final limited = account.limits == null
        ? null
        : ref.watch(limitedProvider).value?[account.id];
    final used = account.monthlyUse == null
        ? null
        : ref.watch(usedCardsProvider).value?[account.id];
    return LedgerTile(
      leading: LookBadge(
        icon: accountIcon(account.type),
        colour: LookColour.blue,
      ),
      title: account.title,
      subtitle: [
        if (!account.isOpeningKnown)
          texts.accountOpeningNotSet
        else
          accountTypeName(texts, account.type),
        if (used != null && !used.use.isDone) cardToUseWords(context, account),
        if (limited != null) ...[
          if (!account.isOnBudget) texts.countedApart,
          // Its own name says it already, most of the time.
          if (account.limits?.onlyAt case final place?
              when foldName(place) != foldName(account.name))
            texts.onlyAtPlace(place),
          ...switch (limited) {
            LimitedToday(closed: .holiday) => [texts.limitedHoliday],
            LimitedToday(closed: _?) => [texts.limitedWeekday],
            LimitedToday(:final left?) => [
              texts.limitedLeft(context.money(left)),
            ],
            _ => const <String>[],
          },
          if (limited.days.open.firstOrNull case final next?)
            texts.leftUntil(
              context.money(next.left),
              context.dayInside(next.on, today: today),
            ),
          if (limited.days.passed case [_, ...] && final passed)
            texts.leftPassed(
              context.money(
                passed.fold(
                  Money.zero(account.currency),
                  (sum, one) => sum + one.left,
                ),
              ),
            ),
        ],
        if (account.convertibility == Convertibility.localOnly) texts.localOnly,
        ...switch (worth) {
          Converted(:final money, :final rate) when rate != null => [
            texts.worth(context.money(money)),
          ],
          Unconverted() => [texts.unconverted],
          _ => const <String>[],
        },
        if (toCheck > 0) texts.toCheckCount(toCheck),
        ...doubtsOf(texts, [held]),
        if (held.statement case (:final day, balance: _))
          if (held.agrees)
            texts.accountReconciledOn(context.dayInside(day, today: today))
          else
            texts.accountReconciledNoMore(context.dayInside(day, today: today)),
        if (held.count case (:final day, counted: _))
          texts.accountCountedOn(context.dayInside(day, today: today)),
      ].join(' · '),
      money: asked.shownOn(held),
      onTap: () => openPage(context, AccountScreen(account.id!)),
    );
  }
}

/// One account and everything that touched it.
class AccountScreen extends ConsumerWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final held = ref
        .watch(accountsProvider)
        .value
        ?.where((held) => held.account.id == id)
        .firstOrNull;
    if (held == null) return Scaffold(appBar: AppBar());
    final asked = ref.watch(askedProvider);
    final toCheck = asked.on(id);
    final limited = ref.watch(limitedProvider).value?[id];
    final used = ref.watch(usedCardsProvider).value?[id];
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(held.account.title),
        actions: [
          const AmountsEye(),
          IconButton(
            tooltip: texts.accountEdit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => openAccountForm(context, held.account),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: EntryListView(
        accountId: id,
        header: _WithToCheck(
          toCheck,
          passed: [
            for (final left in limited?.days.passed ?? const <LeftUntil>[])
              (of: limited!, left: left),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                child: MoneyText(
                  asked.shownOn(held),
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              if (toCheck.isNotEmpty) Text(texts.toCheckCount(toCheck.length)),
              for (final doubt in doubtsOf(texts, [held])) Text(doubt),
              if (held.account.limits != null) _LimitsLines(held.account),
              if (used != null) CardUseView(used),
              if (!held.account.isOpeningKnown)
                TextButton(
                  onPressed: () => openAccountForm(context, held.account),
                  child: Text(texts.accountOpeningSet),
                ),
              if (held.statement case (:final day, :final balance)) ...[
                Text(
                  texts.accountStatement(
                    context.dayInside(day, today: ref.watch(todayProvider)),
                    context.money(balance),
                  ),
                ),
                if (!held.agrees) Text(texts.accountStatementBroken),
              ],
              if (held.count case (:final day, :final counted))
                Text(
                  texts.accountCounted(
                    context.dayInside(day, today: ref.watch(todayProvider)),
                    context.money(counted),
                  ),
                ),
              if (held.account.type == AccountType.cash)
                TextButton.icon(
                  icon: const Icon(Icons.calculate_outlined),
                  label: Text(texts.countAction),
                  onPressed: () => openCounting(context, id),
                )
              else
                TextButton.icon(
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(texts.reconcileAction),
                  onPressed: () => openReconciling(context, id),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What is said of an account, then the amounts of it that are to be checked.
class _WithToCheck extends StatelessWidget {
  const new(this.asked, {required this.passed, required this.child});

  final List<Asked> asked;

  /// Money whose last day has passed, also what is asked about later.
  final List<Passed> passed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: child),
      for (final one in passed) PassedTile(one, key: ValueKey(one.left.on)),
      for (final one in asked) ToCheckTile(one),
    ],
  );
}

/// Where the money of an account works, and until when (`LED-015`).
class _LimitsLines extends ConsumerWidget {
  const new(this.account);

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final limited = ref.watch(limitedProvider).value?[account.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (account.limits?.onlyAt case final place?)
          Text(toBeginningOfSentenceCase(texts.onlyAtPlace(place))),
        for (final (:on, :left, keptBefore: _)
            in limited?.days.open ?? const <LeftUntil>[])
          Text(
            texts.leftUntil(
              context.money(left),
              context.dayInside(on, today: today),
            ),
          ),
        if (limited != null) ExpiryLines(limited),
      ],
    );
  }
}
