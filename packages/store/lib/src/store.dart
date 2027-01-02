import 'package:drift/drift.dart' show TableUpdate;
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/backup_repository.dart';
import 'package:store/src/repositories/budget_repository.dart';
import 'package:store/src/repositories/card_use_repository.dart';
import 'package:store/src/repositories/category_repository.dart';
import 'package:store/src/repositories/check_repository.dart';
import 'package:store/src/repositories/count_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/event_repository.dart';
import 'package:store/src/repositories/expiry_repository.dart';
import 'package:store/src/repositories/foresight_repository.dart';
import 'package:store/src/repositories/guess_repository.dart';
import 'package:store/src/repositories/health_repository.dart';
import 'package:store/src/repositories/identity_repository.dart';
import 'package:store/src/repositories/import_profile_repository.dart';
import 'package:store/src/repositories/import_repository.dart';
import 'package:store/src/repositories/insight_repository.dart';
import 'package:store/src/repositories/loan_repository.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/moving_repository.dart';
import 'package:store/src/repositories/payee_repository.dart';
import 'package:store/src/repositories/people_repository.dart';
import 'package:store/src/repositories/rate_repository.dart';
import 'package:store/src/repositories/rating_repository.dart';
import 'package:store/src/repositories/receipt_repository.dart';
import 'package:store/src/repositories/reminder_repository.dart';
import 'package:store/src/repositories/repayment_repository.dart';
import 'package:store/src/repositories/series_repository.dart';
import 'package:store/src/repositories/setting_repository.dart';
import 'package:store/src/repositories/suggestion_repository.dart';
import 'package:store/src/repositories/tag_repository.dart';
import 'package:store/src/repositories/transfer_repository.dart';
import 'package:store/src/repositories/year_repository.dart';
import 'package:store/src/repositories/zakat_repository.dart';

/// The open ledger. Everything the app reads or writes goes through one of
/// these; nothing else of the database leaves this package.
final class Store {
  new(this._db);

  final StoreDatabase _db;

  late final SettingRepository settings = SettingRepository(_db);
  late final IdentityRepository identity = IdentityRepository(_db);
  late final AccountRepository accounts = AccountRepository(_db);
  late final CardUseRepository cards = CardUseRepository(_db);
  late final CountRepository counts = CountRepository(_db);
  late final CheckRepository checks = CheckRepository(_db);
  late final CategoryRepository categories = CategoryRepository(_db);
  late final PayeeRepository payees = PayeeRepository(_db);
  late final GuessRepository guesses = GuessRepository(_db);
  late final TagRepository tags = TagRepository(_db);
  late final PeopleRepository people = PeopleRepository(_db);
  late final EventRepository events = EventRepository(_db);
  late final ExpiryRepository expiries = ExpiryRepository(_db);
  late final EntryRepository entries = EntryRepository(_db);
  late final LoanRepository loans = LoanRepository(_db);
  late final RepaymentRepository repayments = RepaymentRepository(_db);
  late final TransferRepository transfers = TransferRepository(_db);
  late final MonthRepository months = MonthRepository(_db);
  late final BudgetRepository budgets = BudgetRepository(_db);
  late final ImportRepository imports = ImportRepository(_db);
  late final MovingRepository moving = MovingRepository(_db);
  late final ImportProfileRepository profiles = ImportProfileRepository(_db);
  late final ReceiptRepository receipts = ReceiptRepository(_db);
  late final RateRepository rates = RateRepository(_db);
  late final InsightRepository insights = InsightRepository(_db);
  late final SeriesRepository series = SeriesRepository(_db);
  late final ReminderRepository reminders = ReminderRepository(_db);
  late final ForesightRepository foresight = ForesightRepository(_db);
  late final YearRepository year = YearRepository(_db);
  late final SuggestionRepository suggestions = SuggestionRepository(_db);
  late final RatingRepository ratings = RatingRepository(_db);
  late final ZakatRepository zakat = ZakatRepository(_db);
  late final HealthRepository health = HealthRepository(_db);
  late final BackupRepository backup = BackupRepository(_db);

  /// Runs [writes] as one: all of them are kept, or none.
  Future<T> together<T>(Future<T> Function() writes) => _db.transaction(writes);

  /// Tells every open list to read again: another opener, the background task,
  /// may have written. Called when the app comes back to the front.
  void refresh() => _db.notifyUpdates({
    for (final table in _db.allTables) TableUpdate.onTable(table),
  });

  /// Closes the file with its pending writes folded in.
  Future<void> close() => _db.close();
}
