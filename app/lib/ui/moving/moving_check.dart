import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/backup/backup_screen.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/entry/entry_list.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_accounts.dart';
import 'package:expense_manager/ui/moving/moving_balance.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:expense_manager/ui/moving/moving_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// The last look before the history of the other app is written, or what each
/// account holds: what it comes to, who owes what, and which entries of this
/// app go.
class MovingCheck extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<MovingCheck> createState() => _MovingCheckState();
}

class _MovingCheckState extends ConsumerState<MovingCheck> {
  MovingHere? _here;

  /// The ledger could not be read.
  bool _isUnread = false;
  bool _isWorking = false;
  ({int done, int all})? _progress;
  Object? _problem;

  /// The ledger changed since the user looked at this page.
  bool _isMoved = false;

  /// What is not looked at yet waits for the language of the page.
  bool _isNew = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isNew) return;
    _isNew = false;
    unawaited(_look());
  }

  Future<void> _look() async {
    final draft = ref.read(movingDeskProvider);
    if (draft == null) return;
    ref.invalidate(movingBackedUpProvider);
    MovingHere? here;
    try {
      here = await ref
          .read(storeProvider)
          .moving
          .preview(
            draft.toWrite(),
            today: ref.read(todayProvider),
            somebody: context.texts.movingSomebody,
          );
      // Every failure of the storage ends the same way for the user.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _here = here;
      _isUnread = here == null;
    });
  }

  Future<void> _import(MovingDraft draft, MovingHere here) async {
    final texts = context.texts;
    final isAgreed = await confirm(
      context,
      title: draft.isClean ? texts.movingAskClean : texts.movingAsk,
      body:
          (draft.isClean
                  ? [
                      texts.movingAskCleanBody(draft.accounts.length),
                      texts.movingCleanStays,
                    ]
                  : [
                      texts.movingAskBody(
                        draft.plan.payments.length + draft.plan.moves.length,
                      ),
                      if (here.entries.isNotEmpty)
                        texts.movingHereGoes(here.entries.length),
                      if (here.unsaid.isNotEmpty) texts.movingUnsaid,
                    ])
              .join('\n\n'),
      action: draft.isClean ? texts.movingDoClean : texts.movingDo,
    );
    if (!isAgreed || !mounted || _isWorking) return;
    if (!await isKnown(context, ref) || !mounted) return;
    final language = context.language;
    final close = closing(context);
    final app = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _isWorking = true;
      _progress = null;
      _problem = null;
      _isMoved = false;
    });
    try {
      await ref
          .read(storeProvider)
          .moving
          .save(
            draft.toWrite(),
            ref.read(changeProvider)(),
            stamp: here.stamp,
            words: MovingWords(
              language: language,
              somebody: texts.movingSomebody,
              countryOf: (currency) => Place.ofCurrency(currency).code,
            ),
            onProgress: (done, all) {
              if (mounted) setState(() => _progress = (done: done, all: all));
            },
          );
      app
        ..invalidate(movingRecordProvider)
        // It was written, whatever becomes of the answers.
        ..read(movingDeskProvider.notifier).finish().ignore();
      // Other days are missing now, and other currencies perhaps.
      app.read(rateRefresherProvider).refresh().ignore();
      close();
      return;
      // What was not written is told, whatever stopped it.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      _problem = error is LedgerMoved ? await _again(app, language) : error;
      _isMoved = _problem == null;
    }
    if (mounted) setState(() => _isWorking = false);
  }

  /// Something changed here meanwhile: it is looked at anew. Gives what stopped
  /// that, and the page can be left all the same.
  Future<Object?> _again(ProviderContainer app, String language) async {
    try {
      await app.read(movingDeskProvider.notifier).renew(language);
      await _look();
      return null;
      // What went wrong is told, whatever it is.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      return error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final draft = ref.watch(movingDeskProvider);
    // An entry that was opened from here may have changed.
    ref.listen(accountsProvider, (_, _) {
      if (!_isWorking) unawaited(_look());
    });
    final here = _here;
    final isReady = draft != null && here != null;
    final needsBackup =
        here != null &&
        (here.entries.isNotEmpty || here.unsaid.isNotEmpty) &&
        !(ref.watch(movingBackedUpProvider).value ?? false);
    return PopScope(
      canPop: !_isWorking,
      child: Scaffold(
        appBar: AppBar(
          // A way back that does nothing would only puzzle.
          automaticallyImplyLeading: !_isWorking,
          title: PageTitle(
            draft?.isClean ?? false
                ? texts.movingCheckClean
                : texts.movingCheckTitle,
          ),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: draft == null || here == null
                    ? (_isUnread
                          ? Message(sentence: texts.notRead)
                          : const SizedBox.shrink())
                    : ExcludeFocus(
                        excluding: _isWorking,
                        child: AbsorbPointer(
                          absorbing: _isWorking,
                          child: ListView(
                            padding: const EdgeInsets.only(bottom: 16),
                            children: _parts(context, draft, here, needsBackup),
                          ),
                        ),
                      ),
              ),
              if (_problem case final problem?)
                _Said(context.movingFailure(problem))
              else if (_isMoved)
                _Said(texts.movingCheckAgain),
              if (_isWorking)
                WorkProgress(
                  sentence: switch (_progress) {
                    _ when draft?.isClean ?? false => texts.movingChecking,
                    (:final done, :final all) when done == all =>
                      texts.movingChecking,
                    (:final done, :final all) => texts.movingWorking(done, all),
                    null => texts.movingWorking(
                      0,
                      draft?.plan.payments.length ?? 0,
                    ),
                  },
                  done: switch (_progress) {
                    (:final done, :final all) when done < all => done / all,
                    _ => null,
                  },
                )
              else if (isReady)
                SaveBar(
                  label: needsBackup
                      ? texts.movingBackupFirst
                      : draft.isClean
                      ? texts.movingDoClean
                      : texts.movingDo,
                  onSave: needsBackup
                      ? null
                      : () => unawaited(_import(draft, here)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _parts(
    BuildContext context,
    MovingDraft draft,
    MovingHere here,
    bool needsBackup,
  ) {
    final texts = context.texts;
    return [
      if (needsBackup) ...[
        MovingHeading(texts.movingBackupFirst),
        MovingNote(texts.movingBackupWhy),
        MovingAction(
          texts.backupTitle,
          onPressed: () => openPage(context, const BackupScreen()),
        ),
      ],
      ..._balances(context, draft, here),
      ..._owed(context, here),
      if (draft.isClean)
        MovingNote(texts.movingCleanStays)
      else
        ..._gone(context, here),
    ];
  }

  List<Widget> _balances(
    BuildContext context,
    MovingDraft draft,
    MovingHere here,
  ) {
    final texts = context.texts;
    final plan = draft.plan.withLater(here.later);
    final now = {
      for (final one
          in ref.watch(accountsProvider).value ?? const <AccountBalance>[])
        one.account.id: one.balance,
    };
    final touched = {
      for (final (:entry, found: _, losses: _) in here.entries)
        ...switch (entry) {
          Payment(:final accountId, :final cover) => [
            accountId,
            ?cover?.accountId,
          ],
          Transfer(:final fromId, :final toId) => [fromId, toId],
        },
    };
    List<String> said(FormerAccountUse one, Money balance) {
      final id = one.account.id;
      final had = now[one.here?.id];
      return [
        if (plan.isClean)
          if (one.here == null)
            texts.movingStartsToday
          else if (had == balance)
            texts.movingHereSame
          else if (had != null)
            texts.movingHereNow(context.money(had)),
        if (plan.corrections[id] case final added?)
          texts.movingCounted(context.money(added)),
        if (!plan.isClean)
          if (plan.openings[id] case final start? when !start.isZero)
            texts.movingStartOf(context.money(start)),
        if (here.later[id] case final later? when !later.isZero)
          texts.movingWithLater,
        if (here.waiting.contains(one.here?.id)) texts.movingNoRateYet,
      ];
    }

    return [
      MovingHeading(texts.movingBalances),
      MovingNote(texts.movingBalancesHelp),
      for (final one in draft.accounts)
        if (plan.balances[one.account.id] case final balance?)
          LedgerTile(
            leading: FormerAccountBadge(one),
            title: one.here?.title ?? one.name,
            subtitle: switch (said(one, balance)) {
              [] => null,
              final all => all.join(' · '),
            },
            money: balance,
            onTap: () => openRealBalance(context, one, now: balance),
          ),
      // Each of the others: money that nobody looks at would be counted beside
      // that of the file.
      for (final one in draft.ground.accounts)
        if (here.others[one.id] case final balance?
            when touched.contains(one.id) || !balance.isZero)
          LedgerTile(
            leading: LookBadge(
              icon: accountIcon(one.type),
              colour: LookColour.blue,
            ),
            title: one.title,
            subtitle: [
              if (touched.contains(one.id))
                texts.movingNotInFile
              else
                texts.movingNotInFileSame,
              if (touched.contains(one.id) && balance != one.opening)
                texts.movingWithLater,
              if (here.waiting.contains(one.id)) texts.movingNoRateYet,
            ].join(' · '),
            money: balance,
            onTap: null,
          ),
    ];
  }

  /// Who owes what once it is written, with what stays of here.
  List<Widget> _owed(BuildContext context, MovingHere here) => [
    MovingHeading(context.texts.movingOwedAfter),
    if (here.owed.isEmpty) MovingNote(context.texts.movingOwedNone),
    ..._sums(context, here.owed),
  ];

  List<Widget> _sums(BuildContext context, List<PersonOwes> some) => [
    for (final (:name, :sum) in some)
      LedgerTile(title: name, subtitle: context.owedSaid(sum), onTap: null),
  ];

  List<Widget> _gone(BuildContext context, MovingHere here) {
    final texts = context.texts;
    final entries = here.entries;
    return [
      MovingHeading(texts.movingHere),
      MovingNote(
        entries.isNotEmpty
            ? texts.movingHereGoes(entries.length)
            : here.staying.isEmpty && here.unsaid.isEmpty
            ? texts.movingHereNone
            : texts.movingHereKeeps,
      ),
      if (here.staying.isNotEmpty)
        MovingNote(texts.movingStays(here.staying.length)),
      if (here.unsaid.isNotEmpty) MovingNote(texts.movingUnsaid),
      ..._sums(context, here.unsaid),
      for (final found in const [
        HereFound.never,
        HereFound.several,
        HereFound.removed,
        HereFound.once,
      ])
        if ([
              for (final one in entries)
                if (one.found == found) one,
            ]
            case final held when held.isNotEmpty) ...[
          MovingNote(switch (found) {
            .once => texts.movingHereOnce,
            .several => texts.movingHereSeveral,
            .removed => texts.movingHereRemoved,
            .never => texts.movingHereNever,
          }),
          for (final (:entry, found: _, :losses) in held)
            EntryTile(
              entry,
              first: [
                if (losses.isNotEmpty)
                  texts.movingLoses(losses.map(context.lossName).join(', ')),
              ],
            ),
        ],
    ];
  }
}

/// What stopped the import, above its button.
class _Said extends StatelessWidget {
  const new(this.sentence);

  final String sentence;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Trouble(sentence),
  );
}
