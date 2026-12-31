import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/moved.dart';
import 'package:expense_manager/ledger/series.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/account_form.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/reminders/ask_for_reminders.dart';
import 'package:expense_manager/ui/series/series_words.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Opens the form of something that comes back: a new one, one that is there,
/// or a new one that begins with the payment [from] (`OBL-001`).
Future<void> openSeriesForm(
  BuildContext context, {
  Followed? of,
  Entry? from,
  bool resumes = false,
  SeriesKind kind = .bill,
  Tried? tried,
  VoidCallback? onSaved,
}) => openPage(
  context,
  SeriesForm(
    of: of,
    from: from,
    resumes: resumes,
    kind: kind,
    tried: tried,
    onSaved: onSaved,
  ),
  isForm: true,
);

/// What a new one begins with. A purchase that was only tried, and that is
/// planned, is paid once (`ASK-001`).
final class Tried {
  const new({
    required this.amount,
    required this.currency,
    required this.day,
    required this.accountId,
    this.schedule = .once,
    this.toAccountId,
    this.name,
    this.until,
  });

  final TypedAmount amount;
  final Currency currency;
  final Day day;
  final String accountId;
  final Schedule schedule;
  final String? toAccountId;
  final String? name;

  /// Its last day, for what is set aside until something is due.
  final Day? until;
}

class SeriesForm extends ConsumerStatefulWidget {
  const new({
    this.of,
    this.from,
    this.resumes = false,
    this.kind = .bill,
    this.tried,
    this.onSaved,
    super.key,
  }) : assert(
         of == null || from == null,
         'one of them', // not shown: for who writes the code
       );

  /// Null for a new one.
  final Followed? of;

  /// A payment that is there, and that will come back.
  final Entry? from;

  /// Whether [of] was over, and comes back.
  final bool resumes;

  /// What a new one is taken for, until the user says otherwise.
  final SeriesKind kind;

  /// What a new one begins with.
  final Tried? tried;

  /// Told once it is saved and closed, before anything else is asked.
  final VoidCallback? onSaved;

  /// A new one does not begin longer ago: what was not written down would all
  /// be missed.
  static const daysBack = 14;

  @override
  ConsumerState<SeriesForm> createState() => _SeriesFormState();
}

class _SeriesFormState extends ConsumerState<SeriesForm> with SavingForm {
  late SeriesKind _kind = widget.kind;
  final _payee = TextEditingController();
  final _payeeFocus = FocusNode();
  final _name = TextEditingController();
  final _notice = TextEditingController();
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  TypedAmount _amount = const TypedAmount();

  /// The one it is charged in, when it is not the one of the account.
  Currency? _currency;
  bool _isVariable = false;
  bool _isEstimateCounted = true;
  bool _isUseAsked = true;

  /// The least of an income, or the most of a bill. Empty when it is not said.
  TypedAmount _careful = const TypedAmount();
  bool _isChargeUnknown = false;
  bool _isAutopay = false;

  /// Null until the user says it: what is paid by hand is announced, and what
  /// is charged by itself is not.
  bool? _isReminderOn;
  int _leadDays = _leads[2];
  bool _isCountedOn = true;
  Schedule? _schedule = Schedule.month;
  bool _isLastDay = false;
  Day? _first;
  Day? _trialEnd;
  TypedAmount _trialAmount = const TypedAmount();
  Day? _commitmentEnd;

  /// Null until the user says it.
  bool? _keepsOpen;
  bool _showsMore = false;

  /// What it was when the form opened.
  late final Agreed? _was = widget.of?.agreed;

  /// How long before, when the user pays by hand.
  static const _leads = [0, 1, 3, 7, 14];

  bool get _isNew => widget.of == null;

