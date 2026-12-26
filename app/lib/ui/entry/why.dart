import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Why an entry has its category, in one line (`RUL-004`). Null when there is
/// nothing to say.
String? whyWords(BuildContext context, Why why) {
  final texts = context.texts;
  final words = why.words.join(', ');
  return switch (why.source) {
    CategorySource.user => texts.whyUser,
    CategorySource.payeeDefault => texts.whyUsual,
    CategorySource.learned => texts.whyLearned,
    CategorySource.words => texts.whyWords(words),
    CategorySource.starter => texts.whyStarter(words),
    CategorySource.imported => texts.whyImported,
    CategorySource.rule || CategorySource.none => null,
  };
}

/// The same line, under the category it is about. A screen reader says it when
/// it changes: it may be out of sight then.
class WhyLine extends StatelessWidget {
  const new(this.why, {super.key});

  final Why why;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final words = whyWords(context, why);
    return Semantics(
      liveRegion: true,
      child: words == null
          ? const SizedBox.shrink()
          : WholeWords(
              words,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
    );
  }
}
