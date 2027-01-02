import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/entry_memory.dart';
import 'package:expense_manager/ledger/events.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/loans.dart';
import 'package:expense_manager/ledger/moved.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/ledger/shares.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_review.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/accounts/last_day.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/budget/limit_said.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/entry/always.dart';
import 'package:expense_manager/ui/entry/counted.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/parts_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/entry/repayment.dart';
import 'package:expense_manager/ui/entry/shares_tile.dart';
import 'package:expense_manager/ui/entry/which_card.dart';
import 'package:expense_manager/ui/entry/why.dart';
import 'package:expense_manager/ui/events/event_picker.dart';
import 'package:expense_manager/ui/events/event_words.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/hijri.dart';
import 'package:expense_manager/ui/insights/usual_said.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/loans/loan_words.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/conversions_screen.dart';
import 'package:expense_manager/ui/rates/rate_field.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:expense_manager/ui/receipts/add_receipt.dart';
import 'package:expense_manager/ui/receipts/entry_receipt.dart';
import 'package:expense_manager/ui/receipts/receipt_parts.dart';
import 'package:expense_manager/ui/receipts/receipt_screen.dart';
import 'package:expense_manager/ui/series/series_form.dart';
import 'package:expense_manager/ui/series/series_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Where what a discount gave goes.
const _otherIncome = 'income.other_income'; // not shown: a key

/// What a bank takes for itself is no purchase.
const _bankFees = 'money.bank_fees'; // not shown: a key

/// Opens the form on a new entry, with the keypad up (`SCR-003`, `SCR-004`).
/// On a [day], when it is for another one than today.
Future<void> addEntry(BuildContext context, {Day? day}) =>
    openPage(context, EntryScreen(day: day), isForm: true);

/// The same for an expense of that [day] and no other: what was being typed
/// comes back on it.
Future<void> addEntryOn(BuildContext context, Day day) =>
    openPage(context, EntryScreen(day: day, isOnDay: true), isForm: true);

/// Opens an entry that exists (`SCR-007`).
Future<void> openEntry(BuildContext context, Entry entry) =>
    _open(context, EntryForm.of(entry));

Future<void> _open(BuildContext context, EntryForm? form) =>
    openPage(context, EntryScreen(form: form), isForm: true);

class EntryScreen extends ConsumerStatefulWidget {
  const new({
    this.form,
    this.day,
    this.isOnDay = false,
    this.after,
    this.settles,
    this.receipt,
    super.key,
  });

  /// Null for a new entry: it starts from the draft when there is one.
  final EntryForm? form;

  /// What is written with the entry, in the same write.
  final Future<void> Function(Store store, String id, Change change)? after;

  /// What a new entry pays a date of.
  final Followed? settles;

  /// The receipt that [form] was read of. It goes with the entry.
  final ReceiptAtHand? receipt;

  /// The day a new entry starts with. A draft keeps its own, unless the entry
  /// [isOnDay].
  final Day? day;
  final bool isOnDay;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> with SavingForm {
  EntryForm? _form;
  bool _isDraft = false;

  /// The day a draft was brought to, from its own.
  Day? _broughtTo;
  bool _showsMore = false;

  /// The user typed the amount: no other reading of the receipt replaces it.
  bool _isAmountTyped = false;

  /// The receipt is being read again, for another account or currency.
  bool _isReading = false;
  final _payee = TextEditingController();
  final _note = TextEditingController();
  final _method = TextEditingController();
  final _payeeFocus = FocusNode();
  final _noteFocus = FocusNode();
  final _methodFocus = FocusNode();
  final GlobalKey _amountKey = GlobalKey();
  final GlobalKey _offerKey = GlobalKey();
  final GlobalKey _sharesKey = GlobalKey();
  final GlobalKey _payeeKey = GlobalKey();
  GlobalKey? _followed;

  /// The accounts that could pay when it was last known, so that the button
  /// does not blink while they are read again.
  List<CanPay> _canPay = const [];

  /// What the user says of the receipt. Null without one.
  late ReceiptReview? _review = switch (widget.receipt) {
    final hand? => ReceiptReview.of(hand),
    null => null,
  };

  /// The keys are of no use while the receipt gave the amount.
  late bool _showsKeys = widget.receipt == null || widget.form!.amount.isEmpty;

  /// Long enough not to ask at each letter of a name.
  static const _pause = Duration(milliseconds: 250);
  Timer? _later;

  /// The last question about the category, while its answer is of use.
  Future<Categorised?>? _question;

  /// Why the entry cannot become a loan, once the user asked for one.
  Set<LoanBar> _bars = const {};

  /// What the words of the payee point to without being sure.
  List<String> _offered = const [];

  bool get _isNew => widget.form?.saved == null;

  /// A copy of another entry leaves the draft alone.
  bool get _hasDraft => widget.form == null;

  @override
  void initState() {
    super.initState();
    _payeeFocus.addListener(_focusChanged);
    _noteFocus.addListener(_focusChanged);
    _methodFocus.addListener(_focusChanged);
    if (widget.form case final form?) {
      _start(form);
      // Nobody types the name of the shop: what it says is asked now.
      if (widget.receipt != null && _isNew) {
        unawaited(_askFirst());
      }
    } else {
      unawaited(_startNew());
    }
  }

  @override
  void dispose() {
    _unask();
    _payee.dispose();
    _note.dispose();
    _method.dispose();
    _payeeFocus.dispose();
    _noteFocus.dispose();
    _methodFocus.dispose();
    super.dispose();
  }

  void _focusChanged() => setState(() {});

  void _start(EntryForm form) {
    _form = form;
    _payee.text = form.payee;
    _note.text = form.note;
    _method.text = form.method;
    _showsMore =
        form.note.isNotEmpty ||
        form.tags.isNotEmpty ||
        form.parts.isNotEmpty ||
        !form.fee.isEmpty ||
        form.isExpectedBack ||
        form.isOccasional ||
        // A new one has it above.
        (form.saved?.id != null && form.event != null) ||
        form.method.isNotEmpty;
    if (form.currency != null) _askRates();
  }

  /// Gets the rate of another currency for the day, when it is not here yet.
  /// Those of the accounts come by themselves.
  void _askRates({Day? of}) {
    final form = _form!;
    ref
        .read(rateRefresherProvider)
        .refresh(also: form.currency, day: of ?? form.day)
        .ignore();
  }

  Future<void> _startNew() async {
    final memory = ref.read(entryMemoryProvider);
    EntryForm? draft;
    var start = const EntryForm(kind: EntryKind.expense);
    try {
      draft = await memory.draft();
      start = await memory.start();
      // Without what it remembers, the form starts empty. When the ledger
      // itself cannot be read, the screen says so.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isDraft = draft != null;
      final day = widget.isOnDay ? widget.day : null;
      // A draft of today has no day, and has not moved to it.
      _broughtTo =
          draft == null || (draft.day ?? ref.read(todayProvider)) == day
          ? null
          : day;
      _start(switch ((draft, widget.day)) {
        // It stays on that day, even when it is saved after midnight.
        (final draft?, _) when day != null => draft.copyWith(
          day: () => day,
          // On its own day, nothing of it changes.
          cover: _broughtTo == null ? () => draft.cover : null,
        ),
        (final draft?, _) => draft,
        (null, final day?) => start.copyWith(day: () => day),
        (null, null) => start,
      });
    });
  }

  /// Once the ledger is read. The user may have been faster.
  Future<void> _askFirst() async {
    try {
      await (
        ref.read(accountsProvider.future),
        ref.read(payeesProvider.future),
        ref.read(categoriesProvider.future),
        ref.read(entriesProvider(recentEntries).future),
      ).wait;
      // The screen says what cannot be read.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      return;
    }
    if (mounted && !isTouched) _askCategory();
  }

  void _change(EntryForm form) {
    touch(() {});
    _show(form);
  }

  /// What the app fills in by itself is not lost when the screen is closed.
  void _show(EntryForm form) {
    setState(() => _form = form);
    // While it is being saved, a draft would come after the entry.
    if (_hasDraft && !isSaving) _keep(form);
  }

  void _keep(EntryForm form) =>
      ref.read(entryMemoryProvider).keep(form).ignore();

  void _startOver() {
    final EntryForm(:accountId, :currency) = _form!;
    ref.read(entryMemoryProvider).forget().ignore();
    _unask();
    setState(() {
      _offered = const [];
      _isDraft = false;
      _start(
        EntryForm(
          kind: EntryKind.expense,
          accountId: accountId,
          currency: currency,
          day: widget.day,
        ),
      );
    });
  }

  /// Fills the usual category of a payee that is known, unless the user picked
  /// one (`CAP-001` acceptance 3).
  void _payeeChanged(String name) {
    _unask();
    // Until there is an answer, what is shown stays: it would come and go at
    // each letter.
    _change(_form!.copyWith(payee: name));
    _askCategory();
  }

  void _askCategory() {
    final form = _form!;
    if (form.kind == EntryKind.transfer ||
        form.kind == EntryKind.loan ||
        form.parts.isNotEmpty ||
        (form.categoryId != null && !form.isGuess)) {
      return;
    }
    final name = form.payee;
    final folded = foldName(name);
    final known = ref
        .read(payeesProvider)
        .value
        ?.where((payee) => foldName(payee.name) == folded)
        .firstOrNull;
    final usual = known == null
        ? null
        : quickCategories(
            recent: (ref.read(entriesProvider(recentEntries)).value ?? [])
                .whereType<Payment>()
                .where(
                  (entry) =>
                      entry.payee != null && foldName(entry.payee!) == folded,
                ),
            among: _categoryIds(),
            payee: name,
            usual: known.usualCategoryId,
            since: ref.read(learnsSinceProvider),
            most: 1,
          ).firstOrNull;
    if (usual != null) {
      _propose(usual);
    } else {
      _later = Timer(_pause, _ask);
    }
  }

  /// Asks what the words of the payee say. Nothing waits for the answer.
  Future<void> _ask() async {
    final question = _question = _suggested(_form!);
    final found = await question;
    if (question != _question) return;
    _question = null;
    _answer(found);
  }

  /// The words are asked now when the typing has not stopped yet. Null when
  /// nothing is left to know.
  Future<Categorised?>? _awaited(EntryForm form) {
    final asks = _later?.isActive ?? false;
    _later?.cancel();
    return asks ? _suggested(form) : _question;
  }

  Future<Categorised?> _suggested(EntryForm form) async {
    try {
      return await _found(form);
    } on StoreFailure {
      // A category is a help: without it the entry is typed all the same.
      return null;
    }
  }

