import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/foresight/chart_key.dart';
import 'package:expense_manager/ui/foresight/horizon_chart.dart';
import 'package:expense_manager/ui/foresight/horizon_screen.dart';
import 'package:expense_manager/ui/foresight/horizon_words.dart';
import 'package:expense_manager/ui/foresight/safe_words.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/rates/rates_screen.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the page where a purchase is tried, paid with [currency] at first.
class AffordTile extends StatelessWidget {
  const new(this.currency, {super.key});

  final Currency? currency;

  @override
  Widget build(BuildContext context) => LedgerTile(
    leading: const Icon(Icons.shopping_bag_outlined),
    title: context.texts.affordOpen,
    subtitle: context.texts.affordOpenHelp,
    onTap: () => openPage(context, AffordScreen(currency)),
  );
}

/// What a purchase would change: what can be spent until an income, and the
/// lowest of the 45 days. Never a yes or a no, and nothing is saved
/// (`ASK-001`).
class AffordScreen extends ConsumerStatefulWidget {
  const new(this.currency, {super.key});

  /// Null takes the common currency, or the first that has money to spend.
  final Currency? currency;

  @override
  ConsumerState<AffordScreen> createState() => _AffordScreenState();
}

class _AffordScreenState extends ConsumerState<AffordScreen> {
  TypedAmount _amount = const TypedAmount();
  late Currency? _currency = widget.currency;
  Day? _day;

  /// The code of the currency that pays. Null until the user says it.
  String? _paidWith;

