import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The day that is looked at, and the currency to see all of it in as well.
typedef BudgetView = ({Day on, bool isWithoutOccasional, Currency? into});

/// The budget in the period that holds a day (`ENG-011`), until today.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final budgetProvider = StreamProvider.autoDispose.family<Budget, BudgetView>(
  (ref, view) => ref
      .watch(storeProvider)
      .budgets
      .watch(
        on: view.on,
        today: ref.watch(todayProvider),
        isWithoutOccasional: view.isWithoutOccasional,
        into: view.into,
      ),
  retry: (_, _) => null,
);

/// Every limit of a line, through time.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final limitsProvider = StreamProvider.autoDispose.family<Limits, LineKey>(
  (ref, key) => ref.watch(storeProvider).budgets.watchLimitsOf(key),
  retry: (_, _) => null,
);

/// Whether the budget is first shown without the occasional expenses. Off until
/// it is asked for (`LED-013`).
final budgetsLeaveOccasionalOutProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider).value?[SettingKey.budgetsOccasionalOut] ==
      'yes',
);

Future<void> leaveOccasionalOutOfBudgets(WidgetRef ref, {required bool isOn}) =>
    ref
        .read(storeProvider)
        .settings
        .write(
          SettingKey.budgetsOccasionalOut,
          isOn ? 'yes' : 'no',
          now: ref.read(clockProvider)().toUtc(),
        );
