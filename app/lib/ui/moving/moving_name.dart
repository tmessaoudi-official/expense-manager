import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/series/date_actions.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the name of something of the file, which has [start] now, or one
/// of the [names] of what is made one. Null when none was given.
Future<String?> askName(
  BuildContext context, {
  required String title,
  String start = '',
  List<String> names = const [],
}) => showSheet(context, _NameSheet(title: title, start: start, names: names));

class _NameSheet extends StatefulWidget {
  const new({required this.title, required this.start, required this.names});

  final String title;
  final String start;
  final List<String> names;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.start);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _take(String name) {
    if (name.trim().isEmpty) return;
    Navigator.of(context).pop(name.trim());
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SheetTitle(widget.title),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.names.isNotEmpty) ...[
                Chips(
                  children: [
                    for (final name in widget.names)
                      ActionChip(
                        label: ChipText(name),
                        onPressed: () => _take(name),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: _name,
                // The names that are there come before the keyboard.
                autofocus: widget.names.isEmpty,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.texts.accountName,
                ),
                onSubmitted: _take,
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: _name,
                builder: (context, _) => FilledButton(
                  onPressed: _name.text.trim().isEmpty
                      ? null
                      : () => _take(_name.text),
                  child: Text(context.texts.done),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
