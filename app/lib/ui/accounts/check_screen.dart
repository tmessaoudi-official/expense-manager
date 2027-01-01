import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/checks.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/accounts/count_screen.dart';
import 'package:expense_manager/ui/accounts/reconcile_screen.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The accounts compared with the bank, once a month (`SCR-038`).
class CheckScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(checksProvider);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(texts.checksTitle),
        actions: const [AmountsEye(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: switch (read) {
          AsyncValue(hasError: true) => Message(sentence: texts.notRead),
          AsyncValue(value: []) => Message(sentence: texts.homeEmpty),
          AsyncValue(:final value?) => _List(value),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _List extends ConsumerWidget {
  const new(this.all);

  final List<AccountToCheck> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final toDo = all.that(.toCheck);
    final done = all.that(.checked);
    final still = all.that(.still);
    final isPutOff = ref.watch(isCheckPutOffProvider);
    final settings = ref.watch(settingsProvider).value;
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: child,
    );
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        padded(
          Text(
            toDo.isNotEmpty
                ? texts.checksHelp
                : done.isNotEmpty
                ? texts.checksAllDone
                : texts.checksNothing,
          ),
        ),
        for (final (title, some) in [
          (texts.toCheckTitle, toDo),
          (texts.checksDone, done),
          (texts.checksStill, still),
        ])
          if (some.isNotEmpty) ...[
            padded(FormTitle(title)),
            // The sheet of one may outlive its place in the list.
            for (final one in some)
              _Tile(one, key: ValueKey(one.held.account.id)),
            if (some == toDo)
              if (isPutOff) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(texts.checksIsPutOff),
                ),
                _Action(
                  texts.checksResume,
                  onPressed: () => unawaited(
                    tryToSave(
                      context,
                      () =>
                          ref.read(storeProvider).settings.forget(.checkPutOff),
                    ),
                  ),
                ),
              ] else
                _Action(
                  texts.checksPutOff,
                  onPressed: () => unawaited(putChecksOff(context, ref)),
                ),
          ],
        const Divider(height: 32),
        SwitchListTile(
          title: Text(texts.checksCardSwitch),
          subtitle: Text(texts.checksCardNote(dayToCheck)),
          value: !(settings?.containsKey(SettingKey.checkCardOff) ?? false),
          onChanged: settings == null
              ? null
              : (isOn) => unawaited(_showCard(context, ref, isOn: isOn)),
        ),
      ],
    );
  }

  Future<void> _showCard(
    BuildContext context,
    WidgetRef ref, {
    required bool isOn,
  }) {
    final settings = ref.read(storeProvider).settings;
    final now = ref.read(clockProvider)().toUtc();
    return tryToSave(
      context,
      () => isOn
          ? settings.forget(.checkCardOff)
          : settings.write(
              .checkCardOff,
              'yes', // not shown: the value of the setting
              now: now,
            ),
    );
  }
}

class _Action extends StatelessWidget {
  const new(this.label, {required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      // The title of the next part looks like a button without an edge.
      child: OutlinedButton(onPressed: onPressed, child: Text(label)),
    ),
  );
}

/// Nothing more is asked of the accounts until next month.
Future<void> putChecksOff(BuildContext context, WidgetRef ref) async {
  final messenger = undoMessenger(context);
  final texts = context.texts;
  final settings = ref.read(storeProvider).settings;
  final now = ref.read(clockProvider)().toUtc();
  final month = Month.of(ref.read(todayProvider));
  final isDone = await tryToSave(
    context,
    () => settings.write(.checkPutOff, '$month', now: now),
  );
  if (!isDone) return;
  offerUndo(
    messenger,
    texts,
    done: (_) => texts.checksIsPutOff,
    onUndo: () => settings.forget(.checkPutOff),
  );
}

/// One account: what the app says of it, and when it was last checked. A touch
/// asks whether the bank says the same.
class _Tile extends ConsumerWidget {
  const new(this.one, {super.key});

  final AccountToCheck one;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final AccountToCheck(:held, :checkedOn, :agrees) = one;
    final today = ref.watch(todayProvider);
    final asked = ref.watch(askedProvider);
    final toCheck = asked.on(held.account.id).length;
    return LedgerTile(
      leading: LookBadge(
        icon: accountIcon(held.account.type),
        colour: LookColour.blue,
      ),
      title: held.account.title,
      subtitle: [
        if (held.statement case (:final day, balance: _) when !agrees)
          toBeginningOfSentenceCase(
            texts.accountReconciledNoMore(context.dayInside(day, today: today)),
          )
        else if (held.count case (:final day, counted: _) when !agrees)
          toBeginningOfSentenceCase(
            texts.accountCountedNoMore(context.dayInside(day, today: today)),
          )
        else if (checkedOn != null)
          texts.checkedOn(context.dayInside(checkedOn, today: today))
        else
          texts.checkedNever,
        if (toCheck > 0) texts.checksAsked(toCheck),
        ...doubtsOf(texts, [held]),
      ].join(' · '),
      money: asked.shownOn(held),
      onTap: () => unawaited(openCheck(context, ref, held.account)),
    );
  }
}

