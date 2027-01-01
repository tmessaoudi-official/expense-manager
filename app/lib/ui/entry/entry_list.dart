import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/hijri.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/loans.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/hijri.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The entries under the day they happened, the newest first (`SCR-006`). It
/// reads more as the user goes down.
class EntryListView extends ConsumerStatefulWidget {
  const new({
    this.accountId,
    this.header,
    this.filter = const EntryFilter(),
    this.whenNoneFound,
    this.aboveNothing,
    this.showsTotals = true,
    super.key,
  });

  /// Null for every account.
  final String? accountId;
  final Widget? header;

  /// Shows what it finds instead, with what that comes to.
  final EntryFilter filter;

  /// Under the header when the [filter] finds nothing: it goes with one.
  final Widget? whenNoneFound;

  /// In the place of the header while the ledger holds no entry: there is
  /// nothing to look for.
  final Widget? aboveNothing;

  /// Whether what the [filter] finds is added up. What a figure of a month
  /// opens is not: a repayment lowers it, and is not in the list.
  final bool showsTotals;

  @override
  ConsumerState<EntryListView> createState() => _EntryListViewState();
}

class _EntryListViewState extends ConsumerState<EntryListView> {
  static const _page = 100;

  int _limit = _page;

  /// What was shown before more was asked for, so that the list never blinks.
  List<Entry>? _last;

  /// What [_last] answers: for a moment, still the filter before this one.
  EntryFilter _answered = const EntryFilter();

  /// Null when nothing was looked for.
  Found? _found;

  /// Deleted here, and hidden before the ledger says so.
  final Set<String> _gone = {};

  @override
  void didUpdateWidget(EntryListView old) {
    super.didUpdateWidget(old);
    if (old.filter != widget.filter) _limit = _page;
  }

  /// The entries to show, or the error met.
  AsyncValue<List<Entry>> _read() {
    if (widget.filter.isEmpty) {
      final list = ref.watch(
        entriesProvider((limit: _limit, accountId: widget.accountId)),
      );
      if (list.hasValue) _found = null;
      return list;
    }
    final search = ref.watch(
      foundProvider((limit: _limit, filter: widget.filter)),
    );
    if (search.value case final found?) _found = found;
    return search.whenData((found) => found.entries);
  }

  Future<void> _delete(Entry entry) async {
    setState(() => _gone.add(entry.id!));
    // It comes back when it could not be deleted.
    if (!await deleteEntry(context, ref, entry) && mounted) {
      setState(() => _gone.remove(entry.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final list = _read();
    if (list.value case final entries?) {
      _last = entries;
      _answered = widget.filter;
      _gone.retainAll([for (final entry in entries) entry.id]);
    }
    final entries = [
      for (final entry in _last ?? const <Entry>[])
        if (!_gone.contains(entry.id)) entry,
    ];
    if (list.hasError) {
      final failed = Message(sentence: texts.notRead);
      // What stands above leads to what may be readable.
      return switch (widget.header ?? widget.aboveNothing) {
        final above? => ListView(children: [above, failed]),
        null => failed,
      };
    }
    if (_last == null) return const SizedBox.shrink();
    final today = ref.watch(todayProvider);
    final rows = <Object>[
      ?widget.header,
      if (_found case final found? when found.count > 0)
        FoundSummary(found, showsTotals: widget.showsTotals),
    ];
    for (final (index, entry) in entries.indexed) {
      if (index == 0 || entries[index - 1].day != entry.day) {
        rows.add(entry.day);
      }
      rows.add(entry);
    }
    if (entries.isEmpty && !(_answered.isEmpty && widget.filter.isEmpty)) {
      // Still a list: the field being typed in keeps its place.
      if (_answered == widget.filter) rows.add(widget.whenNoneFound!);
    } else if (entries.isEmpty) {
      final nothing = Message(
        sentence: texts.transactionsEmpty,
        actions: [
          FilledButton(
            onPressed: () => addEntry(context),
            child: Text(texts.transactionsEmptyAction),
          ),
        ],
      );
      // Nothing to look for in an empty ledger. What is said of an account can
      // be longer than the screen.
      return widget.accountId == null
          ? switch (widget.aboveNothing) {
              final above? => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  above,
                  Expanded(child: nothing),
                ],
              ),
              null => nothing,
            }
          : ListView(children: [?widget.header, nothing]);
    }
    final shown = ref.watch(datesShownProvider);
    final calendar = ref.watch(hijriCalendarProvider);
    final isArabic = ref.watch(isHijriArabicProvider);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: rows.length,
      itemBuilder: (context, index) {
        if (index > rows.length - 20 && _last!.length == _limit) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _last!.length == _limit) {
              setState(() => _limit += _page);
            }
          });
        }
        return switch (rows[index]) {
          final Day day => _DayTitle(
            datesOf(
              context,
              day,
              today: today,
              calendar: calendar,
              shown: shown,
              isArabic: isArabic,
            ),
          ),
          final Entry entry => Dismissible(
            key: ValueKey(entry.id),
            background: const _Bin(isStart: true),
            secondaryBackground: const _Bin(isStart: false),
            onDismissed: (_) {
              unawaited(_delete(entry));
            },
            child: EntryTile(
              entry,
              accountId: widget.accountId,
              // The page of an event has its name already.
              saysEvent: widget.filter.eventId == null,
            ),
          ),
          final header => header as Widget,
        };
      },
    );
  }
}

