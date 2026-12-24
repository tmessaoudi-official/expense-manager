import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:material_ui/material_ui.dart';

/// A line of a list that ends with an amount, or an arrow when it has none.
/// With large text, or when the amount would leave the words less than half of
/// the room, it goes under them: they would be broken in the middle.
class LedgerTile extends StatelessWidget {
  const new({
    required this.title,
    required this.onTap,
    this.money,
    this.leading,
    this.subtitle,
    this.withSign = false,
    this.moneyColour,
    super.key,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Money? money;
  final bool withSign;
  final Color? moneyColour;
  final VoidCallback onTap;

  /// The margins of a line, and the space around its picture.
  static const _around = 32.0;
  static const _picture = 56.0;
  static const _between = 16.0;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, room) => _build(context, room.maxWidth));

  Widget _build(BuildContext context, double width) {
    final (subtitle, money) = (this.subtitle, this.money);
    final style = Theme.of(context).textTheme.titleMedium;
    final amount = money == null
        ? null
        : MoneyText(
            money,
            withSign: withSign,
            style: style?.copyWith(color: moneyColour),
          );
    final room = width - _around - (leading == null ? 0 : _picture) - _between;
    final hasRoom =
        MediaQuery.textScalerOf(context).scale(10) <= 13 &&
        (amount == null || amount.widthIn(context) <= room / 2);
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: leading,
        title: Text(title),
        subtitle: hasRoom || amount == null
            ? (subtitle == null ? null : Text(subtitle))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (subtitle != null) Text(subtitle),
                  FittedBox(fit: BoxFit.scaleDown, child: amount),
                ],
              ),
        trailing: hasRoom ? amount ?? const Icon(Icons.chevron_right) : null,
        onTap: onTap,
      ),
    );
  }
}

/// The title of a screen. It shrinks rather than being cut on a narrow phone.
class PageTitle extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text));
}
