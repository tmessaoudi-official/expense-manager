import 'package:expense_manager/ui/insights/insight_words.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Something worth knowing, with what the user can do of it.
class AdviceCard extends StatelessWidget {
  const new({
    required this.picture,
    required this.said,
    required this.actions,
    this.menu,
    super.key,
  });

  /// The words say the same.
  final Widget picture;
  final Said said;
  final List<Widget> actions;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A long word of large text needs the room beside the picture.
    final isLarge = MediaQuery.textScalerOf(context).scale(10) > 15;
    return Card.filled(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      color: theme.colorScheme.surfaceContainerLow,
      semanticContainer: false,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          16,
          menu == null ? 16 : 4,
          menu == null ? 16 : 4,
          8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: menu == null ? 0 : 12),
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              picture,
                              const SizedBox(width: 12),
                              Expanded(
                                child: WholeWords(
                                  said.title,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: isLarge ? 0 : 36,
                              top: 4,
                            ),
                            child: Text(said.sentence),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                ?menu,
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  top: menu == null ? 0 : 8,
                  end: menu == null ? 0 : 12,
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: actions,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
