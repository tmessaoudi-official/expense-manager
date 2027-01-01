import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Compares an account with a statement of its bank (`LED-010`).
/// [day] is the one it starts with, when it is known.
Future<void> openReconciling(
  BuildContext context,
  String accountId, {
  Day? day,
}) => openPage(context, ReconcileScreen(accountId, day: day), isForm: true);

class ReconcileScreen extends ConsumerStatefulWidget {
  const new(this.accountId, {this.day, super.key});

  final String accountId;
  final Day? day;

  @override
  ConsumerState<ReconcileScreen> createState() => _ReconcileScreenState();
}

class _ReconcileScreenState extends ConsumerState<ReconcileScreen>
    with SavingForm {
  late Day? _day = widget.day;

  /// Null until it is typed.
  TypedAmount? _typed;

  /// What the account was when the balance was typed, until the user says
  /// otherwise. The lines that are ticked after that do not change it.
  bool _isNegative = false;

  /// The transactions the statement does not hold yet.
  final _without = <String>{};

  /// Most statements close with a month.
  Day _dayOf(AccountBalance held, Day today) {
    if (_day case final day?) return day;
    final closing = Day(today.year, today.month, 0);
    final last = held.statement?.day ?? held.account.openingDay;
    return closing >= last ? closing : today;
  }

  Future<void> _pickDay(Day day, Day? last, Day today) async {
    // The clock may have been ahead when the last one was written.
    final first = last == null || last <= day ? last : day;
    final picked = await pickDay(
      context,
      start: day,
      first: first,
      last: today,
    );
    if (picked != null && mounted) touch(() => _day = picked);
  }

  /// Nobody knows it of an account whose first balance was never given.
  bool _owes(Account account, Money computed) => account.isOpeningKnown
      ? computed.isNegative
      : account.type == AccountType.loan;

  Future<void> _typeBalance(
    Currency currency, {
    required bool isNegative,
  }) async {
    final typed = await askAmount(
      context,
      title: context.texts.statementBalance,
      currency: currency,
      start: _typed ?? const TypedAmount(),
    );
    if (typed == null || !mounted) return;
    touch(() {
      if (_typed == null) _isNegative = isNegative;
      _typed = typed;
    });
  }

  Future<void> _confirm(Day day, Money stated) => saveAndClose(() async {
    final gap = await ref
        .read(storeProvider)
        .accounts
        .reconcile(
          widget.accountId,
          day: day,
          stated: stated,
          without: _without,
          change: ref.read(changeProvider)(),
        );
    // Something came in meanwhile: the page shows it, and nothing was written.
    if (!gap.isZero) throw const BalanceMoved();
  });

  /// Nobody can explain the [gap]: it is one entry, and the statement holds it.
  Future<void> _note(
    Day day,
    Money stated,
    Money gap, {
    required String Function(BuildContext) verdict,
  }) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final language = context.language;
    final today = ref.read(todayProvider);
    final checks = ref.read(storeProvider).checks;
    final newChange = ref.read(changeProvider);
    late final Checked checked;
    final isDone = await saveAndClose(
      asks: () async =>
          await ask(
            context,
            title: texts.unexplainedAsk,
            body: (context) => texts.unexplainedBody(
              verdict(context),
              context.dayInside(day, today: today),
            ),
            yes: texts.unexplainedYes,
            no: texts.cancel,
          ) ??
          false,
      () async => checked = await checks.difference(
        widget.accountId,
        day: day,
        stated: stated,
        gap: gap,
        without: _without,
        language: language,
        change: newChange(),
      ),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.unexplainedDone,
      onUndo: () => checks.undo(checked, newChange()),
    );
  }

  Future<void> _setOpening(Money opening) => tryToSave(
    context,
    () => ref
        .read(storeProvider)
        .accounts
        .startFrom(widget.accountId, opening, ref.read(changeProvider)()),
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final held = ref
        .watch(accountsProvider)
        .value
        ?.where((held) => held.account.id == widget.accountId)
        .firstOrNull;
    final day = held == null ? null : _dayOf(held, today);
    final open = day == null
        ? null
        : ref.watch(openLinesProvider((accountId: widget.accountId, day: day)));
    final lines = open?.value;
    if (held == null || day == null || lines == null) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: open?.hasError ?? false ? Message(sentence: texts.notRead) : null,
      );
    }
    bool isOn(Open one) => !one.isWaiting && !_without.contains(one.line.id);
    final asked = ref.watch(askedProvider).on(widget.accountId);
    final toCheck = asked.length;
    // What may be the difference, and would count twice.
    final first = asked.any((one) => one.check.date.day <= day)
        ? texts.unexplainedAsked
        : lines.lines.any((one) => one.isWaiting)
        ? texts.unexplainedWaits
        : lines.lines.any((one) => one.isEstimated && isOn(one))
        ? texts.unexplainedEstimated
        : null;
    final on = [
      for (final one in lines.lines)
        if (isOn(one)) one.line,
    ];
    final computed = on.fold(held.confirmed, (sum, one) => sum + one.amount);
    final typed = _typed?.money(held.account.currency);
    final stated = typed == null ? null : (_isNegative ? -typed : typed);
    final gap = stated == null
        ? null
        : gapBetween(stated: stated, computed: computed);
    final clues = {
      if (gap != null)
        for (final (:clue, :line) in cluesTo(
          gap,
          lines: on,
          later: [for (final one in lines.later) one.line],
        ))
          line.id: clue,
    };
    final suspects = [
      for (final id in clues.keys)
        for (final one in [...lines.lines, ...lines.later])
          if (one.line.id == id) one,
    ];
    final others = [
      for (final one in lines.lines)
        if (!clues.containsKey(one.line.id)) one,
    ];
    Widget row(Open one) => _Line(
      one,
      accountId: widget.accountId,
      clue: clues[one.line.id],
      day: context.dayInside(one.line.day, today: today),
      isOn: one.line.day > day || one.isWaiting ? null : isOn(one),
      onChanged: (isOn) => touch(
        () => isOn ? _without.remove(one.line.id) : _without.add(one.line.id),
      ),
    );
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.reconcileTitle),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverList.list(
                      children: [
                        ListTile(
                          title: Text(texts.statementDay),
                          subtitle: Text(context.day(day, today: today)),
                          trailing: const Icon(Icons.event_outlined),
                          onTap: () => _pickDay(
                            day,
                            held.statement?.day ?? held.account.since,
                            today,
                          ),
                        ),
                        ListTile(
                          title: Text(texts.statementBalance),
                          subtitle: Text(
                            stated == null
                                ? texts.toFillIn
                                : context.money(stated, isTyped: true),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _typeBalance(
                            held.account.currency,
                            isNegative: _owes(held.account, computed),
                          ),
                        ),
                        if (typed != null && !typed.isZero)
                          SwitchListTile(
                            title: Text(texts.statementNegative),
                            value: _isNegative,
                            onChanged: (value) =>
                                touch(() => _isNegative = value),
                          ),
                        if (gap != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                _verdict(context, texts, gap),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ),
                        if (toCheck > 0 && !(gap?.isZero ?? false))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            child: Text(texts.toCheckWithout(toCheck)),
                          ),
                        if (gap != null &&
                            !gap.isZero &&
                            !held.account.isOpeningKnown)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                onPressed: () =>
                                    _setOpening(held.account.opening + gap),
                                child: Text(
                                  texts.openingToAgree(
                                    context.money(held.account.opening + gap),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (gap != null &&
                            !gap.isZero &&
                            held.account.isOpeningKnown)
                          if (first != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                              child: Text(first),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton(
                                  onPressed: isSaving
                                      ? null
                                      : () => _note(
                                          day,
                                          stated!,
                                          gap,
                                          verdict: (context) =>
                                              _verdict(context, texts, gap),
                                        ),
                                  child: Text(texts.unexplainedNote),
                                ),
                              ),
                            ),
                        if (suspects.isNotEmpty) _title(texts.statementClues),
                      ],
                    ),
                    SliverList.list(children: suspects.map(row).toList()),
                    if (others.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _title(texts.statementLines),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                              child: Text(texts.statementLinesHelp),
                            ),
                          ],
                        ),
                      ),
                    SliverList.builder(
                      itemCount: others.length,
                      itemBuilder: (context, index) => row(others[index]),
                    ),
                  ],
                ),
              ),
              SaveBar(
                label: gap == null
                    ? texts.gapStatement
                    : gap.isZero
                    ? texts.reconcileConfirm(on.length)
                    : texts.gapDifference(context.money(gap.abs())),
                onSave: gap == null || !gap.isZero || isSaving
                    ? null
                    : () => _confirm(day, stated!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: FormTitle(text),
  );

  String _verdict(BuildContext context, AppLocalizations texts, Money gap) =>
      gap.isZero
      ? texts.statementAgrees
      : gap.isNegative
      ? texts.statementLess(context.money(-gap))
      : texts.statementMore(context.money(gap));
}

/// One transaction to look for on the statement. A tap on it opens it.
class _Line extends StatelessWidget {
  const new(
    this.open, {
    required this.accountId,
    required this.day,
    required this.isOn,
    required this.onChanged,
    this.clue,
  });

  final Open open;
  final String accountId;
  final String day;
  final Clue? clue;

  /// Null when it cannot be on the statement: it has no box.
  final bool? isOn;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final isOn = this.isOn;
    return EntryTile(
      open.entry,
      accountId: accountId,
      box: isOn == null
          ? null
          : Checkbox(
              value: isOn,
              semanticLabel: texts.isOnStatement,
              onChanged: (value) => onChanged(value!),
            ),
      first: [
        day,
        ?switch (clue) {
          Clue.twice => texts.clueTwice,
          Clue.otherSide => texts.clueOtherSide,
          Clue.dayAfter => texts.clueDayAfter,
          Clue.notYet => texts.clueNotYet,
          null => null,
        },
      ],
    );
  }
}