/// Asks whether the bank, or the wallet, says what the app says.
Future<void> openCheck(
  BuildContext context,
  WidgetRef ref,
  Account account,
) async {
  final id = account.id!;
  final chosen = await showSheet<Future<void> Function()>(
    context,
    _CheckSheet(
      id,
      // What is chosen runs once the sheet is gone, over the page under it.
      onSame: (shown) => _same(context, ref, account, shown),
      onOther: () => account.type == AccountType.cash
          ? openCounting(context, id)
          : openReconciling(context, id, day: ref.read(todayProvider)),
      onOpen: () => openPage(context, AccountScreen(id)),
    ),
  );
  if (chosen != null && context.mounted) await chosen();
}

Future<void> _same(
  BuildContext context,
  WidgetRef ref,
  Account account,
  Money shown,
) async {
  final messenger = undoMessenger(context);
  final texts = context.texts;
  final checks = ref.read(storeProvider).checks;
  final newChange = ref.read(changeProvider);
  late final Checked checked;
  final isDone = await tryToSave(
    context,
    () async => checked = await checks.same(
      account.id!,
      shown: shown,
      change: newChange(),
    ),
  );
  if (!isDone) return;
  offerUndo(
    messenger,
    texts,
    done: (_) => texts.checkDone(account.title),
    onUndo: () => checks.undo(checked, newChange()),
  );
}

class _CheckSheet extends ConsumerWidget {
  const new(
    this.id, {
    required this.onSame,
    required this.onOther,
    required this.onOpen,
  });

  final String id;
  final Future<void> Function(Money shown) onSame;
  final Future<void> Function() onOther;
  final Future<void> Function() onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final held = ref
        .watch(accountsProvider)
        .value
        ?.where((held) => held.account.id == id)
        .firstOrNull;
    if (held == null) return const SizedBox.shrink();
    final account = held.account;
    final isCash = account.type == AccountType.cash;
    final today = ref.watch(todayProvider);
    final asked = ref.watch(askedProvider);
    final toCheck = asked.on(id).length;
    final amount = context.money(asked.shownOn(held));
    final later = switch (account.since) {
      final day? when day > today => day,
      _ => null,
    };
    final series = ref.watch(seriesProvider);
    final isBelowZero = isCash && held.balance.isNegative;
    final why = toCheck > 0
        ? texts.checkAmountsFirst(toCheck)
        : later != null
        ? texts.checkLaterStart(context.dayInside(later, today: today))
        : isBelowZero
        ? texts.checkBelowZero
        : AmountsScope.hides(context)
        ? texts.checkShowFirst
        : null;
    final open = isCash || why != null
        ? null
        : ref.watch(openLinesProvider((accountId: id, day: today)));
    final confirmed =
        open?.value?.lines.where((one) => !one.isWaiting).length ?? 0;
    final isFailed = series.hasError || (open?.hasError ?? false);
    // What is not read yet may forbid it, or is what it would confirm.
    final isRead =
        !isFailed && series.hasValue && (open == null || open.hasValue);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(account.title, hasAmounts: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(switch (account.type) {
                .cash => texts.checkAskCash(amount),
                .card || .wallet => texts.checkAskOther(amount),
                _ => texts.checkAsk(amount),
              }, style: Theme.of(context).textTheme.bodyLarge),
              for (final doubt in doubtsOf(texts, [held])) Text(doubt),
              if (isFailed) Text(texts.notRead) else if (why != null) Text(why),
              if (confirmed > 0) Text(texts.checkConfirms(confirmed)),
            ],
          ),
        ),
        for (final (icon, label, action)
            in <(IconData, String, Future<void> Function())>[
              // What cannot be read cannot be said to be the same.
              if (why == null && isRead)
                (Icons.check, texts.checkSame, () => onSame(held.balance)),
              if (later == null)
                (Icons.edit_outlined, texts.checkOther, onOther),
              if (toCheck > 0 || later != null)
                (Icons.chevron_right, texts.checkOpenAccount, onOpen),
            ])
          ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () => Navigator.of(context).pop(action),
          ),
      ],
    );
  }
}

/// What opens the page, among the accounts.
class ChecksTile extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final read = ref.watch(checksProvider);
    final all = read.hasError ? null : read.value;
    return LedgerTile(
      leading: const IconBadge(
        icon: Icons.fact_check_outlined,
        colour: LookColour.blue,
      ),
      title: texts.checksTitle,
      subtitle: switch ((all?.that(.toCheck), all?.that(.checked))) {
        ([_, ...] && final some, _) => texts.checksToDo(some.length),
        ([], [_, ...]) => texts.checksAllDone,
        _ => null,
      },
      onTap: () => unawaited(openPage(context, const CheckScreen())),
    );
  }
}

/// Which accounts are left to check, on the first page (`LED-022` acceptance
/// 8).
class ChecksCard extends ConsumerWidget {
  const new({super.key});

  static const _named = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final all = ref.watch(checksOnHomeProvider);
    if (all.isEmpty) return const SizedBox.shrink();
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 16),
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      semanticContainer: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: WholeWords(
                texts.checksTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          LedgerTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: texts.checksToDo(all.length),
            subtitle: [
              [for (final one in all.take(_named)) one.held.account.title]
                  .join(', '),
              if (all.length > _named) texts.checksOthers(all.length - _named),
            ].join(' '),
            onTap: () => unawaited(openPage(context, const CheckScreen())),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton(
                onPressed: () => unawaited(putChecksOff(context, ref)),
                child: Text(texts.checksPutOff),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