  @override
  void initState() {
    super.initState();
    _payeeFocus.addListener(() => setState(() {}));
    if (widget.of case final of?) _startOf(of, _was!);
    if (widget.from case final entry?) _startFrom(entry);
    if (widget.tried case final tried?) {
      _amount = tried.amount;
      _currency = tried.currency;
      _first = tried.day;
      _accountId = tried.accountId;
      _toAccountId = tried.toAccountId;
      _schedule = tried.schedule;
      _name.text = tried.name ?? '';
      _showsMore = tried.name != null;
    }
  }

  void _startOf(Followed of, Agreed was) {
    final facts = of.facts;
    _kind = facts.kind;
    _payee.text = was.payee ?? '';
    _name.text = facts.name ?? '';
    _notice.text = '${facts.noticeDays ?? ''}';
    _accountId = was.accountId;
    _toAccountId = was.toAccountId;
    _categoryId = facts.categoryId;
    _amount = TypedAmount.of(was.price);
    _currency = was.price.currency;
    _isVariable = was.isAmountVariable;
    _isEstimateCounted = facts.isEstimateCounted;
    _isUseAsked = facts.isUseAsked;
    if (was.careful case final careful?) _careful = TypedAmount.of(careful);
    _isCountedOn = facts.isCountedOn;
    _isChargeUnknown = was.isChargeUnknown;
    _isAutopay = facts.isAutopay;
    _leadDays = facts.leadDays;
    _schedule = scheduleOf(was.recurrence);
    _isLastDay = switch (was.recurrence) {
      Monthly(day: lastDayOfMonth) => true,
      _ => false,
    };
    _first = was.first;
    _trialEnd = was.trial?.endsOn;
    if (was.trial case final trial?) _trialAmount = TypedAmount.of(trial.price);
    _commitmentEnd = facts.commitmentEndsOn;
    _showsMore =
        facts.name != null ||
        facts.noticeDays != null ||
        facts.commitmentEndsOn != null ||
        was.trial != null ||
        was.isChargeUnknown;
  }

  void _startFrom(Entry entry) {
    _first = entry.day;
    switch (entry) {
      case Payment(:final splits, :final payee, :final foreign):
        final paid = foreign?.original ?? entry.amount;
        _kind = paid.isNegative ? SeriesKind.bill : SeriesKind.income;
        _payee.text = payee ?? '';
        _accountId = entry.accountId;
        // Two names may share it.
        _categoryId = switch ({for (final part in splits) part.categoryId}) {
          final all when all.length == 1 => all.single,
          _ => null,
        };
        _amount = TypedAmount.of(paid);
        _currency = paid.currency;
      case Transfer(:final fromId, :final toId, :final received):
        _kind = SeriesKind.transfer;
        _accountId = fromId;
        _toAccountId = toId;
        _amount = TypedAmount.of(received);
        _currency = received.currency;
    }
  }

  @override
  void dispose() {
    _payee.dispose();
    _payeeFocus.dispose();
    _name.dispose();
    _notice.dispose();
    super.dispose();
  }

  bool get _isTransfer => _kind == SeriesKind.transfer;
  bool get _isIncome => _kind == SeriesKind.income;
  bool get _isContract => !_isTransfer && !_isIncome;

  /// The last day of a new one that sets money aside.
  Day? get _until =>
      _isTransfer && _schedule != .once ? widget.tried?.until : null;

  /// Whether it can be charged in a currency that is not the one shown.
  bool _asksCharge(Currency currency) {
    final accounts = ref.read(accountsProvider).value ?? const [];
    return _isContract &&
        !_isVariable &&
        accountOf(accounts, _accountId)?.currency.code == currency.code;
  }

  static bool _isMonthly(Schedule? schedule) => switch (schedule) {
    .month || .twoMonths || .quarter || .half => true,
    .once || .week || .twoWeeks || .year || null => false,
  };

