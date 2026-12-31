import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Once the rule of an account was set or changed, asks whether it holds for
/// the money that was there (`LED-015` acceptance 8). [before] is the rule it
/// had. Asks nothing when there is no such money.
Future<void> dateWhatIsThere(
  BuildContext context,
  WidgetRef ref,
  String accountId, {
  ExpiryRule? before,
}) async {
  final messenger = undoMessenger(context);
  final texts = context.texts;
  final (expiries, newChange) = (
    ref.read(storeProvider).expiries,
    ref.read(changeProvider),
  );
  final what = await expiries.toDate(
    accountId,
    today: ref.read(todayProvider),
    before: before,
  );
  if (what.isNothing || !context.mounted) return;
  final isAgreed = await ask(
    context,
    title: texts.expiryDateAsk,
    body: (context) => [
      if (!what.undated.isZero)
        texts.expiryDateUndated(context.money(what.undated)),
      if (!what.redated.isZero)
        texts.expiryDateRedated(context.money(what.redated)),
      if (!what.passed.isZero)
        texts.expiryDatePassed(context.money(what.passed)),
    ].join('\n\n'),
    yes: texts.expiryDate,
    no: texts.expiryDateNo,
  );
  if (isAgreed != true) return;
  final undo = await expiries.date(accountId, what, newChange());
  offerUndo(
    messenger,
    texts,
    done: (_) => texts.expiryDated,
    onUndo: () => expiries.undate(accountId, undo, newChange()),
  );
}
