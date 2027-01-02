import 'package:engines/engines.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

/// Asks whether a count of the cash held [entry] already, before it is saved
/// (`LED-010` acceptance 5), or a statement whose difference nobody could
/// explain (`LED-022` acceptance 7). Gives the counts that did, and null when
/// the user closed the question: the entry is not saved then.
Future<List<ExplainedCount>?> askIfCounted(
  BuildContext context,
  CountRepository counts,
  Entry entry, {
  required Day today,
}) async {
  final all = await counts.explainedBy(entry);
  if (!context.mounted) return null;
  return await askWhichCounted(context, all, today: today);
}

/// The same, once it is known which counts can hold the entry.
Future<List<ExplainedCount>?> askWhichCounted(
  BuildContext context,
  List<ExplainedCount> all, {
  required Day today,
}) async {
  final held = <ExplainedCount>[];
  for (final count in all) {
    if (!context.mounted) return null;
    final texts = context.texts;
    final answer = await ask(
      context,
      title: (count.isStatement ? texts.statementHeldAsk : texts.countHeldAsk)(
        count.accountName,
        context.dayInside(count.day, today: today),
      ),
      body: (context) =>
          (count.isStatement ? texts.statementHeldBody : texts.countHeldBody)(
            context.money(count.gap.abs()),
            context.money(count.left.abs()),
          ),
      yes: count.isStatement ? texts.statementHeldYes : texts.countHeldYes,
      no: texts.countHeldNo,
    );
    if (answer == null) return null;
    if (answer) held.add(count);
  }
  return held;
}
