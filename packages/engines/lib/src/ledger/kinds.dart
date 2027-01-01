/// The lists of values of the ledger (docs/spec/02-data-model.md §4).
library;

enum AccountType { cash, current, savings, card, wallet, loan }

/// Whether the money of an account can be turned into another currency. The
/// user says so. Money that is [localOnly] never feeds another pocket.
enum Convertibility { convertible, localOnly, blocked, unknown }

enum CategoryKind { expense, income, transfer }

/// How much of a choice the spending is. Only [discretionary] is ever
/// questioned (`GRD-008`).
enum CategoryNature { fixed, essential, discretionary }

/// The categories the app writes to by itself. They keep this mark when the
/// user gives them another name.
enum SystemCategory {
  fxAndFees,
  untrackedCash,
  uncategorised,
  transfer,

  /// What only corrected a balance, in another app. It is made by the first
  /// import that holds one.
  unexplained,
}

/// [pending] is recorded and not seen on a statement yet, [cleared] is seen or
/// confirmed, [reconciled] is inside a reconciled statement.
enum EntryStatus { pending, cleared, reconciled }

/// The way a transaction came in.
enum EntrySource {
  manual,
  import,
  migration,
  notification,
  smsNotification,
  receipt,
  voice,
  share,
  pdfStatement,
  bank,
}

/// Who chose the category of a part.
enum CategorySource {
  user,
  rule,
  payeeDefault,
  learned,
  words,
  starter,
  imported,
  none,
}

/// Whether the amount of a foreign purchase is known.
enum FxStatus { none, estimated, realised, unconverted }

enum FxSource { statement, network, reference, derived, user }

/// How a payee alias is compared with the text of the bank.
enum AliasMatch { exact, prefix, contains }

enum AliasOrigin { user, learned }

/// Limits by category, or every unit of income put in an envelope (`BUD-007`,
/// later).
enum BudgetMode { limits, envelope }

/// How long a period of a budget is (`BUD-002`). From payday to payday comes
/// with the income the user chose (`ENG-011` rule 15).
enum BudgetPeriod { monthly, weekly, payCycle, custom }

/// Whether a limit is for each period of the budget, or for a calendar year
/// (`BUD-008`).
enum LimitSpan { period, year }

/// What fills a limit (`ENG-011` rule 2): what left the accounts of its
/// currency, or every purchase whose price was in it, whatever the account.
enum CountBasis { accountAmount, originalAmount }

/// What of a period goes into the next one (`BUD-004`): nothing, what was not
/// spent, or that and what was spent too much.
enum CarryOver { none, carrySurplus, carryBoth }

/// What an event is (`LED-021`).
enum EventKind { trip, party, move, other }

/// Who thought of a limit.
enum LimitOrigin { user, proposed }
