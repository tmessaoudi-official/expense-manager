import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Every transfer between two currencies and every purchase in another one,
/// with its cost, the latest first (`CUR-005`). It compares each with a rate of
/// its own day, never with one another.
class ConversionsScreen extends ConsumerStatefulWidget {
  const new({this.opensEntries = true, super.key});

  /// Not from a form: it would open an entry over itself, and the older one
  /// would then write over what the newer one saved.
  final bool opensEntries;

  @override
  ConsumerState<ConversionsScreen> createState() => _ConversionsScreenState();
}

class _ConversionsScreenState extends ConsumerState<ConversionsScreen> {
  static const _page = 100;

  int _limit = _page;

  /// What was shown before more was asked for, so that the list never blinks.
  AsyncValue<List<Entry>>? _last;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final read = ref.watch(conversionsProvider(_limit));
    final all = read.isLoading ? _last ?? read : read;
    _last = all;
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.conversionsTitle),
        actions: const [AmountsEye()],
      ),
      body: switch (all) {
        AsyncValue(:final value?) when value.isEmpty => Message(
          sentence: texts.conversionsEmpty,
        ),
        AsyncValue(:final value?) => ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: value.length + 1,
          itemBuilder: (context, index) {
            if (index > value.length - 20 && value.length == _limit) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && value.length == _limit) {
                  setState(() => _limit += _page);
                }
              });
            }
            return index == 0
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(texts.conversionsHelp),
                  )
                : _ConversionTile(value[index - 1], opens: widget.opensEntries);
          },
        ),
        AsyncValue(hasError: true) => Message(sentence: texts.notRead),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _ConversionTile extends ConsumerWidget {
  const new(this.entry, {required this.opens});

  final Entry entry;
  final bool opens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final entry = this.entry;
    final today = ref.watch(todayProvider);
    final fees = [
      for (final fee in entry.fees)
        if (!fee.isWaiting) fee.amount,
    ];
    final waiting = entry.fees.length - fees.length;
    final (title, lines) = switch (entry) {
      Transfer(:final sent, :final received, :final method) => (
        texts.exchanged(context.money(sent), context.money(received)),
        [
          ?method,
          texts.rateObtained(
            context.rateOf(
              sent.currency,
              received.currency,
              value: realisedRate(from: sent, to: received),
              opposite: realisedRate(from: received, to: sent),
            ),
          ),
          ...context.cost(
            costOfTransfer(
              sent: sent,
              received: received,
              reference: entry.reference,
              day: entry.day,
              fees: fees,
            ),
            from: sent.currency,
            to: received.currency,
            today: today,
          ),
        ],
      ),
      Payment(:final amount, :final foreign?) => (
        entry.payee ?? context.money(foreign.original.abs()),
        switch (foreign.status) {
          FxStatus.realised => [
            texts.exchanged(
              context.money(foreign.original.abs()),
              context.money(amount.abs()),
            ),
            ...context.cost(
              costOfPayment(
                amount: amount,
                original: foreign.original,
                reference: foreign.reference,
                day: entry.day,
                fees: fees,
              ),
              from: foreign.original.currency,
              to: amount.currency,
              today: today,
            ),
          ],
          // An estimate is made with the reference: it has no cost yet.
          FxStatus.estimated => [
            texts.exchanged(
              context.money(foreign.original.abs()),
              context.money(amount.abs()),
            ),
            texts.estimated,
            for (final fee in fees) texts.feesAre(context.money(fee)),
          ],
          FxStatus.unconverted || FxStatus.none => [
            context.money(foreign.original.abs()),
            texts.unconverted,
            for (final fee in fees) texts.feesAre(context.money(fee)),
          ],
        },
      ),
      Payment() => ('', const <String>[]),
    };
    return ListTile(
      title: Text(title),
      subtitle: Text(
        [
          context.day(entry.day, today: today),
          ...lines,
          if (waiting > 0) texts.feesWaiting(waiting),
        ].join('\n'),
      ),
      trailing: opens ? const Icon(Icons.chevron_right) : null,
      onTap: opens ? () => openEntry(context, entry) : null,
    );
  }
}
