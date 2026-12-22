import 'package:engines/engines.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:material_ui/material_ui.dart';

/// A line of a list that ends with an amount, or an arrow when it has none.
/// With large text the amount goes under the words, which would otherwise be
/// broken in the middle.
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

  @override
  Widget build(BuildContext context) {
    final (subtitle, money) = (this.subtitle, this.money);
    final hasRoom = MediaQuery.textScalerOf(context).scale(10) <= 13;
    final style = Theme.of(context).textTheme.titleMedium;
    final amount = money == null
        ? null
        : MoneyText(
            money,
            withSign: withSign,
            style: style?.copyWith(color: moneyColour),
          );
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: leading,
        title: Text(title),
        subtitle: hasRoom || amount == null
            ? (subtitle == null ? null : Text(subtitle))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [if (subtitle != null) Text(subtitle), amount],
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
