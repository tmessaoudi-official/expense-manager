import 'package:engines/engines.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:flutter/widgets.dart';

/// Which account here each old one is.
class MovingAccountsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.accountsTitle,
    parts: (context, draft, say) => [
      MovingNote(context.texts.movingAccountsHelp),
      for (final one in draft.accounts)
        LedgerTile(
          leading: FormerAccountBadge(one),
          title: one.account.name.trim(),
          subtitle: [
            switch (one.here) {
              final here? => context.texts.movingAccountIs(here.title),
              null => context.texts.movingAccountNew,
            },
            context.texts.foundCount(one.count),
            if (one.account.isClosed) context.texts.movingClosed,
          ].join(' · '),
          money: one.balance,
          onTap: () async {
            final picked = await pickOption<({String? id})>(
              context,
              title: context.texts.movingWhichAccount(one.account.name.trim()),
              options: [
                (
                  value: (id: null),
                  name: context.texts.movingAccountNew,
                  more: null,
                  isChosen: one.here == null,
                ),
                for (final here in draft.accountsFor(one.account))
                  (
                    value: (id: here.id),
                    name: here.title,
                    more: accountTypeName(context.texts, here.type),
                    isChosen: here.id == one.here?.id,
                  ),
              ],
            );
            if (picked == null) return;
            say(draft.withAccount(one.account.id, picked.id));
          },
        ),
    ],
  );
}

/// The picture of an account of the other app.
class FormerAccountBadge extends StatelessWidget {
  const new(this.use, {super.key});

  final FormerAccountUse use;

  @override
  Widget build(BuildContext context) => LookBadge(
    icon: accountIcon(
      use.here?.type ??
          switch (use.account.kind) {
            .current || .other => AccountType.current,
            .cash => AccountType.cash,
            .card => AccountType.card,
            .savings => AccountType.savings,
          },
    ),
    colour: LookColour.blue,
  );
}
