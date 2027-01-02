import 'package:engines/engines.dart';
import 'package:expense_manager/ui/accounts/card_use.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// An account to pay with, and what there is to know of it.
typedef CardToPay = ({Account account, List<PayReason> reasons, bool isFirst});

/// The accounts that can pay, the one to use first at the top (`ENG-040`).
/// Empty when none has a reason to come before another one: there is nothing to
/// say then.
List<CardToPay> cardsToPay(
  List<CanPay> all, {
  required Day day,
  required Day today,
  required Money? amount,
}) {
  if (all.length < 2) return const [];
  final accounts = {for (final one in all) one.account.id!: one.account};
  final choices = whichCard(
    [for (final one in all) one.pays],
    day: day,
    today: today,
    amount: amount,
  );
  return choices.any((one) => one.isFirst)
      ? [
          for (final (:id, :reasons, :isFirst) in choices)
            (account: accounts[id]!, reasons: reasons, isFirst: isFirst),
        ]
      : const [];
}

/// Shows the accounts with their reasons. Gives the identifier of the one that
/// was touched, or null.
Future<String?> pickCard(
  BuildContext context, {
  required List<CardToPay> cards,
  required String? selected,
  required Day today,
}) => showSheet(
  context,
  Builder(
    builder: (context) {
      final texts = context.texts;
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          SheetTitle(texts.whichCard, hasAmounts: true),
          for (final (:account, :reasons, isFirst: _) in cards)
            ListTile(
              leading: LookBadge(
                icon: accountIcon(account.type),
                colour: LookColour.blue,
              ),
              title: Text(account.title),
              subtitle: reasons.isEmpty
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final reason in reasons)
                          Text(
                            toBeginningOfSentenceCase(
                              _wordsOf(context, reason, account, today),
                            ),
                          ),
                      ],
                    ),
              selected: account.id == selected,
              trailing: account.id == selected ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(context).pop(account.id),
            ),
          if (cards.any((one) => one.account.limits?.onlyAt != null))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(texts.whichCardPlaces),
            ),
        ],
      );
    },
  ),
);

String _wordsOf(
  BuildContext context,
  PayReason reason,
  Account account,
  Day today,
) {
  final texts = context.texts;
  return switch (reason) {
    LostAfter(:final left, :final until) => texts.leftUntil(
      context.money(left),
      context.dayInside(until, today: today),
    ),
    MustBeUsed() => cardToUseWords(context, account),
    PaysThatDay(:final left) => texts.paysThatDay(context.money(left)),
    WorksOnlyAt(:final place) => texts.onlyAtPlace(place),
    PaysNothing(:final reason) => switch (reason) {
      .weekday => texts.closedThatDay,
      .holiday => texts.closedThatHoliday,
      .dayMost => texts.spentThatDay,
      .balance => texts.nothingOnIt,
    },
    NeverPaidSuch() =>
      account.limits?.onlyAt == null
          ? texts.neverPaidSuch
          : texts.neverPaidThere,
    PaysLess(:final pays) => texts.paysLess(context.money(pays)),
  };
}