  /// What was agreed as long as nothing of it was touched: "the 31st" is not
  /// "the 28th" because the next one is in February.
  Recurrence _recurrence(Day first) {
    if (_was case final was?) {
      final isLastDay = switch (was.recurrence) {
        Monthly(day: lastDayOfMonth) => true,
        _ => false,
      };
      if (first == was.first && _isLastDay == isLastDay) {
        final schedule = scheduleOf(was.recurrence);
        if (_schedule == schedule) return was.recurrence;
        if (was.recurrence case Monthly(:final day)
            when !_isLastDay && _isMonthly(_schedule)) {
          return Monthly(
            day: day,
            every: (recurrenceOf(_schedule!, first) as Monthly).every,
          );
        }
      }
    }
    return recurrenceOf(
      _schedule ?? Schedule.month,
      first,
      isLastDay: _isLastDay && _isMonthly(_schedule),
    );
  }

  /// Where a new one begins: with the payment it was made from, unless dates
  /// that nobody can tell anything of would follow it.
  ({Day first, String? paidBy}) _start(Day first, Day today) {
    final entry = widget.from;
    if (entry == null) return (first: first, paidBy: null);
    final least = today.addDays(-SeriesForm.daysBack);
    final rule = _recurrence(first);
    // Paid on the 29th for the last day of the month: it is that of the 30th.
    final start = switch (rule) {
      Monthly(day: lastDayOfMonth) => Month.of(first).last,
      _ => first,
    };
    final next = rule.after(start, anchor: start);
    if (next == null || next >= least) {
      return (first: start, paidBy: entry.id);
    }
    return (first: rule.after(least.addDays(-1), anchor: start)!, paidBy: null);
  }

  bool get _reminds =>
      _isReminderOn ??
      switch (widget.of?.facts) {
        final was? when was.isAutopay == _isAutopay => was.isReminderOn,
        _ => !_isAutopay,
      };

  SeriesFacts get _facts => (
    kind: _kind,
    name: _name.text,
    categoryId: _isTransfer ? null : _categoryId,
    isAutopay: !_isIncome && _isAutopay,
    noticeDays: _isContract ? int.tryParse(_notice.text) : null,
    commitmentEndsOn: _isContract ? _commitmentEnd : null,
    plannedEndOn: widget.of?.facts.plannedEndOn,
    isReminderOn: _reminds,
    leadDays: _leadDays,
    isCountedOn: _isCountedOn,
    isEstimateCounted: _isEstimateCounted,
    isUseAsked: _isUseAsked,
  );

  /// An amount that varies is asked for. What the user moves themselves is
  /// known.
  bool get _asksAmount => _isVariable && !_isTransfer;

  Money? _carefulIn(Currency currency) =>
      _asksAmount && !_careful.isEmpty ? _careful.money(currency) : null;

  Agreed _agreed(Day first, Recurrence recurrence, Currency currency) => (
    first: first,
    recurrence: recurrence,
    price: _amount.money(currency),
    accountId: _accountId!,
    toAccountId: _isTransfer ? _toAccountId : null,
    payee: _isTransfer
        ? null
        // As it was, when only its spaces or its capitals are not the same.
        : foldName(_payee.text) == foldName(_was?.payee ?? '')
        ? _was?.payee
        : _payee.text.trim(),
    isAmountVariable: _isVariable,
    careful: _carefulIn(currency),
    isChargeUnknown: _asksCharge(currency) && _isChargeUnknown,
    trial: _isContract && _trialEnd != null
        ? (endsOn: _trialEnd!, price: _trialAmount.money(currency))
        : null,
  );

  /// What was agreed without its first date, which moves by itself: a date was
  /// paid, or the day changed.
  static Object _termsOf(Agreed of) => (
    of.recurrence,
    of.price,
    of.accountId,
    of.toAccountId,
    of.payee,
    of.isAmountVariable,
    of.careful,
    of.isChargeUnknown,
    of.trial,
  );

