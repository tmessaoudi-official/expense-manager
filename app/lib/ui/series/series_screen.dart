import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/series/leaving_link.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// One thing that comes back: its price, its dates, and how to leave it
/// (`SCR-014`).
class SeriesScreen extends ConsumerStatefulWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  ConsumerState<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends ConsumerState<SeriesScreen> {
  static const _aheadShown = 3;
  static const _page = 12;

  int _pastShown = _page;

  Future<void> _delete(Followed of) => changeSeries(
    context,
    ref,
    done: context.texts.seriesDeleted,
    change: (series, change) => series.delete(of.id, change),
    close: closing(context),
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final read = ref.watch(seriesProvider);
    final of = read.value?.where((one) => one.id == widget.id).firstOrNull;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(of == null ? '' : context.seriesName(of, accounts)),
        actions: [
          const AmountsEye(),
          // What is over comes back first ("Reprendre").
          if (of != null && !of.isOver)
            IconButton(
              tooltip: texts.seriesEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => openSeriesForm(context, of: of),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : of == null
            ? const SizedBox.shrink()
            : _body(context, of, accounts),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    Followed of,
    List<AccountBalance> accounts,
  ) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final today = of.today;
    String said(Day day) => context.dayInside(day, today: today);
    final next = of.next;
    final terms = of.terms;
    final ahead = [
      for (final date in of.dates)
        if (date.day >= today && date.isOpen) date,
    ].take(_aheadShown);
    final past = [
      for (final date in of.dates.reversed)
        if (date.day < today || !date.isOpen) date,
    ];
    final account = accountOf(accounts, terms.accountId);
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: MoneyText(
                  next?.price ?? terms.price,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              Text(
                [
                  context.scheduleName(terms.recurrence),
                  if (terms.isAmountVariable) texts.seriesVariableShort,
                ].join(' · '),
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 8),
              for (final line in [
                [
                  context.kindName(of.facts.kind),
                  ?account?.title,
                  if (of.facts.isAutopay) texts.seriesAutopayShort,
                ].join(' · '),
                if (of.isReminded && next != null)
                  texts.seriesReminder(
                    of.facts.isAutopay ? 1 : of.facts.leadDays,
                  ),
                if (of.isAccountClosed) texts.seriesAccountClosed,
                if (of.endedOn case final day? when !of.isAccountClosed)
                  if (of.isOver)
                    texts.seriesEnded(said(day))
                  else
                    texts.seriesEnds(said(day)),
                if (next != null)
                  if (of.trialEnd case final day?)
                    texts.seriesTrialThen(
                      said(day),
                      context.money(terms.price),
                    ),
                if (of.facts.commitmentEndsOn case final day?)
                  texts.seriesCommitted(said(day)),
                for (final (:from, :price) in of.laterPrices)
                  texts.seriesLater(said(from), context.money(price)),
                if (ref.watch(isTwiceProvider(of.id)).value ?? false)
                  texts.seriesTwice(of.payee ?? ''),
              ])
                Text(line),
            ],
          ),
        ),
        if (of.newPrice case final price?) _NewPriceCard(of, price),
        if (of.betterUsual case final better?)
          _Note(
            title: texts.usualTitle,
            body: context.usualSaid(better),
            action: (
              texts.usualKeep(context.money(better.now)),
              () => keepUsual(context, ref, of),
            ),
          ),
        if (terms.isChargeUnknown)
          _Note(
            title: texts.seriesPriceUnwatched,
            body: texts.seriesPriceUnwatchedWhy,
            action: (texts.seriesEdit, () => openSeriesForm(context, of: of)),
          ),
        if (ahead.isNotEmpty) ...[
          _Heading(texts.seriesUpcoming),
          for (final date in ahead) DateTile(of, date),
        ],
        _Prices(of),
        if (past.isNotEmpty) ...[
          _Heading(texts.seriesHistory),
          for (final date in past.take(_pastShown)) DateTile(of, date),
          if (past.length > _pastShown)
            _Action(
              icon: Icons.expand_more,
              label: texts.seriesMoreDates,
              onPressed: () => setState(() => _pastShown += _page),
            ),
        ],
        if (of.isContract && next != null) ..._leaving(context, of, said),
        const Divider(height: 32),
        if (!of.isAccountClosed)
          if (of.isOver)
            _Action(
              icon: Icons.restart_alt,
              label: texts.seriesResume,
              onPressed: () => openSeriesForm(context, of: of, resumes: true),
            )
          else if (of.endedOn != null)
            _Action(
              icon: Icons.all_inclusive,
              label: texts.seriesEndNoMore,
              onPressed: () => changeSeries(
                context,
                ref,
                done: texts.seriesEndGone,
                change: (series, change) => series.end(of.id, null, change),
              ),
            )
          else if (next != null)
            _Action(
              icon: Icons.stop_circle_outlined,
              label: texts.seriesEnd,
              onPressed: () => endSeries(context, ref, of),
            ),
        _Action(
          icon: Icons.delete_outline,
          label: texts.seriesDelete,
          onPressed: () => _delete(of),
        ),
      ],
    );
  }

  List<Widget> _leaving(
    BuildContext context,
    Followed of,
    String Function(Day) said,
  ) {
    final texts = context.texts;
    final payeeId = of.terms.payeeId;
    final (planned, before) = (of.facts.plannedEndOn, of.cancelBefore);
    return [
      _Heading(texts.seriesLeaving),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (planned != null) Text(texts.seriesPlannedFull(said(planned))),
            Text(
              before == null
                  ? texts.seriesNoNotice
                  : texts.seriesCancelBeforeFull(said(before)),
            ),
            if (of.cancelNotes case final notes?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(notes),
              ),
          ],
        ),
      ),
      if (of.cancelUrl case final url?)
        LedgerTile(
          leading: const Icon(Icons.link),
          leadingWidth: 24,
          title: texts.seriesCopyLink,
          subtitle: url,
          onTap: () => copyLeavingLink(context, url),
        ),
      if (planned == null)
        _Action(
          icon: Icons.flag_outlined,
          label: texts.seriesPlanToLeave,
          onPressed: () => planToLeave(context, ref, of),
        )
      else
        _Action(
          icon: Icons.outlined_flag,
          label: texts.seriesPlanNoMore,
          onPressed: () => changeSeries(
            context,
            ref,
            done: texts.seriesPlanGone,
            change: (series, change) => series.planEnd(of.id, null, change),
          ),
        ),
      if (payeeId != null)
        _Action(
          icon: Icons.edit_note,
          label: texts.seriesLeavingEdit,
          onPressed: () => openPage(
            context,
            LeavingForm(
              payeeId: payeeId,
              url: of.cancelUrl,
              notes: of.cancelNotes,
            ),
            isForm: true,
          ),
        ),
    ];
  }
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: FormTitle(text),
  );
}

