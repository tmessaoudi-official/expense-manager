import 'dart:async';

import 'package:engines/engines.dart';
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

/// Brings in the history of another app, or only what each account holds now,
/// once the user looked at what it becomes (`SCR-012`).
class MovingScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<MovingScreen> createState() => _MovingScreenState();
}

/// What the page shows once the file is read.
enum _Step { doors, lists, rest }

class _MovingScreenState extends ConsumerState<MovingScreen> {
  bool _isPicking = false;
  bool _isReading = false;
  Object? _problem;

  /// The user looks at the two ways in again.
  bool _isAtDoors = false;

  /// The lists are as they should be, and the rest is looked at.
  bool _isAtRest = false;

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
      _isAtRest = false;
    });
  }

  void _choose(MovingDraft draft, MovingDoor door) {
    setState(() {
      _isAtDoors = false;
      _isAtRest = false;
    });
    unawaited(
      tryToSave(
        context,
        () =>
            ref.read(movingDeskProvider.notifier).change(draft.withDoor(door)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final record = ref.watch(movingRecordProvider);
    if (record.value case final record?) return MovingDone(record);
    final owner = ref.watch(ownerProvider);
    final draft = ref.watch(movingDeskProvider);
    final texts = context.texts;
    final isAtDoors =
        draft != null && (_isAtDoors || draft.choices.door == null);
    final isAtRest = draft != null && !draft.isClean && _isAtRest;
    final canLeave = draft == null || !(_isAtDoors || isAtRest);
    return PopScope(
      canPop: canLeave,
      // The way back goes to what was there before.
      onPopInvokedWithResult: (isGone, _) {
        if (isGone) return;
        setState(() {
          if (!_isAtDoors) _isAtRest = false;
          _isAtDoors = false;
        });
      },
      child: Scaffold(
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
                  child: draft == null
                      ? _intro(context)
                      : isAtDoors
                      ? _doors(context, draft)
                      : _hub(context, draft, isAtRest: isAtRest),
                ),
                if (_isReading)
                  WorkProgress(sentence: texts.movingReading)
                else if (draft == null)
                  SaveBar(
                    label: texts.movingPick,
                    onSave: _isPicking ? null : () => unawaited(_pick()),
                  )
                else if (!isAtDoors)
                  _onward(context, draft, isAtRest: isAtRest),
              ],
            ),
          },
        ),
      ),
    );
  }

  Widget _onward(
    BuildContext context,
    MovingDraft draft, {
    required bool isAtRest,
  }) {
    final texts = context.texts;
    if (_isEmpty(draft)) {
      return SaveBar(label: texts.movingNothing, onSave: null);
    }
    if (draft.isClean || isAtRest) {
      final isUnsaid = draft.unsaid.isNotEmpty;
      return SaveBar(
        label: isUnsaid ? texts.movingOwedFirst : texts.movingCheck,
        onSave: isUnsaid ? null : () => openPage(context, const MovingCheck()),
      );
    }
    return SaveBar(
      label: texts.next,
      onSave: () => setState(() => _isAtRest = true),
    );
  }

  static bool _isEmpty(MovingDraft draft) => draft.isClean
      ? draft.accounts.isEmpty
      : draft.reading.payments.isEmpty && draft.reading.moves.isEmpty;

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

  Widget _doors(BuildContext context, MovingDraft draft) {
    final texts = context.texts;
    Widget door(MovingDoor way, String name, List<String> said) => Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _choose(draft, way),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleMedium),
                    for (final one in said) ...[
                      const SizedBox(height: 8),
                      Text(one),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (draft.choices.door == way)
                const Icon(Icons.check)
              else
                const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
    return ListView(
      key: const PageStorageKey(_Step.doors),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        ..._file(context, draft),
        MovingHeading(texts.movingDoorAsk),
        door(.clean, texts.movingClean, [
          texts.movingCleanHas,
          texts.movingCleanLacks,
        ]),
        door(.history, texts.movingWhole, [
          texts.movingWholeHas,
          texts.movingWholeLacks,
        ]),
        MovingNote(texts.movingDoorLater),
        ..._other(context),
      ],
    );
  }

  /// What the file is.
  List<Widget> _file(BuildContext context, MovingDraft draft) {
    final days = [
      for (final one in draft.reading.payments) one.day,
      for (final one in draft.reading.moves) one.day,
    ]..sort();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text(
          draft.file.name,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      if (days.isNotEmpty)
        MovingNote(
          context.texts.movingPeriod(
            draft.file.ledger.rows.length,
            context.dayInside(days.first, today: draft.today),
            context.dayInside(days.last, today: draft.today),
          ),
        ),
    ];
  }

  /// The way to another file.
  List<Widget> _other(BuildContext context) => [
    MovingAction(
      context.texts.movingPickOther,
      onPressed: _isPicking ? null : () => unawaited(_pick()),
    ),
    if (_problem case final problem?)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Trouble(context.movingProblem(problem), comesIntoView: true),
      ),
  ];

  Widget _hub(
    BuildContext context,
    MovingDraft draft, {
    required bool isAtRest,
  }) {
    final texts = context.texts;
    return ListView(
      // Each step begins at its top.
      key: PageStorageKey(isAtRest ? _Step.rest : _Step.lists),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (!isAtRest) ..._file(context, draft),
        LedgerTile(
          leading: const Icon(Icons.alt_route),
          title: draft.isClean ? texts.movingClean : texts.movingWhole,
          subtitle: texts.movingDoorChange,
          onTap: () => setState(() => _isAtDoors = true),
        ),
        if (!draft.isClean)
          MovingHeading(
            isAtRest ? texts.movingStepRest : texts.movingStepLists,
          ),
        MovingNote(texts.movingHubHelp),
        if (isAtRest)
          ..._rest(context, draft)
        else ...[
          ..._lists(context, draft),
          ..._other(context),
        ],
      ],
    );
  }

  static Widget _line(
    BuildContext context,
    String title,
    List<String> said,
    Widget page,
  ) => LedgerTile(
    title: title,
    subtitle: said.join(' · '),
    onTap: () => openPage(context, page),
  );

  List<Widget> _lists(BuildContext context, MovingDraft draft) {
    final texts = context.texts;
    final looks = draft.categories
        .where((one) => one.isToLookAt && one.target is! ToStart)
        .length;
    final fresh = draft.accounts.where((one) => one.here == null).length;
    final open =
        draft.alike.length + draft.unnamed.length + draft.unsaid.length;
    return [
      _line(context, texts.accountsTitle, [
        texts.movingAccountsNew(draft.accounts.length, fresh),
      ], const MovingAccountsPage()),
      if (!draft.isClean)
        _line(context, texts.categoriesTitle, [
          texts.movingCategories(draft.categories.length),
          if (looks > 0) texts.movingLooks(looks),
        ], const MovingCategoriesPage()),
      _line(context, texts.movingPeople, [
        if (draft.isClean)
          texts.movingOwedCount(draft.people.where((one) => one.isOwed).length)
        else
          texts.movingLoans(draft.lent),
        if (open > 0) texts.movingLooks(open),
      ], const MovingPeoplePage()),
      if (draft.isClean) ...[
        // One that is ticked takes a loan away.
        if (draft.gifts.isNotEmpty) _gifts(context, draft),
        _repeats(context, draft),
      ],
    ];
  }

  static Widget _repeats(BuildContext context, MovingDraft draft) =>
      _line(context, context.texts.movingRepeats, [
        context.texts.movingChosen(
          draft.repeats
              .where((one) => draft.choices.repeats.contains(one.repeat.id))
              .length,
          draft.repeats.length,
        ),
      ], const MovingRepeatsPage());

  static Widget _gifts(BuildContext context, MovingDraft draft) =>
      _line(context, context.texts.movingGifts, [
        context.texts.movingChosen(
          draft.gifts
              .where((one) => draft.choices.gifts.contains(one.payment.row.id))
              .length,
          draft.gifts.length,
        ),
      ], const MovingGiftsPage());

  List<Widget> _rest(BuildContext context, MovingDraft draft) {
    final texts = context.texts;
    final choices = draft.choices;
    return [
      _line(context, texts.movingHabits, [
        if (choices.learnsNothing)
          texts.movingHabitsNone
        else
          switch (choices.habitsSince) {
            final since? => texts.movingHabitsSince(
              context.dayInside(since, today: draft.today),
            ),
            null => texts.movingHabitsAll,
          },
      ], const MovingHabitsPage()),
      _gifts(context, draft),
      _line(context, texts.movingEvents, [
        texts.movingChosen(
          draft.events.where((one) => one.isOn).length,
          draft.events.length,
        ),
      ], const MovingEventsPage()),
      _line(context, texts.movingDoubles, [
        texts.movingChosen(
          draft.doubles
              .where((one) => choices.takenOut.contains(one.payment.row.id))
              .length,
          draft.doubles.length,
        ),
      ], const MovingDoublesPage()),
      _repeats(context, draft),
      _line(context, texts.movingLeftOut, [
        texts.movingLines(draft.reading.leftOut.length),
      ], const MovingLeftOutPage()),
    ];
  }
}