  Future<Categorised?> _found(EntryForm form) async {
    final account = ref
        .read(accountsProvider)
        .value
        ?.where((held) => held.account.id == form.accountId)
        .firstOrNull
        ?.account;
    if (account == null) return null;
    final isIncome = form.kind == EntryKind.income;
    final amount = form.amount.money(form.currencyOn(account));
    final today = ref.read(todayProvider);
    Future<Categorised> ask({String? words}) => ref.read(suggestProvider)(
      RuleSubject(
        amount: isIncome ? amount : -amount,
        accountId: account.id!,
        day: form.day ?? today,
        source: _source,
        payee: form.payee,
        description: words,
      ),
      kind: isIncome ? CategoryKind.income : CategoryKind.expense,
      today: today,
    );
    final found = await ask();
    final items = _review?.items ?? const <ReceiptItem>[];
    if (found.categoryId != null ||
        found.suggested.isNotEmpty ||
        items.isEmpty) {
      return found;
    }
    // A shop that says nothing: what was bought there may (`CAP-007`
    // acceptance 10).
    return await ask(words: [for (final one in items) one.label].join(' '));
  }

  EntrySource get _source =>
      widget.receipt == null ? EntrySource.manual : EntrySource.receipt;

  /// Shows what was [found] for the payee, in the place of the answer before.
  void _answer(Categorised? found) {
    _holdPayee();
    _offered = [
      if (found?.categoryId == null)
        for (final one in found?.suggested ?? const <CategoryChoice>[])
          one.categoryId,
    ];
    _show(_with(_form!, found));
  }

  /// The [form] with what was [found] for its payee.
  EntryForm _with(EntryForm form, Categorised? found) => switch (found) {
    Categorised(categoryId: final id?) => form.copyWith(
      categoryId: () => id,
      isGuess: true,
      proposal: () => found.isToConfirm
          ? Proposal(
              categoryId: id,
              source: found.source,
              confidence: found.confidence,
              words: found.words,
            )
          : null,
    ),
    // What was found for an entry stays until there is something better.
    _ when _isNew && form.isGuess => form.copyWith(
      categoryId: () => null,
      proposal: () => null,
    ),
    _ => form,
  };

  void _propose(String categoryId) {
    _holdPayee();
    _offered = const [];
    _show(
      _form!.copyWith(
        categoryId: () => categoryId,
        isGuess: true,
        proposal: () => null,
      ),
    );
  }