class _Action extends StatelessWidget {
  const new({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextButton.icon(
        icon: Icon(icon),
        label: Text(label),
        onPressed: onPressed,
      ),
    ),
  );
}

/// Something to know of a series, with what can be done about it.
class _Note extends StatelessWidget {
  const new({required this.title, required this.body, required this.action});

  final String title;
  final String body;
  final (String, VoidCallback) action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, onPressed) = action;
    return Card.filled(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(body),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: onPressed, child: Text(label)),
            ),
          ],
        ),
      ),
    );
  }
}

/// It costs more, or less, than what was agreed (`OBL-004`).
class _NewPriceCard extends ConsumerWidget {
  const new(this.of, this.price);

  final Followed of;
  final NewPrice price;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    return _Note(
      title: texts.seriesNewPrice,
      body: context.newPriceSaid(of, price),
      action: (texts.seriesKeepPrice, () => keepPrice(context, ref, of)),
    );
  }
}

/// What it cost through time (`OBL-010`). Nothing until there is more to say
/// than the price of the page.
class _Prices extends ConsumerStatefulWidget {
  const new(this.of);

  final Followed of;

  @override
  ConsumerState<_Prices> createState() => _PricesState();
}

class _PricesState extends ConsumerState<_Prices> {
  static const _few = 6;

  bool _showsAll = false;