/// How many entries a search found, and what they come to in each currency.
class FoundSummary extends StatelessWidget {
  const new(this.found, {this.showsTotals = true, super.key});

  final Found found;
  final bool showsTotals;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final style = Theme.of(context).textTheme.titleMedium;
    int count(int Function(FilterTotal) of) =>
        found.totals.fold(0, (sum, one) => sum + of(one));
    final (estimated, unconverted) = (
      count((one) => one.estimated),
      count((one) => one.unconverted),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A screen reader says it when it changes.
          Semantics(
            liveRegion: true,
            child: Text(texts.foundCount(found.count)),
          ),
          if (showsTotals) ...[
            Wrap(
              spacing: 24,
              children: [
                for (final one in found.totals)
                  MoneyText(one.total, withSign: true, style: style),
              ],
            ),
            for (final one in found.totals)
              if (!one.paidBack.isZero)
                Text(texts.foundPaidBack(context.money(one.paidBack))),
            if (estimated > 0) Text(texts.holdsEstimates(estimated)),
            if (unconverted > 0) Text(texts.holdsUnconverted(unconverted)),
            if (found.loans > 0) Text(texts.foundLoans(found.loans)),
            if (found.corrections > 0)
              Text(texts.foundCorrections(found.corrections)),
          ],
        ],
      ),
    );
  }
}

class _Bin extends StatelessWidget {
  const new({required this.isStart});

  final bool isStart;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      color: colors.errorContainer,
      alignment: isStart
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
    );
  }
}

class EntryTile extends ConsumerWidget {
  const new(
    this.entry, {
    this.accountId,
    this.box,
    this.first = const [],
    this.saysEvent = true,
    this.onTap,
    super.key,
  });

  final Entry entry;

  /// Whether the name of its event is written.
  final bool saysEvent;

  /// Opens the entry when null.
  final VoidCallback? onTap;

  /// A box to tick, in the place of its picture.
  final Checkbox? box;

  /// What is said of it before anything else.
  final List<String> first;

