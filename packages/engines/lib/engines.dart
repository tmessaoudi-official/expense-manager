/// Money, currencies, parsing, every ENG item, the fact registry and the
/// templates (docs/spec/06-architecture.md §4). Plain Dart.
library;

export 'package:decimal/decimal.dart' show Decimal;

export 'src/backup/passphrase.dart';
export 'src/categories/categorising.dart';
export 'src/categories/category_words.dart';
export 'src/categories/rules.dart';
export 'src/categories/starter_words.dart';
export 'src/coach/proof.dart';
export 'src/coach/put_aside.dart';
export 'src/coach/suggestions.dart';
export 'src/coach/worth.dart';
export 'src/export/ledger_export.dart';
export 'src/foresight/horizon.dart';
export 'src/foresight/pocket_ahead.dart';
export 'src/foresight/pocket_flow.dart';
export 'src/foresight/safe_to_spend.dart';
export 'src/foresight/usual_week.dart';
export 'src/foresight/year_end.dart';
export 'src/fx/combined.dart';
export 'src/fx/conversion.dart';
export 'src/fx/cost.dart';
export 'src/fx/planning.dart';
export 'src/fx/rate_feed.dart';
export 'src/fx/typed_rate.dart';
export 'src/imports/bank_label.dart';
export 'src/imports/coverage.dart';
export 'src/imports/duplicate_guard.dart';
export 'src/imports/payee_finder.dart';
export 'src/imports/source_cell.dart';
export 'src/imports/source_file.dart';
export 'src/imports/statement_layout.dart';
export 'src/imports/statement_reader.dart';
export 'src/insights/charges.dart';
export 'src/insights/stay.dart';
export 'src/insights/typical.dart';
export 'src/ledger/account_limits.dart';
export 'src/ledger/accounts_to_check.dart';
export 'src/ledger/balances.dart';
export 'src/ledger/budget.dart';
export 'src/ledger/budget_calendar.dart';
export 'src/ledger/budget_line.dart';
export 'src/ledger/budget_said.dart';
export 'src/ledger/budget_together.dart';
export 'src/ledger/card_use.dart';
export 'src/ledger/country.dart';
export 'src/ledger/entry.dart';
export 'src/ledger/entry_filter.dart';
export 'src/ledger/event_cost.dart';
export 'src/ledger/expiry_rule.dart';
export 'src/ledger/foreign.dart';
export 'src/ledger/kinds.dart';
export 'src/ledger/last_days.dart';
export 'src/ledger/ledger_check.dart';
export 'src/ledger/loans.dart';
export 'src/ledger/month_days.dart';
export 'src/ledger/month_result.dart';
export 'src/ledger/names.dart';
export 'src/ledger/quick_categories.dart';
export 'src/ledger/reconciling.dart';
export 'src/ledger/repayment.dart';
export 'src/ledger/starting_categories.dart';
export 'src/ledger/which_card.dart';
export 'src/money/amount_parser.dart';
export 'src/money/amount_words.dart';
export 'src/money/currency.dart';
export 'src/money/currency_format.dart'
    show
        CurrencyFormat,
        DigitsStyle,
        SymbolPosition,
        formatMoney,
        groupDigits,
        supportedLocales;
export 'src/money/money.dart';
export 'src/money/typed_amount.dart';
export 'src/moving/former_ledger.dart';
export 'src/moving/former_names.dart';
export 'src/moving/former_reading.dart';
export 'src/moving/moving_categories.dart';
export 'src/moving/moving_choices.dart';
export 'src/moving/moving_matches.dart';
export 'src/moving/moving_plan.dart';
export 'src/moving/moving_proposals.dart';
export 'src/receipts/receipt.dart';
export 'src/receipts/receipt_before.dart';
export 'src/receipts/receipt_match.dart';
export 'src/receipts/receipt_names.dart' show repairedName;
export 'src/receipts/receipt_said.dart';
export 'src/receipts/receipt_shop.dart'
    show ShopKey, ShopKeyKind, looksLikeName, shopKeysOf;
export 'src/reminders/reminder_plan.dart';
export 'src/reminders/reminders.dart';
export 'src/series/bill_prices.dart';
export 'src/series/expected.dart';
export 'src/series/paydays.dart';
export 'src/series/recurrence.dart';
export 'src/series/series.dart';
export 'src/series/to_check.dart';
export 'src/time/day.dart';
export 'src/time/hijri.dart';
export 'src/time/holidays.dart';
export 'src/time/month.dart';
export 'src/zakat/zakat.dart';
