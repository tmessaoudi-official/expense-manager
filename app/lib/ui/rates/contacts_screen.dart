import 'package:expense_manager/platform/network.dart';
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
          for (final host in AppHost.values) ...[
            const SizedBox(height: 24),
            Directionality(
              textDirection: TextDirection.ltr,
              child: WholeWords(
                host.address,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final line in switch (host) {
              AppHost.rates => [
                texts.contactsSends,
                texts.contactsWhen,
                texts.contactsWho,
              ],
              AppHost.drive => [
                texts.contactsDriveSends,
                texts.contactsDriveWhen,
                texts.contactsDriveWho,
              ],
            })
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