  /// The categories are above the field, and more of them push it down: it
  /// stays where the user is typing.
  void _holdPayee() {
    if (!_payeeFocus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = _payeeKey.currentContext;
      if (field == null) return;
      Scrollable.ensureVisible(
        field,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ).ignore();
    });
  }

  /// The user answered by themselves, or the screen is closed.
  void _unask() {
    _later?.cancel();
    _question = null;
  }

  /// The user picked a category, or took it away.
  void _pick(String? id) {
    _unask();
    _change(_form!.copyWith(categoryId: () => id));
  }

  /// Another kind of entry. One that is saved is asked first what keeps it from
  /// being a loan: said after the save, nobody would know what to change.
  Future<void> _turn(
    EntryKind kind,
    Account account,
    List<Category> categories,
  ) async {
    if (isSaving) return;
    var bars = const <LoanBar>{};
    if (_form!.saved case Payment(:final id?, isLoan: false)
        when kind == EntryKind.loan) {
      try {
        bars = await ref
            .read(storeProvider)
            .loans
            .whyNot(id, ref.read(todayProvider));
      } on StoreFailure {
        // The save meets it too, and says so.
      }
      if (!mounted) return;
    }
    setState(() => _bars = bars);
    if (bars.isNotEmpty) return;
    _unask();
    _offered = const [];
    _change(
      _form!.withKind(
        kind,
        account: account,
        incomeCategories: {
          for (final category in categories)
            if (category.kind == CategoryKind.income) category.id!,
        },
      ),
    );
    // The name says something else of money that comes in.
    if (_form!.payee.isNotEmpty) _payeeChanged(_form!.payee);
  }

  Set<String> _categoryIds() => {
    for (final category in categoriesToPick(
      ref.read(categoriesProvider).value ?? const [],
    ))
      if (_fits(category)) category.id!,
  };

  bool _fits(Category category) => switch (_form!.kind) {
    EntryKind.income => category.kind == CategoryKind.income,
    _ => category.kind == CategoryKind.expense,
  };

  /// Links the entry as the form shows it (`LED-011`).
  Future<void> _link(
    Store store,
    String id,
    EntryForm form,
    Repayment? repayment,
    Change change,
  ) async {
    // Only what was said: the rest may have changed since it was read.
    switch (repayment) {
      case null:
        return;
      case Repays(:final linked):
        final link = form.link;
        if (link == null) return;
        // One that was ticked and not read yet is looked for now. One that was
        // repaid meanwhile is out of view, and stays as it is.
        final owed = link.id == null
            ? null
            : linked?.owed ??
                  await store.repayments.watchAwaited(link.id!).first;
        await store.repayments.assign(id, owed?.purchase.id, change);
      case RepaidBy(:final linked, :final others):
        for (final (:payment, returned: _, :isLinked) in others) {
          if (isLinked) {
            await store.repayments.assign(payment.id!, null, change);
          }
        }
        for (final (:payment, returned: _, :isLinked) in linked) {
          if (!isLinked) {
            await store.repayments.link(id, payment.id!, change);
          }
        }
    }
  }

  /// Saves what nothing else of the entry depends on: no statement and no count
  /// is asked about.
  Future<void> _saveSaid(
    EntryForm form,
    ({bool mark, bool card, bool event}) said,
  ) async {
    final messenger = undoMessenger(context);
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final id = form.saved!.id!;
    final isSaved = await saveAndClose(
      () => store.together(() async {
        final now = await store.entries.read(id);
        if (now == null || !form.isStill(now)) throw const EntryMoved();
        if (said.mark) {
          await store.entries.mark(id, change(), isToReview: form.isToReview);
        }
        if (said.card) {
          await store.cards.answer(id, change(), isByCard: form.isByCard);
        }
        if (said.event) await store.events.put({id: form.event?.id}, change());
      }),
    );
    if (isSaved) withdrawUndo(messenger, id);
  }

  /// [seen] is the form of the frame that the user saw, with its [shares], and
  /// with what its switch said of the card when there was one.
  Future<void> _save(
    EntryForm seen,
    Map<String, Account> accounts,
    List<FxRate> rates,
    Repayment? repayment,
    Shares? shares,
    bool? Function()? isByCard,
  ) async {
    // A second tap that came before a frame: the first one is at work.
    if (isSaving || _isReading) return;
    var form = _form!;
    // A key that came before a frame: who pays was not seen yet. The next frame
    // says it.
    if (!identical(form, seen) &&
        (shares != null ||
            _review != null ||
            accounts[form.accountId]?.limits != null ||
            isByCard != null ||
            accounts[form.accountId]?.monthlyUse != null ||
            (form.saved is Payment &&
                (form.saved! as Payment).cover != null))) {
      return;
    }
    form = form.copyWith(isByCard: isByCard);
    final awaited = _awaited(form);
    // Before the category is agreed to: a mark says nothing of it.
    final only = form.onlySaid;
    if ((only.mark || only.card || only.event) &&
        awaited == null &&
        _review == null &&
        widget.after == null) {
      return await _saveSaid(form, only);
    }
    if (awaited == null) form = form.agreed();
    final messenger = undoMessenger(context);
    final asker = AlwaysAsker(context, ref);
    final texts = context.texts;
    final (store, change, memory) = (
      ref.read(storeProvider),
      ref.read(changeProvider),
      ref.read(entryMemoryProvider),
    );
    final today = ref.read(todayProvider);
    late final Entry entry;
    Payment? gain;
    SaidLimit? said;
    String Function(BuildContext)? over;
    late final String id;
    String? gainId;
    final (isNew, hasDraft, after) = (_isNew, _hasDraft, widget.after);
    var evenReconciled = false;
    var explained = <ExplainedCount>[];
    final (desk, review) = (ref.read(receiptDeskProvider), _review);
    var keepsPhoto = true;
    String? dropped;
    final isSaved = await saveAndClose(
      asks: () async {
        // Nobody saw what is found now: unless it is what was there, it waits.
        if (awaited != null) {
          final found = await awaited;
          if (!mounted) return false;
          final shown = form.categoryId;
          form = _with(form, found);
          if (form.categoryId == shown) form = form.agreed();
          _answer(found);
        }
        if (shares != null && shares.isStopped) {
          final isAgreed = await agreeBeyond(
            context,
            shares,
            form.day ?? today,
          );
          if (!isAgreed || !mounted) return false;
        }
        entry = _written(form, accounts, shares).toEntry(
          accounts,
          now: ref.read(clockProvider)(),
          today: today,
          rates: rates,
          shares: shares,
          source: _source,
        );
        if (review != null) {
          if (!await _isOther(review.hand, entry as Payment) || !mounted) {
            return false;
          }
          keepsPhoto = review.keepsPhoto ?? await desk.keepsPhotos();
          if (!mounted) return false;
        }
        gain = form.gainEntry(
          accounts,
          today: today,
          note: texts.discountGained,
          categoryId: (ref.read(categoriesProvider).value ?? const <Category>[])
              .where((one) => one.nameKey == _otherIncome)
              .firstOrNull
              ?.id,
        );
        // Before the save: after it, the limits hold the entry already.
        said = _saidOf(
          ref.read(runningLimitsProvider).value,
          entry,
          repayment,
        ).firstOrNull;
        if (said case final one? when one.effect.isOver) {
          final categories = ref.read(categoriesProvider).value ?? const [];
          over = (context) => context.limitSaid(one, categories, today: today);
        }
        if (!isNew) {
          final agreed = await agreeToChange(context, store.entries, [
            entry.id!,
          ]);
          evenReconciled = agreed.evenReconciled;
          if (!agreed.isGiven || !mounted) return false;
        }
        final held = await askIfCounted(
          context,
          store.counts,
          entry,
          today: today,
        );
        explained = held ?? const [];
        return held != null;
      },
      // Together: an app stopped between the two would offer the entry again
      // as a draft, and it would be saved twice.
      () => store.together(() async {
        if (form.saved?.id case final id?) {
          final now = await store.entries.read(id);
          if (now == null || !form.isStill(now)) throw const EntryMoved();
        }
        final ids = await store.entries.save(
          [entry, ?gain],
          change(),
          evenReconciled: evenReconciled,
        );
        id = ids.first;
        gainId = ids.elementAtOrNull(1);
        await _link(store, id, form, repayment, change());
        for (final count in explained) {
          await store.counts.explain(count, change(), by: id);
        }
        await after?.call(store, id, change());
        if (review != null) {
          dropped = await store.receipts.attach(
            review.hand.id,
            id,
            change(),
            keepsPhoto: keepsPhoto,
            day: entry.day,
            accounts: review.namesFor(
              entry as Payment,
              review.waysOf(form, accounts),
            ),
            moved: review.hasLines(form, _typedIn(accounts))
                ? review.moved
                : const {},
          );
        }
        if (!hasDraft) return;
        try {
          await memory.forget();
          // The entry is there. That the form remembers wrongly is no reason to
          // say it is not.
          // ignore: avoid_catches_without_on_clauses
        } catch (_) {}
      }),
    );
    if (!isSaved) {
      if (_hasDraft && mounted) _keep(_form!);
      return;
    }
    // A file that stays behind is taken away at the next start.
    if (dropped != null) desk.drop(dropped).ignore();
    if (!isNew) {
      // By the name it was offered under: a transfer that is turned round takes
      // that of its other row.
      withdrawUndo(messenger, form.saved!.id!);
    } else {
      memory.rememberUse(_written(form, accounts, shares)).ignore();
    }
    final picked = form.pickedNow;
    await asker.after(
      isNew
          ? (
              done: (context) =>
                  [texts.entrySaved, ?over?.call(context)].join(' · '),
              undo: () => store.together(() async {
                await store.entries.delete(
                  id,
                  change(),
                  // The statement that held it gets its difference back.
                  evenReconciled: explained.any((one) => one.isStatement),
                );
                if (gainId case final id?) {
                  await store.entries.delete(id, change());
                }
                for (final count in explained) {
                  await store.counts.unexplain(count, change());
                }
                if (review != null) {
                  await store.receipts.release(review.hand.id, change());
                }
              }),
            )
          : _ofLoan(
              store,
              change,
              form.saved!,
              entry,
              evenReconciled: evenReconciled,
            ),
      crossed: said?.effect.crosses ?? false ? over : null,
      payeeId: picked == null ? null : await _payeeNamed(store, form.payee),
      categoryId: picked ?? '',
      entryId: id,
    );
  }

  /// What became a loan, or is one no more, lost what the other has: it can be
  /// taken back (`LED-020` acceptance 5).
  static Gesture _ofLoan(
    Store store,
    Change Function() change,
    Entry before,
    Entry now, {
    required bool evenReconciled,
  }) {
    bool isLoan(Entry entry) => entry is Payment && entry.isLoan;
    if (isLoan(before) == isLoan(now)) return (done: null, undo: null);
    return (
      done: (context) =>
          isLoan(now) ? context.texts.loanMade : context.texts.loanUnmade,
      undo: () => before is Payment && before.isLoan
          ? store.loans.restore(
              before,
              change(),
              evenReconciled: evenReconciled,
            )
          : store.entries.save(
              [before],
              change(),
              evenReconciled: evenReconciled,
            ),
    );
  }

  Currency _typedIn(Map<String, Account> accounts) =>
      _form!.currencyOn(accounts[_form!.accountId]!);

  /// The [form] with what was said of the receipt.
  EntryForm _written(
    EntryForm form,
    Map<String, Account> accounts,
    Shares? shares,
  ) => _review?.written(form, _typedIn(accounts), shares) ?? form;

  /// Asks again whether the ledger has the purchase already, when its day or
  /// its total is not the one that was read (`CAP-007` acceptance 6).
  Future<bool> _isOther(ReceiptAtHand hand, Payment entry) async {
    final total = (entry.foreign?.original ?? entry.amount).abs();
    if (!_isNew ||
        !entry.amount.isNegative ||
        (!hand.isReadAgain &&
            hand.draft?.day == entry.day &&
            hand.draft?.total?.abs() == total)) {
      return true;
    }
    final texts = context.texts;
    final already = await ref
        .read(receiptDeskProvider)
        .alreadyPaid(hand, day: entry.day, total: total);
    if (!mounted) return false;
    final today = ref.read(todayProvider);
    for (final PaidAlready(entry: same) in already) {
      final isOther = await ask(
        context,
        title: texts.receiptAlready,
        body: (context) => texts.receiptAlreadySame(
          same.payee ?? same.rawText ?? texts.kindExpense,
          context.money(same.amount),
          context.dayInside(same.day, today: today),
        ),
        yes: texts.receiptOther,
        no: texts.cancel,
      );
      if (!mounted || !(isOther ?? false)) return false;
    }
    return true;
  }

  /// What [entry] does to the limits that run (`BUD-009`). Nothing is said
  /// while what came back for it cannot be taken off.
  static List<SaidLimit> _saidOf(
    RunningLimits? limits,
    Entry entry,
    Repayment? repayment,
  ) => switch (repayment) {
    _ when limits == null || entry is! Payment => const [],
    RepaidBy(linked: [_, ...], sumToday: null) => const [],
    RepaidBy(:final sumToday, :final taken, :final freed) => limits.after(
      entry,
      repaid: sumToday,
      taken: {for (final one in taken) one.payment.id!},
      freed: [for (final one in freed) one.payment],
    ),
    _ => limits.after(entry),
  };

  static Future<String?> _payeeNamed(Store store, String name) async {
    try {
      final folded = foldName(name);
      return (await store.payees.watch().first)
          .where((payee) => foldName(payee.name) == folded)
          .firstOrNull
          ?.id;
    } on StoreFailure {
      // The entry is saved: nothing more is asked about it.
      return null;
    }
  }

  Future<void> _delete(Entry entry) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (entries, change) = (
      ref.read(storeProvider).entries,
      ref.read(changeProvider),
    );
    final owed = owedWithout(ref, entry);
    var evenReconciled = false;
    final isDeleted = await saveAndClose(
      () => entries.delete(entry.id!, change(), evenReconciled: evenReconciled),
      asks: () async {
        final agreed = await agreeToChange(context, entries, [entry.id!]);
        evenReconciled = agreed.evenReconciled;
        return agreed.isGiven;
      },
    );
    if (isDeleted) {
      offerUndoOfDelete(
        messenger,
        texts,
        entries,
        change,
        entry,
        owed: await owed,
      );
    }
  }

  /// Two entries again of the transfer [id] that was made of two (`LED-005`
  /// acceptance 4). What was typed here would go with it.
  Future<void> _part(String id) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (transfers, change) = (
      ref.read(storeProvider).transfers,
      ref.read(changeProvider),
    );
    if (!await mayLeave() || !mounted) return;
    final entries = ref.read(storeProvider).entries;
    Parted? parted;
    var evenReconciled = false;
    await saveAndClose(
      () async => parted = await transfers.part(
        id,
        change(),
        evenReconciled: evenReconciled,
      ),
      asks: () async {
        final agreed = await agreeToChange(context, entries, [id]);
        evenReconciled = agreed.evenReconciled;
        return agreed.isGiven;
      },
    );
    if (parted case final parted?) {
      offerUndo(
        messenger,
        texts,
        done: (_) => texts.transferParted,
        onUndo: () async {
          if (!await transfers.joinAgain(parted, change())) {
            throw const UndoTooLate();
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final form = _form;
    final (heldAccounts, heldCategories) = (
      ref.watch(accountsProvider),
      ref.watch(categoriesProvider),
    );
    final (all, categories) = (heldAccounts.value, heldCategories.value);
    // Kept open for what the form offers.
    ref
      ..watch(entriesProvider(recentEntries))
      ..watch(payeesProvider)
      ..watch(tagNamesProvider);
    // From the start, and not only while the amounts add up: the line follows
    // each key, and a save knows what it crosses.
    final limits = ref.watch(runningLimitsProvider).value;
    // None is proposed once they cannot be read.
    final heldEvents = ref.watch(eventsProvider);
    if (form == null ||
        all == null ||
        categories == null ||
        (heldEvents.isLoading && !heldEvents.hasValue)) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: heldAccounts.hasError || heldCategories.hasError
            ? Message(sentence: texts.notRead)
            : null,
      );
    }
    // An archived account cannot be picked, except where it already is.
    final accounts = {
      for (final AccountBalance(:account) in all)
        if (!account.isArchived ||
            (!_isNew &&
                (account.id == form.accountId ||
                    account.id == form.toAccountId)))
          account.id!: account,
    };
    if (accounts.isEmpty) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: Message(
          sentence: texts.needsAccount,
          actions: [
            FilledButton(
              onPressed: () => openAccountForm(context),
              child: Text(texts.homeEmptyAction),
            ),
          ],
        ),
      );
    }
    var current = form.withOnly({
      for (final category in categories) category.id!,
    });
    // Another account is another amount: only an empty form is given one.
    final known = {for (final held in all) held.account.id!: held.account};
    if (!accounts.containsKey(form.accountId) &&
        (form.isEmpty || !known.containsKey(form.accountId))) {
      current = current.withAccount(accounts.values.first);
    }
    final today = ref.watch(todayProvider);
    final events = heldEvents.value;
    if (events != null) {
      current = withEventOf(
        current,
        events: events,
        proposed: _proposedEvent(current, events, current.day ?? today),
      );
    }
    _form = current;
    final account = known[current.accountId]!;
    // The keyboard can close and leave the field as it was.
    final isTyping =
        (_payeeFocus.hasFocus ||
            _noteFocus.hasFocus ||
            _methodFocus.hasFocus) &&
        MediaQuery.viewInsetsOf(context).bottom > 0;
    final day = current.day ?? today;
    final to = known[current.toAccountId];
    final isExchange =
        current.kind == EntryKind.transfer &&
        to != null &&
        to.currency.code != account.currency.code;
    final isForeign = current.isForeignOn(account);
    // Null while they are read: an estimate waits for them.
    final rates = isExchange || isForeign
        ? ref.watch(ratesProvider(day)).known
        : const <FxRate>[];
    final typedIn = current.currencyOn(account);
    final total = _total(current, account, rates, day);
    final repayment = repaymentIn(ref, current, total: total, day: day);
    // Nobody can tell yet whether it is of a series: it waits with its limits.
    final isOfNobody =
        current.saved?.id != null &&
        account.limits != null &&
        isSeriesUnread(ref);
    final review = _review;
    final formerSaid = switch (current.saved) {
      Payment(source: .migration, :final formerCategory, :final rawText)
          when formerCategory != null || rawText != null =>
        [?formerCategory, ?rawText].join(' · '),
      _ => null,
    };
    // What each card paid is printed: no limit has to share it.
    final ways = review?.waysOf(current, known);
    final isJudged =
        ways == null &&
        isLimited(
          current,
          account,
          isOfSeries:
              widget.after != null ||
              isOfNobody ||
              switch (current.saved?.id) {
                final id? => seriesPaidBy(ref, id) != null,
                null => false,
              },
        );
    final onDay = isJudged
        ? ref.watch(
            limitsOnProvider((
              accountId: account.id!,
              day: day,
              but: current.saved?.id,
            )),
          )
        : null;
    // A purchase is not saved before its limits are known. Those that cannot
    // be read stop nothing: the save itself says that the ledger is ill.
    final areLimitsRead =
        (onDay == null || onDay.hasValue || onDay.hasError) &&
        !(isOfNobody && ref.watch(seriesProvider).isLoading);
    final shares = ways != null
        ? ReceiptReview.sharesOf(ways)
        : sharesOf(
            current,
            accounts: known,
            limits: onDay?.value,
            day: day,
            rates: rates ?? const [],
          );
    final above = ways != null
        ? null
        : aboveHeld(
            current,
            accounts: known,
            limits: onDay?.value,
            day: day,
            rates: rates ?? const [],
          );
    // Who pays it, or its rest, and asks for a payment by card each month.
    final payers = [
      shares?.payer ?? account,
      if (shares?.cover != null) ?shares?.other,
    ];
    final asking = current.isForSomeone ? _asking(payers) : null;
    // What was said of the card of one that does not pay any more is not said
    // of another: who pays changes with the amount and the day too.
    final about = current.isByCard == null ? null : _cardSaidOf(current, known);
    final isSaidOfOther =
        about != null &&
        (asking == null
            ? !payers.any((one) => one.id == about)
            : asking.id != about);
    final saidOfCard = isSaidOfOther ? null : current.isByCard;
    final card = asking == null
        ? null
        : _cardOf(
            current,
            asking,
            said: saidOfCard,
            day: day,
            categories: categories,
          );
    final cards = ways != null || !current.isForSomeone || accounts.length < 2
        ? const <CardToPay>[]
        : _cardsFor(current, account, total: total, day: day, today: today);
    // Null when the lines that were moved are worth more than the total.
    final divided = review == null
        ? current
        : review.written(current, typedIn, shares);
    // Lines that were moved divide it: that asks for more.
    final gap =
        current.gap(accounts, rates: rates ?? const [], today: today) ??
        divided?.gap(known, rates: rates ?? const [], today: today);
    final waits = review == null
        ? null
        : _waitsFor(
            review,
            ways,
            shares,
            hasLines: review.hasLines(current, typedIn),
            isDivided: divided != null,
          );
    // A tick, or another amount, changes nothing of what is in view.
    _follow(
      repayment is Repays && !repayment.isEmpty
          ? _offerKey
          : ways != null || (shares == null && above == null)
          ? null
          : _sharesKey,
    );
    final written = gap == null && waits == null && rates != null
        ? divided!.toEntry(
            known,
            now: ref.read(clockProvider)(),
            today: today,
            rates: rates,
            shares: shares,
          )
        : null;
    final said = written == null
        ? const <SaidLimit>[]
        : _saidOf(limits, written, repayment);
    final receipt = review == null
        ? null
        : ReceiptTop(
            review,
            isTotalTyped:
                review.hand.draft?.total?.abs() !=
                    current.amount.money(typedIn) &&
                !current.amount.isEmpty,
            isUnderAmount: _showsKeys,
            hasShop: current.payee.trim().isNotEmpty,
          );
    final fields = ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        if (_isDraft)
          _DraftNotice(
            // The user may have given it another day since.
            broughtTo: _form!.day == _broughtTo ? _broughtTo : null,
            onStartOver: _startOver,
          ),
        if (current.saved?.id case final id?
            when ref.watch(isReconciledProvider(id)).value ?? false)
          Text(context.texts.reconciledNotice),
        if (!_showsKeys) ?receipt,
        if (_isNew || current.kind != EntryKind.transfer)
          _KindChoice(
            kind: current.kind,
            withTransfer: _isNew && review == null && accounts.length > 1,
            // What pays a date of a series, or has a receipt, was spent.
            withLoan: review == null && widget.after == null,
            onChanged: (kind) => _turn(kind, account, categories),
          ),
        if (_bars.isNotEmpty)
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              [for (final bar in _bars) texts.loanBar(bar.name)].join('\n'),
            ),
          ),
        if (current.kind == EntryKind.loan) _direction(context, current),
        const SizedBox(height: 8),
        _amount(context, current, typedIn),
        // What is typed stays in sight, above the keys.
        if (_showsKeys) ?receipt,
        if (isForeign && rates != null)
          _charged(context, current, account, rates, day),
        if (isExchange)
          _arrived(context, current, account, to, rates ?? const [], day),
        if (current.gainOn(account, to) case final gain?)
          _gained(context, current, to!, gain),
        if (ways != null)
          ReceiptWays(
            ways: ways,
            accounts: accounts.values,
            isFixed: review!.hand.pays != null,
            areKept: review.areNamed(ways),
            onChanged: (order, id) => _say(
              review.copyWith(accounts: {...review.accounts, order: id}),
            ),
            onOne: () => _say(review.copyWith(isShared: false)),
          )
        else if (review != null &&
            !review.isShared &&
            review.copyWith(isShared: true).waysOf(current, known) != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.call_split),
              label: Text(texts.receiptSplitWays),
              onPressed: () => _say(review.copyWith(isShared: true)),
            ),
          ),
        if (shares != null && ways == null)
          SharesView(
            amountsKey: _sharesKey,
            shares: shares,
            day: day,
            others: [
              for (final one in accounts.values)
                if (one.covers(account)) one,
            ],
            hasLimits: isJudged,
            onChanged: (cover) => _change(_form!.copyWith(cover: () => cover)),
          ),
        if (above != null) AboveHeldView(above, account, key: _sharesKey),
        LimitSaidView(said),
        UsualSaidView(switch (repayment) {
          RepaidBy(linked: [_, ...]) => null,
          _ => written,
        }),
        if (repayment case final Repays repays)
          RepaysTile(
            key: _offerKey,
            repays: repays,
            isTyped: !current.chargedFrom(account.currency).isKept,
            onChanged: (id) => _change(_form!.copyWith(link: () => (id: id))),
          ),
        if (repayment case final RepaidBy repaid)
          RepaidTile(
            repaid: repaid,
            onChanged: (id, {required isLinked}) {
              _change(
                _form!.copyWith(repaid: {..._form!.repaid, id: isLinked}),
              );
              for (final (:payment, returned: _, isLinked: _)
                  in repaid.others) {
                // Its day may be older than all the rates that are here.
                if (payment.id == id &&
                    payment.amount.currency.code !=
                        (form.saved! as Payment).amount.currency.code) {
                  _askRates(of: payment.day);
                }
              }
            },
          ),
        const SizedBox(height: 8),
        _where(
          context,
          current,
          accounts,
          cards: cards,
          isShared: ways != null,
        ),
        if (_isNew && current.isForSomeone)
          if (current.event case final event?) ...[
            const SizedBox(height: 8),
            Chips(children: [_eventChip(event, events ?? const [], day: day)]),
            if (!current.isEventSaid)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  texts.eventProposed,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        if (card case (:final isByCard, isAsked: true, isRead: _)) ...[
          FormTitle(texts.cardAsk),
          Chips(
            children: [
              for (final (isIt, text) in [
                (true, texts.cardYes),
                (false, texts.cardNo),
              ])
                ChoiceChip(
                  showCheckmark: false,
                  label: ChipText(text),
                  selected: isByCard == isIt,
                  onSelected: (_) => _change(
                    _form!.copyWith(isByCard: () => isIt, cardOf: asking!.id),
                  ),
                ),
            ],
          ),
        ] else if (card != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(texts.paidByCard),
            subtitle: Text(texts.paidByCardWhy(asking!.title)),
            value: card.isByCard ?? false,
            onChanged: (isOn) => _change(
              _form!.copyWith(isByCard: () => isOn, cardOf: asking.id),
            ),
          ),
        if (current.kind == EntryKind.loan)
          _between(context, current, typedIn, day: day, today: today)
        else if (current.kind != EntryKind.transfer) ...[
          const SizedBox(height: 8),
          if (current.parts.isEmpty) ...[
            _categoryChips(context, current, categories),
            // Of a new entry, the user knows what they just picked.
            if (current.isCorrection)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(texts.correctionWhy),
              )
            // What the other app said is told further down.
            else if (current.why case final why
                when (!_isNew || why.source != CategorySource.user) &&
                    (formerSaid == null || why.source != .imported))
              WhyLine(why),
          ] else
            _partsTile(context, current, typedIn),
          // Nobody was paid by what only corrected a balance.
          if (!current.isCorrection) ...[
            const SizedBox(height: 8),
            _payeeField(context, current),
          ],
          if (current.isForSomeone && current.parts.isEmpty)
            _forWhom(context, current, typedIn),
          if (review != null) ...[
            const SizedBox(height: 8),
            if (review.hasLines(current, typedIn))
              ReceiptLines(
                review: review,
                payee: current.payee,
                total: current.amount.money(typedIn),
                onChanged: _say,
              )
            else if (review.arePricesLost)
              ReceiptNote(texts.receiptPricesLost, isToLookAt: true),
            ReceiptFoot(
              review: review,
              keepsPhoto: review.keepsPhoto ?? ref.watch(keepsPhotosProvider),
              onKept: (keeps) => _say(review.copyWith(keepsPhoto: keeps)),
            ),
          ],
        ],
        if (current.saved?.id case final id?
            when current.kind == EntryKind.transfer &&
                (ref.watch(isJoinedProvider(id)).value ?? false))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.call_split),
              label: Text(texts.transferPart),
              onPressed: isSaving ? null : () => _part(id),
            ),
          ),
        if (formerSaid != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              texts.formerSaid(formerSaid),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (current.saved case final Payment paid
            when review == null && paid.feeOfId == null)
          EntryReceipt(
            paid,
            canAdd: current.kind != EntryKind.loan && !current.isCorrection,
          ),
        _more(
          context,
          current,
          account,
          isExchange: isExchange,
          isShared: ways != null,
        ),
        const SizedBox(height: 16),
      ],
    );
    final keypad = Keypad(
      amount: current.amount,
      currency: typedIn,
      onChanged: (amount) {
        _isAmountTyped = true;
        _change(_form!.copyWith(amount: amount));
      },
    );
    final left = current.leftToAssign(typedIn);
    // What the user did not say of an old one is not written for them.
    final writes = card == null || card.isAsked ? saidOfCard : card.isByCard;
    final saving = SaveBar(
      onSave:
          gap == null &&
              waits == null &&
              rates != null &&
              areLimitsRead &&
              (card?.isRead ?? true) &&
              !isSaving
          ? () => _save(
              current,
              known,
              rates,
              repayment,
              shares,
              // Nothing is changed in what was not asked about, or not
              // answered.
              (isSaidOfOther
                      // What was said of the account it was moved from goes.
                      ? current.cardOf == null &&
                            (card?.isAsked ?? false) &&
                            // The one that pays, whichever was picked.
                            payers.first.id ==
                                switch (current.saved) {
                                  Payment(:final accountId) => accountId,
                                  _ => null,
                                }
                      : asking == null)
                  ? null
                  : () => writes,
            )
          : null,
      also: [
        ?switch (card == null ? null : writes) {
          true => texts.saveByCard,
          false => texts.saveNotByCard,
          null => null,
        },
        // One that the user picked is known.
        if (_isNew && current.isForSomeone && !current.isEventSaid)
          if (current.event case final event?) texts.saveInEvent(event.name),
      ].join(' · '),
      label: switch (gap) {
        null => waits,
        FormGap.amount => texts.gapAmount,
        FormGap.account => texts.gapAccount,
        FormGap.destination => texts.gapDestination,
        FormGap.person => texts.gapPerson,
        FormGap.other when isExchange => texts.gapArrived,
        FormGap.other when !current.isOut => texts.gapCredited,
        FormGap.other => texts.gapCharged,
        FormGap.less => texts.gapLess,
        FormGap.emptyPart => texts.gapEmptyPart,
        FormGap.parts when left.isNegative => texts.tooMuch(
          context.money(-left, isTyped: !current.isLeftKept),
        ),
        FormGap.parts => texts.gapParts(
          context.money(left, isTyped: !current.isLeftKept),
        ),
      },
    );
    return guarded(
      asks: !_hasDraft,
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(
            review != null
                ? texts.receiptTitle
                : _isNew
                ? texts.addSheetTitle
                : texts.entryTitle,
          ),
          actions: review != null
              ? _receiptActions(context, review.hand)
              : _isNew
              // What is made of a series, say, comes with its own.
              ? [
                  if (_hasDraft)
                    IconButton(
                      tooltip: texts.receiptAdd,
                      icon: const Icon(Icons.photo_camera_outlined),
                      onPressed: isSaving
                          ? null
                          : () => addReceipt(context, isInstead: true),
                    ),
                ]
              : _actions(context, current),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, room) =>
                // Held sideways there is no room for both, one over the other.
                isTyping || !_showsKeys
                ? Column(
                    children: [
                      Expanded(child: fields),
                      saving,
                    ],
                  )
                : room.maxHeight < 440 && room.maxWidth > room.maxHeight
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Expanded(child: fields),
                            saving,
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: keypad,
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: fields),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                        child: keypad,
                      ),
                      saving,
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// With large text, what is offered while the amount is typed would stay out
  /// of view. Once it is gone, the amount comes back.
  void _follow(GlobalKey? offer) {
    if (offer == _followed) return;
    _followed = offer;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final shown = (offer ?? _amountKey).currentContext;
      if (shown == null) return;
      Scrollable.ensureVisible(
        shown,
        alignmentPolicy: offer != null
            ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ).ignore();
    });
  }

  /// What the account gets or gives. Null while nothing is typed, or the rates
  /// are read.
  Returned? _total(
    EntryForm form,
    Account account,
    List<FxRate>? rates,
    Day day,
  ) {
    final typed = form.amount.money(form.currencyOn(account));
    if (form.kind == EntryKind.transfer || typed.isZero) return null;
    if (!form.isForeignOn(account)) {
      return (
        value: Converted(form.isOut ? -typed : typed, null),
        isEstimated: false,
      );
    }
    if (rates == null) return null;
    final (:amount, :foreign, rate: _) = form.settledOn(
      account,
      rates: rates,
      day: day,
    );
    return (
      value: foreign.status == FxStatus.unconverted || amount.isZero
          ? Unconverted(typed)
          : Converted(amount, null),
      isEstimated: foreign.status == FxStatus.estimated,
    );
  }

  void _say(ReceiptReview review) {
    // A line put right is kept at once: leaving the form does not lose it.
    final isKept = !identical(review.hand, _review?.hand);
    (isKept ? setState : touch)(() => _review = review);
  }

  /// The payee that is typed, once it is one that is known: another name has
  /// nothing to look up.
  String? _knownPayee(EntryForm form) {
    final folded = foldName(form.payee);
    return ref
        .watch(payeesProvider)
        .value
        ?.map((payee) => payee.name)
        .where((name) => foldName(name) == folded)
        .firstOrNull;
  }

  /// The first of [payers] that asks for a payment by card each month.
  Account? _asking(Iterable<Account?> payers) => payers.nonNulls
      .where((one) => one.monthlyUse != null && !one.isArchived)
      .firstOrNull;

  /// The account whose card was spoken of. Of a saved entry it is the one that
  /// asks, or its own when none does any more.
  String? _cardSaidOf(EntryForm form, Map<String, Account> accounts) =>
      form.cardOf ??
      switch (form.saved) {
        Payment(:final accountId, :final cover) =>
          _asking([accounts[accountId], accounts[cover?.accountId]])?.id ??
              accountId,
        _ => null,
      };

  /// Whether the card of [account] pays the expense: what the user [said], or
  /// what is most likely (`LED-018` acceptance 2). Null when the bank says it
  /// itself: nobody has to. An entry that was saved without an answer is asked
  /// about, with what counts for it meanwhile.
  ({bool? isByCard, bool isAsked, bool isRead})? _cardOf(
    EntryForm form,
    Account account, {
    required bool? said,
    required Day day,
    required List<Category> categories,
  }) {
    final saved = form.saved;
    if (saved is Payment && wayOf(saved.rawText ?? '') != null) return null;
    final isAsked =
        saved is Payment &&
        (saved.isByCard == null || said == null && form.cardOf == null) &&
        form.kind == EntryKind.expense &&
        {saved.accountId, saved.cover?.accountId}.contains(account.id);
    if (said != null) return (isByCard: said, isAsked: isAsked, isRead: true);
    final ids = form.parts.isEmpty
        ? {?form.categoryId}
        : {for (final part in form.parts) ?part.categoryId};
    final isFee =
        ids.isNotEmpty &&
        ids.every(
          (id) =>
              categories.any((one) => one.id == id && one.nameKey == _bankFees),
        );
    // It never counts, whatever is said.
    if (isAsked && isFee) return null;
    final isUnread = saved?.id != null && isSeriesUnread(ref);
    final of =
        widget.settles ??
        switch (saved?.id) {
          final id? => seriesPaidBy(ref, id),
          null => null,
        };
    final payee = _knownPayee(form);
    final last = of == null && payee == null
        ? null
        : ref.watch(
            lastAnswerProvider((
              accountId: account.id!,
              on: day,
              payee: payee,
              seriesId: of?.id,
              but: saved?.id,
            )),
          );
    return (
      isByCard:
          last?.value ??
          (isAsked ? null : !(isFee || (of?.facts.isAutopay ?? false))),
      isAsked: isAsked,
      // What cannot be read stops nothing.
      isRead:
          !(isUnread && ref.watch(seriesProvider).isLoading) &&
          (last == null || last.hasValue || last.hasError),
    );
  }

  /// The accounts to choose from for this purchase, when one has a reason to
  /// come first (`LED-019`).
  List<CardToPay> _cardsFor(
    EntryForm form,
    Account account, {
    required Returned? total,
    required Day day,
    required Day today,
  }) {
    final ids = form.parts.isEmpty
        ? {?form.categoryId}
        : {for (final part in form.parts) ?part.categoryId};
    final read = ref
        .watch(
          canPayProvider((
            accountId: account.id!,
            day: day,
            payee: _knownPayee(form),
            categoryIds: ([...ids]..sort()).join(' '),
            but: form.saved?.id,
          )),
        )
        .value;
    if (read != null) _canPay = read;
    // What is kept was about the same accounts, or it is of no use.
    if (!_canPay.any((one) => one.account.id == account.id)) return const [];
    return cardsToPay(
      _canPay,
      day: day,
      today: today,
      amount: switch (total?.value) {
        Converted(:final money) => money.abs(),
        _ => null,
      },
    );
  }

  /// What the receipt still asks before the entry can be saved.
  String? _waitsFor(
    ReceiptReview review,
    (PaidWay, PaidWay)? ways,
    Shares? shares, {
    required bool hasLines,
    required bool isDivided,
  }) {
    final texts = context.texts;
    if (ways != null && shares == null) {
      final (first, second) = ways;
      final way = (first.account == null ? first : second).way;
      return texts.receiptGapWay(
        way.label,
        context.money(way.amount, isTyped: true),
      );
    }
    if (hasLines && review.ticked.isNotEmpty) return texts.receiptGapLines;
    return isDivided ? null : texts.receiptGapTooMuch;
  }

  List<Widget> _receiptActions(BuildContext context, ReceiptAtHand hand) => [
    if (hand.opened case final opened?)
      IconButton(
        tooltip: context.texts.receiptRecut,
        icon: const Icon(Icons.crop),
        onPressed: isSaving
            ? null
            : () async {
                if (!await _mayReplace(hand) || !context.mounted) return;
                await replaceForm(
                  context,
                  ReceiptScreen.cut(opened, instead: {hand.id}),
                );
              },
      ),
    IconButton(
      tooltip: hand.isOfPdf
          ? context.texts.receiptAnother
          : context.texts.receiptRetake,
      icon: const Icon(Icons.photo_camera_outlined),
      onPressed: isSaving
          ? null
          : () async {
              if (!await _mayReplace(hand) || !context.mounted) return;
              await addReceipt(context, isInstead: true, instead: {hand.id});
            },
    ),
    IconButton(
      tooltip: context.texts.receiptDiscard,
      icon: const Icon(Icons.delete_outline),
      onPressed: isSaving ? null : () => _discard(hand),
    ),
    const SizedBox(width: 8),
  ];

  /// A photo taken or cut again is another receipt: what was put right on the
  /// lines of this one goes with it.
  Future<bool> _mayReplace(ReceiptAtHand hand) =>
      mayLeave(isLost: hand.said.isNotEmpty);

  Future<void> _discard(ReceiptAtHand hand) async {
    final texts = context.texts;
    await saveAndClose(
      () => ref.read(receiptDeskProvider).discard(hand.id),
      asks: () => confirm(
        context,
        title: texts.receiptDiscardTitle,
        body: texts.receiptDiscardBody,
        action: texts.receiptDiscard,
      ),
    );
  }

  List<Widget> _actions(BuildContext context, EntryForm form) => [
    if (form.saved case final entry?
        when entry is! Payment || entry.feeOfId == null)
      if (seriesPaidBy(ref, entry.id!) case final of?)
        IconButton(
          tooltip: context.texts.seriesSee,
          icon: const Icon(Icons.event_repeat),
          onPressed: isSaving
              ? null
              : () => openPage(context, SeriesScreen(of.id)),
        )
      else if (form.kind != EntryKind.loan &&
          // A correction of a balance does not come back.
          !(entry is Payment && entry.isUnexplained) &&
          !isSeriesUnread(ref))
        IconButton(
          tooltip: context.texts.seriesRepeat,
          icon: const Icon(Icons.event_repeat_outlined),
          onPressed: isSaving ? null : () => _repeat(entry),
        ),
    // Nobody corrects a balance twice, and only an import does it.
    if (!form.isCorrection)
      IconButton(
        tooltip: context.texts.duplicate,
        icon: const Icon(Icons.copy_outlined),
        onPressed: isSaving ? null : () => _duplicate(form),
      ),
    IconButton(
      tooltip: context.texts.delete,
      icon: const Icon(Icons.delete_outline),
      onPressed: isSaving ? null : () => _delete(form.saved!),
    ),
    const SizedBox(width: 8),
  ];

  /// Makes something that comes back of it, as it was saved (`OBL-001`).
  Future<void> _repeat(Entry entry) async {
    if (!await mayLeave() || !mounted) return;
    await replaceForm(context, SeriesForm(from: entry));
  }

  /// The copy takes what was changed with it, and the entry itself does not.
  Future<void> _duplicate(EntryForm form) async {
    if (!await mayLeave() || !mounted) return;
    await replaceForm(context, EntryScreen(form: form.duplicate()));
  }

  Widget _amount(BuildContext context, EntryForm form, Currency currency) =>
      // The bar at the top is full.
      Row(
        children: [
          Expanded(child: _figure(context, form, currency)),
          const AmountsEye(),
        ],
      );

  Widget _figure(BuildContext context, EntryForm form, Currency currency) =>
      Semantics(
        key: _amountKey,
        liveRegion: true,
        label: context.texts.amount,
        child: InkWell(
          // Brings the keypad back after a text was typed.
          onTap: () {
            FocusScope.of(context).unfocus();
            if (!_showsKeys) setState(() => _showsKeys = true);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TypedAmountText(amount: form.amount, currency: currency),
            ),
          ),
        ),
      );

  /// What a purchase in another currency takes from the account (`CUR-003`).
  Widget _charged(
    BuildContext context,
    EntryForm form,
    Account account,
    List<FxRate> rates,
    Day day,
  ) {
    final texts = context.texts;
    final typedIn = form.currencyOn(account);
    final today = ref.watch(todayProvider);
    final settled = form.amount.money(typedIn).isZero
        ? null
        : form.settledOn(account, rates: rates, day: day);
    final status = settled?.foreign.status;
    return _SecondAmount(
      title: form.isOut
          ? texts.chargedAmount(account.title)
          : texts.creditedAmount(account.title),
      money: status == null || status == FxStatus.unconverted
          ? null
          : settled!.amount.abs(),
      isTyped: !form.chargedFrom(account.currency).isKept,
      lines: switch (settled) {
        null => const [],
        (:final rate?, amount: _, foreign: _) => [
          texts.estimatedAt(context.rate(typedIn, account.currency, rate)),
          context.sourceAndDay(rate, today: today),
          texts.estimatedHint,
        ],
        _ when status == FxStatus.unconverted => [texts.notConverted],
        _ => const [],
      },
      onTap: () =>
          _typeOther(title: texts.bankAmount, currency: account.currency),
    );
  }

  /// What arrived in another currency, and what it cost (`LED-006`).
  Widget _arrived(
    BuildContext context,
    EntryForm form,
    Account from,
    Account to,
    List<FxRate> rates,
    Day day,
  ) {
    final texts = context.texts;
    final sent = form.amount.money(from.currency);
    final arrived = form.other.money(to.currency);
    final yardstick = yardstickOf(
      from: from.currency,
      to: to.currency,
      rates: rates,
      day: day,
    );
    final fee = form.fee.money(from.currency);
    final isOneKept = form.amount.isKept != form.other.isKept;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecondAmount(
          title: texts.arrivedOn(to.title),
          money: arrived.isZero ? null : arrived,
          isTyped: !form.other.isKept,
          placeholder: texts.toFillIn,
          // A rate and an amount that is read would tell the hidden one.
          lines:
              sent.isZero ||
                  arrived.isZero ||
                  AmountsScope.hides(context) && isOneKept
              ? const []
              : [
                  texts.rateObtained(
                    context.rateOf(
                      from.currency,
                      to.currency,
                      value: realisedRate(from: sent, to: arrived),
                      opposite: realisedRate(from: arrived, to: sent),
                    ),
                  ),
                  ...context.cost(
                    costOfTransfer(
                      sent: sent,
                      received: arrived,
                      reference: yardstick,
                      day: day,
                      fees: [if (!fee.isZero) fee],
                    ),
                    from: from.currency,
                    to: to.currency,
                    today: ref.watch(todayProvider),
                    isTyped: !form.amount.isKept && !form.other.isKept,
                    areFeesTyped: !form.fee.isKept,
                    areFeesEstimated: form.isFeeEstimated(from),
                  ),
                ],
          onTap: () => _typeOther(
            title: texts.arrivedOn(to.title),
            currency: to.currency,
          ),
        ),
        Wrap(
          children: [
            if (!sent.isZero)
              TextButton(
                onPressed: () async {
                  final rate = await askRate(
                    context,
                    from: from.currency,
                    to: to.currency,
                    day: day,
                    isLargerOne: yardstick == null
                        ? asSaid(from.currency, to.currency).base.code ==
                              from.currency.code
                        : AppliedRate.of(
                                yardstick,
                                from: from.currency,
                                day: day,
                              ).value >=
                              Decimal.one,
                  );
                  if (rate == null) return;
                  final typed = AppliedRate.of(
                    rate,
                    from: from.currency,
                    day: day,
                  );
                  _change(
                    _form!.copyWith(
                      other: TypedAmount.of(
                        typed.apply(sent, to.currency),
                        isKept: _form!.amount.isKept,
                      ),
                    ),
                  );
                },
                child: Text(texts.useRate),
              ),
            TextButton(
              onPressed: () => openPage(
                context,
                const ConversionsScreen(opensEntries: false),
              ),
              child: Text(texts.conversionsTitle),
            ),
          ],
        ),
      ],
    );
  }

  /// What arrived on a gift card, which may be more than what was paid for it.
  Widget _gained(BuildContext context, EntryForm form, Account to, Money gain) {
    final texts = context.texts;
    final typed = form.other.isEmpty ? form.amount : form.other;
    final money = typed.money(to.currency);
    final isTyped = !form.amount.isKept && !form.other.isKept;
    return _SecondAmount(
      title: texts.arrivedOn(to.title),
      money: money.isZero ? null : money,
      isTyped: isTyped,
      placeholder: texts.toFillIn,
      lines: [
        if (gain.isNegative)
          texts.arrivalLess
        else if (!gain.isZero)
          texts.arrivalGain(context.money(gain, isTyped: isTyped)),
      ],
      onTap: () =>
          _typeOther(title: texts.arrivedOn(to.title), currency: to.currency),
    );
  }

  Future<void> _typeOther({
    required String title,
    required Currency currency,
  }) async {
    final amount = await askAmount(
      context,
      title: title,
      currency: currency,
      start: _form!.other,
    );
    if (amount != null) _change(_form!.copyWith(other: amount));
  }

  Future<void> _pickCurrency(Account from) async {
    final picked = await pickCurrency(
      context,
      selected: _form!.currencyOn(from),
    );
    if (picked == null) return;
    await _changeMoney((form) => form.withCurrency(picked, from), from);
    if (mounted) _askRates();
  }

  /// Changes the account or the currency, [account] being the one it is on from
  /// now on. The receipt is read again when the amount is in another currency
  /// from then on. What the user typed stays.
  Future<void> _changeMoney(
    EntryForm Function(EntryForm form) change,
    Account account,
  ) async {
    if (!mounted || _isReading) return;
    final receipt = _review?.hand;
    final before = ref
        .read(accountsProvider)
        .value
        ?.map((one) => one.account)
        .where((one) => one.id == _form!.accountId)
        .firstOrNull;
    final currency = change(_form!).currencyOn(account);
    ReceiptAtHand? hand;
    if (receipt != null &&
        before != null &&
        _form!.currencyOn(before).code != currency.code) {
      _isReading = true;
      final isRead = await tryToSave(context, () async {
        try {
          hand = await ref
              .read(receiptDeskProvider)
              .readIn(receipt, currency, country: account.country);
          // Who left has nothing to be told: the draft is as it was.
        } catch (_) {
          if (mounted) rethrow;
        }
      });
      _isReading = false;
      // What it holds in the other currency is not known: nothing changes.
      if (!isRead || !mounted) return;
    }
    final form = change(_form!);
    final again = hand;
    if (again == null) return _change(form);
    _say(_review!.readAgain(again));
    if (_isAmountTyped || _form!.parts.isNotEmpty) return _change(form);
    final amount = again.form.amount;
    if (amount.isEmpty) _showsKeys = true;
    _change(form.copyWith(amount: amount));
  }

  /// The entry is on this [account] now, and no more on the one [before].
  Future<void> _take(Account account, Account? before) async {
    final isPrinted = _review?.hand.draft?.isCurrencyPrinted ?? false;
    await _changeMoney(
      (form) => form.withAccount(
        account,
        printed: before != null && isPrinted ? form.currencyOn(before) : null,
      ),
      account,
    );
    if (!mounted) return;
    // What is printed may be in another currency than its own.
    if (_form!.currency != null) _askRates();
  }

  /// What a new expense of [day] is a part of, as far as the app can tell
  /// (`LED-021` acceptance 3). Null too while the series are read.
  InEvent? _proposedEvent(EntryForm form, List<Event> events, Day day) {
    if (!_isNew ||
        !form.isForSomeone ||
        widget.settles != null ||
        widget.after != null) {
      return null;
    }
    final found = eventOn(day, events.where((one) => one.facts.isProposed));
    if (found == null) return null;
    final series = ref.watch(seriesProvider).value;
    if (series == null) return null;
    final name = foldName(form.payee);
    final payeeId = (ref.watch(payeesProvider).value ?? const [])
        .where((payee) => foldName(payee.name) == name)
        .firstOrNull
        ?.id;
    return mayPaySeries(series, payeeId: payeeId, day: day)
        ? null
        : found.inEntry;
  }

  /// The event the expense is in. A touch picks another one.
  Widget _eventChip(InEvent event, List<Event> events, {required Day day}) {
    final kind = events
        .where((one) => one.id == event.id)
        .firstOrNull
        ?.facts
        .kind;
    return InputChip(
      avatar: Icon(lookOf(kind ?? .other).icon, size: 18),
      label: ChipText(event.name),
      deleteButtonTooltipMessage: context.texts.removeTag(event.name),
      onDeleted: () =>
          _change(_form!.copyWith(event: () => null, isEventSaid: true)),
      onPressed: () => _pickEvent(events, day: day, selected: event.id),
    );
  }

  Future<void> _pickEvent(
    List<Event> events, {
    required Day day,
    String? selected,
  }) async {
    final picked = await pickEvent(
      context,
      events: events,
      day: day,
      selected: selected,
    );
    if (picked == null) return;
    _change(_form!.copyWith(event: () => picked.inEntry, isEventSaid: true));
  }

  /// The account, the other account of a transfer, and the day.
  Widget _where(
    BuildContext context,
    EntryForm form,
    Map<String, Account> accounts, {
    required List<CardToPay> cards,
    required bool isShared,
  }) {
    final texts = context.texts;
    final hijri = hijriOf(context, ref, form.day ?? ref.watch(todayProvider));
    final today = ref.watch(todayProvider);
    final isTransfer = form.kind == EntryKind.transfer;
    final from = accounts[form.accountId];
    final to = accounts[form.toAccountId];
    return Chips(
      children: [
        // Each card has its own above.
        if (!isShared)
          ActionChip(
            avatar: Icon(
              from == null
                  ? Icons.account_balance_outlined
                  : accountIcon(from.type).icon,
              size: 18,
            ),
            label: ChipText(
              from == null
                  ? texts.gapAccount
                  : isTransfer
                  ? texts.fromAccount(from.title)
                  : from.title,
            ),
            onPressed: () async {
              final picked = await pickAccount(
                context,
                accounts: [...accounts.values],
                selected: form.accountId,
              );
              if (picked != null) await _take(accounts[picked]!, from);
            },
          ),
        if (cards.isNotEmpty)
          ActionChip(
            avatar: const Icon(Icons.credit_card_outlined, size: 18),
            label: ChipText(texts.whichCard),
            onPressed: () async {
              final picked = await pickCard(
                context,
                cards: cards,
                selected: form.accountId,
                today: today,
              );
              if (accounts[picked] case final account?) {
                await _take(account, from);
              }
            },
          ),
        if (isTransfer)
          ActionChip(
            avatar: Icon(
              to == null ? Icons.south_east : accountIcon(to.type).icon,
              size: 18,
            ),
            label: ChipText(
              to == null ? texts.pickDestination : texts.toAccount(to.title),
            ),
            onPressed: () async {
              final picked = await pickAccount(
                context,
                accounts: [
                  for (final account in accounts.values)
                    if (account.id != form.accountId) account,
                ],
                selected: form.toAccountId,
              );
              if (picked == null) return;
              _change(_form!.withDestination(accounts[picked]!, before: to));
            },
          ),
        if (!isTransfer && from != null)
          Semantics(
            label: texts.purchaseCurrency(form.currencyOn(from).code),
            excludeSemantics: true,
            button: true,
            // The chip's own is left out with its label.
            onTap: () => _pickCurrency(from),
            child: ActionChip(
              avatar: const Icon(Icons.currency_exchange, size: 18),
              label: ChipText(form.currencyOn(from).code),
              onPressed: () => _pickCurrency(from),
            ),
          ),
        ActionChip(
          avatar: const Icon(Icons.event_outlined, size: 18),
          label: ChipText(
            hijri == null
                ? context.shortDay(form.day ?? today, today: today)
                : context.shortDayAndDate(form.day ?? today, today: today),
          ),
          onPressed: () async {
            final chosen = await pickDay(
              context,
              start: form.day ?? today,
              last: Day(today.year + 5, 12, 31),
            );
            if (chosen == null) return;
            _review = _review?.copyWith(isDaySaid: true);
            _change(
              _form!.copyWith(
                // The day of a receipt is a fact: midnight does not move it.
                day: () => _isNew && _review == null && chosen == today
                    ? null
                    : chosen,
              ),
            );
            _askRates();
          },
        ),
        HijriText(hijri),
        if (form.hasLastDayOn(form.kind == EntryKind.transfer ? to : from))
          LastDayChip(
            day: form.lastDayOn(
              form.kind == EntryKind.transfer ? to : from,
              among: {
                for (final held
                    in ref.watch(accountsProvider).value ??
                        const <AccountBalance>[])
                  held.account.id!: held.account,
              },
              today: today,
            ),
            first: form.day ?? today,
            isFixed: form.kind == EntryKind.expense,
            onChanged: (day) => _change(_form!.copyWith(expiresOn: () => day)),
          ),
      ],
    );
  }

  Widget _categoryChips(
    BuildContext context,
    EntryForm form,
    List<Category> categories,
  ) {
    final texts = context.texts;
    final byId = {for (final category in categories) category.id!: category};
    final payee = ref
        .read(payeesProvider)
        .value
        ?.where((payee) => foldName(payee.name) == foldName(form.payee))
        .firstOrNull;
    final offered = quickCategories(
      recent: ref.read(entriesProvider(recentEntries)).value ?? const [],
      among: _categoryIds(),
      payee: form.payee,
      usual: payee?.usualCategoryId,
      since: ref.watch(learnsSinceProvider),
    );
    final refund = form.kind == EntryKind.income && payee != null
        ? ref.watch(lastBoughtProvider(payee.id)).value
        : null;
    final all = {
      ?refund,
      if (form.categoryId case final id?
          when !_offered.contains(id) && !offered.contains(id))
        id,
      ..._offered,
      ...offered,
    };
    // Each keeps its place, but what will be saved is never out of view.
    final first = {...all.take(3)};
    final shown = switch (form.categoryId) {
      final id? when !first.contains(id) => {...all.take(2), id},
      _ => first,
    };
    return Chips(
      children: [
        for (final id in shown)
          if (byId[id] case final category?)
            ChoiceChip(
              avatar: Icon(
                LookIcon.of(category.icon).icon,
                size: 18,
                color: LookColour.of(category.colour)
                    .on(Theme.of(context).brightness),
              ),
              showCheckmark: false,
              label: ChipText(switch (category.nameIn(context.language)) {
                final name when id == refund => texts.refundTo(name),
                final name
                    when id == form.categoryId
                        ? form.isGuess
                        : _offered.contains(id) =>
                  texts.suggested(name),
                final name => name,
              }),
              selected: id == form.categoryId,
              // A tap on the one that is suggested accepts it.
              onSelected: (isSelected) =>
                  _pick(isSelected || form.isGuess ? id : null),
            ),
        ActionChip(
          avatar: const Icon(Icons.apps, size: 18),
          label: ChipText(texts.allCategories),
          onPressed: () async {
            final picked = await pickCategory(
              context,
              kinds: form.kind == EntryKind.income
                  // Money back for an expense goes to its category (LED-002).
                  ? const [CategoryKind.income, CategoryKind.expense]
                  : const [CategoryKind.expense],
              selected: form.categoryId,
            );
            if (picked != null) _pick(picked);
          },
        ),
      ],
    );
  }

  Widget _partsTile(BuildContext context, EntryForm form, Currency currency) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.call_split),
        title: Text(context.texts.partsCount(form.parts.length)),
        subtitle: switch ({
          if (form.isForSomeone)
            for (final part in form.parts) ?part.person,
        }) {
          final names when names.isNotEmpty => Text(
            context.texts.forName(names.join(', ')),
          ),
          _ => null,
        },
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _divide(form, currency),
      );

  Widget _divideChip(EntryForm form, Currency currency) => ActionChip(
    avatar: const Icon(Icons.call_split, size: 18),
    label: ChipText(context.texts.divide),
    onPressed: form.amount.money(currency).isZero
        ? null
        : () => _divide(form, currency),
  );

  /// Whom the whole expense is for: nothing fills it in, a tap says it
  /// (`LED-016`). Or its parts, each for someone.
  Widget _forWhom(BuildContext context, EntryForm form, Currency currency) {
    // The payees are read to know who is offered here.
    ref
      ..watch(peopleProvider)
      ..watch(payeesProvider);
    final texts = context.texts;
    void say(String? name) => _change(_form!.copyWith(person: () => name));
    Future<void> pick() async {
      final picked = await pickPerson(
        context,
        ref,
        payee: _form!.payee,
        chosen: _form!.person,
      );
      if (picked != null && mounted) say(picked.name);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Chips(
        children: [
          if (form.person case final name?)
            InputChip(
              avatar: const Icon(Icons.person_outline, size: 18),
              label: ChipText(texts.forName(name)),
              deleteButtonTooltipMessage: texts.removeTag(name),
              onDeleted: () => say(null),
              onPressed: pick,
            )
          else ...[
            ActionChip(
              avatar: const Icon(Icons.person_outline, size: 18),
              label: ChipText(texts.forWhom),
              onPressed: pick,
            ),
            for (final one in peopleAt(ref, form.payee).take(2))
              ActionChip(
                label: ChipText(texts.forName(one.name)),
                onPressed: () => say(one.name),
              ),
          ],
          _divideChip(form, currency),
        ],
      ),
    );
  }

  Future<void> _divide(EntryForm form, Currency currency) async {
    _unask();
    void change(List<FormPart> parts) => _change(_form!.withParts(parts));
    final parts = await Navigator.of(context).push(
      MaterialPageRoute<List<FormPart>>(
        builder: (context) =>
            PartsScreen(form: form, currency: currency, onChanged: change),
      ),
    );
    if (parts != null) change(parts);
  }

  /// Which way the money of a loan goes.
  Widget _direction(BuildContext context, EntryForm form) => Chips(
    children: [
      for (final (isGiven, text) in [
        (true, context.texts.loanGive),
        (false, context.texts.loanReceive),
      ])
        ChoiceChip(
          label: ChipText(text),
          showCheckmark: false,
          selected: form.isGiven == isGiven,
          onSelected: (_) =>
              _change(_form!.copyWith(isGiven: isGiven, isWaySaid: true)),
        ),
    ],
  );

  /// Who the loan is between the user and, and what is owed without it and with
  /// it (`LED-020` acceptance 4).
  Widget _between(
    BuildContext context,
    EntryForm form,
    Currency currency, {
    required Day day,
    required Day today,
  }) {
    final texts = context.texts;
    final loans = ref.watch(loansProvider).value;
    final names = offeredForLoan(loans ?? const [], [
      for (final one in ref.watch(peopleProvider).value ?? const <PaidFor>[])
        one.name,
    ], currency: currency);
    void say(String? name) => _change(_form!.copyWith(person: () => name));
    Future<void> pick() async {
      final picked = await pickPersonAmong(
        context,
        names: names,
        chosen: _form!.person,
      );
      if (picked != null && mounted) say(picked);
    }

    String called(String name) =>
        form.isGiven ? texts.loanTo(name) : texts.loanFrom(name);
    final amount = form.amount.money(currency);
    final name = form.person;
    final owed = name == null || loans == null
        ? null
        : owedAround(
            loans,
            name: name,
            amount: form.isGiven ? amount : -amount,
            day: day,
            today: today,
            entryId: form.saved?.id,
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Chips(
            children: [
              if (name != null)
                InputChip(
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: ChipText(called(name)),
                  deleteButtonTooltipMessage: texts.removeTag(name),
                  onDeleted: () => say(null),
                  onPressed: pick,
                )
              else ...[
                ActionChip(
                  avatar: const Icon(Icons.person_outline, size: 18),
                  label: ChipText(
                    form.isGiven ? texts.loanGiveAsk : texts.loanReceiveAsk,
                  ),
                  onPressed: pick,
                ),
                for (final one in names.take(3))
                  ActionChip(
                    label: ChipText(called(one)),
                    onPressed: () => say(one),
                  ),
              ],
            ],
          ),
          if (owed != null) ...[
            const SizedBox(height: 8),
            WholeWords(context.owed(owed.before, name!, say: texts.loanBefore)),
            if (!amount.isZero)
              WholeWords(
                context.owed(owed.after, name, say: texts.loanAfter),
                style: Theme.of(context).textTheme.titleSmall,
              ),
          ],
        ],
      ),
    );
  }

  Widget _payeeField(BuildContext context, EntryForm form) {
    final texts = context.texts;
    final typed = foldName(form.payee);
    final known = [
      if (_payeeFocus.hasFocus && typed.isNotEmpty)
        for (final payee in ref.watch(payeesProvider).value ?? <Payee>[])
          if (foldName(payee.name).contains(typed) &&
              foldName(payee.name) != typed)
            payee.name,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: _payeeKey,
          controller: _payee,
          focusNode: _payeeFocus,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: form.kind == EntryKind.income
                ? texts.payeeOfIncome
                : texts.payee,
          ),
          onChanged: _payeeChanged,
        ),
        if (known.isNotEmpty)
          Chips(
            children: [
              for (final name in known.take(3))
                ActionChip(
                  label: ChipText(name),
                  onPressed: () {
                    _payee.text = name;
                    _payeeChanged(name);
                    _payeeFocus.unfocus();
                  },
                ),
            ],
          ),
      ],
    );
  }

  Widget _more(
    BuildContext context,
    EntryForm form,
    Account account, {
    required bool isExchange,
    required bool isShared,
  }) {
    final texts = context.texts;
    final currency = form.currencyOn(account);
    final fee = form.fee.money(account.currency);
    final place = Place.of(form.country ?? account.country);
    final events = ref.watch(eventsProvider).value ?? const <Event>[];
    final today = ref.watch(todayProvider);
    final day = form.day ?? today;
    final toReview = FilterChip(
      avatar: const Icon(Icons.flag_outlined, size: 18),
      showCheckmark: false,
      label: ChipText(texts.toReview),
      selected: form.isToReview,
      onSelected: (isOn) => _change(_form!.copyWith(isToReview: isOn)),
    );
    if (!_showsMore) {
      return Chips(
        children: [
          TextButton.icon(
            icon: const Icon(Icons.expand_more),
            label: Text(texts.moreFields),
            onPressed: () => setState(() => _showsMore = true),
          ),
          toReview,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          focusNode: _noteFocus,
          textCapitalization: TextCapitalization.sentences,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(labelText: texts.note),
          onChanged: (note) => _change(_form!.copyWith(note: note)),
        ),
        if (isExchange) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _method,
            focusNode: _methodFocus,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              // It shrinks rather than being cut.
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(texts.exchangeMethod),
              ),
            ),
            onChanged: (method) => _change(_form!.copyWith(method: method)),
          ),
        ],
        const SizedBox(height: 8),
        Chips(
          children: [
            toReview,
            // Each card pays in its own currency: it takes no fee.
            if (!isShared &&
                (form.kind == EntryKind.transfer ||
                    form.kind != EntryKind.loan &&
                        !form.isCorrection &&
                        form.isForeignOn(account)))
              ActionChip(
                avatar: const Icon(Icons.toll_outlined, size: 18),
                label: ChipText(
                  fee.isZero
                      ? texts.feeAdd
                      : context.feesSaid(
                          fee,
                          isTyped: !form.fee.isKept,
                          isEstimated: form.isFeeEstimated(account),
                        ),
                ),
                onPressed: () async {
                  final typed = await askAmount(
                    context,
                    title: texts.feeAmount,
                    currency: account.currency,
                    start: form.fee,
                  );
                  if (typed != null) _change(_form!.copyWith(fee: typed));
                },
              ),
            if (form.kind != EntryKind.transfer &&
                form.kind != EntryKind.loan &&
                !form.isCorrection)
              ActionChip(
                avatar: const Icon(Icons.place_outlined, size: 18),
                label: ChipText(texts.spentIn(context.placeName(place))),
                onPressed: () async {
                  final picked = await pickPlace(context, selected: place);
                  if (picked == null) return;
                  _change(
                    _form!.copyWith(
                      // The one of the account is not another one.
                      country: () => picked == Place.of(account.country)
                          ? null
                          : picked.code,
                    ),
                  );
                },
              ),
            if (form.isForSomeone) ...[
              FilterChip(
                avatar: const Icon(Icons.handshake_outlined, size: 18),
                showCheckmark: false,
                label: ChipText(texts.expectBack),
                selected: form.isExpectedBack,
                onSelected: (isOn) =>
                    _change(_form!.copyWith(isExpectedBack: isOn)),
              ),
              FilterChip(
                avatar: const Icon(Icons.celebration_outlined, size: 18),
                showCheckmark: false,
                label: ChipText(texts.occasionalExpense),
                selected: form.isOccasional,
                onSelected: (isOn) =>
                    _change(_form!.copyWith(isOccasional: isOn)),
              ),
              if (form.event case final event?) ...[
                // That of a new one is above.
                if (!_isNew) _eventChip(event, events, day: day),
              ] else if (events.isNotEmpty)
                ActionChip(
                  avatar: const Icon(Icons.luggage_outlined, size: 18),
                  label: ChipText(texts.eventIn),
                  onPressed: () => _pickEvent(events, day: day),
                ),
            ],
            for (final tag in form.tags)
              InputChip(
                label: ChipText(tag),
                deleteButtonTooltipMessage: texts.removeTag(tag),
                onDeleted: () =>
                    _change(form.copyWith(tags: {...form.tags}..remove(tag))),
              ),
            ActionChip(
              avatar: const Icon(Icons.sell_outlined, size: 18),
              label: ChipText(texts.addTag),
              onPressed: () async {
                final tag = await pickTag(
                  context,
                  known: ref.read(tagNamesProvider).value ?? const [],
                  taken: form.tags,
                );
                if (tag != null) {
                  _change(_form!.copyWith(tags: {..._form!.tags, tag}));
                }
              },
            ),
            // A purchase has it beside its name.
            if (form.kind == EntryKind.income &&
                form.parts.isEmpty &&
                !form.isCorrection)
              _divideChip(form, currency),
          ],
        ),
      ],
    );
  }
}

