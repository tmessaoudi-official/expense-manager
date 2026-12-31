import 'dart:async';

import 'package:expense_manager/ledger/insights.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// For the pages that show what is worth a look: once the entries without a
/// category were sorted, that their card was put away is forgotten (`INS-011`).
void forgetWhatIsSorted(WidgetRef ref) {
  if (!ref.watch(isSortedProvider)) return;
  final memory = ref.read(insightMemoryProvider);
  WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_keep(memory)));
}

Future<void> _keep(InsightMemory memory) async {
  try {
    await memory.forgetUncategorised();
    // Nothing the user asked for: it is forgotten the next time.
  } on StoreFailure {
    return;
  }
}