  /// The account whose list this is: its name is not repeated, and a transfer
  /// is seen from it.
  final String? accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final entry = this.entry;
    final categories = {
      for (final category
          in ref.watch(categoriesProvider).value ?? <Category>[])
        category.id: category,
    };
    final accounts = {
      for (final held
          in ref.watch(accountsProvider).value ?? <AccountBalance>[])
        held.account.id: held.account.title,
    };
    final (icon, colour, title, details, money, isIn) = switch (entry) {
      Payment(isLoan: true, :final foreign, :final splits) => () {
        final isWaiting = foreign?.status == FxStatus.unconverted;
        final way = ref.watch(
          loanWaysProvider.select((ways) => ways[entry.id]),
        );
        return (
          LookIcon.loan,
          LookColour.purple,
          splits.single.person ?? texts.kindLoan,
          [
            // Until it is known which, what it is.
            if (way == null)
              texts.kindLoan.toLowerCase()
            else
              texts.loanWay(way.name),
            if (accountId == null) ?accounts[entry.accountId],
            ?entry.rawText,
            if (foreign != null && !isWaiting)
              context.money(foreign.original.abs()),
            if (isWaiting) texts.unconverted,
            if (foreign?.status == FxStatus.estimated) texts.estimated,
            if (entry.isToReview) texts.toReviewMark,
          ],
          isWaiting ? foreign!.original : entry.amount,
          !entry.typed.isNegative,
        );
      }(),
      Payment(:final splits, :final payee, :final foreign) => () {
        final isWaiting = foreign?.status == FxStatus.unconverted;
        // Without a rate, what is known is what was paid.
        final cover = entry.cover;
        final whole = isWaiting ? foreign!.original : entry.amount;
        // In the list of an account, what that account paid of it.
        final amount = switch (accountId) {
          final id? when cover != null => entry.ownOf(id),
          _ => whole,
        };
        final category = splits.length == 1
            ? categories[splits.single.categoryId]
            : null;
        final plain = splits.length > 1
            ? texts.partsCount(splits.length)
            : category?.nameIn(context.language) ?? texts.noCategory;
        final isAuto = splits.any(
          (part) => isGuess(part.source) && !part.isConfirmed,
        );
        final name = isAuto ? texts.autoCategory(plain) : plain;
        // What was written where it comes from, until somebody is named.
        final said = payee ?? entry.rawText;
        return (
          splits.length > 1 ? LookIcon.other : LookIcon.of(category?.icon),
          LookColour.of(category?.colour),
          said ?? name,
          [
            if (said != null) name,
            if (accountId == null)
              [
                ?accounts[entry.accountId],
                ?accounts[cover?.accountId],
              ].join(' + ')
            else if (cover != null)
              texts.partOf(context.money(whole.abs())),
            if (foreign != null && !isWaiting)
              context.money(foreign.original.abs()),
            if (isWaiting) texts.unconverted,
            if (foreign?.status == FxStatus.estimated) texts.estimated,
            if (saysEvent) ?entry.event?.name,
            if (entry.isOccasional) texts.occasional,
            if (entry.isToReview) texts.toReviewMark,
            if (ref.watch(withReceiptProvider).value?.contains(entry.id) ??
                false)
              texts.hasReceipt,
          ],
          amount,
          !whole.isNegative,
        );
      }(),
      Transfer(:final fromId, :final toId, :final sent, :final received) => (
        LookIcon.transfer,
        LookColour.grey,
        texts.kindTransfer,
        [
          texts.fromTo(accounts[fromId] ?? '', accounts[toId] ?? ''),
          if (sent.currency.code != received.currency.code)
            // Beside the amount that is shown, the other one.
            switch (accountId == toId) {
              true => texts.sentAmount(context.money(sent)),
              false => texts.received(context.money(received)),
            },
          if (entry.isToReview) texts.toReviewMark,
        ],
        accountId == toId
            ? received
            : accountId == fromId
            ? -sent
            : sent,
        accountId == toId,
      ),
    };
    final note = entry.note;
    final until = entry.expiresOn;
    return LedgerTile(
      leading: box ?? LookBadge(icon: icon, colour: colour),
      leadingWidth: box == null ? 40 : 48,
      title: title,
      subtitle: [
        ...first,
        ...details,
        if (until != null)
          texts.validUntil(
            context.dayInside(until, today: ref.watch(todayProvider)),
          ),
        ?note,
      ].join(' · '),
      money: money,
      withSign: isIn,
      // What comes back is not earned.
      moneyColour: isIn && !(entry is Payment && entry.isAside)
          ? LookColour.green.on(theme.brightness)
          : null,
      onTap: onTap ?? () => openEntry(context, entry),
    );
  }
}

class _DayTitle extends StatelessWidget {
  const new(this.dates);

  final ({String first, String? beside}) dates;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: MergeSemantics(
      child: Semantics(
        header: true,
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              dates.first,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
            HijriText(dates.beside),
          ],
        ),
      ),
    ),
  );
}
