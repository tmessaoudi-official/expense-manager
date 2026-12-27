import 'package:sqlite3/sqlite3.dart';

/// Purchases of version 5 and the money that repaid them, on the samples of
/// that version: a purchase named its one repayment, and one that was deleted
/// could name the same.
const _account = '0198c0de-0000-7000-8000-000000000020';

String linkId(int end) => '0198c0de-0000-7000-8000-000000000$end';

void addLinksOfFive(Database db) {
  void row(int end, int minor, {int at = 1, int? gone, int? by}) => db.execute(
    'INSERT INTO "transaction" (household_id, id, created_at, updated_at, '
    'deleted_at, account_id, date, amount_minor, currency, fx_status, '
    'status, source, is_history, is_reimbursable, reimbursed_transaction_id) '
    "SELECT household_id, ?, 1, ?, ?, id, '2026-12-02', ?, currency, 'none', "
    "'pending', 'manual', 0, ?, ? FROM account WHERE id = '$_account'",
    [
      linkId(end), at, gone, minor, //
      if (minor < 0) 1 else 0,
      if (by == null) null else linkId(by),
    ],
  );
  db.execute('BEGIN');
  // Whoever is there has it, however late the other changed.
  row(200, 500);
  row(201, -500, at: 9, gone: 9, by: 200);
  row(202, -500, at: 2, by: 200);
  // Of two that are gone, the one that changed last.
  row(210, 600);
  row(211, -600, at: 3, gone: 3, by: 210);
  row(212, -600, at: 8, gone: 8, by: 210);
  // Of the same moment, the first by its name.
  row(220, 700);
  row(222, -700, at: 4, gone: 4, by: 220);
  row(221, -700, at: 4, gone: 4, by: 220);
  row(230, 800);
  db.execute('COMMIT');
}

/// What each of them repays in version 6.
final Map<String, String?> linksOfSix = {
  linkId(200): linkId(202),
  linkId(210): linkId(212),
  linkId(220): linkId(221),
  linkId(230): null,
  // Of the samples themselves.
  '0198c0de-0000-7000-8000-000000000060':
      '0198c0de-0000-7000-8000-000000000061',
};
