import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/ledger/zakat.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/rates/rates_screen.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:expense_manager/ui/zakat/zakat_forms.dart';
import 'package:expense_manager/ui/zakat/zakat_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Zakat on money: what counts, since when the total is above the threshold,
/// the day the lunar year is complete and what is due then (`ZAK-001`,
/// `SCR-026`). It calculates, and gives no ruling.
class ZakatScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(zakatProvider);
    // What comes to count can need rates nobody asked for yet.
    ref.listen(
      zakatProvider.select((read) => _ratesFor(read.value)),
      (_, _) => unawaited(ref.read(rateRefresherProvider).refresh()),
    );
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.zakatTitle),
        actions: const [AmountsEye(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: switch (read.value) {
          _ when read.hasError => Message(sentence: texts.notRead),
          final book? => _Page(book),
          null => const SizedBox.shrink(),
        },
      ),
    );
  }
}

/// Which rates it needs: the currencies and the first day. Null for none.
String? _ratesFor(ZakatBook? book) {
  final zakat = book?.zakat;
  if (zakat == null) return null;
  final codes = {for (final one in zakat.parts) one.amount.currency.code};
  return [
    zakat.lookedFrom,
    zakat.threshold.currency.code,
    ...codes.toList()..sort(),
  ].join(' '); // not shown: what makes a request
}

/// How many usual amounts of the accounts that count wait for an answer: they
/// are shown on the account, and are not counted here. Those of a day after
/// [by] change nothing of it.
int _toCheck(List<Asked> asked, ZakatBook book, {Day? by}) => [
  for (final id in book.counted)
    for (final one in asked.on(id))
      if (by == null || one.check.date.day <= by) one,
].length;

class _Page extends ConsumerWidget {
  const new(this.book);

  final ZakatBook book;

