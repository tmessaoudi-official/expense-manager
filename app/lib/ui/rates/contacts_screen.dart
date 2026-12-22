import 'package:expense_manager/platform/rate_client.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Every address the app can contact, from the list the network door itself
/// uses (`SCR-022`, `GRD-010`).
class ContactsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.contactsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(texts.contactsIntro),
          for (final host in contactedHosts) ...[
            const SizedBox(height: 24),
            Text(
              host,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final line in [
              texts.contactsSends,
              texts.contactsWhen,
              texts.contactsWho,
            ])
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(line),
              ),
          ],
        ],
      ),
    );
  }
}
