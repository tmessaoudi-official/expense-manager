import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ui/backup/restore_news.dart';
import 'package:expense_manager/ui/budget/budget_screen.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/transactions_view.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/home_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The four tabs, in the order of docs/spec/05-ux.md §2.
enum AppTab {
  home('/home', Icons.home_outlined, Icons.home),
  transactions(
    '/transactions',
    Icons.receipt_long_outlined,
    Icons.receipt_long,
  ),
  plan('/plan', Icons.event_note_outlined, Icons.event_note),
  insights('/insights', Icons.lightbulb_outline, Icons.lightbulb);

  new(this.path, this.icon, this.selectedIcon);

  final String path;
  final IconData icon;
  final IconData selectedIcon;

  String name(AppLocalizations texts) => switch (this) {
    home => texts.tabHome,
    transactions => texts.tabTransactions,
    plan => texts.tabPlan,
    insights => texts.tabInsights,
  };
}

class TabScreen extends StatelessWidget {
  const new(this.tab, {super.key});

  final AppTab tab;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: PageTitle(tab.name(texts)),
        actions: [
          IconButton(
            tooltip: texts.settingsButton,
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (tab) {
        AppTab.home => const Column(
          children: [
            RestoreNewsBar(),
            Expanded(child: HomeView()),
          ],
        ),
        AppTab.transactions => const TransactionsView(),
        AppTab.plan => Column(
          children: [
            const _Budgets(),
            LedgerTile(
              leading: const Icon(Icons.bar_chart),
              title: texts.monthEach,
              onTap: () => openPage(context, const MonthScreen()),
            ),
            Expanded(child: Message(sentence: texts.planEmpty)),
          ],
        ),
        AppTab.insights => _Empty(
          texts.insightsEmpty,
          texts.insightsEmptyAction,
        ),
      },
    );
  }
}

/// The way to the budget, with what is worth a look before it is opened.
class _Budgets extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    final lines = ref
        .watch(
          budgetProvider((
            on: ref.watch(todayProvider),
            isWithoutOccasional: ref.watch(budgetsLeaveOccasionalOutProvider),
            into: null,
          )),
        )
        .value
        ?.lines;
    int count(PaceState state) =>
        lines?.where((line) => line.state.pace.state == state).length ?? 0;
    final (over, short) = (count(PaceState.over), count(PaceState.runsOut));
    return LedgerTile(
      leading: const Icon(Icons.speed),
      title: texts.budgetTitle,
      subtitle: over > 0
          ? texts.budgetsOver(over)
          : short > 0
          ? texts.budgetsShort(short)
          : null,
      onTap: () => openPage(context, const BudgetScreen()),
    );
  }
}

class _Empty extends StatelessWidget {
  const new(this.sentence, this.action);

  final String sentence;
  final String action;

  @override
  Widget build(BuildContext context) => Message(
    sentence: sentence,
    actions: [
      FilledButton(onPressed: () => addEntry(context), child: Text(action)),
    ],
  );
}
