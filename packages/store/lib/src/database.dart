import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/reference_rows.dart';
import 'package:store/src/tables/budget.dart';
import 'package:store/src/tables/coach.dart';
import 'package:store/src/tables/columns.dart';
import 'package:store/src/tables/device.dart';
import 'package:store/src/tables/identity.dart';
import 'package:store/src/tables/imports.dart';
import 'package:store/src/tables/ledger.dart';
import 'package:store/src/tables/rates.dart';
import 'package:store/src/tables/receipts.dart';
import 'package:store/src/tables/reference.dart';
import 'package:store/src/tables/reminders.dart';
import 'package:store/src/tables/series.dart';
import 'package:store/src/tables/zakat.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    CurrencyTable,
    CurrencyFormatTable,
    ParameterValueTable,
    RulePackTable,
    HouseholdTable,
    MemberTable,
    SettingTable,
    PocketSettingTable,
    AccountTable,
    CategoryTable,
    PayeeTable,
    PayeeAliasTable,
    TransactionTable,
    PersonTable,
    TransactionSplitTable,
    TagTable,
    TransactionTagTable,
    ConversionTable,
    CashCountTable,
    FxRateTable,
    ImportProfileTable,
    ImportBatchTable,
    ImportMergeTable,
    BudgetTable,
    BudgetLineTable,
    BudgetCycleTable,
    SeriesTable,
    SeriesTermsTable,
    OccurrenceTable,
    SeriesRefusalTable,
    DeclinedTransferTable,
    KeptAmountTable,
    SnoozeTable,
    ScheduledNotificationTable,
    SuggestionTable,
    RatingTable,
    ZakatThresholdTable,
    ZakatItemTable,
    ZakatRecordTable,
    AttachmentTable,
    ReceiptTable,
    ReceiptLineTable,
    PaymentNameTable,
    LoanChangeTable,
    EventTable,
    ImportTouchedTable,
  ],
)
class StoreDatabase extends _$StoreDatabase {
  new(super.e);

  /// The same number, for whoever needs it before a database is open.
  static const newestVersion = 28;

  /// Raised with every change of a table; `tool/check_store.dart` holds that.
  @override
  int get schemaVersion => 28;

