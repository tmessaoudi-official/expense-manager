import 'package:material_ui/material_ui.dart';

/// One or two sentences and what can be done about them. It scrolls when large
/// text leaves no room, and sits in the middle otherwise.
class Message extends StatelessWidget {
  const new({
    required this.sentence,
    this.title,
    this.more,
    this.actions = const [],
    super.key,
  });

  final String? title;
  final String sentence;
  final String? more;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = this.title;
    final more = this.more;
    return LayoutBuilder(
      builder: (context, room) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            // Within a longer page it is as high as its words.
            minHeight: room.hasBoundedHeight
                ? (room.maxHeight - 48).clamp(0, double.infinity)
                : 0,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Semantics(header: true, child: Headline(title)),
                    const SizedBox(height: 16),
                  ],
                  if (title == null)
                    Headline(sentence)
                  else
                    Text(sentence, style: theme.textTheme.bodyLarge),
                  if (more != null) ...[
                    const SizedBox(height: 12),
                    Text(more, style: theme.textTheme.bodyLarge),
                  ],
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Wrap(spacing: 8, runSpacing: 8, children: actions),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Large text of a screen. It is large already, so it grows less than the rest
/// with the text size of the phone: a long word would not fit a line.
class Headline extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.4,
    child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
  );
}
