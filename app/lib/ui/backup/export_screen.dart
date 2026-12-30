import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/export/exports.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/entry/period_chips.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/who_is_there.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Writes the entries in a file that other programs read (`TRU-003`).
class ExportScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  ExportFormat _format = .excel;
  Day? _from;
  Day? _to;
  final Set<String> _accounts = {};
  final Set<String> _categories = {};
  bool _isWorking = false;
  String? _problem;

  ExportScope _scope() {
    var (from, to) = (_from, _to);
    if (from != null && to != null && from > to) (from, to) = (to, from);
    return ExportScope(
      from: from,
      to: to,
      accountIds: _accounts.isEmpty ? null : {..._accounts},
      categoryIds: _categories.isEmpty
          ? null
          : {
              ..._categories,
              // A group stands for what is in it too.
              for (final one
                  in ref.read(categoriesProvider).value ?? <Category>[])
                if (_categories.contains(one.parentId)) one.id!,
            },
    );
  }

  Future<void> _export() async {
    if (_isWorking) return;
    // The file has no lock of its own.
    if (!await isKnown(context, ref) || !mounted) return;
    setState(() {
      _isWorking = true;
      _problem = null;
    });
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final navigator = Navigator.of(context);
    final exports = ref.read(exportsProvider);
    String? problem;
    try {
      final file = await exports.make(
        _format,
        language: context.language,
        scope: _scope(),
      );
      if (file == null) {
        problem = texts.exportNothing;
      } else if (await exports.keep(file)) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(texts.exportDone)));
        if (mounted) navigator.pop();
        return;
      }
      // Whatever failed, no file can be trusted.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      problem = texts.exportFailed;
    }
    if (mounted) {
      setState(() {
        _isWorking = false;
        _problem = problem;
      });
    }
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _problem = null;
  });

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return PopScope(
      canPop: !_isWorking,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !_isWorking,
          title: PageTitle(texts.exportTitle),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Text(texts.exportNotSealed),
            FormTitle(texts.exportFormat),
            Chips(
              children: [
                for (final (one, name) in [
                  (ExportFormat.excel, texts.exportExcel),
                  (ExportFormat.csv, texts.exportCsv),
                  (ExportFormat.json, texts.exportJson),
                ])
                  ChoiceChip(
                    showCheckmark: false,
                    label: ChipText(name),
                    selected: one == _format,
                    onSelected: (_) => _change(() => _format = one),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _format == .json ? texts.exportJsonNote : texts.exportRowsNote,
            ),
            if (_format != .json) ..._filters(),
            if (_problem case final problem?) Trouble(problem),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: SaveBar(
            label: _isWorking ? texts.exportWorking : texts.backupWhere,
            onSave: _isWorking ? null : () => unawaited(_export()),
          ),
        ),
      ),
    );
  }

  List<Widget> _filters() {
    final texts = context.texts;
    final accounts = ref.watch(accountsProvider).value ?? <AccountBalance>[];
    final categories = ref.watch(categoriesProvider).value ?? <Category>[];
    return [
      const SizedBox(height: 12),
      Text(texts.exportEverything),
      FormTitle(texts.filterDays),
      PeriodChips(
        from: _from,
        to: _to,
        onChanged: (from, to) => _change(() {
          _from = from;
          _to = to;
        }),
      ),
      if (accounts.length > 1) ...[
        FormTitle(texts.accountsTitle),
        Chips(
          children: [
            for (final AccountBalance(:account) in accounts)
              FilterChip(
                label: ChipText(account.name),
                selected: _accounts.contains(account.id),
                onSelected: (isOn) => _change(
                  () => isOn
                      ? _accounts.add(account.id!)
                      : _accounts.remove(account.id),
                ),
              ),
          ],
        ),
      ],
      FormTitle(texts.categoriesTitle),
      Chips(
        children: [
          for (final one in categories)
            if (_categories.contains(one.id))
              InputChip(
                label: ChipText(one.nameIn(context.language)),
                deleteButtonTooltipMessage: texts.removeFilter(
                  one.nameIn(context.language),
                ),
                onDeleted: () => _change(() => _categories.remove(one.id)),
              ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: ChipText(texts.pickCategory),
            onPressed: () => unawaited(_pickCategory()),
          ),
        ],
      ),
      if (_categories.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(texts.exportNoTransfers),
      ],
    ];
  }

  Future<void> _pickCategory() async {
    final picked = await pickCategory(
      context,
      kinds: const [CategoryKind.expense, CategoryKind.income],
      without: {..._categories},
      isToFind: true,
    );
    if (picked != null && mounted) _change(() => _categories.add(picked));
  }
}
