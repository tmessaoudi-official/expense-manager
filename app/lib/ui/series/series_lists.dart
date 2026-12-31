import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:expense_manager/ui/series/upcoming_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What is to be paid soon from the accounts of one currency.
List<Coming> soonFrom(
  WidgetRef ref,
  List<Followed> all, {
  required String currency,
}) => dueSoon(
  all,
  today: ref.watch(todayProvider),
  from: _pocketOf(ref, currency),
);

Set<String> _pocketOf(WidgetRef ref, String currency) => {
  for (final held
      in ref.watch(accountsProvider).value ?? const <AccountBalance>[])
    if (held.balance.currency.code == currency) held.account.id!,
};

/// What is said when nothing is due in the days to come: what waits since
/// before today is still to be paid, and counted as such.
String _noneSoon(
  BuildContext context,
  WidgetRef ref,
  List<Followed> all, {
  required String currency,
}) {
  final late = lateFrom(
    all,
    today: ref.watch(todayProvider),
    from: _pocketOf(ref, currency),
  );
  return late == 0
      ? context.texts.homeSoonNone
      : context.texts.homeSoonLate(late);
}

/// In the card of a pocket: how much is to be paid soon, and what comes first
/// (`INS-010`). Nothing for a pocket that pays no bill.
class DueSoonTile extends ConsumerWidget {
  const new({required this.currency, super.key});

  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(seriesProvider);
    if (read.hasError) {
      return LedgerTile(
        leading: const Icon(Icons.event_outlined),
        title: texts.homeSoon(soonDays),
        subtitle: texts.notRead,
        onTap: null,
      );
    }
    final all = read.value ?? const <Followed>[];
    final accounts =
        ref.watch(accountsProvider).value ?? const <AccountBalance>[];
    final paysHere = all.any(
      (of) =>
          of.isContract &&
          of.next != null &&
          accounts.any(
            (held) =>
                held.account.id == of.terms.accountId &&
                held.balance.currency.code == currency,
          ),
    );
    if (!paysHere) return const SizedBox.shrink();
    final rows = soonFrom(ref, all, currency: currency);
    final totals = totalsOf(rows);
    return LedgerTile(
      leading: const Icon(Icons.event_outlined),
      title: texts.homeSoon(soonDays),
      subtitle: rows.isEmpty
          ? _noneSoon(context, ref, all, currency: currency)
          : [
              if (totals.length > 1) context.allOf(totals),
              texts.homeSoonNext(
                rows.length,
                context.seriesName(rows.first.of, accounts),
                context.dayInside(
                  rows.first.date.day,
                  today: ref.watch(todayProvider),
                ),
              ),
            ].join('\n'),
      money: totals.length == 1 ? totals.single : null,
      onTap: rows.isEmpty
          ? null
          : () => openPage(context, DueSoonScreen(currency: currency)),
    );
  }
}

/// The dates behind the figure of the first page.
class DueSoonScreen extends ConsumerWidget {
  const new({required this.currency, super.key});

  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(seriesProvider);
    final all = read.value;
    final rows = all == null
        ? const <Coming>[]
        : soonFrom(ref, all, currency: currency);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.homeSoon(soonDays)),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : all == null
            ? const SizedBox.shrink()
            : rows.isEmpty
            ? Message(
                sentence: _noneSoon(context, ref, all, currency: currency),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _Total(texts.seriesToPay(context.allOf(totalsOf(rows)))),
                  for (final coming in rows)
                    ComingTile(
                      coming,
                      today: ref.watch(todayProvider),
                      key: ValueKey(keyOf(coming)),
                    ),
                ],
              ),
      ),
    );
  }
}

/// The subscriptions behind their total, the largest first (`INS-009`).
class SubscriptionsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(seriesProvider);
    final all = read.value;
    final rows = all == null ? const <Followed>[] : subscriptionsOf(all);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.seriesSubscriptions),
        actions: const [AmountsEye()],
      ),
      body: SafeArea(
        child: read.hasError
            ? Message(sentence: texts.notRead)
            : all == null
            ? const SizedBox.shrink()
            : rows.isEmpty
            ? Message(sentence: texts.subscriptionsNone)
            : ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _Total(context.subscriptionsSaid(costOf(rows))),
                  for (final of in rows)
                    LedgerTile(
                      leading: pictureOfSeries(
                        of,
                        ref.watch(categoriesProvider).value ?? const [],
                      ),
                      title: context.seriesName(
                        of,
                        ref.watch(accountsProvider).value ?? const [],
                      ),
                      subtitle: [
                        context.scheduleName(of.terms.recurrence),
                        texts.subscriptionYear(context.money(of.yearly)),
                      ].join(' · '),
                      money: of.terms.price,
                      onTap: () => openPage(context, SeriesScreen(of.id)),
                    ),
                ],
              ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
  );
}
