import 'package:engines/engines.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/look.dart';
import 'package:expense_manager/ui/moving/moving_name.dart';
import 'package:expense_manager/ui/moving/moving_page.dart';
import 'package:flutter/widgets.dart';

enum _About { here, name, kind, separate, leave }

/// Which account here each old one is, under which name, and which stay out.
class MovingAccountsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MovingPage(
    title: context.texts.accountsTitle,
    several: _several,
    parts: (context, draft, say) {
      final texts = context.texts;
      final left = draft.leftAccounts;
      return [
        MovingNote(
          draft.isClean
              ? texts.movingAccountsHelpClean
              : texts.movingAccountsHelp,
        ),
        for (final one in draft.accounts)
          MovingLine(
            id: one.account.id,
            leading: FormerAccountBadge(one),
            title: one.name,
            said: [
              switch (one.here) {
                final here? => texts.movingAccountIs(here.title),
                null => texts.movingAccountNew,
              },
              if (one.names.isNotEmpty)
                texts.movingWas(one.names.map((each) => each.trim()).join(', '))
              else if (one.name != one.account.name.trim())
                texts.movingWas(one.account.name.trim()),
              if (!draft.isClean) texts.foundCount(one.count),
              if (one.account.isClosed) texts.movingClosed,
            ],
            money: one.balance,
            onTap: () => _ask(context, draft, say, one),
          ),
        if (left.isNotEmpty) ...[
          MovingHeading(texts.movingStaysOut),
          MovingNote(
            draft.isClean ? texts.movingOutHelpClean : texts.movingOutHelp,
          ),
          for (final one in left)
            MovingLine(
              title: one.name,
              said: [
                if (one.isClosed)
                  texts.movingClosedThere
                else
                  texts.movingRemovedByYou,
              ],
              money: one.balance,
              onTap: () =>
                  say(draft.withAccountsLeft([one.account.id], isLeft: false)),
            ),
        ],
      ];
    },
  );

  static List<MovingDeed> _several(
    BuildContext context,
    MovingDraft draft,
    Set<String> chosen,
  ) {
    final texts = context.texts;
    final some = [
      for (final one in draft.accounts)
        if (chosen.contains(one.account.id)) one,
    ];
    final ids = [for (final one in some) one.account.id];
    return [
      (
        name: texts.movingJoin,
        atLeast: 2,
        refusal: {for (final one in some) one.balance.currency.code}.length > 1
            ? texts.movingJoinCurrency
            // The money of the second one would stay beside the sum of both.
            : some.where((one) => one.here != null).length > 1
            ? texts.movingJoinHere
            : null,
        make: () async {
          // One that is here keeps the name that it has.
          if (some.any((one) => one.here != null)) {
            return draft.withAccountsJoined(ids);
          }
          final name = await askName(
            context,
            title: texts.movingJoinName,
            names: {for (final one in some) one.name}.toList(),
          );
          return name == null
              ? null
              : draft.withAccountsJoined(ids, name: name);
        },
      ),
      (
        name: texts.removeAction,
        atLeast: 1,
        refusal: null,
        make: () async => draft.withAccountsLeft(ids, isLeft: true),
      ),
    ];
  }

  static Future<void> _ask(
    BuildContext context,
    MovingDraft draft,
    MovingSay say,
    FormerAccountUse one,
  ) async {
    final texts = context.texts;
    final id = one.account.id;
    final about = await pickOption<_About>(
      context,
      title: one.name,
      options: [
        (
          value: .here,
          name: texts.movingWhichHere,
          more: one.here?.title ?? texts.movingAccountNew,
          isChosen: false,
        ),
        // One that is here has its own.
        if (one.here == null) ...[
          (value: .name, name: texts.movingRename, more: null, isChosen: false),
          (
            value: .kind,
            name: texts.accountType,
            more: accountTypeName(texts, one.type),
            isChosen: false,
          ),
        ],
        if (one.names.isNotEmpty)
          (
            value: .separate,
            name: texts.movingSeparateAccounts,
            more: one.names.map((each) => each.trim()).join(' · '),
            isChosen: false,
          ),
        (
          value: .leave,
          name: texts.removeAction,
          more: draft.isClean ? null : texts.movingRemoveMore,
          isChosen: false,
        ),
      ],
    );
    if (about == null || !context.mounted) return;
    switch (about) {
      case .separate:
        say(draft.withAccountsSeparated(id));
      case .leave:
        say(draft.withAccountsLeft([id], isLeft: true));
      case .name:
        final name = await askName(
          context,
          title: texts.movingRename,
          start: one.name,
        );
        if (name != null) say(draft.withAccountName(id, name));
      case .kind:
        final type = await pickOption<AccountType>(
          context,
          title: texts.accountType,
          options: [
            for (final type in AccountType.values)
              (
                value: type,
                name: accountTypeName(texts, type),
                more: null,
                isChosen: type == one.type,
              ),
          ],
        );
        if (type != null) say(draft.withAccountType(id, type));
      case .here:
        final picked = await pickOption<({String? id})>(
          context,
          title: texts.movingWhichAccount(one.name),
          options: [
            (
              value: (id: null),
              name: texts.movingAccountNew,
              more: null,
              isChosen: one.here == null,
            ),
            for (final here in draft.accountsFor(one.account))
              (
                value: (id: here.id),
                name: here.title,
                more: accountTypeName(texts, here.type),
                isChosen: here.id == one.here?.id,
              ),
          ],
        );
        if (picked != null) say(draft.withAccount(id, picked.id));
    }
  }
}

/// The picture of an account of the other app.
class FormerAccountBadge extends StatelessWidget {
  const new(this.use, {super.key});

  final FormerAccountUse use;

  @override
  Widget build(BuildContext context) => LookBadge(
    icon: accountIcon(use.here?.type ?? use.type),
    colour: LookColour.blue,
  );
}