  Future<void> _save(Agreed agreed, {String? paidBy}) async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final (facts, of, resumes) = (_facts, widget.of, widget.resumes);
    final onSaved = widget.onSaved;
    final undos = <SeriesUndo>[];
    final keepsOpen = _keepsOpen ?? _keepsByItself(agreed);
    final isAgreedNow = resumes || agreed != _was;
    final until = _until;
    final (navigator, container) = (
      Navigator.of(context),
      ProviderScope.containerOf(context, listen: false),
    );
    final isDone = await saveAndClose(
      () => store.together(() async {
        undos.clear();
        if (of == null) {
          final (:id, :undo) = await store.series.create(
            facts,
            agreed,
            change(),
            paidBy: paidBy,
          );
          undos.add(undo);
          if (until != null) {
            undos.add(await store.series.end(id, until, change()));
          }
          return;
        }
        final now = (await store.series.all(change().today))
            .where((one) => one.id == of.id)
            .firstOrNull;
        if (now == null ||
            now.facts != of.facts ||
            _termsOf(now.agreed) != _termsOf(of.agreed) ||
            (isAgreedNow && now.next?.day != of.next?.day)) {
          throw const FormMoved();
        }
        if (resumes) undos.add(await store.series.end(of.id, null, change()));
        undos.add(
          await store.series.change(
            of.id,
            facts,
            change(),
            agreed: isAgreedNow ? agreed : null,
            // What was not paid while it was over was not due.
            keepsOpen: !resumes && keepsOpen,
          ),
        );
      }),
    );
    if (!isDone) return;
    onSaved?.call();
    // That nothing came is announced of each of them.
    await askForReminders(navigator, container);
    offerUndo(
      messenger,
      texts,
      done: (_) => of == null ? texts.seriesAdded : texts.seriesChanged,
      onUndo: () => store.together(() async {
        for (final undo in undos.reversed) {
          await store.series.undo(undo, change());
        }
      }),
    );
  }

  /// What the open dates before the next one become when the user says nothing
  /// of them: they go with their schedule, or when nothing but the date moved.
  bool _keepsByItself(Agreed agreed) => switch (_was) {
    null => true,
    final was =>
      agreed.recurrence == was.recurrence &&
          (agreed.price, agreed.accountId, agreed.toAccountId, agreed.payee) !=
              (was.price, was.accountId, was.toAccountId, was.payee),
  };

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final read = ref.watch(accountsProvider);
    ref
      ..watch(categoriesProvider)
      ..watch(payeesProvider);
    final all = read.value;
    final accounts = [
      for (final AccountBalance(:account) in all ?? const <AccountBalance>[])
        if (!account.isArchived ||
            account.id == _was?.accountId ||
            account.id == _was?.toAccountId)
          account,
    ];
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(_isNew ? texts.seriesNew : texts.seriesEdit),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: read.hasError
              ? Message(sentence: texts.notRead)
              : all == null
              ? const SizedBox.shrink()
              : accounts.isEmpty
              ? Message(
                  sentence: texts.needsAccount,
                  actions: [
                    FilledButton(
                      onPressed: () => openAccountForm(context),
                      child: Text(texts.homeEmptyAction),
                    ),
                  ],
                )
              : _form(context, accounts),
        ),
      ),
    );
  }

  Widget _form(BuildContext context, List<Account> accounts) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    String said(Day day) => context.dayInside(day, today: today);
    final account =
        accounts.where((one) => one.id == _accountId).firstOrNull ??
        accounts.first;
    _accountId = account.id;
    final to = accounts.where((one) => one.id == _toAccountId).firstOrNull;
    final currency =
        _currency ?? (_isTransfer ? to?.currency : null) ?? account.currency;
    final price = _amount.money(currency);
    final first = _first;
    final start = first == null ? null : _start(first, today);
    final gap = _isTransfer
        ? (to == null || to.id == account.id ? texts.gapDestination : null)
        : _payee.text.trim().isEmpty
        ? (_isIncome ? texts.seriesGapFrom : texts.seriesGapWho)
        : null;
    final careful = _carefulIn(currency);
    final missing =
        gap ??
        (price.isZero
            ? texts.gapAmount
            : first == null
            ? texts.seriesGapDay
            : careful == null || (_isIncome ? careful < price : careful > price)
            ? null
            : _isIncome
            ? texts.seriesGapLowest
            : texts.seriesGapHighest);
    final agreed = missing == null
        ? _agreed(start!.first, _recurrence(first!), currency)
        : null;
    final keepsOpen = _keepsOpen ?? (agreed == null || _keepsByItself(agreed));
    // What the next one would jump over, and the skips that find no place.
    final (between, lostSkips) = switch (widget.of) {
      final of? when agreed != null && of.endedOn == null => (
        of.change(agreed, keepsOpen: false).dropped,
        [
          for (final MapEntry(key: day, value: becomes)
              in of.change(agreed, keepsOpen: keepsOpen).skips.entries)
            if (becomes == null) day,
        ],
      ),
      _ => const (<Day>[], <Day>[]),
    };
    final category = categoryOf(ref, _categoryId);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              Chips(
                children: [
                  for (final kind in SeriesKind.values)
                    // What it is is part of what was matched with it.
                    if (_isNew || kind == _kind || _isSameWay(kind))
                      if (accounts.length > 1 || kind != SeriesKind.transfer)
                        ChoiceChip(
                          showCheckmark: false,
                          label: ChipText(context.kindName(kind)),
                          selected: kind == _kind,
                          onSelected: (_) => touch(() => _pickKind(kind)),
                        ),
                ],
              ),
              const SizedBox(height: 8),
              if (!_isTransfer) _payeeField(context),
              _Line(
                title: _asksAmount
                    ? texts.seriesUsualAmount
                    : texts.limitAmount,
                value: price.isZero
                    ? texts.gapAmount
                    : context.money(price, isTyped: !_amount.isKept),
                onTap: () async {
                  final typed = await askAmount(
                    context,
                    title: _asksAmount
                        ? texts.seriesUsualAmount
                        : texts.limitAmount,
                    currency: currency,
                    start: _amount,
                  );
                  if (typed != null) touch(() => _amount = typed);
                },
              ),
              _Line(
                title: _isTransfer
                    ? texts.accountCurrency
                    : _isIncome
                    ? texts.seriesPaidIn
                    : texts.seriesChargedIn,
                value: context.currencyName(currency),
                onTap: () async {
                  final picked = await pickCurrency(
                    context,
                    selected: currency,
                  );
                  if (picked == null) return;
                  touch(() {
                    // "14,500" dinars are not "14,500" yen.
                    if (picked.storageExponent != currency.storageExponent) {
                      _amount = const TypedAmount();
                      _trialAmount = const TypedAmount();
                      _careful = const TypedAmount();
                    }
                    _currency = picked;
                    _isChargeUnknown = false;
                  });
                  // It is there when the amounts to come are shown.
                  ref
                      .read(rateRefresherProvider)
                      .refresh(also: picked)
                      .ignore();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(texts.seriesVariable),
                subtitle: Text(texts.seriesVariableHelp),
                value: _isVariable,
                onChanged: (isOn) => touch(() => _isVariable = isOn),
              ),
              if (_asksAmount) ..._toCheck(context, currency),
              FormTitle(texts.seriesWhen),
              Chips(
                children: [
                  for (final (schedule, name) in [
                    (Schedule.once, texts.seriesOnce),
                    (Schedule.week, texts.everyWeek),
                    (Schedule.twoWeeks, texts.seriesTwoWeeks),
                    (Schedule.month, texts.everyMonth),
                    (Schedule.twoMonths, texts.seriesMonths(2)),
                    (Schedule.quarter, texts.seriesMonths(3)),
                    (Schedule.half, texts.seriesMonths(6)),
                    (Schedule.year, texts.seriesEveryYear),
                  ])
                    ChoiceChip(
                      showCheckmark: false,
                      label: ChipText(name),
                      selected: schedule == _schedule,
                      onSelected: (_) => touch(() => _schedule = schedule),
                    ),
                ],
              ),
              if (widget.from == null)
                _Line(
                  title: _isIncome ? texts.seriesNextIn : texts.seriesNextDate,
                  value: first == null
                      ? texts.seriesGapDay
                      : context.day(first, today: today),
                  onTap: () => _pickFirst(today),
                )
              else if (start != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    start.paidBy != null
                        ? texts.seriesFromEntry(said(widget.from!.day))
                        : texts.seriesFromLater(said(start.first)),
                  ),
                ),
              if (_isMonthly(_schedule))
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(texts.seriesLastDaySwitch),
                  value: _isLastDay,
                  onChanged: (isOn) => touch(() {
                    _isLastDay = isOn;
                    // A payment that is there keeps its day.
                    if (isOn && first != null && widget.from == null) {
                      _first = Month.of(first).last;
                    }
                  }),
                ),
              if (agreed != null) Text(context.scheduleName(agreed.recurrence)),
              if (_until case final until?) ...[
                const SizedBox(height: 8),
                Text(texts.seriesAsideUntil(said(until.addDays(1)))),
              ],
              if (_beginsPeriods(today)) ...[
                const SizedBox(height: 8),
                Text(
                  agreed != null &&
                          _weeks(agreed.recurrence) != _weeks(_was!.recurrence)
                      ? texts.seriesBudgetLength
                      : texts.seriesBudget,
                ),
              ],
              if (between.isNotEmpty) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(texts.seriesKeepOpen),
                  subtitle: Text(between.map(said).join(', ')),
                  value: keepsOpen,
                  onChanged: (isOn) => touch(() => _keepsOpen = isOn),
                ),
              ],
              if (lostSkips.isNotEmpty)
                Text(texts.seriesSkipsLost(lostSkips.map(said).join(', '))),
              for (final (:from, :price) in [...?widget.of?.laterPrices])
                Text(texts.seriesLater(said(from), context.money(price))),
              FormTitle(texts.seriesWhere),
              _Line(
                title: _isTransfer
                    ? texts.seriesFromWhere
                    : texts.filterAccount,
                value: account.title,
                onTap: () async {
                  final id = await pickAccount(
                    context,
                    accounts: accounts,
                    selected: _accountId,
                  );
                  if (id != null) touch(() => _accountId = id);
                },
              ),
              if (_isTransfer)
                _Line(
                  title: texts.seriesToWhere,
                  value: to?.title ?? texts.gapDestination,
                  onTap: () async {
                    final id = await pickAccount(
                      context,
                      accounts: [
                        for (final one in accounts)
                          if (one.id != account.id) one,
                      ],
                      selected: _toAccountId,
                    );
                    if (id != null) touch(() => _toAccountId = id);
                  },
                )
              else
                _Line(
                  title: texts.filterCategory,
                  value: category?.nameIn(context.language) ?? texts.noCategory,
                  onTap: () async {
                    final id = await pickCategory(
                      context,
                      kinds: [
                        if (_isIncome)
                          CategoryKind.income
                        else
                          CategoryKind.expense,
                      ],
                      selected: _categoryId,
                    );
                    if (id != null) touch(() => _categoryId = id);
                  },
                ),
              if (!_isIncome)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(texts.seriesAutopay),
                  subtitle: Text(texts.seriesAutopayHelp),
                  value: _isAutopay,
                  onChanged: (isOn) => touch(() => _isAutopay = isOn),
                ),
              if (!_isIncome) ..._reminder(texts),
              if (_kind == .subscription)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(texts.seriesAskUse),
                  subtitle: Text(texts.seriesAskUseHelp),
                  value: _isUseAsked,
                  onChanged: (isOn) => touch(() => _isUseAsked = isOn),
                ),
              if (_isIncome)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(texts.seriesCountedOn),
                  subtitle: Text(texts.seriesCountedOnHelp),
                  value: _isCountedOn,
                  onChanged: (isOn) => touch(() => _isCountedOn = isOn),
                ),
              if (!_showsMore)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.expand_more),
                    label: Text(texts.moreFields),
                    onPressed: () => setState(() => _showsMore = true),
                  ),
                )
              else
                ..._more(context, account, currency, today),
            ],
          ),
        ),
        SaveBar(
          label: missing,
          onSave: agreed == null || isSaving
              ? null
              : () => _save(agreed, paidBy: start!.paidBy),
        ),
      ],
    );
  }

  /// What counts until the amount is told (`OBL-009`).
  List<Widget> _toCheck(BuildContext context, Currency currency) {
    final texts = context.texts;
    final title = _isIncome ? texts.seriesLowest : texts.seriesHighest;
    final careful = _carefulIn(currency);
    return [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(texts.seriesEstimate),
        subtitle: Text(texts.seriesEstimateHelp),
        value: _isEstimateCounted,
        onChanged: (isOn) => touch(() => _isEstimateCounted = isOn),
      ),
      _Line(
        title: title,
        value: careful == null
            ? texts.seriesOptional
            : context.money(careful, isTyped: !_careful.isKept),
        onTap: () async {
          final typed = await askAmount(
            context,
            title: title,
            currency: currency,
            start: _careful,
          );
          if (typed != null) touch(() => _careful = typed);
        },
      ),
      Text(texts.seriesCarefulHelp),
    ];
  }

  List<Widget> _reminder(AppLocalizations texts) => [
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(texts.seriesRemind),
      subtitle: _isAutopay ? Text(texts.seriesRemindCharge) : null,
      value: _reminds,
      onChanged: (isOn) => touch(() => _isReminderOn = isOn),
    ),
    if (_reminds && !_isAutopay) ...[
      Chips(
        children: [
          for (final days in {..._leads, _leadDays}.toList()..sort())
            ChoiceChip(
              showCheckmark: false,
              label: ChipText(texts.seriesLead(days)),
              selected: days == _leadDays,
              onSelected: (_) => touch(() => _leadDays = days),
            ),
        ],
      ),
      if (_leadDays > 0) Text(texts.seriesRemindAgain),
    ],
  ];

  /// Whether the periods of the budget begin on its days, now or later on.
  bool _beginsPeriods(Day today) {
    final id = widget.of?.id;
    if (id == null || !_isIncome) return false;
    final calendar = ref
        .watch(
          budgetProvider((on: today, isWithoutOccasional: false, into: null)),
        )
        .value
        ?.calendar;
    return calendar != null &&
        [
          calendar.on(today),
          ?calendar.nextAfter(today)?.cycle,
        ].any((cycle) => cycle.paydays?.incomeId == id);
  }

  /// How long a period that follows it is. Null for a month.
  static int? _weeks(Recurrence recurrence) => switch (recurrence) {
    Weekly(:final every) => every,
    Monthly() || Yearly() || Once() => null,
  };

  bool _isSameWay(SeriesKind kind) =>
      _isContract &&
      (kind == SeriesKind.bill || kind == SeriesKind.subscription);

  void _pickKind(SeriesKind kind) {
    final wasIncome = _isIncome;
    _kind = kind;
    // The least of one is no most of the other.
    if (wasIncome != _isIncome) _careful = const TypedAmount();
    // A category of what goes out is none of what comes in.
    if (wasIncome != _isIncome) _categoryId = null;
  }

  Future<void> _pickFirst(Day today) async {
    final of = widget.of;
    final least = today.addDays(-SeriesForm.daysBack);
    // What was settled stays. What was agreed can be older than what a new one
    // is given.
    final earliest = of == null
        ? least
        : of.earliest ?? (_was!.first < least ? _was.first : least);
    final day = await pickDay(
      context,
      start: _first ?? today,
      first: earliest,
      last: Day(today.year + 5, 12, 31),
    );
    if (day == null) return;
    touch(() {
      _first = day;
      if (day != Month.of(day).last) _isLastDay = false;
    });
  }

  Widget _payeeField(BuildContext context) {
    final texts = context.texts;
    final typed = foldName(_payee.text);
    final known = [
      if (_payeeFocus.hasFocus && typed.isNotEmpty)
        for (final payee in ref.watch(payeesProvider).value ?? const <Payee>[])
          if (foldName(payee.name).contains(typed) &&
              foldName(payee.name) != typed)
            payee.name,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _payee,
          focusNode: _payeeFocus,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: _isIncome ? texts.payeeOfIncome : texts.seriesWho,
            helperText: _isIncome ? null : texts.seriesWhoHelp,
            helperMaxLines: 3,
          ),
          onChanged: (_) => touch(() {}),
        ),
        if (known.isNotEmpty)
          Chips(
            children: [
              for (final name in known.take(3))
                ActionChip(
                  label: ChipText(name),
                  onPressed: () {
                    _payee.text = name;
                    touch(() {});
                    _payeeFocus.unfocus();
                  },
                ),
            ],
          ),
      ],
    );
  }

  List<Widget> _more(
    BuildContext context,
    Account account,
    Currency currency,
    Day today,
  ) {
    final texts = context.texts;
    final last = Day(today.year + 5, 12, 31);
    return [
      TextField(
        controller: _name,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: texts.accountName,
          helperText: texts.seriesNameHelp,
          helperMaxLines: 3,
        ),
        onChanged: (_) => touch(() {}),
      ),
      if (_isContract) ...[
        if (_asksCharge(currency))
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(texts.seriesUnknownCharge),
            subtitle: Text(texts.seriesUnknownChargeHelp),
            value: _isChargeUnknown,
            onChanged: (isOn) => touch(() => _isChargeUnknown = isOn),
          ),
        FormTitle(texts.seriesTrial),
        _DayLine(
          title: texts.seriesTrialEnd,
          day: _trialEnd,
          today: today,
          first: today.addDays(-SeriesForm.daysBack),
          last: last,
          onChanged: (day) => touch(() => _trialEnd = day),
        ),
        if (_trialEnd != null)
          _Line(
            title: texts.seriesTrialPrice,
            value: _trialAmount.isEmpty
                ? texts.seriesTrialFree
                : context.money(
                    _trialAmount.money(currency),
                    isTyped: !_trialAmount.isKept,
                  ),
            onTap: () async {
              final typed = await askAmount(
                context,
                title: texts.seriesTrialPrice,
                currency: currency,
                start: _trialAmount,
              );
              if (typed != null) touch(() => _trialAmount = typed);
            },
          ),
        FormTitle(texts.seriesLeaving),
        TextField(
          controller: _notice,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          decoration: InputDecoration(
            labelText: texts.seriesNotice,
            helperText: texts.seriesNoticeHelp,
            helperMaxLines: 3,
          ),
          onChanged: (_) => touch(() {}),
        ),
        _DayLine(
          title: texts.seriesCommitment,
          day: _commitmentEnd,
          today: today,
          first: today,
          last: Day(today.year + 10, 12, 31),
          onChanged: (day) => touch(() => _commitmentEnd = day),
        ),
      ],
    ];
  }
}

class _Line extends StatelessWidget {
  const new({required this.title, required this.value, required this.onTap});

  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: Text(value),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

/// A day that may be left out.
class _DayLine extends StatelessWidget {
  const new({
    required this.title,
    required this.day,
    required this.today,
    required this.first,
    required this.last,
    required this.onChanged,
  });

  final String title;
  final Day? day;
  final Day today;
  final Day first;
  final Day last;
  final ValueChanged<Day?> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final day = this.day;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(
        day == null ? texts.seriesNoDay : context.day(day, today: today),
      ),
      trailing: day == null
          ? const Icon(Icons.chevron_right)
          : IconButton(
              tooltip: texts.seriesTakeAway(title),
              icon: const Icon(Icons.close),
              onPressed: () => onChanged(null),
            ),
      onTap: () async {
        final picked = await pickDay(
          context,
          start: day ?? today,
          first: first,
          last: last,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}
