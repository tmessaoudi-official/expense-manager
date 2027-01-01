import 'dart:async';

import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/moving/moving_accounts.dart';
import 'package:expense_manager/ui/moving/moving_categories.dart';
import 'package:expense_manager/ui/moving/moving_check.dart';
import 'package:expense_manager/ui/moving/moving_done.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:expense_manager/ui/moving/moving_people.dart';
import 'package:expense_manager/ui/moving/moving_ticks.dart';
import 'package:expense_manager/ui/moving/moving_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Brings in the whole history of another app, once the user looked at what it
/// becomes (`SCR-012`).
class MovingScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<MovingScreen> createState() => _MovingScreenState();
}

class _MovingScreenState extends ConsumerState<MovingScreen> {
  bool _isPicking = false;
  bool _isReading = false;
  Object? _problem;

  @override
  void initState() {
    super.initState();
    // The accounts may have changed since the file was looked at.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        tryToSave(
          context,
          () => ref.read(movingDeskProvider.notifier).renew(context.language),
        ),
      );
    });
  }

  Future<void> _pick() async {
    if (_isPicking) return;
    setState(() {
      _isPicking = true;
      _problem = null;
    });
    try {
      await ref
          .read(movingDeskProvider.notifier)
          .pick(
            context.language,
            onPicked: () {
              if (mounted) setState(() => _isReading = true);
            },
          );
      // The phone, the file and the ledger can each refuse.
      // ignore: avoid_catches_without_on_clauses
    } catch (error) {
      _problem = error;
    }
    if (!mounted) return;
    setState(() {
      _isPicking = false;
      _isReading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final record = ref.watch(movingRecordProvider);
    if (record.value case final record?) return MovingDone(record);
    final owner = ref.watch(ownerProvider);
    final draft = ref.watch(movingDeskProvider);
    final texts = context.texts;
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.movingTitle)),
      body: SafeArea(
        child: switch ((record, owner)) {
          (AsyncValue(hasError: true), _) ||
          (_, AsyncValue(hasError: true)) => Message(sentence: texts.notRead),
          // What was just written is read again.
          (AsyncValue(isLoading: true), _) ||
          (_, AsyncValue(hasValue: false)) => const SizedBox.shrink(),
          (_, AsyncValue(value: null)) => Message(
            sentence: texts.movingNoOwner,
            actions: [
              FilledButton(
                onPressed: () => openAccountForm(context),
                child: Text(texts.accountNew),
              ),
            ],
          ),
          _ => Column(
            children: [
              Expanded(
                child: draft == null ? _intro(context) : _hub(context, draft),
              ),
              if (_isReading)
                WorkProgress(sentence: texts.movingReading)
              else if (draft == null)
                SaveBar(
                  label: texts.movingPick,
                  onSave: _isPicking ? null : () => unawaited(_pick()),
                )
              else
                SaveBar(
                  label: _isEmpty(draft)
                      ? texts.movingNothing
                      : texts.movingCheck,
                  onSave: _isEmpty(draft)
                      ? null
                      : () => openPage(context, const MovingCheck()),
                ),
            ],
          ),
        },
      ),
    );
  }

  static bool _isEmpty(MovingDraft draft) =>
      draft.reading.payments.isEmpty && draft.reading.moves.isEmpty;

  Widget _intro(BuildContext context) {
    final texts = context.texts;
    final hasAnswers =
        ref
            .watch(settingsProvider)
            .value
            ?.containsKey(SettingKey.movingAnswers) ??
        false;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(texts.movingWhat, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
          Text(texts.movingHow),
          if (hasAnswers) ...[
            const SizedBox(height: 12),
            Text(texts.movingKept),
          ],
          if (_problem case final problem?)
            Trouble(context.movingProblem(problem), comesIntoView: true),
        ],
      ),
    );
  }

  Widget _hub(BuildContext context, MovingDraft draft) {
    final texts = context.texts;
    final looks = draft.categories.where((one) => one.isToLookAt).length;
    final fresh = draft.accounts.where((one) => one.here == null).length;
    final days = [
      for (final one in draft.reading.payments) one.day,
      for (final one in draft.reading.moves) one.day,
    ]..sort();
    final choices = draft.choices;
    Widget line(String title, String said, Widget page) => LedgerTile(
      title: title,
      subtitle: said,
      onTap: () => openPage(context, page),
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            draft.file.name,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (days.isNotEmpty)
          MovingNote(
            texts.movingPeriod(
              draft.file.ledger.rows.length,
              context.dayInside(days.first, today: draft.today),
              context.dayInside(days.last, today: draft.today),
            ),
          ),
        MovingNote(texts.movingHubHelp),
        line(
          texts.accountsTitle,
          texts.movingAccountsNew(draft.accounts.length, fresh),
          const MovingAccountsPage(),
        ),
        line(
          texts.categoriesTitle,
          [
            texts.movingCategories(draft.categories.length),
            if (looks > 0) texts.movingLooks(looks),
          ].join(' · '),
          const MovingCategoriesPage(),
        ),
        line(
          texts.movingPeople,
          [
            texts.movingLoans(draft.loans.length),
            if (draft.alike.length + draft.unnamed.length case final open
                when open > 0)
              texts.movingLooks(open),
          ].join(' · '),
          const MovingPeoplePage(),
        ),
        line(
          texts.movingGifts,
          texts.movingChosen(
            draft.gifts
                .where((one) => choices.gifts.contains(one.payment.row.id))
                .length,
            draft.gifts.length,
          ),
          const MovingGiftsPage(),
        ),
        line(
          texts.movingEvents,
          texts.movingChosen(
            draft.events.where((one) => draft.eventOf(one) != null).length,
            draft.events.length,
          ),
          const MovingEventsPage(),
        ),
        line(
          texts.movingDoubles,
          texts.movingChosen(
            draft.doubles
                .where((one) => choices.takenOut.contains(one.payment.row.id))
                .length,
            draft.doubles.length,
          ),
          const MovingDoublesPage(),
        ),
        line(
          texts.movingRepeats,
          texts.movingChosen(
            draft.repeats
                .where((one) => choices.repeats.contains(one.repeat.id))
                .length,
            draft.repeats.length,
          ),
          const MovingRepeatsPage(),
        ),
        line(texts.movingHabits, switch (choices.habitsSince) {
          final since? => texts.movingHabitsSince(
            context.dayInside(since, today: draft.today),
          ),
          null => texts.movingHabitsAll,
        }, const MovingHabitsPage()),
        line(
          texts.movingLeftOut,
          texts.movingLines(draft.reading.leftOut.length),
          const MovingLeftOutPage(),
        ),
        MovingAction(
          texts.movingPickOther,
          onPressed: _isPicking ? null : () => unawaited(_pick()),
        ),
        if (_problem case final problem?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Trouble(context.movingProblem(problem), comesIntoView: true),
          ),
      ],
    );
  }
}
