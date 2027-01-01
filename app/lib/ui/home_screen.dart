import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/insights.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/months.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/check_screen.dart';
import 'package:expense_manager/ui/backup/drive_screen.dart';
import 'package:expense_manager/ui/budget/limits_card.dart';
import 'package:expense_manager/ui/events/event_card.dart';
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:expense_manager/ui/foresight/safe_figure.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/insights/insights_card.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_screen.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/reminders/missed_card.dart';
import 'package:expense_manager/ui/series/first_steps_card.dart';
import 'package:expense_manager/ui/series/series_lists.dart';
import 'package:expense_manager/ui/series/to_check_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One card for each pocket (`SCR-002`), the one that needs a look first.
class HomeView extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final all = ref.watch(accountsProvider);
    if (all.hasError) return Message(sentence: texts.notRead);
    final accounts = all.value;
    if (accounts == null) return const SizedBox.shrink();
    final reading = ref.watch(aheadProvider);
    if (reading.isLoading && !reading.hasValue) return const SizedBox.shrink();
    // What is ahead can be missing: the balances are still told.
    // What was read before an error is not true any more.
    final ahead = reading.hasError
        ? const <PocketAhead>[]
        : reading.value ?? const <PocketAhead>[];
    int place(Pocket pocket) => ahead.indexWhere(
      (one) => one.safe.balance.currency.code == pocket.currency.code,
    );
    final asked = ref.watch(askedProvider);
    final pockets = pocketsOf(statesOf(accounts, balanceOf: asked.shownOn))
      ..sort((a, b) => place(a).compareTo(place(b)));
    if (pockets.isEmpty) {
      return Message(
        sentence: texts.homeEmpty,
        actions: [
          FilledButton(
            onPressed: () => openAccountForm(context),
            child: Text(texts.homeEmptyAction),
          ),
          TextButton(
            onPressed: () => unawaited(openBackup(context, ref)),
            child: Text(texts.haveBackup),
          ),
        ],
      );
    }
    final month = Month.of(ref.watch(todayProvider));
    final months = ref.watch(monthsProvider((first: month, last: month))).value;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const ToCheckCard(),
        const MissedCard(),
        const LimitsCard(),
        const EventCard(),
        for (final pocket in pockets)
          Card.filled(
            margin: const EdgeInsets.only(bottom: 16),
            color: theme.colorScheme.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            // The figure is read apart from the accounts under it.
            semanticContainer: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SafeFigure(
                  ahead: ahead
                      .where(
                        (one) =>
                            one.safe.balance.currency.code ==
                            pocket.currency.code,
                      )
                      .firstOrNull,
                  pocket: pocket,
                  notes: [
                    if (pocket.total != pocket.spendable)
                      if (accounts.any(
                        (held) =>
                            !held.account.isArchived &&
                            held.balance.currency.code ==
                                pocket.currency.code &&
                            held.account.convertibility ==
                                Convertibility.blocked,
                      ))
                        texts.pocketTotalBlocked(context.money(pocket.total))
                      else
                        texts.pocketTotal(context.money(pocket.total)),
                    if (pocket.apart case final apart?)
                      [
                        texts.pocketApart(context.money(apart)),
                        if (asked.apart(pocket.currency, accounts)
                            case final some when some.isNotEmpty)
                          texts.toCheckCount(some.length),
                      ].join(' · '),
                    if (pocket.isLocalOnly)
                      texts.pocketAllLocalOnly
                    else if (pocket.hasLocalOnly)
                      texts.pocketLocalOnly,
                    if (asked.of(pocket.currency, inTotal(accounts))
                        case final some when some.isNotEmpty)
                      texts.toCheckCount(some.length),
                    ...doubtsOf(texts, [
                      for (final held in accounts)
                        if (!held.account.isArchived &&
                            held.balance.currency.code == pocket.currency.code)
                          held,
                    ]),
                  ],
                ),
                if (ahead
                        .where(
                          (one) =>
                              one.safe.balance.currency.code ==
                              pocket.currency.code,
                        )
                        .firstOrNull
                    case final one?)
                  HorizonGlance(one.horizon),
                if (months?.results[(month, pocket.currency.code)]
                    case final result?)
                  LedgerTile(
                    leading: const Icon(Icons.bar_chart),
                    title: texts.monthSoFar(context.monthName(month)),
                    subtitle: result.unknown > 0
                        ? texts.holdsUnconverted(result.unknown)
                        : null,
                    money: result.all.difference,
                    withSign: true,
                    onTap: () => openPage(context, const MonthScreen()),
                  ),
                if (!ref.watch(quietKindsProvider).contains(InsightKind.week))
                  DueSoonTile(currency: pocket.currency.code),
                for (final held in accounts)
                  if (!held.account.isArchived &&
                      held.balance.currency.code == pocket.currency.code)
                    AccountTile(held),
                const SizedBox(height: 8),
              ],
            ),
          ),
        const ChecksCard(),
        const FirstStepsCard(),
        const InsightsCard(),
      ],
    );
  }
}
