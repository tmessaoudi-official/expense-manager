import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/foresight/flow_tile.dart';
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:expense_manager/ui/foresight/horizon_words.dart';
import 'package:expense_manager/ui/foresight/safe_screen.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What a pocket will be short of, what leads to it and what can help
/// (`FOR-004`, `SCR-015`).
class ShortfallScreen extends ConsumerWidget {
  const new(this.currency, {super.key});

  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(aheadProvider);
    final all = read.value;
    final ahead = all
        ?.where((one) => one.safe.balance.currency.code == currency.code)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.shortfallTitle(context.currencyName(currency))),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : all == null
            ? const SizedBox.shrink()
            : ahead == null || ahead.horizon.state != .shortfall
            ? Message(sentence: texts.shortfallClear(Horizon.daysShown))
            : _Shortfall(ahead, [
                for (final one in all)
                  if (one != ahead) one,
              ]),
      ),
    );
  }
}

class _Shortfall extends ConsumerWidget {
  const new(this.ahead, this.others);

  final PocketAhead ahead;
  final List<PocketAhead> others;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final PocketAhead(:safe, :horizon) = ahead;
    final today = safe.today;
    final low = horizon.lowPoint;
    final followed = ref.watch(seriesProvider).value ?? const <Followed>[];
    final accounts =
        ref.watch(accountsProvider).value ?? const <AccountBalance>[];
    final asked = ref.watch(askedProvider);
    final asking = asked
        .of(
          safe.balance.currency,
          accounts.where((one) => one.account.isOnBudget),
        )
        .length;
    final [counted, maybe, withoutRate] = [
      for (final test in <bool Function(PocketFlow)>[
        (one) => one.kind != .otherIncome && one.amount != null,
        (one) => one.kind == .otherIncome,
        (one) => one.kind != .otherIncome && one.amount == null,
      ])
        horizon.leadsToLow.where(test).toList(),
    ];
    Widget? coming(PocketFlow flow, String Function(String day) about) =>
        switch (comingOf(flow, followed)) {
          final coming? => LedgerTile(
            leading: pictureOfSeries(
              coming.of,
              ref.watch(categoriesProvider).value ?? const [],
            ),
            title: context.seriesName(coming.of, accounts),
            subtitle: about(context.dayInside(flow.day, today: today)),
            money: flow.amount ?? coming.date.price,
            onTap: () => openDate(context, ref, coming, withSeries: true),
          ),
          null => null,
        };
    final help = [
      for (final one in counted)
        if (one.kind == .out &&
            comingOf(one, followed)?.of.facts.kind == .transfer)
          ?coming(one, texts.shortfallTransfer),
      for (final one in safe.lateIncome) ?coming(one, texts.shortfallLate),
      for (final one in maybe) ?coming(one, texts.shortfallMaybe),
      for (final other in others)
        if (_toConvert(other, accounts, asked) case (
          :final money,
          :final stays,
          :final reserve,
          :final isUntilIncome,
        ))
          LedgerTile(
            leading: const Icon(Icons.currency_exchange),
            title: context.currencyName(money.currency),
            // Why the page that it opens says more.
            subtitle: [
              texts.shortfallConvert(context.money(money), Horizon.daysShown),
              if (stays != null)
                texts.shortfallConvertStays(context.money(stays)),
              if (reserve != null)
                texts.shortfallConvertReserve(context.money(reserve)),
            ].join('\n'),
            onTap: () => openPage(
              context,
              isUntilIncome
                  ? SafeScreen(money.currency)
                  : HorizonScreen(money.currency),
            ),
          ),
    ];
    final days = low.day.daysSince(today);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: ShortfallWarning(
            [
              texts.shortfallMissing(
                context.money(-low.expected),
                context.horizonDay(horizon, low.day),
              ),
              if (horizon.firstShort case final first? when first != low.day)
                texts.shortfallSince(context.horizonDay(horizon, first)),
            ].join('\n'),
          ),
        ),
        FlowsTitle(texts.shortfallWhy, under: texts.shortfallTouch),
        LedgerTile(
          title: texts.safeOnAccounts,
          subtitle: asking > 0 ? texts.toCheckWithout(asking) : null,
          money: safe.balance,
          onTap: null,
        ),
        for (final one in counted) FlowTile(one, today: today),
        if (!horizon.usualUntilLow.isZero)
          LedgerTile(
            title: texts.shortfallUsual,
            subtitle: [
              texts.shortfallUsualDays(days),
              if (!horizon.week.occasional.isZero)
                texts.monthLeftOut(context.money(horizon.week.occasional)),
            ].join('\n'),
            money: -horizon.usualUntilLow,
            onTap: null,
          ),
        const Divider(),
        LedgerTile(
          title: texts.shortfallLowest,
          subtitle: context.dayInside(low.day, today: today),
          money: low.expected,
          onTap: null,
        ),
        if (withoutRate.isNotEmpty) ...[
          FlowsTitle(texts.safeNoRate),
          for (final one in withoutRate) FlowTile(one, today: today),
        ],
        if (help.isNotEmpty) ...[FlowsTitle(texts.shortfallHelp), ...help],
        if (horizon.nextIncome case final income?) ...[
          FlowsTitle(texts.shortfallThen),
          FlowTile(income, today: today),
        ],
      ],
    );
  }

  /// What another pocket can give and still not go under its reserve in all the
  /// days that are looked at, without the money that stays in its country. Null
  /// when it is nothing. What stays or the reserve is told when that is what
  /// makes it less. When what comes in later makes it less, only the page of
  /// what can be spent until then shows why.
  static ({Money money, Money? stays, Money? reserve, bool isUntilIncome})?
  _toConvert(
    PocketAhead other,
    List<AccountBalance> accounts,
    List<Asked> asked,
  ) {
    final spare = other.horizon.lowPoint.expected - other.safe.buffer;
    final isUntilIncome = other.safe.safe < spare;
    final free = isUntilIncome ? other.safe.safe : spare;
    final held = pocketsOf(
      // With what is to be checked: the days ahead start from it.
      statesOf(accounts, balanceOf: asked.shownOn),
    ).where((one) => one.currency.code == free.currency.code).firstOrNull;
    if (held == null) return null;
    final Pocket(:movable, :spendable) = held;
    final money = free < movable ? free : movable;
    if (money.isNegative || money.isZero) return null;
    final Money(isZero: hasNoReserve) = other.safe.buffer;
    return (
      money: money,
      stays: movable < free ? spendable - movable : null,
      reserve: movable < free || hasNoReserve ? null : other.safe.buffer,
      isUntilIncome: isUntilIncome && free <= movable,
    );
  }
}

/// Money will be missing: in words, with a picture.
class ShortfallWarning extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colour = Theme.of(context).colorScheme.error;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.error_outline,
          size: MediaQuery.textScalerOf(context).scale(20),
          color: colour,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(color: colour)),
        ),
      ],
    );
  }
}

/// Opens what a pocket will be short of.
class ShortfallButton extends StatelessWidget {
  const new(this.currency, {super.key});

  final Currency currency;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FilledButton.tonal(
      onPressed: () => openPage(context, ShortfallScreen(currency)),
      child: Text(context.texts.shortfallSee),
    ),
  );
}
