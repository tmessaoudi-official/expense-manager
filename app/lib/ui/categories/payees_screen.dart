import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// Who the money goes to and comes from (`SCR-020`, `LED-007`).
class PayeesScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PayeesScreen> createState() => _PayeesScreenState();
}

class _PayeesScreenState extends ConsumerState<PayeesScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final list = ref.watch(payeesProvider);
    final all = list.value ?? const <Payee>[];
    final wanted = foldName(_search);
    final shown = [
      for (final payee in all)
        if (foldName(payee.name).contains(wanted)) payee,
    ];
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.payeesTitle)),
      body: list.hasError
          ? Message(sentence: texts.notRead)
          : all.isEmpty && list.hasValue
          ? Message(sentence: texts.payeesEmpty)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: texts.search,
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (text) => setState(() => _search = text),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, index) => _Tile(shown[index]),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Tile extends ConsumerWidget {
  const new(this.payee);

  final Payee payee;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LedgerTile(
    title: payee.name,
    subtitle: ref.categoryName(context, payee.usualCategoryId),
    onTap: () => openPage(context, PayeeForm(payee), isForm: true),
  );
}

extension on WidgetRef {
  String? categoryName(BuildContext context, String? id) =>
      watch(categoriesProvider).value
          ?.where((category) => category.id == id)
          .firstOrNull
          ?.nameIn(context.language);
}

class PayeeForm extends ConsumerStatefulWidget {
  const new(this.payee, {super.key});

  final Payee payee;

  @override
  ConsumerState<PayeeForm> createState() => _PayeeFormState();
}

class _PayeeFormState extends ConsumerState<PayeeForm> with SavingForm {
  late final _name = TextEditingController(text: widget.payee.name);
  late String? _categoryId = widget.payee.usualCategoryId;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    final folded = foldName(name);
    final same = (ref.read(payeesProvider).value ?? const <Payee>[]).where(
      (payee) => payee.id != widget.payee.id && foldName(payee.name) == folded,
    );
    // Two payees never have one name: they are one.
    if (same.firstOrNull case final other?) return await _mergeInto(other);
    await saveAndClose(
      () => store.together(() async {
        if (name != widget.payee.name) {
          await store.payees.rename(widget.payee.id, name, change());
        }
        if (_categoryId != widget.payee.usualCategoryId) {
          await store.payees.setUsualCategory(
            widget.payee.id,
            _categoryId,
            change(),
          );
        }
      }),
    );
  }

  Future<void> _merge() async {
    final others = [
      for (final payee in ref.read(payeesProvider).value ?? const <Payee>[])
        if (payee.id != widget.payee.id) payee,
    ];
    final other = await pickPayee(context, others);
    if (other != null && mounted) await _mergeInto(other);
  }

  Future<void> _mergeInto(Payee other) async {
    final texts = context.texts;
    final isSure = await confirm(
      context,
      title: texts.mergeTitle(widget.payee.name, other.name),
      body: texts.payeeMergeBody(widget.payee.name, other.name),
      action: texts.merge,
    );
    if (!isSure) return;
    final (store, change) = (ref.read(storeProvider), ref.read(changeProvider));
    await saveAndClose(
      () => store.together(() async {
        await store.payees.merge(
          from: widget.payee.id,
          into: other.id,
          change: change(),
        );
        // Chosen just now, for what is one payee from here on.
        if (_categoryId != widget.payee.usualCategoryId) {
          await store.payees.setUsualCategory(other.id, _categoryId, change());
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final aliases = widget.payee.aliases;
    return guarded(
      Scaffold(
        appBar: AppBar(title: PageTitle(widget.payee.name)),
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
                      decoration: InputDecoration(labelText: texts.payeeName),
                      onChanged: (_) => touch(() {}),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(texts.payeeUsualCategory),
                      subtitle: Text(
                        ref.categoryName(context, _categoryId) ??
                            texts.payeeNoUsualCategory,
                      ),
                      trailing: _categoryId == null
                          ? const Icon(Icons.chevron_right)
                          : IconButton(
                              tooltip: texts.payeeForgetCategory,
                              icon: const Icon(Icons.close),
                              onPressed: () => touch(() => _categoryId = null),
                            ),
                      onTap: () async {
                        final picked = await pickCategory(
                          context,
                          kinds: const [
                            CategoryKind.expense,
                            CategoryKind.income,
                          ],
                          selected: _categoryId,
                        );
                        if (picked != null) touch(() => _categoryId = picked);
                      },
                    ),
                    if (aliases.isNotEmpty) ...[
                      FormTitle(texts.payeeAliases),
                      for (final alias in aliases) Text(alias),
                    ],
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: isSaving ? null : _merge,
                        child: Text(texts.mergeInto),
                      ),
                    ),
                  ],
                ),
              ),
              SaveBar(
                onSave: _name.text.trim().isEmpty || isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
