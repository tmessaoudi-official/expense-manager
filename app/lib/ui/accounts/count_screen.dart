import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/to_check.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/rates/rate_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Compares a cash account with what the user holds (`LED-010`).
Future<void> openCounting(BuildContext context, String accountId) =>
    openPage(context, CountScreen(accountId), isForm: true);

class CountScreen extends ConsumerStatefulWidget {
  const new(this.accountId, {super.key});

  final String accountId;

  @override
  ConsumerState<CountScreen> createState() => _CountScreenState();
}

class _CountScreenState extends ConsumerState<CountScreen> with SavingForm {
  /// Null until it is typed. Nothing in the purse is typed too.
  TypedAmount? _typed;
  final GlobalKey _verdictKey = GlobalKey();

  Future<void> _type(Currency currency) async {
    final typed = await askAmount(
      context,
      title: context.texts.countFound,
      currency: currency,
      start: _typed ?? const TypedAmount(),
    );
    if (typed == null || !mounted) return;
    touch(() => _typed = typed.isEmpty ? null : typed);
    // With large text it is under the button, which would save it unseen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final verdict = _verdictKey.currentContext;
      if (verdict != null) Scrollable.ensureVisible(verdict).ignore();
    });
  }

  Future<void> _save(Money counted, Money expected) => saveAndClose(
    () => ref
        .read(storeProvider)
        .counts
        .save(
          widget.accountId,
          counted: counted,
          expected: expected,
          change: ref.read(changeProvider)(),
        ),
  );

  Future<void> _setOpening(Money opening) => tryToSave(
    context,
    () => ref
        .read(storeProvider)
        .accounts
        .startFrom(widget.accountId, opening, ref.read(changeProvider)()),
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final all = ref.watch(accountsProvider);
    final held = all.value
        ?.where((held) => held.account.id == widget.accountId)
        .firstOrNull;
    if (held == null) {
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: all.hasError ? Message(sentence: texts.notRead) : null,
      );
    }
    final toCheck = ref.watch(askedProvider).on(widget.accountId).length;
    final counted = _typed?.money(held.account.currency);
    final gap = counted == null
        ? null
        : gapBetween(stated: counted, computed: held.balance);
    final opening = held.account.opening;
    return guarded(
      Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: PageTitle(texts.countTitle),
          actions: const [AmountsEye()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                // Not a lazy list: the verdict must exist to be scrolled to.
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        title: Text(texts.countExpected),
                        subtitle: Text(
                          [
                            context.money(held.balance),
                            if (toCheck > 0) texts.toCheckWithout(toCheck),
                            ...doubtsOf(texts, [held]),
                          ].join(' · '),
                        ),
                      ),
                      ListTile(
                        title: Text(texts.countFound),
                        subtitle: Text(
                          counted == null
                              ? texts.toFillIn
                              : context.money(counted, isTyped: true),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _type(held.account.currency),
                      ),
                      if (gap != null)
                        Padding(
                          key: _verdictKey,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _verdict(context, texts, gap),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ),
                      if (gap != null && !gap.isZero) ...[
                        if (_untracked(context) case final category?)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(texts.countGoesTo(category)),
                          ),
                        if (!held.account.isOpeningKnown)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                onPressed: () => _setOpening(opening + gap),
                                child: Text(
                                  texts.openingToAgree(
                                    context.money(opening + gap),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              SaveBar(
                label: gap == null
                    ? texts.countGap
                    : gap.isZero
                    ? texts.countSave
                    : texts.countSaveGap,
                onSave: counted == null || isSaving
                    ? null
                    : () => _save(counted, held.balance),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The user may have given it another name.
  String? _untracked(BuildContext context) => ref
      .watch(categoriesProvider)
      .value
      ?.where((one) => one.system == SystemCategory.untrackedCash)
      .firstOrNull
      ?.nameIn(context.language);

  String _verdict(BuildContext context, AppLocalizations texts, Money gap) =>
      gap.isZero
      ? texts.countAgrees
      : gap.isNegative
      ? texts.countLess(context.money(-gap))
      : texts.countMore(context.money(gap));
}
