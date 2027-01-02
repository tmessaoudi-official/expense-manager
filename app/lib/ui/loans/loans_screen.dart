import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/entry_memory.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/loans.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/loans/loan_start.dart';
import 'package:expense_manager/ui/loans/loan_words.dart';
import 'package:expense_manager/ui/loans/person_loans.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What was lent and borrowed, for each currency (`SCR-036`).
class LoansScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final all = ref.watch(loansProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.loansTitle),
        actions: [
          const AmountsEye(),
          IconButton(
            tooltip: texts.loanNew,
            icon: const Icon(Icons.add),
            onPressed: () => openLoan(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: switch (all) {
          AsyncValue(:final value?) when value.isEmpty => Message(
            sentence: texts.loansEmpty,
            more: texts.loansHelp,
            actions: [
              FilledButton(
                onPressed: () => openLoan(context, ref),
                child: Text(texts.loanNew),
              ),
              TextButton(
                onPressed: () => openLoanStart(context),
                child: Text(texts.loanStart),
              ),
            ],
          ),
          AsyncValue(:final value?) => _List(value),
          AsyncValue(hasError: true) => Message(sentence: texts.notRead),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

/// Writes a loan, with [person] when one is known.
Future<void> openLoan(
  BuildContext context,
  WidgetRef ref, {
  String? person,
  Currency? currency,
  bool isGiven = true,
}) async {
  final memory = ref.read(entryMemoryProvider);
  var form = const EntryForm(kind: EntryKind.loan);
  try {
    form = await memory.start();
    // Without what it remembers, the form starts empty.
    // ignore: avoid_catches_without_on_clauses
  } catch (_) {}
  if (!context.mounted) return;
  final accounts = [
    for (final AccountBalance(:account)
        in ref.read(accountsProvider).value ?? const [])
      if (!account.isArchived) account,
  ];
  // The account it was last written on, when it holds that currency.
  final last = accounts.where((one) => one.id == form.accountId).firstOrNull;
  final account = currency == null || last?.currency.code == currency.code
      ? last
      : accounts.where((one) => one.currency.code == currency.code).firstOrNull;
  await openPage(
    context,
    EntryScreen(
      form: EntryForm(
        kind: EntryKind.loan,
        isGiven: isGiven,
        isWaySaid: true,
        person: person,
        accountId: account?.id ?? form.accountId,
        currency: account == null ? currency : null,
      ),
    ),
    isForm: true,
  );
}

class _List extends StatelessWidget {
  const new(this.all);

  final List<LoansOf> all;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final currency in currenciesOf(all))
          ..._of(context, currency, [
            for (final one in all)
              if (one.currency == currency) one,
          ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(texts.loansHelp),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => openLoanStart(context),
              child: Text(texts.loanStart),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _of(BuildContext context, Currency currency, List<LoansOf> all) {
    final texts = context.texts;
    final open = [
      for (final one in all)
        if (one.isOpen) one,
    ]..sort((a, b) => b.trail.now.abs().compareTo(a.trail.now.abs()));
    final settled = [
      for (final one in all)
        if (!one.isOpen) one,
    ];
    final (:owed, :owing) = owedIn(all, currency);
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FormTitle(context.currencyName(currency)),
            for (final (sum, say) in [
              (owed, texts.loansOwedYou),
              (owing, texts.loansYouOwe),
            ])
              if (!sum.isZero)
                WholeWords(
                  say(context.money(sum)),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
            if (owed.isZero && owing.isZero) Text(texts.loansNone),
          ],
        ),
      ),
      for (final one in open) _Person(one),
      if (settled.isNotEmpty)
        ExpansionTile(
          key: PageStorageKey((_Person, currency.code)),
          title: Text(texts.loansSettled(settled.length)),
          shape: const Border(),
          children: [for (final one in settled) _Person(one)],
        ),
    ];
  }
}

class _Person extends StatelessWidget {
  const new(this.loans);

  final LoansOf loans;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final trail = loans.trail;
    final before = trail.lines.fold(
      Money.zero(loans.currency),
      (sum, line) =>
          line.move.from == LoanFrom.start ? sum + line.move.amount : sum,
    );
    return LedgerTile(
      title: loans.name,
      subtitle: [
        texts.loanSide(sideOf(trail.now)),
        if (!before.isZero) texts.loanBeforeSum(context.money(before.abs())),
        if (!loans.given.isZero) texts.loanGivenSum(context.money(loans.given)),
        if (!loans.received.isZero)
          texts.loanReceivedSum(context.money(loans.received)),
        if (loans.gifts.isNotEmpty) texts.loanGifts.toLowerCase(),
      ].join(' · '),
      money: trail.now.abs(),
      onTap: () =>
          unawaited(openPage(context, PersonLoansScreen(loans.personId))),
    );
  }
}

/// The line of the page of the accounts that opens the loans, with what is
/// owed. It is in none of the sums above it.
class LoansTile extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final all = ref.watch(loansProvider).value ?? const <LoansOf>[];
    final sums = [
      for (final currency in currenciesOf(all))
        for (final (:owed, :owing) in [owedIn(all, currency)]) ...[
          if (!owed.isZero) texts.loansOwedYou(context.money(owed)),
          if (!owing.isZero) texts.loansYouOwe(context.money(owing)),
        ],
    ];
    return LedgerTile(
      leading: const LookBadge(icon: LookIcon.loan, colour: LookColour.purple),
      title: texts.loansTitle,
      subtitle: sums.isEmpty ? null : sums.join(' · '),
      onTap: () => unawaited(openPage(context, const LoansScreen())),
    );
  }
}