  @override
  Widget build(BuildContext context) {
    final of = widget.of;
    final texts = context.texts;
    final read = of.facts.kind == .transfer
        ? null
        : ref.watch(billPricesProvider(of.id));
    if (read != null && read.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(of.isIncome ? texts.pricesReceived : texts.pricesTitle),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(texts.notRead),
          ),
        ],
      );
    }
    final prices = read?.value;
    if (prices == null || !prices.isWorthTelling) {
      return const SizedBox.shrink();
    }
    String said(Day day) => context.dayInside(day, today: of.today);
    final rows = [
      for (final (:since, :price, :change, :isFound) in prices.steps)
        (
          day: since,
          tile: LedgerTile(
            title: texts.priceSince(said(since)),
            subtitle: switch ((change, isFound)) {
              (null, false) => null,
              _ => [
                if (change case (:final amount, :final bp?))
                  (amount.isNegative ? texts.priceLess : texts.priceMore)(
                    context.money(amount.abs()),
                    context.share(bp),
                  ),
                if (isFound) texts.priceFound,
              ].join(' · '),
            },
            money: price,
            onTap: null,
          ),
        ),
      for (final (:day, :price, :isFound) in prices.once)
        (
          day: day,
          tile: LedgerTile(
            title: texts.priceOnce(said(day)),
            subtitle: isFound ? texts.priceFound : null,
            money: price,
            onTap: null,
          ),
        ),
    ]..sort((a, b) => b.day.compareTo(a.day));
    final shown = _showsAll ? rows : rows.take(_few);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(of.isIncome ? texts.pricesReceived : texts.pricesTitle),
        for (final row in shown) row.tile,
        if (shown.length < rows.length)
          _Action(
            icon: Icons.expand_more,
            label: texts.missedOthers(rows.length - shown.length),
            onPressed: () => setState(() => _showsAll = true),
          ),
        for (final line in [
          if (prices.range case final range?)
            texts.priceRange(
              context.money(range.least),
              context.money(range.most),
              range.count,
              context.money(range.average),
            ),
          if (prices.years case final years?)
            texts.priceYears(
              context.money(years.last),
              context.monthInside(years.until),
              context.money(years.before),
            ),
          if (prices.found > 0) texts.pricesFound(prices.found),
        ])
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(line),
          ),
      ],
    );
  }
}

/// One of its dates: what is expected, or what became of it.
class DateTile extends ConsumerWidget {
  const new(this.of, this.date, {super.key});

  final Followed of;
  final DueDate date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = of.today;
    final paid = date.paidBy;
    final state = context.stateOf(of, date);
    final effect = paid == null ? null : rateEffectBp(date, of.dates);
    final lines = [
      // The day it was paid, when it is not the one it was due.
      if (state != null)
        if (paid != null && paid.day != date.day)
          texts.seriesStateOn(state, context.dayInside(paid.day, today: today))
        else
          state,
      if (paid != null && date.charged != null && date.charged != paid.amount)
        context.money(date.charged!),
      if (effect != null && effect != 0)
        texts.seriesRateEffect(context.share(effect)),
    ];
    return LedgerTile(
      title: context.day(date.day, today: today),
      subtitle: lines.isEmpty ? null : lines.join(' · '),
      money: paid?.amount ?? date.price,
      onTap: () => openDate(context, ref, (of: of, date: date)),
    );
  }
}

/// How to leave: a link and words that only the user writes (`OBL-005`
/// acceptance 2).
class LeavingForm extends ConsumerStatefulWidget {
  const new({
    required this.payeeId,
    required this.url,
    required this.notes,
    super.key,
  });

  final String payeeId;
  final String? url;
  final String? notes;

  @override
  ConsumerState<LeavingForm> createState() => _LeavingFormState();
}

class _LeavingFormState extends ConsumerState<LeavingForm> with SavingForm {
  late final _url = TextEditingController(text: widget.url);
  late final _notes = TextEditingController(text: widget.notes);

  @override
  void dispose() {
    _url.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() => saveAndClose(
    () => ref
        .read(storeProvider)
        .payees
        .setCancelling(
          widget.payeeId,
          url: _url.text,
          notes: _notes.text,
          change: ref.read(changeProvider)(),
        ),
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.seriesLeaving),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    Text(texts.seriesLeavingHelp),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _url,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: texts.seriesLeavingLink,
                      ),
                      onChanged: (_) => touch(() {}),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notes,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 2,
                      maxLines: 8,
                      decoration: InputDecoration(
                        labelText: texts.seriesLeavingNotes,
                        helperText: texts.seriesLeavingNotesHelp,
                        helperMaxLines: 3,
                      ),
                      onChanged: (_) => touch(() {}),
                    ),
                  ],
                ),
              ),
              SaveBar(onSave: isSaving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
