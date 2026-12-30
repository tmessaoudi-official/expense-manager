import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/export/exports.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/lock/gate.dart';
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
    final all = ref.read(categoriesProvider).value ?? <Category>[];
    final chosen = {
      for (final one in all)
        // A group stands for what is in it too.
        if (_categories.contains(one.id) || _categories.contains(one.parentId))
          one,
    };
    return ExportScope(
      from: from,
      to: to,
      accountIds: _accounts.isEmpty ? null : {..._accounts},
      categoryIds: _categories.isEmpty
          ? null
          : {
              for (final one in chosen) one.id,
              // As in a search: it is where the parts without one are.
              if (chosen.any((one) => one.system == .uncategorised)) null,
            },
    );
  }

  /// Whether the app was out of sight since the file was asked for. Whoever is
  /// back may be somebody else.
  var _wasLeft = false;

  late final AppLifecycleListener _leaving;

  @override
  void initState() {
    super.initState();
    _leaving = AppLifecycleListener(onHide: () => _wasLeft = true);
  }

  @override
  void dispose() {
    _leaving.dispose();
    super.dispose();
  }

  /// Closes this page, also from under another one.
  void _leave(NavigatorState navigator) {
    setState(() => _isWorking = false);
    final page = ModalRoute.of(context);
    if (page == null || page.isCurrent) return navigator.pop();
    navigator.removeRoute(page);
  }

  Future<void> _export() async {
    if (_isWorking) return;
    // The file has no lock of its own.
    if (!await isKnown(context, ref) || !mounted) return;
    setState(() {
      _isWorking = true;
      _wasLeft = false;
      _problem = null;
    });
    final texts = context.texts;
    final messenger = undoMessenger(context);
    final navigator = Navigator.of(context);
    final exports = ref.read(exportsProvider);
    String? problem;
    var isMade = false;
    try {
      final file = await exports.make(
        _format,
        language: context.language,
        scope: _scope(),
      );
      isMade = true;
      if (file == null) {
        problem = texts.exportNothing;
      } else if (!mounted || _wasLeft || ref.read(gateProvider) != .open) {
        problem = texts.exportLeft;
      } else if (await exports.keep(file)) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(texts.exportDone)));
        if (mounted) _leave(navigator);
        return;
      }
      // Whatever failed, no file can be trusted.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      problem = isMade ? texts.exportFailed : texts.exportNotMade;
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
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                // All of it is built, so that the page can move to its end.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      Text(texts.exportNotSealed),
                      // What was chosen stays as it is while the file is made.
                      IgnorePointer(
                        ignoring: _isWorking,
                        child: ExcludeFocus(
                          excluding: _isWorking,
                          child: Column(
                            crossAxisAlignment: .stretch,
                            children: [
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
                                      onSelected: (_) =>
                                          _change(() => _format = one),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(switch (_format) {
                                .excel => texts.exportExcelNote,
                                .csv => texts.exportCsvNote,
                                .json => texts.exportJsonNote,
                              }),
                              if (_format != .json) ..._filters(),
                            ],
                          ),
                        ),
                      ),
                      if (_problem case final problem?)
                        Trouble(problem, comesIntoView: true),
                    ],
                  ),
                ),
              ),
              if (_isWorking)
                WorkProgress(sentence: texts.exportWorking)
              else
                SaveBar(
                  label: texts.backupWhere,
                  onSave: () => unawaited(_export()),
                ),
            ],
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
                label: ChipText(account.title),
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
      if (_categories.isNotEmpty || _from != null || _to != null) ...[
        const SizedBox(height: 4),
        Text(texts.exportNoOpenings),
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
