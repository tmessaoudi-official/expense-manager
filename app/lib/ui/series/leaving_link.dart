import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Copies the link that the user wrote for the day they cancel. The app opens
/// nothing by itself.
Future<void> copyLeavingLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  await Clipboard.setData(ClipboardData(text: url));
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(texts.seriesLinkCopied)));
}
