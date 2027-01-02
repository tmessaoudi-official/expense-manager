import 'package:engines/engines.dart';
import 'package:expense_manager/moving/moving_desk.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What an account really holds, where the file says something else: [now] is
/// what it would hold.
Future<void> openRealBalance(
  BuildContext context,
  FormerAccountUse use, {
  Money? now,
}) => openPage(
  context,
  MovingSumForm(
    title: use.name,
    label: context.texts.movingReal,
    minus: context.texts.statementNegative,
    start: now ?? use.balance,
    isSaid: (draft) => draft.choices.realBalances.containsKey(use.account.id),
    keep: (draft, real) => draft.withRealBalance(use.account.id, real),
  ),
  isForm: true,
);

/// A sum that the user says, where the file says another one.
class MovingSumForm extends ConsumerStatefulWidget {
  const new({
    required this.title,
    required this.label,
    required this.minus,
    required this.start,
    required this.keep,
    this.isSaid,
    this.help,
    super.key,
  });

  final String title;
  final String label;

  /// What the switch says that puts it below zero.
  final String minus;
  final Money start;

  /// What is said of the sum. It may hold amounts.
  final String Function(BuildContext context)? help;

  /// Whether the user said it, and can go back to the file. Null when they
  /// cannot.
  final bool Function(MovingDraft draft)? isSaid;

  /// With null it is what the file says.
  final MovingDraft Function(MovingDraft draft, Money? sum) keep;

  @override
  ConsumerState<MovingSumForm> createState() => _MovingSumFormState();
}

class _MovingSumFormState extends ConsumerState<MovingSumForm> with SavingForm {
  /// What is there goes with the first digit.
  late var _typed = TypedAmount.guess(widget.start.abs());
  late bool _isNegative = widget.start.isNegative;

  Money? get _sum {
    if (_typed.isEmpty) return null;
    final typed = _typed.money(widget.start.currency);
    return _isNegative ? -typed : typed;
  }

  Future<void> _type() async {
    final typed = await askAmount(
      context,
      title: widget.label,
      currency: widget.start.currency,
      start: _typed,
    );
    if (typed != null && mounted) touch(() => _typed = typed);
  }

  Future<void> _keep(Money? sum) => saveAndClose(() async {
    final draft = ref.read(movingDeskProvider);
    if (draft == null) return;
    await ref.read(movingDeskProvider.notifier).change(widget.keep(draft, sum));
  });

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final sum = _sum;
    final isSaid = switch (ref.watch(movingDeskProvider)) {
      final draft? => widget.isSaid?.call(draft) ?? false,
      null => false,
    };
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(widget.title),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    if (widget.help case final help?) MovingNote(help(context)),
                    ListTile(
                      title: Text(widget.label),
                      subtitle: Text(
                        sum == null
                            ? texts.toFillIn
                            : context.money(sum, isTyped: !_typed.isKept),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _type,
                    ),
                    if (sum != null && !sum.isZero)
                      SwitchListTile(
                        title: Text(widget.minus),
                        value: _isNegative,
                        onChanged: (value) => touch(() => _isNegative = value),
                      ),
                    if (isSaid)
                      MovingAction(
                        texts.movingAsFile,
                        onPressed: isSaving ? null : () => _keep(null),
                      ),
                  ],
                ),
              ),
              SaveBar(
                label: sum == null ? widget.label : null,
                onSave: sum == null || isSaving ? null : () => _keep(sum),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
