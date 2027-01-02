import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

LookIcon accountIcon(AccountType type) => switch (type) {
  AccountType.cash => LookIcon.cash,
  AccountType.current => LookIcon.bank,
  AccountType.savings => LookIcon.savings,
  AccountType.card => LookIcon.card,
  AccountType.wallet => LookIcon.wallet,
  AccountType.loan => LookIcon.loan,
};

String accountTypeName(AppLocalizations texts, AccountType type) =>
    switch (type) {
      AccountType.cash => texts.typeCash,
      AccountType.current => texts.typeCurrent,
      AccountType.savings => texts.typeSavings,
      AccountType.card => texts.typeCard,
      AccountType.wallet => texts.typeWallet,
      AccountType.loan => texts.typeLoan,
    };

/// A sheet from the bottom, above the keyboard.
Future<T?> showSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => Padding(
        // Stays above the keyboard.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: child,
      ),
    );

/// The identifier of the account picked, or null.
Future<String?> pickAccount(
  BuildContext context, {
  required List<Account> accounts,
  String? selected,
}) => showSheet(
  context,
  ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.only(bottom: 16),
    children: [
      for (final account in accounts)
        Builder(
          builder: (context) => ListTile(
            leading: LookBadge(
              icon: accountIcon(account.type),
              colour: LookColour.blue,
            ),
            title: Text(account.title),
            subtitle: Text(context.currencyName(account.currency)),
            selected: account.id == selected,
            trailing: account.id == selected ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context).pop(account.id),
          ),
        ),
    ],
  ),
);

/// Where a purchase was made, or null when nothing was picked.
Future<Place?> pickPlace(BuildContext context, {required Place selected}) =>
    showSheet(
      context,
      ListView(
        shrinkWrap: true,
        children: [
          for (final place in Place.values)
            Builder(
              builder: (context) => ListTile(
                title: Text(context.placeName(place)),
                selected: place == selected,
                trailing: place == selected ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(place),
              ),
            ),
        ],
      ),
    );

/// The identifier of the category picked among [kinds], or null. [isToFind] is
/// for entries that are there already: some are in an archived one.
Future<String?> pickCategory(
  BuildContext context, {
  required List<CategoryKind> kinds,
  String? selected,
  Set<String> without = const {},
  bool isToFind = false,
}) => showSheet(
  context,
  _CategorySheet(
    kinds: kinds,
    selected: selected,
    without: without,
    isToFind: isToFind,
  ),
);

class _CategorySheet extends ConsumerStatefulWidget {
  const new({
    required this.kinds,
    required this.selected,
    required this.without,
    required this.isToFind,
  });

  final List<CategoryKind> kinds;
  final String? selected;
  final Set<String> without;
  final bool isToFind;

