import 'dart:math' as math;

import 'package:engines/engines.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:material_ui/material_ui.dart';

/// A line of a list that ends with an amount, or an arrow when it has none.
/// With large text, or when the amount would leave the words less than half of
/// the room or less than the longest of them needs, it goes under them. A word
/// that is still too long shrinks. None is broken in the middle.
class LedgerTile extends StatelessWidget {
  const new({
    required this.title,
    required this.onTap,
    this.money,
    this.leading,
    this.leadingWidth = 40,
    this.subtitle,
    this.withSign = false,
    this.moneyColour,
    super.key,
  });

  final Widget? leading;
  final double leadingWidth;
  final String title;
  final String? subtitle;
  final Money? money;
  final bool withSign;
  final Color? moneyColour;

  /// Null for a figure that opens nothing.
  final VoidCallback? onTap;

  /// The margins of a line, and the space between its parts.
  static const _around = EdgeInsetsDirectional.only(start: 16, end: 24);
  static const _between = 16.0;
  static const _arrow = 24.0;
  static const _smallest = 0.75;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, room) => _build(context, room.maxWidth));

  Widget _build(BuildContext context, double width) {
    final (subtitle, money) = (this.subtitle, this.money);
    final TextTheme(
      titleMedium: style,
      bodyLarge: ofTitle,
      bodyMedium: ofSubtitle,
    ) = Theme.of(context)
        .textTheme;
    final amount = money == null
        ? null
        : MoneyText(
            money,
            withSign: withSign,
            // Green says that it came in.
            style: AmountsScope.hides(context)
                ? style
                : style?.copyWith(color: moneyColour),
          );
    // A notch or a bar on a side takes the place of the margin there.
    final sides = MediaQuery.paddingOf(context);
    final around = _around.resolve(Directionality.of(context));
    final under =
        width -
        math.max(around.left, sides.left) -
        math.max(around.right, sides.right) -
        (leading == null ? 0 : leadingWidth + _between);
    final beside =
        under - _between - (amount == null ? _arrow : amount.widthIn(context));
    final hasRoom =
        MediaQuery.textScalerOf(context).scale(10) <= 13 &&
        (amount == null || beside >= (under - _between) / 2) &&
        beside >= _longestIn(context, title, ofTitle) &&
        beside >= _longestIn(context, subtitle ?? '', ofSubtitle);
    final room = hasRoom ? beside : under;
    final words = subtitle == null
        ? null
        : _fitted(context, subtitle, ofSubtitle, room);
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: leading,
        title: _fitted(context, title, ofTitle, room),
        subtitle: hasRoom || amount == null
            ? words
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ?words,
                  FittedBox(fit: BoxFit.scaleDown, child: amount),
                ],
              ),
        trailing: hasRoom
            ? amount ?? (onTap == null ? null : const Icon(Icons.chevron_right))
            : null,
        onTap: onTap,
      ),
    );
  }

  /// The room the longest word of [text] needs.
  static double _longestIn(
    BuildContext context,
    String text,
    TextStyle? style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: asDrawn(context, style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final longest = painter.minIntrinsicWidth;
    painter.dispose();
    return longest;
  }

  /// Small enough for its longest word to hold on one line. A link or a number
  /// that is longer still is cut: letters no one can read say less.
  static Text _fitted(
    BuildContext context,
    String text,
    TextStyle? style,
    double room,
  ) {
    final longest = _longestIn(context, text, style);
    final smaller = room / longest;
    if (smaller >= 1 || smaller < _smallest) return Text(text);
    // Android enlarges large letters less than small ones.
    final size = style?.fontSize ?? 14;
    final scale = MediaQuery.textScalerOf(context).scale(size) / size;
    return Text(
      text,
      // The space between the letters would not shrink with them.
      style: const TextStyle(letterSpacing: 0),
      textScaler: TextScaler.linear(scale * smaller),
    );
  }
}

/// Words outside a [LedgerTile] that follow the same rule: they shrink rather
/// than one of them being broken in the middle.
class WholeWords extends StatelessWidget {
  const new(this.text, {this.style, super.key});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: style,
    child: LayoutBuilder(
      builder: (context, room) => LedgerTile._fitted(
        context,
        text,
        DefaultTextStyle.of(context).style,
        room.maxWidth,
      ),
    ),
  );
}

/// The title of a screen. It shrinks rather than being cut on a narrow phone.
class PageTitle extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text));
}
