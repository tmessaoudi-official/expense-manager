import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/start/start.dart';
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

class _AccountFormState extends ConsumerState<AccountForm> {
  late final _name = TextEditingController(text: widget.account?.name);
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
  late bool _isDebt = widget.account?.opening.isNegative ?? false;
  late bool _isOnBudget = widget.account?.isOnBudget ?? true;
  late Convertibility _convertibility =
      widget.account?.convertibility ?? Convertibility.unknown;
  late bool _showsMore = widget.account != null;
  bool _isCurrencyFixed = false;
  bool _isSaving = false;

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
    setState(() {
      // "14,500" dinars are not "14,500" yen.
      if (picked.storageExponent != _money.storageExponent) {
        _opening = const TypedAmount();
        _isOpeningKnown = false;
      }
      _currency = picked;
    });
  }

  String get _openingName => widget.account == null
      ? context.texts.accountOpening
      : context.texts.accountOpeningBefore;

  Future<void> _typeOpening() async {
    final typed = await askAmount(
      context,
      title: _openingName,
      currency: _money,
      start: _opening,
    );
    if (typed == null) return;
    setState(() {
      _opening = typed;
      _isOpeningKnown = true;
    });
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final before = widget.account;
    final opening = _opening.money(_money);
    setState(() => _isSaving = true);
    final isSaved = await tryToSave(
      context,
      () => saveAccount(
        ref,
        Account(
          id: before?.id,
          name: _name.text.trim(),
          type: _type,
          country: _where.code,
          opening: _isDebt ? -opening : opening,
          openingDay: before?.openingDay ?? ref.read(todayProvider),
          isOpeningKnown: _isOpeningKnown,
          convertibility: _convertibility,
          isOnBudget: _isOnBudget,
          institution: before?.institution,
        ),
        locale: context.moneyLocale,
      ),
    );
    if (isSaved) return navigator.pop();
    if (mounted) setState(() => _isSaving = false);
  }

  Future<void> _archive() async {
    final navigator = Navigator.of(context);
    final messenger = undoMessenger(context);
    final texts = context.texts;
    final id = widget.account!.id!;
    final (accounts, change) = (
      ref.read(storeProvider).accounts,
      ref.read(changeProvider),
    );
    if (widget.account!.isArchived) {
      if (await tryToSave(context, () => accounts.bringBack(id, change()))) {
        navigator.pop();
      }
    } else if (await tryToSave(context, () => accounts.archive(id, change()))) {
      navigator.pop();
      offerUndo(
        messenger,
        texts,
        done: texts.accountArchived,
        onUndo: () => accounts.bringBack(id, change()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final theme = Theme.of(context);
    final account = widget.account;
    final opening = _opening.money(_money);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(
          account == null ? texts.accountNew : texts.accountEdit,
        ),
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
                    onChanged: (_) => setState(() {}),
                  ),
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
                          onSelected: (_) => setState(() {
                            _type = type;
                            if (account == null) {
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
                          ? context.money(_isDebt ? -opening : opening)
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
                      onChanged: (isDebt) => setState(() => _isDebt = isDebt),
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
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(texts.accountOnBudget),
                      subtitle: Text(texts.accountOnBudgetHelp),
                      value: _isOnBudget,
                      onChanged: (value) => setState(() => _isOnBudget = value),
                    ),
                    FormTitle(texts.accountCountry),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final place in Place.values)
                          ChoiceChip(
                            showCheckmark: false,
                            label: Text(switch (place) {
                              Place.france => texts.countryFrance,
                              Place.tunisia => texts.countryTunisia,
                              Place.other => texts.countryOther,
                            }),
                            selected: place == _where,
                            onSelected: (_) => setState(() => _place = place),
                          ),
                      ],
                    ),
                    if (_where == Place.tunisia) ...[
                      FormTitle(texts.accountConvertible),
                      RadioGroup<Convertibility>(
                        groupValue: _convertibility,
                        onChanged: (value) =>
                            setState(() => _convertibility = value!),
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
                          onPressed: _archive,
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
              onSave: _name.text.trim().isEmpty || _isSaving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
