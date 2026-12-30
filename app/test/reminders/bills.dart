import 'package:engines/engines.dart';
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// A ledger with one bank account. Gives it.
Future<String> oneBank(Store store) async {
  await fillOwner(store);
  return await store.accounts.save(
    Account(
      name: 'Banque',
      type: AccountType.current,
      country: 'FR',
      opening: Money(100000, Currency.of('EUR')),
      openingDay: Day(2025, 1, 1),
    ),
    testChange(),
  );
}

/// Something of 84,50 € that comes back each year, and is announced three days
/// before.
Future<String> remindedBill(
  Store store,
  String bank,
  Day first, {
  String payee = 'Énergie',
  bool isAutopay = false,
  SeriesKind kind = .bill,
  int? noticeDays,
  Day? commitmentEndsOn,
  Day? plannedEndOn,
  Trial? trial,
}) async {
  final (:id, undo: _) = await store.series.create(
    (
      kind: kind,
      name: null,
      categoryId: null,
      isAutopay: isAutopay,
      commitmentEndsOn: commitmentEndsOn,
      noticeDays: noticeDays,
      plannedEndOn: plannedEndOn,
      isReminderOn: true,
      leadDays: 3,
    ),
    (
      first: first,
      recurrence: Yearly(month: first.month, day: first.day),
      price: Money(8450, Currency.of('EUR')),
      accountId: bank,
      toAccountId: null,
      payee: payee,
      isAmountVariable: false,
      isChargeUnknown: false,
      trial: trial,
    ),
    testChange(),
  );
  return id;
}