  @override
  ConsumerState<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends ConsumerState<_CategorySheet> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final language = context.language;
    final held = ref.watch(categoriesProvider).value ?? const [];
    final all = widget.isToFind ? held : categoriesToPick(held);
    final wanted = foldName(_search);
    final shown = [
      for (final kind in widget.kinds)
        for (final category in all)
          if (category.kind == kind &&
              !widget.without.contains(category.id) &&
              foldName(category.nameIn(language)).contains(wanted))
            category,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                labelText: context.texts.search,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (text) => setState(() => _search = text),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: controller,
              itemCount: shown.length,
              itemBuilder: (context, index) {
                final category = shown[index];
                final isGroup = category.parentId == null;
                return ListTile(
                  contentPadding: EdgeInsetsDirectional.only(
                    start: isGroup ? 16 : 40,
                    end: 16,
                  ),
                  leading: isGroup
                      ? LookBadge(
                          icon: LookIcon.of(category.icon),
                          colour: LookColour.of(category.colour),
                        )
                      : null,
                  title: Text(
                    category.nameIn(language),
                    style: isGroup
                        ? Theme.of(context).textTheme.titleMedium
                        : null,
                  ),
                  selected: category.id == widget.selected,
                  trailing: category.id == widget.selected
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.of(context).pop(category.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A currency an account can be in: the usual ones first.
Future<Currency?> pickCurrency(
  BuildContext context, {
  required Currency selected,
}) {
  final all = [...Currency.accountable]
    ..sort(
      (a, b) =>
          foldName(context.currencyName(a))
              .compareTo(foldName(context.currencyName(b))),
    );
  return showSheet(
    context,
    _SearchSheet<Currency>(
      all: [
        ...usualCurrencies,
        for (final currency in all)
          if (!usualCurrencies.contains(currency)) currency,
      ],
      nameOf: (context, currency) => context.currencyName(currency),
      detailOf: (currency) => currency.code,
      isSelected: (currency) => currency.code == selected.code,
    ),
  );
}

Future<Payee?> pickPayee(BuildContext context, List<Payee> payees) => showSheet(
  context,
  _SearchSheet<Payee>(all: payees, nameOf: (context, payee) => payee.name),
);

class _SearchSheet<T> extends StatefulWidget {
  const new({
    required this.all,
    required this.nameOf,
    this.detailOf,
    this.isSelected,
    super.key,
  });

  final List<T> all;
  final String Function(BuildContext, T) nameOf;
  final String Function(T)? detailOf;
  final bool Function(T)? isSelected;

  @override
  State<_SearchSheet<T>> createState() => _SearchSheetState<T>();
}

class _SearchSheetState<T> extends State<_SearchSheet<T>> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final wanted = foldName(_search);
    final shown = [
      for (final one in widget.all)
        if (foldName(widget.nameOf(context, one)).contains(wanted) ||
            foldName(widget.detailOf?.call(one) ?? '').contains(wanted))
          one,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                labelText: context.texts.search,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (text) => setState(() => _search = text),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: controller,
              itemCount: shown.length,
              itemBuilder: (context, index) {
                final one = shown[index];
                final isSelected = widget.isSelected?.call(one) ?? false;
                final detail = widget.detailOf?.call(one);
                return ListTile(
                  title: Text(widget.nameOf(context, one)),
                  subtitle: detail == null ? null : Text(detail),
                  selected: isSelected,
                  trailing: isSelected ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.of(context).pop(one),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// What was answered to « for whom »: nobody is an answer too.
typedef ForWhom = ({String? name});

/// A name that exists, the ones used at [payee] first, or a new one, which may
/// have been [typed] for another part already. Null when nothing was said.
Future<ForWhom?> pickPerson(
  BuildContext context,
  WidgetRef ref, {
  required String payee,
  required String? chosen,
  List<String> typed = const [],
}) => showSheet(
  context,
  _PersonSheet(
    known: _eachOnce([
      for (final one in peopleAt(ref, payee)) one.name,
      ...typed,
    ]),
    chosen: chosen,
  ),
);

/// One of [names], or a new one: a loan is always with somebody. Null when
/// nothing was said.
Future<String?> pickPersonAmong(
  BuildContext context, {
  required List<String> names,
  required String? chosen,
}) async => (await showSheet<ForWhom>(
  context,
  _PersonSheet(known: names, chosen: chosen, canBeNobody: false),
))?.name;

/// A name that was typed in other letters is the one that is known.
List<String> _eachOnce(List<String> names) {
  final seen = <String>{};
  return [
    for (final name in names)
      if (seen.add(foldName(name))) name,
  ];
}

/// The names, in the order they are offered at [payee].
List<PaidFor> peopleAt(WidgetRef ref, String payee) {
  final folded = foldName(payee);
  final here = (ref.read(payeesProvider).value ?? const <Payee>[])
      .where((one) => folded.isNotEmpty && foldName(one.name) == folded)
      .firstOrNull;
  return offeredAt(
    here?.id,
    ref.read(peopleProvider).value ?? const <PaidFor>[],
  );
}

class _PersonSheet extends StatefulWidget {
  const new({
    required this.known,
    required this.chosen,
    this.canBeNobody = true,
  });

  final List<String> known;
  final String? chosen;
  final bool canBeNobody;

  @override
  State<_PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<_PersonSheet> {
  String _typed = '';

  void _pick(String? name) {
    final clean = name?.trim();
    if (clean != null && clean.isEmpty) return;
    // A name that is known keeps its letters.
    final known = clean == null
        ? null
        : widget.known
              .where((one) => foldName(one) == foldName(clean))
              .firstOrNull;
    Navigator.of(context).pop<ForWhom>((name: known ?? clean));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final typed = foldName(_typed);
    final chosen = foldName(widget.chosen ?? '');
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            // The names that are here come before the keyboard.
            autofocus: widget.known.isEmpty,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: texts.personName),
            onChanged: (text) => setState(() => _typed = text),
            onSubmitted: _pick,
          ),
          const SizedBox(height: 8),
          Chips(
            children: [
              for (final name
                  in widget.known
                      .where((name) => foldName(name).contains(typed))
                      .take(12))
                ChoiceChip(
                  showCheckmark: false,
                  label: ChipText(name),
                  selected: foldName(name) == chosen,
                  onSelected: (_) => _pick(name),
                ),
              if (widget.canBeNobody && widget.chosen != null)
                ActionChip(
                  avatar: const Icon(Icons.close, size: 18),
                  label: ChipText(texts.forNobody),
                  onPressed: () => _pick(null),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: typed.isEmpty ? null : () => _pick(_typed),
            child: Text(texts.addPerson),
          ),
        ],
      ),
    );
  }
}

/// A tag that exists, or a new one.
Future<String?> pickTag(
  BuildContext context, {
  required List<String> known,
  required Set<String> taken,
}) => showSheet(context, _TagSheet(known: known, taken: taken));

class _TagSheet extends StatefulWidget {
  const new({required this.known, required this.taken});

  final List<String> known;
  final Set<String> taken;

  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<_TagSheet> {
  String _typed = '';

  @override
  Widget build(BuildContext context) {
    final typed = foldName(_typed);
    final taken = {for (final tag in widget.taken) foldName(tag)};
    void pick(String name) {
      if (name.trim().isEmpty) return;
      Navigator.of(context).pop(name.trim());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            autofocus: true,
            decoration: InputDecoration(labelText: context.texts.tagName),
            onChanged: (text) => setState(() => _typed = text),
            onSubmitted: pick,
          ),
          const SizedBox(height: 8),
          Chips(
            children: [
              for (final tag
                  in widget.known
                      .where(
                        (tag) =>
                            foldName(tag).contains(typed) &&
                            !taken.contains(foldName(tag)),
                      )
                      .take(12))
                ActionChip(label: ChipText(tag), onPressed: () => pick(tag)),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: typed.isEmpty ? null : () => pick(_typed),
            child: Text(context.texts.addTag),
          ),
        ],
      ),
    );
  }
}
