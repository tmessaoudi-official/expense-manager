import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/calendar.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat, toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';

/// "Fin février, l'année suivante": the rule of what arrives on an account
/// (`LED-015` acceptance 7).
extension ExpiryWords on BuildContext {
  String expiry(ExpiryRule? rule) => switch (rule) {
    null => texts.noLastDay,
    ExpiresEachYear(:final yearsAfter) => toBeginningOfSentenceCase(
      texts.expiryEachYear(yearsAfter, dayOfYear(rule)),
    ),
    ExpiresAfter(:final count, unit: .day) => texts.expiryAfterDays(count),
    ExpiresAfter(:final count, unit: .month) => texts.expiryAfterMonths(count),
    ExpiresAfter(:final count, unit: .year) => texts.expiryAfterYears(count),
  };

  /// The day alone, in the middle of a sentence.
  String dayOfYear(ExpiresEachYear rule) {
    final month = DateTime(2024, rule.month);
    if (rule.day >= _last) {
      return texts.expiryEndOf(DateFormat.MMMM(language).format(month));
    }
    final day = DateFormat.MMMMd(language)
        .format(DateTime(2024, rule.month, rule.day));
    return rule.day == 1 ? day.replaceFirst('1', texts.firstOfMonth) : day;
  }
}

/// The 31st of a rule is the last day of any month.
const _last = 31;

/// The one of a French meal card: what is loaded in a year works until the end
/// of February of the next one.
const endOfFebruary = ExpiresEachYear(month: 2, day: _last, yearsAfter: 1);

/// Asks for the rule of an account. Null when it is closed without an answer.
Future<({ExpiryRule? rule})?> pickExpiry(
  BuildContext context,
  ExpiryRule? rule,
) => showSheet(context, _ExpirySheet(rule));

enum _Choice { none, february, yearly, after }

class _ExpirySheet extends ConsumerStatefulWidget {
  const new(this.rule);

  final ExpiryRule? rule;

  @override
  ConsumerState<_ExpirySheet> createState() => _ExpirySheetState();
}

class _ExpirySheetState extends ConsumerState<_ExpirySheet> {
  late _Choice _choice = switch (widget.rule) {
    null => .none,
    endOfFebruary => .february,
    ExpiresEachYear() => .yearly,
    ExpiresAfter() => .after,
  };
  late ExpiresEachYear _yearly = switch (widget.rule) {
    final ExpiresEachYear rule => rule,
    _ => const ExpiresEachYear(month: 12, day: _last),
  };
  late ExpiryUnit _unit = switch (widget.rule) {
    ExpiresAfter(:final unit) => unit,
    _ => .year,
  };
  late final _count = TextEditingController(
    text: switch (widget.rule) {
      ExpiresAfter(:final count) => '$count',
      _ => '1',
    },
  );

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  /// Null when a number is missing, or is too large to mean anything.
  ({ExpiryRule? rule})? get _picked => switch (_choice) {
    .none => (rule: null),
    .february => (rule: endOfFebruary),
    .yearly => (rule: _yearly),
    .after => switch (int.tryParse(_count.text)) {
      final count? when count > 0 && count <= _most(_unit) => (
        rule: ExpiresAfter(count, _unit),
      ),
      _ => null,
    },
  };

  static int _most(ExpiryUnit unit) => switch (unit) {
    .day => 7300,
    .month => 240,
    .year => 20,
  };

  Future<void> _pickDay() async {
    final today = ref.read(todayProvider);
    final shown = _yearly.of(Day(today.year, 1, 1));
    final picked = await pickDay(
      context,
      start: shown,
      first: today.addDays(-366),
      last: Day(today.year + 2, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      _yearly = ExpiresEachYear(
        month: picked.month,
        // The last of a month stays the last one in a leap year.
        day: picked == Month.of(picked).last ? _last : picked.day,
        yearsAfter: _yearly.yearsAfter,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final today = ref.watch(todayProvider);
    final picked = _picked;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        SheetTitle(texts.accountExpiry, more: texts.accountExpiryHelp),
        RadioGroup<_Choice>(
          groupValue: _choice,
          onChanged: (choice) => setState(() => _choice = choice!),
          child: Column(
            children: [
              for (final (choice, name) in [
                (_Choice.none, context.expiry(null)),
                (_Choice.february, context.expiry(endOfFebruary)),
                (_Choice.yearly, texts.expiryYearly),
                (_Choice.after, texts.expiryAfter),
              ])
                RadioListTile(value: choice, title: Text(name)),
            ],
          ),
        ),
        if (_choice == .yearly) ...[
          ListTile(
            title: Text(texts.expiryDay),
            subtitle: Text(
              toBeginningOfSentenceCase(context.dayOfYear(_yearly)),
            ),
            trailing: const Icon(Icons.event_outlined),
            onTap: _pickDay,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Chips(
              children: [
                for (final (years, name) in [
                  (0, texts.expirySameYear),
                  (1, texts.expiryNextYear),
                ])
                  ChoiceChip(
                    showCheckmark: false,
                    label: ChipText(name),
                    selected: _yearly.yearsAfter == years,
                    onSelected: (_) => setState(
                      () => _yearly = ExpiresEachYear(
                        month: _yearly.month,
                        day: _yearly.day,
                        yearsAfter: years,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (_choice == .after)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _count,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: InputDecoration(
                    labelText: texts.expiryCount,
                    errorText: picked == null
                        ? texts.expiryRange(_most(_unit))
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Chips(
                  children: [
                    for (final (unit, name) in [
                      (ExpiryUnit.day, texts.expiryDays),
                      (ExpiryUnit.month, texts.expiryMonths),
                      (ExpiryUnit.year, texts.expiryYears),
                    ])
                      ChoiceChip(
                        showCheckmark: false,
                        label: ChipText(name),
                        selected: _unit == unit,
                        onSelected: (_) => setState(() => _unit = unit),
                      ),
                  ],
                ),
              ],
            ),
          ),
        if (picked?.rule case final rule?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Text(
                texts.expiryExample(
                  context.dayInside(rule.of(today), today: today),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: FilledButton(
            onPressed: picked == null
                ? null
                : () => Navigator.of(context).pop(picked),
            child: Text(texts.expiryChoose),
          ),
        ),
      ],
    );
  }
}