/// The other amount of an exchange, under the one of the keypad.
class _SecondAmount extends StatelessWidget {
  const new({
    required this.title,
    required this.money,
    required this.isTyped,
    required this.lines,
    required this.onTap,
    this.placeholder,
  });

  final String title;
  final Money? money;
  final bool isTyped;
  final String? placeholder;
  final List<String> lines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (money, placeholder) = (this.money, this.placeholder);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (money != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: MoneyText(
                money,
                isTyped: isTyped,
                style: theme.textTheme.titleLarge,
              ),
            )
          else if (placeholder != null)
            Text(placeholder, style: theme.textTheme.titleLarge),
          for (final line in lines) Text(line),
        ],
      ),
      trailing: const Icon(Icons.edit_outlined),
      onTap: onTap,
    );
  }
}

class _DraftNotice extends ConsumerWidget {
  const new({required this.broughtTo, required this.onStartOver});

  /// Null when the draft kept its day.
  final Day? broughtTo;
  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      Expanded(
        child: Text(switch (broughtTo) {
          final day? => context.texts.draftBackOn(
            context.dayInside(day, today: ref.watch(todayProvider)),
          ),
          null => context.texts.draftBack,
        }),
      ),
      TextButton(
        onPressed: onStartOver,
        child: Text(context.texts.draftStartOver),
      ),
    ],
  );
}

class _KindChoice extends StatelessWidget {
  const new({
    required this.kind,
    required this.withTransfer,
    required this.withLoan,
    required this.onChanged,
  });

  final EntryKind kind;
  final bool withTransfer;
  final bool withLoan;
  final ValueChanged<EntryKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Chips(
      children: [
        for (final (value, name) in [
          (EntryKind.expense, texts.kindExpense),
          (EntryKind.income, texts.kindIncome),
          if (withTransfer) (EntryKind.transfer, texts.kindTransfer),
          if (withLoan) (EntryKind.loan, texts.kindLoan),
        ])
          ChoiceChip(
            label: ChipText(name),
            showCheckmark: false,
            selected: value == kind,
            onSelected: (_) {
              if (value != kind) onChanged(value);
            },
          ),
      ],
    );
  }
}
