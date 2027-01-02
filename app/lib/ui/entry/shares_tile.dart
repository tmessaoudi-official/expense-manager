import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/shares.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/entry/keypad.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:store/store.dart';

/// Why the account does not pay all of a purchase of [day] (`LED-014`).
String? whyShared(BuildContext context, Shares shares, Day day) {
  final texts = context.texts;
  final account = shares.account.title;
  return switch (shares.reason) {
    LimitReason.weekday => texts.limitWeekday(
      account,
      context.weekday(day.weekday),
    ),
    LimitReason.holiday => texts.limitHoliday(account),
    LimitReason.dayMost => texts.limitDay(context.money(shares.own), account),
    LimitReason.balance => texts.limitBalance(
      context.money(shares.own),
      account,
    ),
    null => null,
  };
}

/// Asks before a purchase beyond a limit is saved: it may have happened all the
/// same.
Future<bool> agreeBeyond(BuildContext context, Shares shares, Day day) async =>
    await ask(
      context,
      title: context.texts.limitStopTitle(shares.account.title),
      body: (context) => whyShared(context, shares, day)!,
      yes: context.texts.limitPaidAnyway,
      no: context.texts.limitChange,
    ) ??
    false;

/// Under the amount of a purchase that its account does not pay alone: what
/// each one pays, or why it is stopped.
class SharesView extends StatelessWidget {
  const new({
    required this.shares,
    required this.day,
    required this.others,
    required this.hasLimits,
    required this.onChanged,
    required this.amountsKey,
    super.key,
  });

  final Shares shares;
  final Day day;

  /// The accounts that can pay the rest.
  final List<Account> others;

  /// Whether the limits can say again who pays.
  final bool hasLimits;

  /// With null, the limits say it.
  final ValueChanged<FormCover?> onChanged;

  /// Of what is to be seen before the purchase is saved.
  final Key amountsKey;

  @override
  Widget build(BuildContext context) => switch (shares.other) {
    null => _Told(
      whyShared(context, shares, day)!,
      icon: Icons.block,
      colour: Theme.of(context).colorScheme.error,
      key: amountsKey,
    ),
    final other => _shared(context, other),
  };

  Widget _shared(BuildContext context, Account other) {
    final texts = context.texts;
    final Shares(:account, :own, :rest, :isSaid) = shares;
    final why = whyShared(context, shares, day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          key: amountsKey,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.call_split),
          title: Semantics(
            liveRegion: true,
            container: true,
            child: Text(
              own.isZero
                  ? texts.sharesOther(other.title)
                  : rest.isZero
                  ? texts.sharesOther(account.title)
                  : texts.sharesTitle,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!own.isZero)
                WholeWords(texts.sharesOf(account.title, context.money(own))),
              if (!rest.isZero)
                WholeWords(texts.sharesOf(other.title, context.money(rest))),
              if (why != null) WholeWords(why),
            ],
          ),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () async {
            final typed = await askAmount(
              context,
              title: texts.sharesAsk(other.title),
              currency: rest.currency,
              start: TypedAmount.of(rest),
            );
            if (typed == null) return;
            onChanged((accountId: other.id!, amount: typed));
          },
        ),
        Chips(
          children: [
            // Also when the one that paid was put away since.
            if (others.any((one) => one.id != other.id))
              ActionChip(
                avatar: Icon(accountIcon(other.type).icon, size: 18),
                label: ChipText(texts.sharesAccount(other.title)),
                onPressed: () async {
                  final id = await pickAccount(
                    context,
                    accounts: others,
                    selected: other.id,
                  );
                  if (id == null) return;
                  onChanged((accountId: id, amount: TypedAmount.of(rest)));
                },
              ),
            if (!rest.isZero)
              ActionChip(
                avatar: Icon(accountIcon(account.type).icon, size: 18),
                label: ChipText(texts.sharesAllFirst(account.title)),
                onPressed: () => onChanged((
                  accountId: other.id!,
                  amount: TypedAmount.of(Money.zero(rest.currency)),
                )),
              ),
            if (isSaid && hasLimits)
              ActionChip(
                avatar: const Icon(Icons.restart_alt, size: 18),
                label: ChipText(texts.sharesByLimits),
                onPressed: () => onChanged(null),
              ),
          ],
        ),
      ],
    );
  }
}

/// Under the amount of a purchase that is above what the app knows its account
/// to hold: it is said, and stops nothing.
class AboveHeldView extends StatelessWidget {
  const new(this.held, this.account, {super.key});

  final Money held;
  final Account account;

  @override
  Widget build(BuildContext context) => _Told(
    context.texts.limitAboveHeld(account.title, context.money(held)),
    icon: Icons.info_outline,
    colour: Theme.of(context).colorScheme.onSurfaceVariant,
  );
}

class _Told extends StatelessWidget {
  const new(this.what, {required this.icon, required this.colour, super.key});

  final String what;
  final IconData icon;
  final Color colour;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colour),
          const SizedBox(width: 8),
          Expanded(
            child: WholeWords(what, style: TextStyle(color: colour)),
          ),
        ],
      ),
    ),
  );
}
