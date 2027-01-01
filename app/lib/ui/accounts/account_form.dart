import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/moved.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/card_use.dart';
import 'package:expense_manager/ui/accounts/date_what_is_there.dart';
import 'package:expense_manager/ui/accounts/last_day.dart';
import 'package:expense_manager/ui/accounts/limits_fields.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Opens the form of a new account, or of [account] (`LED-001`).
Future<void> openAccountForm(BuildContext context, [Account? account]) =>
    openPage(context, AccountForm(account: account), isForm: true);

class AccountForm extends ConsumerStatefulWidget {
  const new({this.account, super.key});

  final Account? account;

  @override
  ConsumerState<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<AccountForm> with SavingForm {
  late final _name = TextEditingController(text: widget.account?.name);
  late final _owner = TextEditingController(text: widget.account?.owner);
  late AccountType _type = widget.account?.type ?? AccountType.current;
  Currency? _currency;
  late Place? _place = switch (widget.account) {
    final account? => Place.of(account.country),
    null => null,
  };
  late TypedAmount _opening = switch (widget.account) {
    Account(isOpeningKnown: true, :final opening) => TypedAmount.of(opening),
    _ => const TypedAmount(),
  };
  late bool _isOpeningKnown = widget.account?.isOpeningKnown ?? false;
  late bool _isDebt = switch (widget.account) {
    // A loan whose balance was not given yet is owed like any other.
    Account(isOpeningKnown: false, :final type) => type == AccountType.loan,
    final account => account?.opening.isNegative ?? false,
  };
  late bool _isOnBudget = widget.account?.isOnBudget ?? true;
  late LimitsTyped _limits = switch (widget.account) {
    final account? => LimitsTyped.of(account.limits, account.currency),
    null => const LimitsTyped(),
  };

  /// What its card must be used for each month, and what a month without it
  /// costs (`LED-018`).
  late MonthlyUse? _use = widget.account?.monthlyUse;
  late TypedAmount _fee = switch (widget.account?.monthlyFee) {
    final fee? => TypedAmount.of(fee),
    null => const TypedAmount(),
  };

  late final _onlyAt = TextEditingController(text: _limits.onlyAt);
  late Day? _openingUntil = widget.account?.openingExpiresOn;

  /// The user gave that day, or said that there is none.
  bool _isUntilChosen = false;

  /// Whether it counted in what can be spent before it had limits.
  bool _wasOnBudget = true;

  /// The user said themselves whether it counts.
  bool _isCountChosen = false;
  late Convertibility _convertibility =
      widget.account?.convertibility ?? Convertibility.unknown;
  late bool _showsMore = widget.account != null;
  bool _isCurrencyFixed = false;

  @override
  void initState() {
    super.initState();
    if (widget.account?.id case final id?) {
      unawaited(_readFixed(id));
    }
  }

  Future<void> _readFixed(String id) async {
    final isFixed = await ref.read(storeProvider).accounts.isCurrencyFixed(id);
    if (mounted) setState(() => _isCurrencyFixed = isFixed);
  }

  @override
  void dispose() {
    _name.dispose();
    _owner.dispose();
    _onlyAt.dispose();
    super.dispose();
  }

  Currency get _money =>
      _currency ??
      widget.account?.currency ??
      currencyOfPhone(context.phoneCountry);

  /// The country follows the currency until the user says otherwise.
  Place get _where => _place ?? Place.ofCurrency(_money);

  Future<void> _pickCurrency() async {
    final picked = await pickCurrency(context, selected: _money);
    if (picked == null) return;
    touch(() {
      // "14,500" dinars are not "14,500" yen.
      if (picked.storageExponent != _money.storageExponent) {
        _opening = const TypedAmount();
        _isOpeningKnown = false;
      }
      if (picked.code != _money.code) {
        _limits = _limits.copyWith(
          dayMost: const TypedAmount(),
          restId: () => null,
        );
        _fee = const TypedAmount();
      }
      _currency = picked;
    });
  }

  String get _openingName => switch (widget.account) {
    null => context.texts.accountOpening,
    Account(:final openingDay) => context.texts.accountOpeningBefore(
      context.dayInside(openingDay, today: ref.read(todayProvider)),
    ),
  };

  Future<void> _typeOpening() async {
    final typed = await askAmount(
      context,
      title: _openingName,
      currency: _money,
      start: _opening,
    );
    if (typed == null) return;
    touch(() {
      _opening = typed;
      _isOpeningKnown = true;
    });
  }

  /// Only an account in Tunisia is asked about, and only there it matters.
  bool get _isAsked => _where == Place.tunisia;

  /// "Me" in each language of the app: the user may change it later.
  static final Set<String> _me = {
    for (final locale in AppLocalizations.supportedLocales)
      foldName(lookupAppLocalizations(locale).accountOwnerMe),
  };

  /// Null when it is the user's own, also when they wrote that in words.
  String? get _ownerName {
    final typed = _owner.text.trim();
    return typed.isEmpty || _me.contains(foldName(typed)) ? null : typed;
  }

  /// The account as it is typed. A loan has no limits: nobody pays with it.
  Account get _typed {
    final before = widget.account;
    final opening = _opening.money(_money);
    final today = ref.read(todayProvider);
    final openingDay = before?.openingDay ?? today;
    final use = Account.canAskUse(_type) ? _use : null;
    final fee = _fee.money(_money);
    return Account(
      id: before?.id,
      name: _name.text.trim(),
      type: _type,
      country: _where.code,
      opening: _isDebt ? -opening : opening,
      openingDay: openingDay,
      isOpeningKnown: _isOpeningKnown,
      convertibility: _isAsked ? _convertibility : Convertibility.unknown,
      isOnBudget: _isOnBudget,
      institution: before?.institution,
      owner: _ownerName,
      limits: _type == AccountType.loan ? null : _limits.toLimits(_money),
      openingExpiresOn: _canHaveUntil ? _until(openingDay) : null,
      monthlyUse: use,
      monthlyFee: use == null || fee.isZero ? null : fee,
    );
  }

  /// Only money that is there can have a last day of use, on an account that
  /// has limits (`LED-015`).
  bool get _hasOpeningUntil => _limits.isOn && _canHaveUntil;

  /// Without limits nobody asks for that day, and it is kept.
  bool get _canHaveUntil =>
      _type != AccountType.loan &&
      _isOpeningKnown &&
      !_isDebt &&
      !_opening.money(_money).isZero;

  /// A balance of zero, or a debt, was none to give a day to.
  bool get _hadOpening => switch (widget.account) {
    Account(isOpeningKnown: true, :final opening) =>
      !opening.isZero && !opening.isNegative,
    _ => false,
  };

  /// What the user said, what was saved with the balance, or what the rule
  /// gives to a balance that is new.
  Day? _until(Day openingDay) => _isUntilChosen || _hadOpening
      ? _openingUntil
      : _limits.isOn
      ? _limits.expiry?.of(openingDay)
      : null;

  /// What the form was opened on, or what it saved last.
  late Account? _opened = widget.account;

  Future<void> _write() async {
    final before = widget.account;
    final typed = _typed;
    final locale = context.moneyLocale;
    final store = ref.read(storeProvider);
    final id = await store.together(() async {
      if (_opened case final opened?) {
        final now = await store.accounts.read(opened.id!);
        if (now == null || !now.isStill(opened)) throw const FormMoved();
      }
      return await saveAccount(ref, typed, locale: locale);
    });
    _opened = await store.accounts.read(id);
    final (was, rule) = (before?.limits?.expiry, typed.limits?.expiry);
    // Nothing is asked of an account that is put away: each day stays as it is.
    if (before == null || before.isArchived) return;
    if (rule == null || rule == was || !mounted) return;
    // What was dated before a failure stays to be taken back.
    final undate = await dateWhatIsThere(context, ref, id, before: was);
    if (undate == null) return;
    _undate = undate;
    // The balance it began with has its day too: another try is no other form.
    _opened = await store.accounts.read(id);
    _openingUntil = _opened?.openingExpiresOn;
  }

  /// Takes back the days that were given to what was there.
  Future<void> Function()? _undate;

  Future<void> _save() async {
    final (texts, messenger) = (context.texts, undoMessenger(context));
    if (!await saveAndClose(_write)) return;
    if (_undate case final undate?) {
      offerUndo(
        messenger,
        texts,
        done: (_) => texts.expiryDated,
        onUndo: undate,
      );
    }
  }

  /// What is still needed before the account is saved.
  String? get _gap => switch (_limits) {
    _ when _name.text.trim().isEmpty => context.texts.gapAccountName,
    _ when _type == AccountType.loan || !_limits.isOn => null,
    _ when _limits.isEmptyIn(_money) => context.texts.gapLimits,
    LimitsTyped(beyond: .rest, restId: null) => context.texts.gapRest,
    _ => null,
  };

  /// Money that is limited is no money to spend freely: it is counted apart,
  /// until the user says otherwise.
  void _limit(LimitsTyped limits) => touch(() {
    // One that has some already was put apart, or not, by the user.
    if (widget.account?.limits == null && !_isCountChosen) {
      if (limits.isOn && !_limits.isOn) {
        _wasOnBudget = _isOnBudget;
        _isOnBudget = false;
      } else if (!limits.isOn && _limits.isOn) {
        _isOnBudget = _wasOnBudget;
      }
    }
    _limits = limits;
  });

  Future<void> _archive() async {
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final Account(:id!, :isArchived) = widget.account!;
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final accounts = store.accounts;
    final canWrite = _gap == null;
    final isDone = await saveAndClose(
      asks: canWrite ? null : mayLeave,
      () async {
        if (isTouched && canWrite) {
          await _write();
        }
        await (isArchived
            ? accounts.bringBack(id, change())
            : accounts.archive(id, change()));
      },
    );
    if (!isDone || isArchived) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => [
        texts.accountArchived,
        if (_undate != null) texts.expiryDated,
      ].join(' · '),
      onUndo: () => store.together(() async {
        await accounts.bringBack(id, change());
        await _undate?.call();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final account = widget.account;
    final opening = _opening.money(_money);
    final all = ref.watch(accountsProvider).value ?? const <AccountBalance>[];
    final owners = <String>{for (final held in all) ?held.account.owner};
    final typed = _typed;
    return guarded(
      Scaffold(
        appBar: AppBar(
          title: PageTitle(
            account == null ? texts.accountNew : texts.accountEdit,
          ),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: texts.accountName,
                        hintText: texts.accountNameHint,
                        hintMaxLines: 4,
                      ),
                      onChanged: (_) => touch(() {}),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _owner,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: texts.accountOwner,
                        hintText: texts.accountOwnerMe,
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      onChanged: (_) => touch(() {}),
                    ),
                    if (owners.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Chips(
                        children: [
                          for (final owner in [null, ...owners])
                            ChoiceChip(
                              showCheckmark: false,
                              label: ChipText(owner ?? texts.accountOwnerMe),
                              selected: owner == _ownerName,
                              onSelected: (_) =>
                                  touch(() => _owner.text = owner ?? ''),
                            ),
                        ],
                      ),
                    ],
                    FormTitle(texts.accountType),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final type in AccountType.values)
                          ChoiceChip(
                            avatar: Icon(accountIcon(type).icon, size: 18),
                            showCheckmark: false,
                            label: Text(accountTypeName(texts, type)),
                            selected: type == _type,
                            onSelected: (_) => touch(() {
                              _type = type;
                              if (account == null || !_isOpeningKnown) {
                                _isDebt = type == AccountType.loan;
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(texts.accountCurrency),
                      subtitle: Text(
                        _isCurrencyFixed
                            ? texts.accountCurrencyFixed(
                                context.currencyName(_money),
                              )
                            : context.currencyName(_money),
                      ),
                      trailing: _isCurrencyFixed
                          ? const Icon(Icons.lock_outline)
                          : const Icon(Icons.chevron_right),
                      onTap: _isCurrencyFixed ? null : _pickCurrency,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_openingName),
                      subtitle: Text(
                        _isOpeningKnown
                            ? context.money(
                                _isDebt ? -opening : opening,
                                isTyped: !_opening.isKept,
                              )
                            : texts.accountOpeningUnknown,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _typeOpening,
                    ),
                    if (_isOpeningKnown && !opening.isZero)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(texts.accountDebt),
                        value: _isDebt,
                        onChanged: (isDebt) => touch(() => _isDebt = isDebt),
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
                    else ...[
                      if (_type != AccountType.loan)
                        LimitsFields(
                          limits: _limits,
                          currency: _money,
                          others: [
                            for (final held in all)
                              if (held.account.covers(typed)) held.account,
                          ],
                          rest: all
                              .where(
                                (held) => held.account.id == _limits.restId,
                              )
                              .firstOrNull
                              ?.account,
                          place: _onlyAt,
                          onChanged: _limit,
                        ),
                      if (_hasOpeningUntil)
                        LastDayTile(
                          title: texts.accountBalanceUntil,
                          day: typed.openingExpiresOn,
                          first: typed.openingDay,
                          onChanged: (day) => touch(() {
                            _openingUntil = day;
                            _isUntilChosen = true;
                          }),
                        ),
                      if (Account.canAskUse(_type))
                        CardUseFields(
                          use: _use,
                          fee: _fee,
                          currency: _money,
                          onUse: (use) => touch(() => _use = use),
                          onFee: (fee) => touch(() => _fee = fee),
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(texts.accountOnBudget),
                        subtitle: Text(texts.accountOnBudgetHelp),
                        value: _isOnBudget,
                        onChanged: (value) => touch(() {
                          _isOnBudget = value;
                          _isCountChosen = true;
                        }),
                      ),
                      FormTitle(texts.accountCountry),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final place in Place.values)
                            ChoiceChip(
                              showCheckmark: false,
                              label: Text(context.placeName(place)),
                              selected: place == _where,
                              onSelected: (_) => touch(() => _place = place),
                            ),
                        ],
                      ),
                      if (_isAsked) ...[
                        FormTitle(texts.accountConvertible),
                        RadioGroup<Convertibility>(
                          groupValue: _convertibility,
                          onChanged: (value) =>
                              touch(() => _convertibility = value!),
                          child: Column(
                            children: [
                              for (final value in Convertibility.values)
                                RadioListTile(
                                  contentPadding: EdgeInsets.zero,
                                  value: value,
                                  title: Text(switch (value) {
                                    Convertibility.convertible =>
                                      texts.convertible,
                                    Convertibility.localOnly => texts.localOnly,
                                    Convertibility.blocked => texts.blocked,
                                    Convertibility.unknown =>
                                      texts.convertibleUnknown,
                                  }),
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (account != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          account.isArchived
                              ? texts.accountArchivedHelp
                              : texts.accountArchiveHelp,
                          style: theme.textTheme.bodyMedium,
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: isSaving ? null : _archive,
                            child: Text(
                              account.isArchived
                                  ? texts.bringBack
                                  : texts.archive,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              SaveBar(
                onSave: _gap != null || isSaving ? null : _save,
                label: _gap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
