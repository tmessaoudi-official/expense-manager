import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/entry/transactions_view.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/home_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/month/month_screen.dart';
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
        AppTab.home => const HomeView(),
        AppTab.transactions => const TransactionsView(),
        AppTab.plan => Column(
          children: [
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
