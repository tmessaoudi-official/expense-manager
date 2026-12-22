import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/add_sheet.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The four tabs, in the order of docs/spec/05-ux.md §2, with what each shows
/// while there is nothing to show.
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

  String sentence(AppLocalizations texts) => switch (this) {
    home => texts.homeEmpty,
    transactions => texts.transactionsEmpty,
    plan => texts.planEmpty,
    insights => texts.insightsEmpty,
  };

  String action(AppLocalizations texts) => switch (this) {
    home => texts.homeEmptyAction,
    transactions => texts.transactionsEmptyAction,
    plan => texts.planEmptyAction,
    insights => texts.insightsEmptyAction,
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
        title: Text(tab.name(texts)),
        actions: [
          IconButton(
            tooltip: texts.settingsButton,
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Message(
        sentence: tab.sentence(texts),
        actions: [
          FilledButton(
            onPressed: () => showAddSheet(context),
            child: Text(tab.action(texts)),
          ),
        ],
      ),
    );
  }
}
