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

/// What an entry would do to the limits that run (`BUD-009`), as the settings
/// leave the occasional expenses in or out.
// The type is written on the right.
// ignore: specify_nonobvious_property_types
final runningLimitsProvider = StreamProvider.autoDispose<RunningLimits>(
  (ref) => ref
      .watch(storeProvider)
      .budgets
      .watchRunning(
        today: ref.watch(todayProvider),
        isWithoutOccasional: ref.watch(budgetsLeaveOccasionalOutProvider),
      ),
  retry: (_, _) => null,
);

/// The last periods that are over and had limits, the latest first (`BUD-010`).
// The type is written on the right.
// ignore: specify_nonobvious_property_types
final pastBudgetsProvider = StreamProvider.autoDispose<List<Budget>>(
  (ref) => ref
      .watch(storeProvider)
      .budgets
      .watchPast(
        today: ref.watch(todayProvider),
        isWithoutOccasional: ref.watch(budgetsLeaveOccasionalOutProvider),
      ),
  retry: (_, _) => null,
);

/// What another kind of period would change, from today on (`BUD-002`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final cyclePlanProvider = FutureProvider.autoDispose
    .family<CyclePlan, BudgetCycle>(
      (ref, cycle) => ref
          .watch(storeProvider)
          .budgets
          .planCycle(cycle, today: ref.watch(todayProvider)),
      retry: (_, _) => null,
    );

/// The lines of [budget] that are over, or that will run out early, those that
/// matter most first (`BUD-010`).
List<BudgetLine> shortOf(Budget? budget) => [
  for (final line in budget?.lines ?? const <BudgetLine>[])
    if (line.state.pace.state case PaceState.over || PaceState.runsOut) line,
]..sort((a, b) => byShareLeft(a.state, b.state));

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