  /// What brings version `n` to version `n + 1`, by `n`.
  ///
  /// The statements are written out: a step goes on making what its version
  /// had, whatever the tables become later.
  Map<int, Future<void> Function(Migrator)> get steps => {
    1: (_) => customStatement(
      'CREATE TABLE "cash_count" ( '
      '"household_id" TEXT NOT NULL REFERENCES household (id), '
      '"id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), '
      '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, '
      '"deleted_at" INTEGER NULL, '
      '"account_id" TEXT NOT NULL REFERENCES account (id), '
      '"counted_on" TEXT NOT NULL '
      "CHECK(\"counted_on\" LIKE '____-__-__'), "
      '"counted_minor" INTEGER NOT NULL, "expected_minor" INTEGER NOT NULL, '
      '"adjustment_transaction_id" TEXT NULL REFERENCES "transaction" (id), '
      'PRIMARY KEY ("id")) STRICT',
    ),
    2: (_) async {
      await customStatement(
        'CREATE TABLE "import_profile" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" '
        'INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" '
        'INTEGER NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL '
        'CHECK("kind" IN (\'statement\', \'migration\')), "preset_key" '
        'TEXT NULL, "account_id" TEXT NULL REFERENCES account (id), '
        '"format" TEXT NOT NULL CHECK("format" IN (\'csv\', \'xlsx\')), '
        '"encoding" TEXT NULL, "delimiter" TEXT NULL, "decimal_sep" '
        'TEXT NULL, "date_format" TEXT NULL, "skip_rows" INTEGER NOT '
        'NULL, "sign_convention" TEXT NOT NULL CHECK("sign_convention" '
        "IN ('signed', 'debit_credit_columns', 'inverted')), "
        '"column_map" TEXT NOT NULL, "type_values" TEXT NULL, PRIMARY '
        'KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "import_batch" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" '
        'INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" '
        'INTEGER NULL, "profile_id" TEXT NULL REFERENCES '
        'import_profile (id), "kind" TEXT NOT NULL CHECK("kind" IN '
        '(\'statement\', \'migration\')), "account_id" TEXT NULL '
        'REFERENCES account (id), "file_name" TEXT NOT NULL, '
        '"file_sha256" TEXT NOT NULL, "imported_at" INTEGER NOT NULL, '
        '"period_start" TEXT NULL CHECK("period_start" LIKE '
        '\'____-__-__\'), "period_end" TEXT NULL CHECK("period_end" LIKE '
        '\'____-__-__\'), "row_count" INTEGER NOT NULL, "created_count" '
        'INTEGER NOT NULL, "duplicate_count" INTEGER NOT NULL, '
        '"matched_count" INTEGER NOT NULL, "left_out_count" INTEGER '
        'NOT NULL, "created_account_count" INTEGER NOT NULL, '
        '"created_category_count" INTEGER NOT NULL, PRIMARY KEY '
        '("id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "import_merge" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" '
        'INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" '
        'INTEGER NULL, "batch_id" TEXT NOT NULL REFERENCES '
        'import_batch (id), "transaction_id" TEXT NOT NULL REFERENCES '
        '"transaction" (id), "previous_id" TEXT NULL REFERENCES '
        'import_merge (id), "former" TEXT NOT NULL, "written" TEXT NOT '
        'NULL, PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE INDEX import_merge_batch ON import_merge (batch_id)',
      );
      await customStatement(
        'CREATE INDEX import_merge_transaction ON import_merge '
        '(transaction_id)',
      );
    },
    3: (_) => customStatement(
      'ALTER TABLE "import_batch" ADD COLUMN "coverage_bp" INTEGER NULL',
    ),
    4: (_) async {
      const link = 'TEXT NULL REFERENCES category (id)';
      for (final (table, column) in const [
        ('category', '"seed_key" TEXT NULL'),
        ('category', '"merged_into_id" $link'),
        ('payee', '"declined_category_ids" TEXT NULL'),
        ('transaction_split', '"proposed_category_id" $link'),
        ('transaction_split', '"evidence" TEXT NULL'),
      ]) {
        await customStatement('ALTER TABLE "$table" ADD COLUMN $column');
      }
      // One that was given another name before is no longer known.
      await customStatement('UPDATE "category" SET "seed_key" = "name_key"');
      await customStatement(
        'UPDATE "transaction_split" SET "proposed_category_id" = '
        '"category_id" WHERE "category_source" IN '
        "('learned', 'words', 'starter')",
      );
    },
    5: (_) async {
      // A purchase named its one repayment. Now each repayment names what it
      // repays, so that a purchase can have several.
      await customStatement(
        'ALTER TABLE "transaction" ADD COLUMN "repays_transaction_id" '
        'TEXT NULL REFERENCES "transaction" (id)',
      );
      // Of two that name the same money one at most is there; the other was
      // deleted. The backups have the same step: `BackupRepository`.
      await customStatement(
        'UPDATE "transaction" AS r SET repays_transaction_id = '
        '(SELECT p.id FROM "transaction" p '
        'WHERE p.reimbursed_transaction_id = r.id '
        'ORDER BY p.deleted_at IS NOT NULL, p.updated_at DESC, p.id LIMIT 1) '
        'WHERE r.id IN (SELECT reimbursed_transaction_id FROM "transaction")',
      );
      await customStatement(
        'ALTER TABLE "transaction" DROP COLUMN "reimbursed_transaction_id"',
      );
      await customStatement(
        'CREATE INDEX transaction_repays '
        'ON "transaction" (repays_transaction_id) '
        'WHERE repays_transaction_id IS NOT NULL',
      );
      for (final (table, column) in const [
        ('transaction', 'is_occasional'),
        ('account', 'is_zakat_counted'),
      ]) {
        await customStatement(
          'ALTER TABLE "$table" ADD COLUMN "$column" INTEGER NOT NULL '
          'DEFAULT 0 CHECK("$column" IN (0, 1))',
        );
      }
      // A condition cannot be changed: the table is made again. The links to it
      // go by its name, and are looked at once the step is done.
      await customStatement(
        'CREATE TABLE "import_profile_of_six" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" '
        'INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" '
        'INTEGER NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL '
        'CHECK("kind" IN (\'statement\', \'migration\')), "preset_key" '
        'TEXT NULL, "account_id" TEXT NULL REFERENCES account (id), '
        '"format" TEXT NOT NULL CHECK("format" IN (\'csv\', \'xlsx\')), '
        '"encoding" TEXT NULL, "delimiter" TEXT NULL, "decimal_sep" '
        'TEXT NULL, "date_format" TEXT NULL, "skip_rows" INTEGER NOT '
        'NULL, "sign_convention" TEXT NOT NULL CHECK("sign_convention" '
        "IN ('signed', 'debit_credit_columns', 'inverted', "
        "'direction_column')), "
        '"column_map" TEXT NOT NULL, "type_values" TEXT NULL, PRIMARY '
        'KEY ("id")) STRICT',
      );
      await customStatement(
        'INSERT INTO "import_profile_of_six" SELECT * FROM "import_profile" '
        'ORDER BY rowid',
      );
      await customStatement('DROP TABLE "import_profile"');
      await customStatement(
        'ALTER TABLE "import_profile_of_six" RENAME TO "import_profile"',
      );
    },
    6: (_) async {
      await customStatement(
        'CREATE TABLE "budget" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
        '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
        'NOT NULL, "deleted_at" INTEGER NULL, "name" TEXT NOT NULL, "mode" '
        'TEXT NOT NULL CHECK("mode" IN (\'limits\', \'envelope\')), "period" '
        "TEXT NOT NULL CHECK(\"period\" IN ('monthly', 'weekly', 'pay_cycle', "
        '\'custom\')), "start_day" INTEGER NOT NULL CHECK("start_day" BETWEEN '
        '1 AND 28), "scope_jurisdiction" TEXT NULL '
        'CHECK(LENGTH("scope_jurisdiction") = 2), "planning_rate" TEXT NULL, '
        '"planning_rate_base" TEXT NULL REFERENCES currency (code), '
        '"planning_rate_quote" TEXT NULL REFERENCES currency (code), '
        '"is_active" INTEGER NOT NULL CHECK ("is_active" IN (0, 1)), PRIMARY '
        'KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "budget_line" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
        '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
        'NOT NULL, "deleted_at" INTEGER NULL, "budget_id" TEXT NOT NULL '
        'REFERENCES budget (id), "category_id" TEXT NOT NULL REFERENCES '
        'category (id), "currency" TEXT NOT NULL REFERENCES currency (code), '
        '"span" TEXT NOT NULL CHECK("span" IN (\'period\', \'year\')), '
        '"effective_from" TEXT NOT NULL CHECK("effective_from" LIKE '
        '\'____-__-__\'), "limit_minor" INTEGER NULL CHECK("limit_minor" > '
        '0), "count_basis" TEXT NOT NULL CHECK("count_basis" IN '
        "('account_amount', 'original_amount')), \"rollover_policy\" TEXT NOT "
        "NULL CHECK(\"rollover_policy\" IN ('none', 'carry_surplus', "
        '\'carry_both\')), "origin" TEXT NOT NULL CHECK("origin" IN '
        '(\'user\', \'proposed\')), PRIMARY KEY ("id"), UNIQUE ("budget_id", '
        '"category_id", "currency", "span", "effective_from")) STRICT',
      );
      for (final (table, column, name) in const [
        ('transaction', 'fee_of_id', 'transaction_fee_of'),
        ('import_merge', 'previous_id', 'import_merge_previous'),
      ]) {
        await customStatement(
          'CREATE INDEX $name ON "$table" ($column) '
          'WHERE $column IS NOT NULL',
        );
      }
    },
    7: (_) => customStatement(
      'CREATE TABLE "budget_cycle" ("household_id" TEXT NOT NULL REFERENCES '
      'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
      '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
      'NOT NULL, "deleted_at" INTEGER NULL, "budget_id" TEXT NOT NULL '
      'REFERENCES budget (id), "effective_from" TEXT NOT NULL '
      'CHECK("effective_from" LIKE \'____-__-__\'), "period" TEXT NOT NULL '
      "CHECK(\"period\" IN ('monthly', 'weekly', 'pay_cycle', 'custom')), "
      '"start_day" INTEGER NOT NULL CHECK("start_day" BETWEEN 1 AND 28), '
      '"limits" TEXT NOT NULL, '
      'PRIMARY KEY ("id"), UNIQUE ("budget_id", "effective_from")) STRICT',
    ),
    8: (_) async {
      await customStatement(
        'CREATE TABLE "series" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), '
        '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT '
        'NULL, "deleted_at" INTEGER NULL, "kind" TEXT NOT NULL '
        "CHECK(\"kind\" IN ('bill', 'subscription', 'income', "
        '\'transfer\')), "name" TEXT NULL, "category_id" TEXT NULL '
        'REFERENCES category (id), "is_autopay" INTEGER NOT NULL '
        'CHECK ("is_autopay" IN (0, 1)), "notice_period_days" INTEGER '
        'NULL CHECK("notice_period_days" >= 0), "commitment_ends_on" '
        'TEXT NULL CHECK("commitment_ends_on" LIKE \'____-__-__\'), '
        '"planned_end_on" TEXT NULL CHECK("planned_end_on" LIKE '
        '\'____-__-__\'), "ended_on" TEXT NULL CHECK("ended_on" LIKE '
        '\'____-__-__\'), PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "series_terms" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), '
        '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT '
        'NULL, "deleted_at" INTEGER NULL, "series_id" TEXT NOT NULL '
        'REFERENCES series (id), "effective_from" TEXT NOT NULL '
        'CHECK("effective_from" LIKE \'____-__-__\'), "anchor_date" '
        'TEXT NOT NULL CHECK("anchor_date" LIKE \'____-__-__\'), '
        '"rrule" TEXT NOT NULL, "account_id" TEXT NOT NULL REFERENCES '
        'account (id), "to_account_id" TEXT NULL REFERENCES account '
        '(id), "payee_id" TEXT NULL REFERENCES payee (id), '
        '"charge_currency" TEXT NOT NULL REFERENCES currency (code), '
        '"is_charge_currency_unknown" INTEGER NOT NULL CHECK '
        '("is_charge_currency_unknown" IN (0, 1)), "amount_minor" '
        'INTEGER NOT NULL CHECK("amount_minor" > 0), '
        '"is_amount_variable" INTEGER NOT NULL CHECK '
        '("is_amount_variable" IN (0, 1)), "amount_tolerance_bp" '
        'INTEGER NOT NULL CHECK("amount_tolerance_bp" >= 0), '
        '"trial_ends_on" TEXT NULL CHECK("trial_ends_on" LIKE '
        '\'____-__-__\'), "trial_amount_minor" INTEGER NULL '
        'CHECK("trial_amount_minor" >= 0), PRIMARY KEY ("id"), UNIQUE '
        '("series_id", "effective_from")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "occurrence" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), '
        '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT '
        'NULL, "deleted_at" INTEGER NULL, "series_id" TEXT NOT NULL '
        'REFERENCES series (id), "due_on" TEXT NOT NULL '
        'CHECK("due_on" LIKE \'____-__-__\'), "decision" TEXT NOT NULL '
        "CHECK(\"decision\" IN ('skipped', 'matched', 'settled')), "
        '"matched_transaction_id" TEXT NULL REFERENCES "transaction" '
        '(id), PRIMARY KEY ("id"), UNIQUE ("series_id", "due_on")) '
        'STRICT',
      );
      await customStatement(
        'CREATE TABLE "series_refusal" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), '
        '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT '
        'NULL, "deleted_at" INTEGER NULL, "series_id" TEXT NOT NULL '
        'REFERENCES series (id), "transaction_id" TEXT NOT NULL '
        'REFERENCES "transaction" (id), PRIMARY KEY ("id"), UNIQUE '
        '("series_id", "transaction_id")) STRICT',
      );
      for (final table in const ['budget', 'budget_cycle']) {
        await customStatement(
          'ALTER TABLE "$table" ADD COLUMN "income_series_id" TEXT NULL '
          'REFERENCES series (id)',
        );
      }
    },
    9: (_) async {
      await customStatement(
        'CREATE TABLE "declined_transfer" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" '
        'INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" '
        'INTEGER NULL, "outgoing_id" TEXT NOT NULL REFERENCES "transaction" '
        '(id), "incoming_id" TEXT NOT NULL REFERENCES "transaction" (id), '
        'PRIMARY KEY ("id"), UNIQUE ("outgoing_id", "incoming_id")) STRICT',
      );
      // The user can make a transfer of two entries: no import did.
      await customStatement(
        'CREATE TABLE "import_merge_of_ten" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" '
        'INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" '
        'INTEGER NULL, "batch_id" TEXT NULL REFERENCES '
        'import_batch (id), "transaction_id" TEXT NOT NULL REFERENCES '
        '"transaction" (id), "previous_id" TEXT NULL REFERENCES '
        'import_merge (id), "former" TEXT NOT NULL, "written" TEXT NOT '
        'NULL, PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'INSERT INTO "import_merge_of_ten" SELECT * FROM "import_merge" '
        'ORDER BY rowid',
      );
      await customStatement('DROP TABLE "import_merge"');
      await customStatement(
        'ALTER TABLE "import_merge_of_ten" RENAME TO "import_merge"',
      );
      for (final (name, column, only) in const [
        ('import_merge_batch', 'batch_id', ''),
        ('import_merge_transaction', 'transaction_id', ''),
        (
          'import_merge_previous',
          'previous_id',
          ' WHERE previous_id IS NOT NULL',
        ),
      ]) {
        await customStatement(
          'CREATE INDEX $name ON import_merge ($column)$only',
        );
      }
    },
    10: (_) async {
      await customStatement(
        'ALTER TABLE "series" ADD COLUMN "is_reminder_on" INTEGER NOT NULL '
        'DEFAULT 1 CHECK ("is_reminder_on" IN (0, 1))',
      );
      await customStatement(
        'ALTER TABLE "series" ADD COLUMN "reminder_lead_days" INTEGER NOT '
        'NULL DEFAULT 3 CHECK("reminder_lead_days" >= 0)',
      );
      // What is charged by itself needs nobody.
      await customStatement(
        'UPDATE "series" SET "is_reminder_on" = 0 WHERE "is_autopay" = 1',
      );
      await customStatement(
        'CREATE TABLE "snooze" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND '
        '"id" = LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" '
        'INTEGER NOT NULL, "deleted_at" INTEGER NULL, "target_type" TEXT '
        'NOT NULL CHECK("target_type" IN ' // one line for the values
        "('occurrence', 'series', 'suggestion', 'rating', 'cash_count')), "
        '"target_id" TEXT NOT NULL, "until_on" TEXT NOT NULL '
        'CHECK("until_on" LIKE \'____-__-__\'), '
        'PRIMARY KEY ("id"), UNIQUE ("target_type", "target_id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "scheduled_notification" ("id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "platform_id" '
        'INTEGER NOT NULL UNIQUE, "notification_kind" TEXT NOT NULL, '
        '"target_type" TEXT NOT NULL CHECK("target_type" IN (\'series\', '
        '\'budget_line\')), "target_id" TEXT NOT NULL, "about_on" TEXT NOT '
        'NULL CHECK("about_on" LIKE \'____-__-__\'), "step" TEXT NOT NULL, '
        '"fire_at" INTEGER NOT NULL, "state" TEXT NOT NULL CHECK("state" IN '
        '(\'scheduled\', \'delivered\', \'opened\', \'missed\')), "checked_at" '
        'INTEGER NULL, "acknowledged_at" INTEGER NULL, PRIMARY KEY ("id"), '
        'UNIQUE ("notification_kind", "target_type", "target_id", '
        '"about_on", "step")) STRICT',
      );
    },
    11: (_) async {
      await customStatement(
        'ALTER TABLE "series" ADD COLUMN "is_income_guaranteed" INTEGER NOT '
        'NULL DEFAULT 1 CHECK ("is_income_guaranteed" IN (0, 1))',
      );
    },
    12: (_) async {
      // A reminder can be of a pocket. A condition cannot be changed: the table
      // is made again. Nothing links to it.
      await customStatement(
        'CREATE TABLE "scheduled_notification_of_13" ("id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "platform_id" '
        'INTEGER NOT NULL UNIQUE, "notification_kind" TEXT NOT NULL, '
        '"target_type" TEXT NOT NULL CHECK("target_type" IN (\'series\', '
        '\'budget_line\', \'pocket\')), "target_id" TEXT NOT NULL, '
        '"about_on" TEXT NOT NULL CHECK("about_on" LIKE \'____-__-__\'), '
        '"step" TEXT NOT NULL, "fire_at" INTEGER NOT NULL, "state" TEXT NOT '
        "NULL CHECK(\"state\" IN ('scheduled', 'delivered', 'opened', "
        '\'missed\')), "checked_at" INTEGER NULL, "acknowledged_at" INTEGER '
        'NULL, PRIMARY KEY ("id"), UNIQUE ("notification_kind", '
        '"target_type", "target_id", "about_on", "step")) STRICT',
      );
      await customStatement(
        'INSERT INTO "scheduled_notification_of_13" '
        'SELECT * FROM "scheduled_notification" ORDER BY rowid',
      );
      await customStatement('DROP TABLE "scheduled_notification"');
      await customStatement(
        'ALTER TABLE "scheduled_notification_of_13" '
        'RENAME TO "scheduled_notification"',
      );
    },
    13: (_) async {
      await customStatement(
        'ALTER TABLE "account" ADD COLUMN "owner_name" TEXT NULL',
      );
    },
    14: (_) async {
      await customStatement(
        'CREATE TABLE "suggestion" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND '
        '"id" = LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" '
        'INTEGER NOT NULL, "deleted_at" INTEGER NULL, "suggestion_type" TEXT '
        'NOT NULL, "target_id" TEXT NOT NULL, "currency" TEXT NULL '
        'REFERENCES currency (code), "estimated_impact_minor" INTEGER NULL, '
        '"shown_on" TEXT NOT NULL CHECK("shown_on" LIKE \'____-__-__\'), '
        '"was_urgent" INTEGER NOT NULL CHECK ("was_urgent" IN (0, 1)), '
        '"state" TEXT NOT NULL CHECK("state" IN ' // one line for the values
        "('shown', 'snoozed', 'accepted', 'dismissed', 'expired')), "
        '"decided_on" TEXT NULL CHECK("decided_on" LIKE \'____-__-__\'), '
        '"decided_at" INTEGER NULL, "until_on" TEXT NULL CHECK("until_on" '
        'LIKE \'____-__-__\'), "is_forgiven" INTEGER NOT NULL CHECK '
        '("is_forgiven" IN (0, 1)), PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE UNIQUE INDEX suggestion_open '
        'ON suggestion (household_id, suggestion_type, target_id) '
        "WHERE deleted_at IS NULL AND state IN ('shown', 'snoozed')",
      );
    },
    15: (_) async {
      for (final column in const [
        '"day_most_minor" INTEGER NULL CHECK("day_most_minor" > 0)',
        '''
"closed_weekdays" INTEGER NOT NULL DEFAULT 0
CHECK("closed_weekdays" BETWEEN 0 AND 127)''',
        '"holidays_of" TEXT NULL CHECK(LENGTH("holidays_of") = 2)',
        '"beyond" TEXT NULL CHECK("beyond" IN (\'stop\', \'rest\'))',
        '"rest_account_id" TEXT NULL REFERENCES account (id)',
      ]) {
        await customStatement('ALTER TABLE "account" ADD COLUMN $column');
      }
      await customStatement(
        'ALTER TABLE "transaction" ADD COLUMN "rest_of_id" TEXT NULL '
        'REFERENCES "transaction" (id)',
      );
      await customStatement(
        'CREATE INDEX transaction_rest_of ON "transaction" (rest_of_id) '
        'WHERE rest_of_id IS NOT NULL',
      );
    },
    16: (_) async {
      for (final (table, column) in const [
        ('account', '"only_at" TEXT NULL'),
        (
          'account',
          '"opening_expires_on" TEXT NULL '
              'CHECK("opening_expires_on" LIKE \'____-__-__\')',
        ),
        (
          'transaction',
          '"expires_on" TEXT NULL CHECK("expires_on" LIKE \'____-__-__\')',
        ),
      ]) {
        await customStatement('ALTER TABLE "$table" ADD COLUMN $column');
      }
      // A reminder can be of an account too: the table is made again.
      await customStatement(
        'CREATE TABLE "scheduled_notification_of_17" ("id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "platform_id" '
        'INTEGER NOT NULL UNIQUE, "notification_kind" TEXT NOT NULL, '
        '"target_type" TEXT NOT NULL CHECK("target_type" IN (\'series\', '
        "'budget_line', 'pocket', 'account')), "
        '"target_id" TEXT NOT NULL, '
        '"about_on" TEXT NOT NULL CHECK("about_on" LIKE \'____-__-__\'), '
        '"step" TEXT NOT NULL, "fire_at" INTEGER NOT NULL, "state" TEXT NOT '
        "NULL CHECK(\"state\" IN ('scheduled', 'delivered', 'opened', "
        '\'missed\')), "checked_at" INTEGER NULL, "acknowledged_at" INTEGER '
        'NULL, PRIMARY KEY ("id"), UNIQUE ("notification_kind", '
        '"target_type", "target_id", "about_on", "step")) STRICT',
      );
      await customStatement(
        'INSERT INTO "scheduled_notification_of_17" '
        'SELECT * FROM "scheduled_notification" ORDER BY rowid',
      );
      await customStatement('DROP TABLE "scheduled_notification"');
      await customStatement(
        'ALTER TABLE "scheduled_notification_of_17" '
        'RENAME TO "scheduled_notification"',
      );
    },
    17: (_) async {
      for (final (table, column) in const [
        (
          'series',
          '"is_estimate_counted" INTEGER NOT NULL DEFAULT 1 '
              'CHECK ("is_estimate_counted" IN (0, 1))',
        ),
        (
          'series',
          '"asked_from" TEXT NULL CHECK("asked_from" LIKE \'____-__-__\')',
        ),
        (
          'series_terms',
          '"careful_minor" INTEGER NULL CHECK("careful_minor" > 0)',
        ),
      ]) {
        await customStatement('ALTER TABLE "$table" ADD COLUMN $column');
      }
      // `SeriesRepository.askFrom` says since when: it knows what day it is.
    },
    18: (_) async {
      for (final column in const [
        '''
"expiry_unit" TEXT NULL
CHECK("expiry_unit" IN ('date', 'day', 'month', 'year'))''',
        '"expiry_count" INTEGER NULL CHECK("expiry_count" >= 0)',
        '"expiry_on" TEXT NULL CHECK("expiry_on" LIKE \'__-__\')',
      ]) {
        await customStatement('ALTER TABLE "account" ADD COLUMN $column');
      }
      await customStatement(
        'CREATE TABLE "kept_amount" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
        '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
        'NOT NULL, "deleted_at" INTEGER NULL, "account_id" TEXT NOT NULL '
        'REFERENCES account (id), "expired_on" TEXT NOT NULL '
        "CHECK(\"expired_on\" LIKE '____-__-__'), \"kept_on\" TEXT NOT NULL "
        "CHECK(\"kept_on\" LIKE '____-__-__'), \"amount_minor\" INTEGER NOT "
        'NULL CHECK("amount_minor" > 0), "until_on" TEXT NOT NULL '
        "CHECK(\"until_on\" LIKE '____-__-__'), PRIMARY KEY (\"id\")) STRICT",
      );
      await customStatement(
        'CREATE INDEX kept_amount_account ON kept_amount (account_id)',
      );
      // The question about such an amount can be put off: made again.
      await customStatement(
        'CREATE TABLE "snooze_of_19" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
        '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
        'NOT NULL, "deleted_at" INTEGER NULL, "target_type" TEXT NOT NULL '
        "CHECK(\"target_type\" IN ('occurrence', 'series', 'suggestion', "
        "'rating', 'cash_count', 'last_day')), \"target_id\" TEXT NOT NULL, "
        '"until_on" TEXT NOT NULL CHECK("until_on" LIKE \'____-__-__\'), '
        'PRIMARY KEY ("id"), UNIQUE ("target_type", "target_id")) STRICT',
      );
      await customStatement(
        'INSERT INTO "snooze_of_19" SELECT * FROM "snooze" ORDER BY rowid',
      );
      await customStatement('DROP TABLE "snooze"');
      await customStatement('ALTER TABLE "snooze_of_19" RENAME TO "snooze"');
    },
    19: (_) async {
      await customStatement(
        'ALTER TABLE "series" ADD COLUMN "is_use_asked" INTEGER NOT NULL '
        'DEFAULT 1 CHECK ("is_use_asked" IN (0, 1))',
      );
      await customStatement(
        'CREATE TABLE "rating" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
        '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
        'NOT NULL, "deleted_at" INTEGER NULL, "target_type" TEXT NOT NULL '
        "CHECK(\"target_type\" IN ('transaction', 'series')), "
        '"target_id" TEXT NOT NULL, "period_start" TEXT NULL '
        'CHECK("period_start" LIKE \'____-__-__\'), "value" TEXT NULL '
        "CHECK(\"value\" IN ('worth_it', 'okay', 'regret')), "
        '"use_level" TEXT NULL '
        "CHECK(\"use_level\" IN ('often', 'sometimes', 'never')), "
        '"use_count" INTEGER NULL CHECK("use_count" >= 0), '
        '"prompt_on" TEXT NOT NULL CHECK("prompt_on" LIKE \'____-__-__\'), '
        '"rated_at" INTEGER NOT NULL, PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE UNIQUE INDEX rating_period '
        'ON rating (target_type, target_id, period_start) '
        'WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE UNIQUE INDEX rating_purchase ON rating (target_id) '
        "WHERE deleted_at IS NULL AND target_type = 'transaction'",
      );
    },
    20: (_) async {
      await customStatement(
        'CREATE TABLE "zakat_threshold" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = '
        '36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, '
        '"updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "country" '
        'TEXT NOT NULL CHECK("country" IN (\'FR\', \'TN\')), "currency" TEXT '
        'NOT NULL REFERENCES currency (code), "amount_minor" INTEGER NOT NULL '
        'CHECK("amount_minor" > 0), "valid_from" TEXT NOT NULL '
        'CHECK("valid_from" LIKE \'____-__-__\'), "note" TEXT NULL, PRIMARY '
        'KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE UNIQUE INDEX zakat_threshold_from ON zakat_threshold '
        '(country, valid_from) WHERE deleted_at IS NULL',
      );
      await customStatement(
        'CREATE TABLE "zakat_item" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
        '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
        'NOT NULL, "deleted_at" INTEGER NULL, "label" TEXT NOT NULL, "kind" '
        'TEXT NOT NULL CHECK("kind" IN (\'owned\', \'owed\')), "currency" '
        'TEXT NOT NULL REFERENCES currency (code), "amount_minor" INTEGER NOT '
        'NULL CHECK("amount_minor" > 0), "held_from" TEXT NOT NULL '
        'CHECK("held_from" LIKE \'____-__-__\'), "held_until" TEXT NULL '
        'CHECK("held_until" LIKE \'____-__-__\'), PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "zakat_record" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" '
        '= LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER '
        'NOT NULL, "deleted_at" INTEGER NULL, "started_on" TEXT NOT NULL '
        'CHECK("started_on" LIKE \'____-__-__\'), "due_on" TEXT NOT NULL '
        'CHECK("due_on" LIKE \'____-__-__\'), "currency" TEXT NOT NULL '
        'REFERENCES currency (code), "threshold_minor" INTEGER NOT NULL, '
        '"total_minor" INTEGER NOT NULL, "due_minor" INTEGER NOT NULL, '
        '"rates" TEXT NULL, '
        '"paid_transaction_id" TEXT NULL REFERENCES "transaction" (id), '
        'PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE UNIQUE INDEX zakat_record_due ON zakat_record (due_on, '
        'currency) WHERE deleted_at IS NULL',
      );
      // A reminder can be of the lunar year too: the table is made again.
      await customStatement(
        'CREATE TABLE "scheduled_notification_of_21" ("id" TEXT NOT NULL '
        'CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "platform_id" '
        'INTEGER NOT NULL UNIQUE, "notification_kind" TEXT NOT NULL, '
        '"target_type" TEXT NOT NULL CHECK("target_type" IN (\'series\', '
        "'budget_line', 'pocket', 'account', 'zakat')), \"target_id\" TEXT "
        'NOT NULL, "about_on" TEXT NOT NULL CHECK("about_on" LIKE '
        '\'____-__-__\'), "step" TEXT NOT NULL, "fire_at" INTEGER NOT NULL, '
        '"state" TEXT NOT NULL CHECK("state" IN (\'scheduled\', '
        "'delivered', 'opened', 'missed')), \"checked_at\" INTEGER NULL, "
        '"acknowledged_at" INTEGER NULL, PRIMARY KEY ("id"), UNIQUE '
        '("notification_kind", "target_type", "target_id", "about_on", '
        '"step")) STRICT',
      );
      await customStatement(
        'INSERT INTO "scheduled_notification_of_21" '
        'SELECT * FROM "scheduled_notification" ORDER BY rowid',
      );
      await customStatement('DROP TABLE "scheduled_notification"');
      await customStatement(
        'ALTER TABLE "scheduled_notification_of_21" '
        'RENAME TO "scheduled_notification"',
      );
    },
    21: (_) async {
      await customStatement(
        'CREATE TABLE "attachment" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id")'
        ' = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, '
        '"updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
        '"transaction_id" TEXT NULL REFERENCES "transaction" (id), '
        '"file_path" TEXT NOT NULL, "mime" TEXT NOT NULL, "sha256" TEXT '
        'NOT NULL, "byte_size" INTEGER NOT NULL CHECK("byte_size" > 0), '
        '"kind" TEXT NOT NULL CHECK("kind" IN (\'receipt\', \'invoice\', '
        '\'exchange_slip\', \'statement\', \'other\')), PRIMARY KEY ("id")) '
        'STRICT',
      );
      await customStatement(
        'CREATE TABLE "receipt" ("household_id" TEXT NOT NULL REFERENCES '
        'household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND '
        '"id" = LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at"'
        ' INTEGER NOT NULL, "deleted_at" INTEGER NULL, "transaction_id" '
        'TEXT NULL REFERENCES "transaction" (id), "attachment_id" TEXT '
        'NULL REFERENCES attachment (id), "is_photo_kept" INTEGER NOT NULL '
        'CHECK ("is_photo_kept" IN (0, 1)), "state" TEXT NOT NULL '
        'CHECK("state" IN (\'draft\', \'saved\', \'discarded\')), "reader" TEXT'
        ' NOT NULL CHECK("reader" IN (\'tesseract\', \'system\', \'pdf\', '
        '\'none\')), "reader_languages" TEXT NULL, "text_raw" TEXT NULL, '
        '"payee_text" TEXT NULL, "receipt_date" TEXT NULL '
        'CHECK("receipt_date" LIKE \'____-__-__\'), "total_minor" INTEGER '
        'NULL, "currency" TEXT NULL REFERENCES currency (code), '
        '"stamp_duty_minor" INTEGER NULL, "vat_lines" TEXT NULL, '
        '"payments" TEXT NULL, "total_confidence_bp" INTEGER NOT NULL, '
        '"unread_line_count" INTEGER NOT NULL, PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "receipt_line" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id")'
        ' = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, '
        '"updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
        '"receipt_id" TEXT NOT NULL REFERENCES receipt (id), "sort_order"'
        ' INTEGER NOT NULL, "label_raw" TEXT NOT NULL, "quantity_milli" '
        'INTEGER NULL, "amount_minor" INTEGER NOT NULL, "kind" TEXT NOT '
        'NULL CHECK("kind" IN (\'item\', \'discount\')), "category_id" TEXT '
        'NULL REFERENCES category (id), PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE TABLE "payment_name" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id")'
        ' = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, '
        '"updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
        '"name_key" TEXT NOT NULL, "account_id" TEXT NOT NULL REFERENCES '
        'account (id), PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'CREATE INDEX attachment_transaction ON attachment '
        '(transaction_id)',
      );
      await customStatement(
        'CREATE INDEX receipt_transaction ON receipt (transaction_id)',
      );
      await customStatement(
        'CREATE INDEX receipt_attachment ON receipt (attachment_id)',
      );
      await customStatement(
        'CREATE INDEX receipt_line_order ON receipt_line (receipt_id, '
        'sort_order)',
      );
      await customStatement(
        'CREATE UNIQUE INDEX payment_name_key ON payment_name '
        '(household_id, name_key) WHERE deleted_at IS NULL',
      );
    },
    22: (_) async {
      await customStatement(
        'CREATE TABLE "person" ("household_id" TEXT NOT NULL '
        'REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id")'
        ' = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, '
        '"updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
        '"name" TEXT NOT NULL, PRIMARY KEY ("id")) STRICT',
      );
      await customStatement(
        'ALTER TABLE "transaction_split" ADD COLUMN "person_id" TEXT NULL '
        'REFERENCES person (id)',
      );
      await customStatement(
        'CREATE INDEX split_person ON transaction_split (person_id) '
        'WHERE person_id IS NOT NULL',
      );
    },
    23: (_) async {
      for (final (table, column) in const [
        (
          'account',
          '"monthly_use" TEXT NULL '
              'CHECK("monthly_use" IN '
              "('purchase', 'purchase_or_withdrawal'))",
        ),
        (
          'account',
          '"monthly_fee_minor" INTEGER NULL CHECK("monthly_fee_minor" > 0)',
        ),
        (
          'account',
          '"monthly_use_said_on" TEXT NULL '
              'CHECK("monthly_use_said_on" LIKE \'____-__-__\')',
        ),
        (
          'transaction',
          '"is_to_review" INTEGER NOT NULL DEFAULT 0 '
              'CHECK ("is_to_review" IN (0, 1))',
        ),
        (
          'transaction',
          '"is_by_card" INTEGER NULL CHECK ("is_by_card" IN (0, 1))',
        ),
      ]) {
        await customStatement('ALTER TABLE "$table" ADD COLUMN $column');
      }
    },
    24: (_) async {
      await customStatement(
        '''
CREATE TABLE "loan_change" ("household_id" TEXT NOT NULL REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "person_id" TEXT NOT NULL REFERENCES person (id), "currency" TEXT NOT NULL REFERENCES currency (code), "day" TEXT NOT NULL CHECK("day" LIKE '____-__-__'), "amount_minor" INTEGER NOT NULL CHECK(NOT ("amount_minor" = 0)), "reason" TEXT NOT NULL CHECK("reason" IN ('start', 'settled')), PRIMARY KEY ("id")) STRICT''',
      );
      await customStatement(
        'CREATE INDEX loan_change_person '
        'ON loan_change (household_id, person_id, currency)',
      );
    },
    25: (_) async {
      await customStatement(
        '''
CREATE TABLE "event" ("household_id" TEXT NOT NULL REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL CHECK("kind" IN ('trip', 'party', 'move', 'other')), "first_day" TEXT NOT NULL CHECK("first_day" LIKE '____-__-__'), "last_day" TEXT NOT NULL CHECK("last_day" LIKE '____-__-__'), "currency" TEXT NOT NULL REFERENCES currency (code), "planned_minor" INTEGER NULL CHECK("planned_minor" > 0), "is_out_of_usual" INTEGER NOT NULL DEFAULT 1 CHECK ("is_out_of_usual" IN (0, 1)), "is_proposed" INTEGER NOT NULL DEFAULT 1 CHECK ("is_proposed" IN (0, 1)), PRIMARY KEY ("id"), CHECK (last_day >= first_day)) STRICT''',
      );
      await customStatement(
        'CREATE INDEX event_first_day ON event (household_id, first_day)',
      );
      await customStatement(
        'ALTER TABLE "transaction" '
        'ADD COLUMN "event_id" TEXT NULL REFERENCES event (id)',
      );
      await customStatement(
        'CREATE INDEX transaction_event '
        'ON "transaction" (event_id) '
        'WHERE event_id IS NOT NULL',
      );
    },
    26: (_) async {
      // One more name among those the app gives by itself.
      await customStatement(
        '''
CREATE TABLE "category_of_27" ("household_id" TEXT NOT NULL REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "parent_id" TEXT NULL REFERENCES category (id), "name" TEXT NOT NULL, "name_key" TEXT NULL, "kind" TEXT NOT NULL CHECK("kind" IN ('expense', 'income', 'transfer')), "nature" TEXT NOT NULL CHECK("nature" IN ('fixed', 'essential', 'discretionary')), "icon" TEXT NOT NULL, "colour" TEXT NOT NULL, "sort_order" INTEGER NOT NULL, "system_key" TEXT NULL CHECK("system_key" IN ('fx_and_fees', 'untracked_cash', 'uncategorised', 'transfer', 'unexplained')), "archived_at" INTEGER NULL, "seed_key" TEXT NULL, "merged_into_id" TEXT NULL REFERENCES category (id), PRIMARY KEY ("id")) STRICT''',
      );
      const columns =
          'household_id, id, created_at, updated_at, deleted_at, parent_id, '
          'name, name_key, kind, nature, icon, colour, sort_order, '
          'system_key, archived_at, seed_key, merged_into_id';
      await customStatement(
        'INSERT INTO "category_of_27" ($columns) '
        'SELECT $columns FROM "category" ORDER BY rowid',
      );
      await customStatement('DROP TABLE "category"');
      await customStatement(
        'ALTER TABLE "category_of_27" RENAME TO "category"',
      );
      await customStatement(
        'ALTER TABLE "transaction" ADD COLUMN "former_category" TEXT NULL',
      );
      await customStatement(
        '''
CREATE TABLE "import_touched" ("household_id" TEXT NOT NULL REFERENCES household (id), "id" TEXT NOT NULL CHECK(LENGTH("id") = 36 AND "id" = LOWER("id")), "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, "batch_id" TEXT NOT NULL REFERENCES import_batch (id), "touched_table" TEXT NOT NULL, "row_id" TEXT NOT NULL, "former_ref" TEXT NULL, "former" TEXT NULL, PRIMARY KEY ("id")) STRICT''',
      );
      await customStatement(
        'CREATE INDEX import_touched_batch '
        'ON import_touched (batch_id, touched_table, row_id)',
      );
    },
    27: (_) async {
      const unit =
          '"unit" TEXT NULL CHECK("unit" IN '
          "('piece', 'kilogram', 'litre'))";
      for (final column in [
        '"label" TEXT NULL',
        '"label_said" TEXT NULL',
        '"amount_read_minor" INTEGER NULL',
        unit,
        '"unit_price" TEXT NULL',
      ]) {
        await customStatement('ALTER TABLE "receipt_line" ADD COLUMN $column');
      }
    },
  };

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => _inOneGo(schemaVersion, migrator.createAll),
    onUpgrade: (migrator, from, to) async {
      for (var version = from; version < to; version++) {
        final step = steps[version];
        if (step == null) throw StateError('No migration from $version');
        await _inOneGo(version + 1, () => step(migrator));
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await refreshReferenceRows(this);
    },
  );

  /// The change and its version number are saved together or not at all, so an
  /// app killed in the middle starts again from a whole database.
  Future<void> _inOneGo(int version, Future<void> Function() change) =>
      transaction(() async {
        // Another opener may have done it while this one waited for its turn.
        final found = await customSelect('PRAGMA user_version').getSingle();
        if (found.read<int>('user_version') >= version) return;
        await change();
        final broken = await customSelect('PRAGMA foreign_key_check').get();
        if (broken.isNotEmpty) {
          throw StateError('A migration broke ${broken.length} link(s)');
        }
        await customStatement('PRAGMA user_version = $version');
      });
}