  /// The day that was touched on the chart.
  Day? _touched;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final read = ref.watch(aheadProvider);
    final pockets = read.value;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.affordTitle),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : pockets == null
            ? const SizedBox.shrink()
            : pockets.isEmpty
            ? Message(sentence: texts.needsAccount)
            : _page(context, pockets),
      ),
    );
  }

  Widget _page(BuildContext context, List<PocketAhead> pockets) {
    final texts = context.texts;
    final today = pockets.first.today;
    PocketAhead? of(String? code) =>
        pockets.where((one) => one.balance.currency.code == code).firstOrNull;
    final common = ref.watch(ownerProvider).value?.reportingCurrency;
    final currency =
        _currency ?? (of(common?.code) ?? pockets.first).balance.currency;
    final before =
        of(_paidWith) ?? of(currency.code) ?? of(common?.code) ?? pockets.first;
    final last = today.addDays(Horizon.daysShown);
    // Midnight may have passed over it.
    final day = switch (_day) {
      final day? when day >= today && day <= last => day,
      _ => today,
    };
    final price = _amount.money(currency);
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
      children: [
        LedgerTile(
          title: texts.limitAmount,
          subtitle: price.isZero
              ? texts.gapAmount
              : context.money(price, isTyped: true),
          onTap: () => _askAmount(currency),
        ),
        LedgerTile(
          title: texts.accountCurrency,
          subtitle: context.currencyName(currency),
          onTap: () => _askCurrency(currency),
        ),
        LedgerTile(
          title: texts.affordDay,
          subtitle: context.day(day, today: today),
          onTap: () async {
            final picked = await pickDay(
              context,
              start: day,
              first: today,
              last: last,
            );
            if (picked != null) setState(() => _day = picked);
          },
        ),
        if (pockets.length > 1)
          _Padded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FormTitle(texts.affordWith),
                Chips(
                  children: [
                    for (final one in pockets)
                      ChoiceChip(
                        showCheckmark: false,
                        label: ChipText(
                          context.currencyName(one.balance.currency),
                        ),
                        selected: one == before,
                        onSelected: (_) => setState(
                          () => _paidWith = one.balance.currency.code,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        if (price.isZero)
          _Padded(
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(texts.affordHelp),
            ),
          )
        else
          ..._answer(context, before, price, day),
      ],
    );
  }

  Future<void> _askAmount(Currency currency) async {
    final typed = await askAmount(
      context,
      title: context.texts.limitAmount,
      currency: currency,
      start: _amount,
    );
    if (typed != null && mounted) setState(() => _amount = typed);
  }

  Future<void> _askCurrency(Currency currency) async {
    final picked = await pickCurrency(context, selected: currency);
    if (picked == null || !mounted) return;
    setState(() {
      // "14,500" dinars are not "14,500" yen.
      if (picked.storageExponent != currency.storageExponent) {
        _amount = const TypedAmount();
      }
      _currency = picked;
    });
    ref.read(rateRefresherProvider).refresh(also: picked).ignore();
  }

  List<Widget> _answer(
    BuildContext context,
    PocketAhead before,
    Money price,
    Day day,
  ) {
    final texts = context.texts;
    final (today, into) = (before.today, before.balance.currency);
    final isForeign = price.currency.code != into.code;
    final rates = isForeign
        ? ref.watch(ratesProvider(today)).known
        : const <FxRate>[];
    if (rates == null) return const [];
    final worth = convert(price, into, rates: rates, day: today);
    if (worth is! Converted) {
      return [
        _Padded(
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(texts.affordNoRate),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  onPressed: () => openPage(
                    context,
                    RateForm(base: into, quote: price.currency),
                    isForm: true,
                  ),
                  child: Text(texts.rateAdd),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    final after = before.withPurchase(worth.money, day);
    final (safe, horizon) = (after.safe, after.horizon);
    final low = horizon.lowPoint;
    final lowBefore = before.horizon.lowPoint;
    String without(Money was, {required bool isSame}) =>
        isSame ? texts.affordSame : texts.affordBefore(context.money(was));
    final spent = safe.perDay - safe.leftToday;
    final isLonger = safe.isPaceLonger || before.safe.isPaceLonger;
    final read = switch (_touched) {
      // The date of the phone may have moved, either way.
      final touched?
          when touched >= today &&
              touched.daysSince(today) < horizon.days.length =>
        touched,
      _ => day,
    }.daysSince(today);
    final readOn = context.shortDay(today.addDays(read), today: today);
    Widget step(IconData icon, String label, int by) {
      final at = read + by;
      return IconButton(
        icon: Icon(icon),
        tooltip: label,
        onPressed: at < 0 || at >= horizon.days.length
            ? null
            : () => setState(() => _touched = today.addDays(at)),
      );
    }

    final said = [
      context.horizonExpected(horizon.days[read]),
      texts.affordBefore(context.money(before.horizon.days[read].expected)),
    ].join('\n');
    final unknown = {
      ...safe.withoutRate,
      for (final one in horizon.flows)
        if (one.kind == FlowKind.out && one.amount == null) one,
    };
    return [
      if (worth.rate case final rate?)
        _Padded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              texts.affordInto(
                context.money(worth.money, isTyped: true),
                context.rate(price.currency, into, rate),
              ),
            ),
          ),
        ),
      _Padded(child: FormTitle(texts.affordResult)),
      _Padded(child: HorizonEnough(after, isTried: true)),
      if (unknown.isNotEmpty)
        _Padded(child: Text(texts.safeUnknown(unknown.length))),
      const SizedBox(height: 8),
      LedgerTile(
        title: texts.safeResult,
        subtitle: [
          context.safeWindow(
            safe,
            ref.watch(seriesProvider).value ?? const [],
            ref.watch(accountsProvider).value ?? const [],
          ),
          without(before.safe.safe, isSame: safe.safe == before.safe.safe),
        ].join('\n'),
        money: safe.safe,
        onTap: null,
      ),
      if (safe.state != .short)
        LedgerTile(
          title: texts.safeEachDay,
          subtitle: [
            if (safe.state == SafeState.careful) texts.safeCareful,
            if (isLonger) texts.safeDays(safe.pace.days),
            without(
              before.safe.perDay,
              // A small one changes no whole cent of a day, and still comes
              // before.
              isSame:
                  safe.pace.left == before.safe.pace.left &&
                  safe.pace.days == before.safe.pace.days,
            ),
            if (!spent.isZero) texts.safeDaySpent(context.money(spent)),
          ].join('\n'),
          money: safe.perDay,
          onTap: null,
        ),
      LedgerTile(
        title: texts.affordLow(context.horizonDay(horizon, low.day)),
        subtitle: [
          if (low.low != low.high)
            texts.estimateBetween(
              context.money(low.low),
              context.money(low.high),
            ),
          texts.affordBeforeOn(
            context.money(lowBefore.expected),
            context.horizonDay(before.horizon, lowBefore.day),
          ),
        ].join('\n'),
        money: low.expected,
        onTap: null,
      ),
      const SizedBox(height: 16),
      _Padded(
        child: HorizonChart.large(
          horizon,
          before: before.horizon,
          reserve: after.buffer,
          chosen: today.addDays(read),
          onDay: (day) => setState(() => _touched = day),
        ),
      ),
      const SizedBox(height: 8),
      _Padded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                ChartKey(texts.affordResult, ChartMark.line),
                ChartKey(texts.affordWithout, ChartMark.before),
                if (horizon.week is UsualWeek)
                  ChartKey(texts.horizonTypical, ChartMark.range),
                if (!after.buffer.isZero)
                  ChartKey(
                    '${texts.safeReserve} · ${context.money(after.buffer)}',
                    ChartMark.reserve,
                  ),
                if (horizon.flows.any(
                  (one) => one.kind == FlowKind.otherIncome,
                ))
                  ChartKey(texts.horizonOther, ChartMark.other),
              ],
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(child: Text(texts.affordTouch)),
            Row(
              children: [
                step(Icons.chevron_left, texts.affordEarlier, -1),
                Expanded(
                  // Told below, with what is expected on it.
                  child: ExcludeSemantics(
                    child: Text(
                      readOn,
                      style: Theme.of(context).textTheme.titleSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                step(Icons.chevron_right, texts.affordLater, 1),
              ],
            ),
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(said, semanticsLabel: '$readOn\n$said'),
            ),
            const SizedBox(height: 8),
            Text(context.horizonWeek(horizon.week)),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => _plan(price.currency, day, into),
              child: Text(texts.affordPlan),
            ),
            const SizedBox(height: 4),
            Text(texts.affordPlanHelp),
          ],
        ),
      ),
    ];
  }

  /// Opens the form of a payment that is planned once. When it is saved this
  /// page closes: it would count the purchase a second time.
  Future<void> _plan(Currency currency, Day day, Currency from) async {
    final route = ModalRoute.of(context)!;
    final navigator = Navigator.of(context);
    final accounts = ref.read(accountsProvider).value ?? const [];
    final account = [
      for (final one in accounts)
        if (statesOf([one]).single case final state)
          if (state.isSpendable &&
              !state.isArchived &&
              state.balance.currency.code == from.code)
            one.account.id,
    ].firstOrNull;
    if (account == null) return;
    await openSeriesForm(
      context,
      tried: Tried(
        amount: _amount,
        currency: currency,
        day: day,
        accountId: account,
      ),
      onSaved: () {
        if (route.isActive) navigator.removeRoute(route);
      },
    );
  }
}

class _Padded extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}
