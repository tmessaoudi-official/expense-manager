import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/loans.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Writes what was owed before the app (`LED-020` acceptance 8).
Future<void> openLoanStart(
  BuildContext context, {
  String? person,
  Currency? currency,
}) => openPage(
  context,
  LoanStartForm(person: person, currency: currency),
  isForm: true,
);

class LoanStartForm extends ConsumerStatefulWidget {
  const new({this.person, this.currency, super.key});

  final String? person;
  final Currency? currency;

  @override
  ConsumerState<LoanStartForm> createState() => _LoanStartFormState();
}

class _LoanStartFormState extends ConsumerState<LoanStartForm> with SavingForm {
  late String? _person = widget.person;
  late Currency _currency =
      widget.currency ??
      ref.read(ownerProvider).value?.reportingCurrency ??
      usualCurrencies.first;
  var _typed = const TypedAmount();
  var _isOwedToYou = true;
  Day? _day;

  Future<void> _pickPerson() async {
    final picked = await pickPersonAmong(
      context,
      names: offeredForLoan(ref.read(loansProvider).value ?? const [], [
        for (final one in ref.read(peopleProvider).value ?? const <PaidFor>[])
          one.name,
      ], currency: _currency),
      chosen: _person,
    );
    if (picked != null && mounted) touch(() => _person = picked);
  }

  Future<void> _type() async {
    final typed = await askAmount(
      context,
      title: context.texts.loanStartAmount,
      currency: _currency,
      start: _typed,
    );
    if (typed != null && mounted) touch(() => _typed = typed);
  }

  Future<void> _pickCurrency() async {
    final picked = await pickCurrency(context, selected: _currency);
    if (picked == null || !mounted || picked == _currency) return;
    touch(() {
      _currency = picked;
      _typed = const TypedAmount();
    });
  }

  Future<void> _pickDay(Day today) async {
    final picked = await pickDay(context, start: _day ?? today, last: today);
    if (picked != null && mounted) touch(() => _day = picked);
  }

  Future<void> _save(Day today) async {
    final amount = _typed.money(_currency);
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    String? id;
    final isDone = await saveAndClose(
      () async => id = await store.loans.start(
        _person!,
        _isOwedToYou ? amount : -amount,
        _day ?? today,
        change(),
      ),
    );
    if (!isDone) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.loanStartDone,
      onUndo: () => store.loans.undoStart(id!, change()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Whoever was named elsewhere is offered: read while the form is open.
    ref
      ..watch(peopleProvider)
      ..watch(loansProvider);
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final amount = _typed.money(_currency);
    final gap = _person == null
        ? texts.gapPerson
        : amount.isZero
        ? texts.gapAmount
        : null;
    Widget field(String title, String? value, VoidCallback? onTap) => ListTile(
      title: Text(title),
      subtitle: Text(value ?? texts.toFillIn),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.loanStart),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(texts.loanStartHelp),
                          const SizedBox(height: 8),
                          Chips(
                            children: [
                              for (final (isOwedToYou, text) in [
                                (true, texts.loanStartThem),
                                (false, texts.loanStartYou),
                              ])
                                ChoiceChip(
                                  label: ChipText(text),
                                  showCheckmark: false,
                                  selected: _isOwedToYou == isOwedToYou,
                                  onSelected: (_) =>
                                      touch(() => _isOwedToYou = isOwedToYou),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    field(
                      texts.loanStartWho,
                      _person,
                      // The page it came from is the one of that person.
                      widget.person == null ? _pickPerson : null,
                    ),
                    field(
                      texts.loanStartAmount,
                      amount.isZero
                          ? null
                          : context.money(amount, isTyped: true),
                      _type,
                    ),
                    field(
                      texts.accountCurrency,
                      context.currencyName(_currency),
                      _pickCurrency,
                    ),
                    field(
                      texts.loanStartDay,
                      context.dayInside(_day ?? today, today: today),
                      () => _pickDay(today),
                    ),
                  ],
                ),
              ),
              SaveBar(
                label: gap,
                onSave: gap != null || isSaving ? null : () => _save(today),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
