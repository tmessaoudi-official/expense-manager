import 'dart:async';

import 'package:expense_manager/start/daily.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const ProviderScope(child: ExpenseManagerApp()));
  unawaited(askForDailyTask());
}