  /// The day from which the first year that is told may be older.
  Day? get _maybeEarlier => switch (book.zakat) {
    Zakat(waiting: [ZakatYear(:final doubtedOn), ...]) => doubtedOn,
    Zakat(:final doubtedOn) => doubtedOn,
    _ => null,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final zakat = book.zakat;
    final maybe = switch (_maybeEarlier) {
      final day? => texts.zakatMaybeEarlier(context.wholeDay(day)),
      null => null,
    };
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (zakat == null)
          _Step(book)
        else ...[
          for (final (at, year) in zakat.waiting.indexed)
            _Complete(book, year, note: at == 0 ? maybe : null),
          _Running(book, zakat, note: zakat.waiting.isEmpty ? maybe : null),
          ..._today(context, ref, zakat),
        ],
        // What is to be done first stands alone.
        if (book.counted.isNotEmpty) ...[
          ..._counts(context, ref),
          ..._settings(context, ref),
        ],
        if (book.records.isNotEmpty) ...[
          _padded(FormTitle(texts.zakatRecords)),
          for (final record in book.records)
            LedgerTile(
              key: ValueKey(record.id),
              leading: const Icon(Icons.inventory_2_outlined),
              title: texts.zakatRecordOf(context.wholeDay(record.dueOn)),
              subtitle: switch (record.paidOn) {
                final day? => texts.zakatPaid(context.wholeDay(day)),
                null => texts.zakatNotLinked,
              },
              money: record.due,
              onTap: () => unawaited(
                showSheet<void>(context, ZakatRecordSheet(record.id)),
              ),
            ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: Text(
            texts.zakatNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  /// The total of today and what makes it, then what to know of it.
  List<Widget> _today(BuildContext context, WidgetRef ref, Zakat zakat) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final into = zakat.threshold.currency;
    final toCheck = _toCheck(ref.watch(askedProvider), book);
    final notes = [
      if (zakat.knownSince > zakat.lookedFrom)
        texts.zakatEarlier(context.wholeDay(zakat.knownSince)),
      if (zakat.daysUnknown > 0) texts.zakatDaysUnknown(zakat.daysUnknown),
      if (zakat.firstThreshold > zakat.lookedFrom)
        texts.zakatFirstThreshold(context.wholeDay(zakat.firstThreshold)),
      if (book.withoutOpening case final some when some.isNotEmpty)
        texts.zakatNoOpening([for (final one in some) one.title].join(', ')),
    ];
    return [
      _padded(FormTitle(texts.zakatToday)),
      if (zakat.total case final total?)
        LedgerTile(
          title: texts.zakatTotal,
          subtitle: toCheck > 0 ? texts.toCheckWithout(toCheck) : null,
          money: total,
          onTap: null,
        ),
      LedgerTile(
        title: texts.zakatThresholdNow,
        money: zakat.threshold,
        onTap: null,
      ),
      if (zakat.ifToday case final due?)
        LedgerTile(title: texts.zakatIfToday, money: due, onTap: null),
      const Divider(),
      for (final (:id, :amount, :worth) in zakat.parts)
        LedgerTile(
          key: ValueKey(id),
          title: _nameOf(id),
          subtitle: switch (worth) {
            Converted(:final rate?) => [
              context.money(amount),
              context.rate(amount.currency, into, rate),
              context.sourceAndDay(rate, today: today),
            ].join(' · '),
            Converted() => null,
            Unconverted() => texts.rateMissing,
          },
          money: switch (worth) {
            Converted(:final money) => money,
            Unconverted() => amount,
          },
          onTap: null,
        ),
      for (final note in notes)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(note, style: Theme.of(context).textTheme.bodySmall),
        ),
    ];
  }

  String _nameOf(String id) =>
      book.accounts.where((one) => one.id == id).firstOrNull?.title ??
      book.items.firstWhere((one) => one.id == id).label;

  List<Widget> _counts(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    return [
      _padded(FormTitle(texts.zakatCounts)),
      LedgerTile(
        leading: const Icon(Icons.account_balance_outlined),
        title: texts.accountsTitle,
        subtitle: [
          for (final one in book.accounts)
            if (book.counted.contains(one.id)) one.title,
        ].join(', '),
        onTap: () => _chooseAccounts(context),
      ),
      for (final item in book.items)
        LedgerTile(
          key: ValueKey(item.id),
          leading: Icon(
            item.kind == .owed
                ? Icons.remove_circle_outline
                : Icons.add_circle_outline,
          ),
          title: item.label,
          subtitle: [
            if (item.kind == .owed) texts.zakatOwed,
            if (item.until case final until?)
              texts.zakatUntil(
                context.wholeDay(item.from),
                context.wholeDay(until),
              )
            else
              texts.zakatSince(context.wholeDay(item.from)),
          ].join(' · '),
          money: item.kind == .owed ? -item.amount : item.amount,
          onTap: () => openPage(context, ZakatItemForm(item), isForm: true),
        ),
      LedgerTile(
        leading: const Icon(Icons.add),
        title: texts.zakatAdd,
        subtitle: texts.zakatAddNote,
        onTap: () => openPage(context, const ZakatItemForm(null), isForm: true),
      ),
    ];
  }

  List<Widget> _settings(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final country = book.country;
    final (applied, others) = (
      [
        for (final one in book.thresholds)
          if (one.country == country) one,
      ],
      [
        for (final one in book.thresholds)
          if (one.country != country) one,
      ],
    );
    return [
      _padded(FormTitle(texts.zakatSettings)),
      if (country != null)
        LedgerTile(
          leading: const Icon(Icons.public),
          title: texts.zakatCountry,
          subtitle: context.placeName(Place.of(country)),
          onTap: () =>
              unawaited(showSheet<void>(context, const ZakatCountrySheet())),
        ),
      for (final one in applied.followedBy(others))
        LedgerTile(
          key: ValueKey(one.id),
          leading: const Icon(Icons.horizontal_rule),
          title: texts.zakatThresholdFrom(context.wholeDay(one.from)),
          subtitle: switch ([
            if (one.country != country)
              texts.zakatThresholdUnused(
                context.placeName(Place.of(one.country)),
              ),
            ?one.note,
          ]) {
            [] => null,
            final notes => notes.join(' · '),
          },
          money: one.amount,
          onTap: () => openPage(context, ThresholdForm(one), isForm: true),
        ),
      if (applied.isNotEmpty)
        LedgerTile(
          leading: const Icon(Icons.add),
          title: texts.zakatAddThreshold,
          onTap: () =>
              openPage(context, const ThresholdForm(null), isForm: true),
        ),
      LedgerTile(
        leading: const Icon(Icons.rule),
        title: texts.zakatRule,
        subtitle: book.rule == .startAndEnd
            ? texts.zakatRuleEnds
            : texts.zakatRuleAgain,
        onTap: () =>
            unawaited(showSheet<void>(context, const ZakatRuleSheet())),
      ),
      ListTile(
        leading: const Icon(Icons.event_outlined),
        title: Text(texts.zakatStart),
        subtitle: Text(switch (book.typedStart) {
          final day? => texts.zakatStartTyped(context.bothDays(ref, day)),
          null => texts.zakatStartFound,
        }),
        trailing: book.typedStart == null
            ? const Icon(Icons.chevron_right)
            : IconButton(
                tooltip: texts.zakatStartClear,
                icon: const Icon(Icons.close),
                onPressed: () => tryToSave(context, () => _startOn(ref, null)),
              ),
        onTap: () => _pickStart(context, ref),
      ),
    ];
  }

  Future<void> _pickStart(BuildContext context, WidgetRef ref) async {
    final today = ref.read(todayProvider);
    final day = await pickDay(
      context,
      start: book.typedStart ?? book.zakat?.startedOn ?? today,
      first: Day(1990, 1, 1),
      last: today,
    );
    if (day == null || !context.mounted) return;
    await tryToSave(context, () => _startOn(ref, day));
  }
}

Widget _padded(Widget child) =>
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

Future<void> _startOn(WidgetRef ref, Day? day) => ref
    .read(storeProvider)
    .zakat
    .startOn(day, now: ref.read(clockProvider)().toUtc());

void _chooseAccounts(BuildContext context) =>
    unawaited(showSheet<void>(context, const ZakatAccountsSheet()));

/// What the calculation waits for: the accounts, then the threshold.
class _Step extends StatelessWidget {
  const new(this.book);

  final ZakatBook book;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final isFirst = book.counted.isEmpty;
    return _Panel(
      above: texts.zakatStep(isFirst ? 1 : 2),
      title: isFirst ? texts.zakatStepAccounts : texts.zakatStepThreshold,
      buttons: [
        FilledButton(
          onPressed: () => isFirst
              ? _chooseAccounts(context)
              : openPage(context, const ThresholdForm(null), isForm: true),
          child: Text(
            isFirst ? texts.zakatChooseAccounts : texts.zakatTypeThreshold,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// The year that goes on, or why none does.
class _Running extends ConsumerWidget {
  const new(this.book, this.zakat, {this.note});

  final ZakatBook book;
  final Zakat zakat;
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final isUnknown = zakat.missing.isNotEmpty;
    final short = zakat.short;
    final (:title, :lines) = switch ((zakat.startedOn, zakat.endsOn)) {
      (final startedOn?, final endsOn?) => (
        title: texts.zakatStarted(context.bothDays(ref, startedOn)),
        lines: [
          texts.zakatEnds(
            context.bothDays(ref, endsOn),
            texts.zakatLeft(endsOn.daysSince(today)),
          ),
          if (short != null) texts.zakatBelowGoesOn(context.money(short)),
        ],
      ),
      _ when isUnknown => (title: texts.zakatUnknown, lines: <String>[]),
      _ => (
        title: texts.zakatBelow,
        lines: [
          if (short != null) texts.zakatBelowBy(context.money(short)),
          if (zakat.fellOn case final day?)
            texts.zakatFell(context.wholeDay(day)),
        ],
      ),
    };
    return _Panel(
      title: title,
      lines: [
        ...lines,
        ?note,
        if (isUnknown) texts.zakatNoRate(context.currencyNames(zakat.missing)),
      ],
      buttons: [
        for (final code in zakat.missing)
          _RateButton(code, into: zakat.threshold.currency),
      ],
    );
  }
}

/// A lunar year that is complete, until the user keeps a record of it or says
/// that it is settled.
class _Complete extends ConsumerWidget {
  const new(this.book, this.year, {this.note});

  final ZakatBook book;
  final ZakatYear year;
  final String? note;

  Future<void> _keep(BuildContext context, WidgetRef ref) async {
    final (texts, messenger) = (context.texts, ScaffoldMessenger.of(context));
    final isDone = await tryToSave(
      context,
      () =>
          ref.read(storeProvider).zakat.keep(year, ref.read(changeProvider)()),
    );
    if (!isDone) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texts.zakatKept)));
  }

  /// Its last day is the first of the next one, and nothing before is looked at
  /// any more.
  Future<void> _settle(BuildContext context, WidgetRef ref) async {
    final (texts, messenger) = (context.texts, undoMessenger(context));
    final day = context.wholeDay(year.dueOn);
    final before = book.typedStart;
    final zakat = ref.read(storeProvider).zakat;
    final now = ref.read(clockProvider)().toUtc();
    // The calculation starts again from that day: older years go too.
    if (book.zakat!.waiting.any((one) => one.dueOn < year.dueOn)) {
      final isAgreed = await confirm(
        context,
        title: texts.zakatSettleAll,
        body: texts.zakatSettleAllBody(day),
        action: texts.zakatSettled,
      );
      if (!isAgreed || !context.mounted) return;
    }
    final isDone = await tryToSave(
      context,
      () => zakat.startOn(year.dueOn, now: now),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.zakatSettledDone(day),
      onUndo: () => zakat.startOn(before, now: now),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final isOver = ref.watch(todayProvider) > year.dueOn;
    final (total, due) = (year.total, year.due);
    final toCheck = _toCheck(ref.watch(askedProvider), book, by: year.dueOn);
    return _Panel(
      title: texts.zakatComplete(context.bothDays(ref, year.dueOn)),
      money: due,
      lines: [
        if (total != null)
          texts.zakatDue(context.money(total))
        else if (year.unknown.isNotEmpty)
          texts.zakatDueUnknown(
            [
              for (final one in book.accounts)
                if (year.unknown.contains(one.id)) one.title,
            ].join(', '),
          )
        else
          texts.zakatDueNoRate(context.currencyNames(year.missing)),
        if (total != null)
          for (final MapEntry(key: code, value: rate) in year.rates.entries)
            [
              texts.estimatedAt(
                context.rate(Currency.of(code), total.currency, rate),
              ),
              context.sourceAndDay(rate, today: ref.watch(todayProvider)),
            ].join(' · '),
        texts.zakatCompleteFrom(context.bothDays(ref, year.startedOn)),
        if (toCheck > 0) texts.toCheckWithout(toCheck),
        ?note,
        if (total != null && !isOver) texts.zakatDayNotOver,
      ],
      buttons: [
        if (total != null)
          FilledButton(
            onPressed: isOver ? () => _keep(context, ref) : null,
            child: Text(texts.zakatKeep, textAlign: TextAlign.center),
          )
        else if (year.unknown.isEmpty)
          for (final code in year.missing)
            _RateButton(code, into: year.threshold.currency, day: year.dueOn),
        TextButton(
          onPressed: () => _settle(context, ref),
          child: Text(texts.zakatSettled, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// Opens the form of a rate that is missing.
class _RateButton extends StatelessWidget {
  const new(this.code, {required this.into, this.day});

  final String code;
  final Currency into;
  final Day? day;

  @override
  Widget build(BuildContext context) => FilledButton.tonal(
    onPressed: () => openPage(
      context,
      RateForm(base: into, quote: Currency.of(code), day: day),
      isForm: true,
    ),
    child: Text(
      context.texts.zakatRateOf(context.currencyNames([code])),
      textAlign: TextAlign.center,
    ),
  );
}

/// What the page says first, with what can be done about it.
class _Panel extends StatelessWidget {
  const new({
    required this.title,
    this.above,
    this.money,
    this.lines = const [],
    this.buttons = const [],
  });

  final String title;
  final String? above;
  final Money? money;
  final List<String> lines;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (above case final above?) Text(above, style: theme.labelLarge),
            Semantics(
              header: true,
              child: Text(title, style: theme.titleMedium),
            ),
            if (money case final money?)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: MoneyText(money, style: theme.headlineMedium),
              ),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(line),
              ),
            if (buttons.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Wrap(spacing: 8, runSpacing: 8, children: buttons),
              ),
          ],
        ),
      ),
    );
  }
}
