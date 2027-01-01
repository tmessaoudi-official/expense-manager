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

/// What an account really holds, where the file says something else.
class MovingBalanceForm extends ConsumerStatefulWidget {
  const new(this.use, {super.key});

  final FormerAccountUse use;

  @override
  ConsumerState<MovingBalanceForm> createState() => _MovingBalanceFormState();
}

class _MovingBalanceFormState extends ConsumerState<MovingBalanceForm>
    with SavingForm {
  /// What is there goes with the first digit.
  late var _typed = TypedAmount.guess(widget.use.balance);
  late bool _isNegative = widget.use.balance.isNegative;

  Money? get _real {
    if (_typed.isEmpty) return null;
    final typed = _typed.money(widget.use.balance.currency);
    return _isNegative ? -typed : typed;
  }

  Future<void> _type() async {
    final typed = await askAmount(
      context,
      title: context.texts.movingReal,
      currency: widget.use.balance.currency,
      start: _typed,
    );
    if (typed != null && mounted) touch(() => _typed = typed);
  }

  /// With null it holds what its rows come to.
  Future<void> _keep(Money? real) => saveAndClose(() async {
    final draft = ref.read(movingDeskProvider);
    if (draft == null) return;
    await ref
        .read(movingDeskProvider.notifier)
        .change(draft.withRealBalance(widget.use.account.id, real));
  });

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final real = _real;
    final isSaid =
        ref
            .watch(movingDeskProvider)
            ?.choices
            .realBalances
            .containsKey(widget.use.account.id) ??
        false;
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(widget.use.account.name.trim()),
          actions: const [AmountsEye(), SizedBox(width: 8)],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    ListTile(
                      title: Text(texts.movingReal),
                      subtitle: Text(
                        real == null
                            ? texts.toFillIn
                            : context.money(real, isTyped: !_typed.isKept),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _type,
                    ),
                    if (real != null && !real.isZero)
                      SwitchListTile(
                        title: Text(texts.statementNegative),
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
                label: real == null ? texts.movingReal : null,
                onSave: real == null || isSaving ? null : () => _keep(real),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
