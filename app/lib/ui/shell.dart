import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/entry/entry_screen.dart';
import 'package:expense_manager/ui/receipts/photo_desk.dart';
import 'package:expense_manager/ui/series/arrival.dart';
import 'package:expense_manager/ui/tabs.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The four tabs around the add button (`SCR-001`).
class Shell extends StatelessWidget {
  const new(this.tabs, {super.key});

  final StatefulNavigationShell tabs;

  @override
  Widget build(BuildContext context) => ArrivalDesk(
    child: PhotoDesk(
      child: Scaffold(
        body: tabs,
        bottomNavigationBar: _Bar(
          selected: tabs.currentIndex,
          // A second tap on the open tab goes back to its first screen.
          onSelected: (index) =>
              tabs.goBranch(index, initialLocation: index == tabs.currentIndex),
        ),
      ),
    ),
  );
}

class _Bar extends StatelessWidget {
  const new({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tabs = [
      for (final tab in AppTab.values)
        Expanded(
          child: _TabButton(
            tab,
            isSelected: tab.index == selected,
            onTap: () => onSelected(tab.index),
          ),
        ),
    ];
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              ...tabs.take(2),
              const Expanded(child: Center(child: _AddButton())),
              ...tabs.skip(2),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton.filled(
      tooltip: AppLocalizations.of(context).addButton,
      onPressed: () => addEntry(context),
      icon: const Icon(Icons.add, size: 28),
      style: IconButton.styleFrom(
        fixedSize: const Size(56, 48),
        backgroundColor: colors.tertiary,
        foregroundColor: colors.onTertiary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const new(this.tab, {required this.isSelected, required this.onTap});

  final AppTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = tab.name(texts);
    final position = texts.tabPosition(tab.index + 1, AppTab.values.length);
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: '$name, $position',
      onTap: onTap,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              width: 48,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.primaryContainer
                    : colors.primaryContainer.withAlpha(0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isSelected ? tab.selectedIcon : tab.icon,
                size: 24,
                color: isSelected
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              // The name shrinks rather than being cut on a narrow phone.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    name,
                    maxLines: 1,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isSelected
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
