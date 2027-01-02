# 02 — Data model

One consolidated schema. It replaces the model in research `04` §6 and its patches in `07` §3, `07a` §6, `07b` §8
and `07c` §5. The database is SQLite on the device, accessed through Drift and encrypted (see
[06-architecture.md](06-architecture.md)).

## 1. Rules that apply to every table

### 1.1 Types

| Kind of value | Storage | Rule |
|---|---|---|
| Identifier | `TEXT`, UUIDv7, lowercase with hyphens | Generated on the device. Sortable by creation time. Never an auto-increment integer |
| Money | `INTEGER` (64-bit) of **minor units** + a `TEXT` ISO 4217 currency code | Never a float. The number of decimals comes only from `Currency.storage_exponent`. There is no `/100` anywhere in the code |
| Exchange rate | `TEXT` holding a decimal number, up to 10 fractional digits | Parsed with a decimal type. Never a float |
| Calendar date | `TEXT` `YYYY-MM-DD` | A civil date with no time zone: the date the user sees on the receipt or statement |
| Instant | `INTEGER`, milliseconds since the Unix epoch, UTC | Column names end in `_at` |
| Boolean | `INTEGER` 0 or 1 | Column names start with `is_` or `has_`, or read as a state |
| Enumeration | `TEXT` with a `CHECK` constraint listing the allowed values | Values are lowercase snake case |
| Percentage | `INTEGER` basis points (1 % = 100) | Avoids floats; column names end in `_bp` |
| Structured value | `TEXT` holding JSON, with its shape given in the column notes | Only where the shape is open-ended (rule conditions, column maps) |

### 1.2 Sync columns

Every table marked **Synced: yes** carries these five columns. They are not repeated in the tables below.

| Column | Type | Meaning |
|---|---|---|
| `id` | TEXT, primary key | UUIDv7 |
| `household_id` | TEXT, not null | The owning household. A single user has a household of one, so sharing in v2 needs no migration |
| `created_at` | INTEGER, not null | Instant of creation |
| `updated_at` | INTEGER, not null | Instant of the last change by the user. What the app settles when a rate comes leaves it |
| `deleted_at` | INTEGER, null | Soft delete. A row with a value here is invisible to every query and kept as a tombstone for sync |

Tables marked **Synced: no** are seeded reference data, state that belongs to one device, or caches that can be
rebuilt. The few that hold something the user made (`Setting`, `CaptureTemplate`, `FxRate`) are in the backup file
all the same: [06-architecture.md](06-architecture.md) §9 lists its content table by table. They have
their own primary key, shown in their table.

**What a soft delete covers.** Deleting a transaction marks its own row, the other leg of a transfer, its conversion
and its fees, all with the same instant, so that "undo" finds exactly them. Its splits, tags and attachments keep their rows as they are
and are read through their transaction only, never alone.

### 1.3 Invariants

These hold after every write. Each has a test, and the nightly integrity check (see `ENG-014`) reports any breach.

1. For every transaction that is not a transfer leg, the sum of its `TransactionSplit.amount_minor` equals
   `Transaction.amount_minor`.
2. `Transaction.currency` equals the currency of its account.
3. A transfer is exactly two transactions that point at each other through `transfer_peer_id`, with opposite signs.
   When their currencies differ there is exactly one `Conversion` row for the pair. The two legs that cover a part of a
   purchase name the same one: it is there, it is money that left, what arrived is on its account and is less than it.
4. An account's currency never changes once it has a transaction.
5. A stored realised amount is never recomputed from a rate. The rate is derived from the two amounts.
6. No amount is ever converted at a rate of 1 because a rate is missing. A missing rate leaves the amount
   `unconverted`: a purchase then has 0 as its amount, 0 in each split, and counts for nothing. It is not divided while it
   waits; one divided before keeps the share of each split in the original currency.
7. A `Currency` row with `is_accountable = 0` is never used by an account, a transaction or a budget line.
8. Account balance, envelope balance, safe-to-spend, the horizon and every insight figure are computed, never
   stored as truth. Cached copies are marked as caches and can be dropped at any time.
9. Country-specific figures live in `ParameterValue` with their source and date, never in code.

## 2. Reference tables (seeded, read-only on the device)

### Entity: Currency

*Phase: Foundations · Synced: no · Generated at build time from the ISO 4217 list (SIX `list-one.xml`) and CLDR
49.0.0. A test fails when the generated exponents differ from the committed seed.* Source: research 07 §3.a.

| Column | Type | Null | Notes |
|---|---|---|---|
| `code` | TEXT(3) | no | Primary key. ISO 4217 alphabetic code |
| `numeric_code` | TEXT(3) | no | ISO numeric code, e.g. `788` for TND |
| `storage_exponent` | INTEGER | no | ISO minor units: 0, 2, 3 or 4. **Drives storage.** TND is 3, EUR is 2, JPY is 0 |
| `display_digits` | INTEGER | no | CLDR display digits. May differ from storage (IQD stores 3, shows 0) |
| `cash_digits` | INTEGER | no | CLDR cash digits |
| `cash_rounding` | INTEGER | no | CLDR cash rounding step in minor units; 0 means none |
| `default_symbol` | TEXT | no | CLDR root symbol |
| `name_en` | TEXT | no | English name |
| `name_fr` | TEXT | no | French name |
| `name_ar` | TEXT | no | Arabic name |
| `is_accountable` | INTEGER | no | 0 for the 13 codes with no minor unit (metals, test codes) |
| `iso_list_version` | TEXT | no | Publication date of the ISO list used, e.g. `2026-09-17` |
| `cldr_version` | TEXT | no | e.g. `49.0.0` |

### Entity: CurrencyFormat

*Phase: Foundations · Synced: no · Generated from CLDR for every supported interface locale and every currency,
plus hand-checked rows for TND in `fr-TN` and `ar-TN`.* Source: research 07 §2, §3.a.

| Column | Type | Null | Notes |
|---|---|---|---|
| `locale` | TEXT | no | BCP 47 tag, e.g. `fr-TN`. Primary key with `currency` |
| `currency` | TEXT(3) | no | References `Currency.code` |
| `symbol` | TEXT | no | e.g. `DT` for TND in `fr-TN`, never the `din` of the `intl` package |
| `symbol_position` | TEXT | no | `before` or `after` |
| `pattern` | TEXT | no | CLDR number pattern |
| `decimal_sep` | TEXT | no | |
| `group_sep` | TEXT | no | May be a narrow no-break space |
| `bidi_marks` | TEXT | yes | Direction marks CLDR places around the symbol in right-to-left locales. Must be kept |

### Entity: ParameterValue

*Phase: Foundations (table) · Synced: no · Dated, sourced figures that rules read. Ships with the rows a build-phase
feature needs and nothing else.* Source: research 04 §6, 07 §3.

| Column | Type | Null | Notes |
|---|---|---|---|
| `key` | TEXT | no | e.g. `fr.warranty.legal_months`. Primary key with `valid_from` |
| `country` | TEXT(2) | no | ISO 3166-1 alpha-2, or `EU`, or `ZZ` for none |
| `valid_from` | TEXT | no | Calendar date |
| `valid_to` | TEXT | yes | Null means still valid |
| `value` | TEXT | no | The figure, as text |
| `unit` | TEXT | no | e.g. `months`, `minor_units`, `bp`, `days` |
| `source_url` | TEXT | no | Where the figure was read |
| `source_date` | TEXT | yes | Date printed on the source; null when the source is undated |
| `last_checked` | TEXT | no | Date someone last opened the source |

### Entity: RulePack

*Phase: Foundations (table) · Synced: no · Binds country-specific features to one jurisdiction. The France pack
ships with the MVP's needs; the Tunisia pack ships empty by design.* Source: research 07 §5.4.

| Column | Type | Null | Notes |
|---|---|---|---|
| `country` | TEXT(2) | no | Primary key with `version` |
| `version` | INTEGER | no | |
| `valid_from` | TEXT | no | |
| `source_url` | TEXT | yes | |
| `is_enabled` | INTEGER | no | |

### Entity: CaptureTemplate

*Phase: MVP-1 · Synced: no · One parsing template per sender. Shipped as data with the app and replaced only by a
newer version of the app; the user can add their own.* Source: research 07 §6.

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | TEXT | no | Primary key |
| `country` | TEXT(2) | no | |
| `source_kind` | TEXT | no | `notification` or `sms_notification` (an SMS shown by the default messaging app) |
| `sender_key` | TEXT | no | Android package name, or the SMS sender name |
| `version` | INTEGER | no | |
| `pattern` | TEXT | no | Regular expression with named groups `amount`, `currency`, `payee`, `ref`, `balance`, `fee` |
| `currency` | TEXT(3) | yes | Fixed currency of this sender when the text carries none |
| `direction` | TEXT | no | `debit`, `credit` or `from_text` |
| `origin` | TEXT | no | `bundled` or `user` |
| `is_enabled` | INTEGER | no | |

## 3. Identity

### Entity: Household

*Phase: Foundations · Synced: yes (without `household_id`; its `id` is the household).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | |

### Entity: Member

*Phase: Foundations · Synced: yes · One row in the MVP: the user.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `display_name` | TEXT | no | |
| `role` | TEXT | no | `owner`, `member`, `viewer`. Always `owner` in the MVP |
| `locale` | TEXT | no | Interface locale, e.g. `fr-FR`, `en-GB`, `fr-TN` |
| `home_currency` | TEXT(3) | no | References `Currency.code` |
| `reporting_currency` | TEXT(3) | no | References `Currency.code`. Default for combined views; switchable per view without writing anything |
| `digits_style` | TEXT | no | `latin` or `arabic_indic` |
| `week_start` | INTEGER | no | 1 = Monday (the default) … 7 = Sunday |
| `current_country` | TEXT(2) | no | Chosen by the user or taken from the last transaction's jurisdiction. Never from location tracking |

## 4. Ledger

### Entity: Account

*Phase: MVP-1 · Synced: yes.* Source: research 04 §6, 07 §3.

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | |
| `type` | TEXT | no | `cash`, `current`, `savings`, `card`, `wallet`, `loan` |
| `currency` | TEXT(3) | no | References `Currency.code`. Fixed once the account has a transaction |
| `jurisdiction` | TEXT(2) | no | Country of the institution; for cash, the country where it is spent |
| `convertibility` | TEXT | no | `convertible`, `local_only`, `blocked`, `unknown`. Set by the user. `local_only` money never feeds another pocket |
| `opening_balance_minor` | INTEGER | no | |
| `is_opening_known` | INTEGER | no | 0 when the user gave no opening balance: it counts as zero and the account says so |
| `opening_date` | TEXT | no | |
| `is_on_budget` | INTEGER | no | 1 = counts in its pocket's safe-to-spend |
| `institution_name` | TEXT | yes | |
| `owner_name` | TEXT | yes | Whom it belongs to, as the user names them. Null for their own. A label: no figure changes with it |
| `capture_sender_key` | TEXT | yes | Links the account to `CaptureTemplate.sender_key` |
| `icon` | TEXT | yes | The name of a picture of the app |
| `colour` | TEXT | yes | The name of a colour of the app, e.g. `teal`, drawn for the light and the dark theme |
| `sort_order` | INTEGER | no | |
| `last_reconciled_on` | TEXT | yes | |
| `last_reconciled_balance_minor` | INTEGER | yes | |
| `is_zakat_counted` | INTEGER | no | 1 = the user counts it for zakat (`ENG-032`). 0 at first |
| `day_most_minor` | INTEGER | yes | The most its purchases take in one day, above zero. Null without that limit (`LED-014`) |
| `closed_weekdays` | INTEGER | no | One bit for each day of the week it does not work: Monday 1, Tuesday 2, up to Sunday 64. 0 = none |
| `holidays_of` | TEXT(2) | yes | The country whose public holidays it does not work on. `FR` is the only one so far |
| `beyond` | TEXT | yes | `stop`, `rest`. Set exactly when the account has a limit, `only_at` included |
| `rest_account_id` | TEXT | yes | References `Account.id`. The one that pays the rest. Set exactly when `beyond` is `rest` |
| `only_at` | TEXT | yes | The only places where its money works, as the user writes them (`LED-015`). A label: no purchase is judged by it |
| `opening_expires_on` | TEXT | yes | The last day of use of what the account started with (`LED-015`). It counts while the account has a limit |
| `expiry_unit` | TEXT | yes | `date`, `day`, `month`, `year`. The rule for the last day of what arrives (`ENG-034` rule 7): `date` for a day of the year, the others for a time after the arrival. A limit too. Null without a rule |
| `expiry_count` | INTEGER | yes | How many of them, above zero. For `date`, how many years after that of the arrival, 0 or more |
| `expiry_on` | TEXT | yes | The day of the year of a `date`, `02-31` being the last one of February. Null for the others |
| `monthly_use` | TEXT | yes | `purchase`, `purchase_or_withdrawal`. What must happen once in each calendar month (`LED-018`). Null without that rule. Only on a `current`, a `card` or a `wallet` |
| `monthly_fee_minor` | INTEGER | yes | What a month without it costs, above zero. Null when not known, or without the rule |
| `monthly_use_said_on` | TEXT | yes | The day the user said it was done without an entry. It holds for the month of that day. The three are emptied when the type of the account can no longer have them |
| `archived_at` | INTEGER | yes | |

Index: `(household_id, archived_at, sort_order)`.

### Entity: Category

*Phase: MVP-1 · Synced: yes · Two levels. Seeded with defaults in French, English and Arabic; fully editable.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `parent_id` | TEXT | yes | References `Category.id`. Null for a group. A child's parent must itself have no parent |
| `name` | TEXT | no | The user's own text once edited |
| `name_key` | TEXT | yes | Translation key of a seeded category; cleared when the user renames it |
| `kind` | TEXT | no | `expense`, `income`, `transfer` |
| `nature` | TEXT | no | `fixed`, `essential`, `discretionary`. Suggestions to spend less only ever target `discretionary`. A category created by an import starts as `essential`, so nothing questions it until the user says it is discretionary |
| `icon` | TEXT | no | The name of a picture of the app, e.g. `home` |
| `colour` | TEXT | no | The name of a colour of the app |
| `sort_order` | INTEGER | no | |
| `system_key` | TEXT | yes | `fx_and_fees`, `untracked_cash`, `uncategorised`, `transfer` or `unexplained`. Set on the built-in rows, which cannot be deleted. The last is made by the first import from another app that holds a correction of a balance (`ENG-027` rule 5), and is in no list to pick from. The app finds them by it, whatever name the user gives them. The one of `transfer` is in no list to pick from: a part has it when the money was lent or borrowed (`LED-020`), and a transfer between two accounts has no part |
| `archived_at` | INTEGER | yes | |
| `seed_key` | TEXT | yes | The key a seeded category came with. Never cleared, so the starter list finds the category under any name. A category renamed before version 5 of the tables has none |
| `merged_into_id` | TEXT | yes | References `Category.id`. Set with `deleted_at` when it was merged: what still names it follows to the other one |

### Entity: Payee

*Phase: MVP-1 · Synced: yes · The cleaned-up merchant or person.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `display_name` | TEXT | no | e.g. "Carrefour". Unique per household, without regard to case or accents |
| `default_category_id` | TEXT | yes | References `Category.id` |
| `cancel_url` | TEXT | yes | Link to the merchant's own cancellation page, entered by the user |
| `cancel_notes` | TEXT | yes | |
| `declined_category_ids` | TEXT | yes | JSON list of `Category.id`: those the user did not want as the usual one (`RUL-002`). Joined when two payees are merged |

### Entity: PayeeAlias

*Phase: MVP-1 · Synced: yes · Maps raw bank text to a payee.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `payee_id` | TEXT | no | References `Payee.id` |
| `pattern` | TEXT | no | e.g. `CB CARREFOUR` |
| `match_kind` | TEXT | no | `exact`, `prefix`, `contains` |
| `origin` | TEXT | no | `user` or `learned` |

Index: `(household_id, pattern)`.

### Entity: Transaction

*Phase: MVP-1 · Synced: yes.* Source: research 04 §6, 07 §3.d.

| Column | Type | Null | Notes |
|---|---|---|---|
| `account_id` | TEXT | no | References `Account.id` |
| `date` | TEXT | no | The date of the purchase or movement |
| `occurred_at` | INTEGER | yes | Instant, when known (quick add, notification) |
| `booked_on` | TEXT | yes | The date the bank posted it, from a statement or import |
| `amount_minor` | INTEGER | no | Signed, in the account's currency. Negative = money out |
| `currency` | TEXT(3) | no | References `Currency.code`. Always the account's currency |
| `original_amount_minor` | INTEGER | yes | What the merchant charged, when in another currency. Signed as `amount_minor`: a purchase that waits for a rate has 0 there, and only this one still says which way the money went |
| `original_currency` | TEXT(3) | yes | References `Currency.code` |
| `fx_rate` | TEXT | yes | Realised or implied rate, derived from the two amounts |
| `fx_source` | TEXT | yes | `statement`, `network`, `reference`, `derived`, `user` |
| `fx_status` | TEXT | no | `none`, `estimated`, `realised`, `unconverted` |
| `fx_rate_date` | TEXT | yes | The date of the rate used; can differ from `date` |
| `reference_rate_id` | TEXT | yes | The yardstick `FxRate` row the realised rate is compared against |
| `fee_of_id` | TEXT | yes | References `Transaction.id`. When set, this transaction is a fee belonging to that transaction. Fees are their own rows so balances and the "FX and fees" category stay exact |
| `rest_of_id` | TEXT | yes | References `Transaction.id`. When set, this row is a leg of the transfer by which a second account covers its part of that purchase (`LED-014`). It has the day of the purchase, no payee, no note and no split |
| `payee_id` | TEXT | yes | References `Payee.id` |
| `description_raw` | TEXT | yes | Text exactly as received from an import or a notification |
| `note` | TEXT | yes | |
| `search_text` | TEXT | yes | `note` and `description_raw` without case, accents or extra spaces, written with them in one statement. Null when both are. Search reads it (`LED-009`) and nothing shows it |
| `status` | TEXT | no | `pending` (recorded, not yet seen on a statement), `cleared` (seen or confirmed), `reconciled` (inside a reconciled statement). All three count in the balance |
| `source` | TEXT | no | `manual`, `import`, `migration`, `notification`, `sms_notification`, `receipt`, `voice`, `share`, `pdf_statement`, `bank`. `migration` = a row brought in from another money manager (`ENG-027`, `ENG-043`) |
| `is_history` | INTEGER | no | 1 when the row was recorded more than 14 days after its `date`. Set once at creation and never changed. A history row counts in every figure and is never the subject of a prompt, insight, suggestion or notification (`GRD-016`) |
| `import_batch_id` | TEXT | yes | |
| `import_hash` | TEXT | yes | Hash used by the duplicate guard |
| `external_ref` | TEXT | yes | Reference given by the bank or the message |
| `balance_after_minor` | INTEGER | yes | Account balance stated by the message, when present |
| `transfer_peer_id` | TEXT | yes | References `Transaction.id`. The other leg of a transfer |
| `jurisdiction_override` | TEXT(2) | yes | Place of spending when it differs from the account's country |
| `is_reimbursable` | INTEGER | no | The user expects this money back. Only on money that left, and never on a fee |
| `repays_transaction_id` | TEXT | yes | References `Transaction.id`. On money that came in: the purchase it repays, in whole or in part. It counts only while both are there, this one is money that came in and that one money that left. Several rows may name one purchase |
| `is_occasional` | INTEGER | no | 1 = the user calls this expense occasional (`LED-013`). Only on money that left, and never on a leg of a transfer |
| `is_to_review` | INTEGER | no | 1 = the user wants to come back to this entry (`LED-017`). Both legs of a transfer have the same |
| `event_id` | TEXT | yes | References `Event.id` (`LED-021`). Only on an expense, never on a fee, a transfer written as one, or a loan. It stays when the event is deleted, or when the expense becomes a leg (`ENG-006` rule 8), and counts only while the event is there and the row is no leg |
| `former_category` | TEXT | yes | The name of its category in the app it came from, `Group › Name` (`ENG-043`). Written by the import and never changed: a search finds it |
| `is_by_card` | INTEGER | yes | Whether it was paid with the card of its account, as the user said (`LED-018`): 1 or 0. Null = not said. Only on a purchase. An entry moved to another account, and a copy, lose it |
| `expires_on` | TEXT | yes | On money that arrived: its last day of use (`LED-015`). On money that left: the last day of what it takes off, that has passed (`ENG-034`) |

Constraints: `fx_status = 'none'` exactly when `original_currency` is null; a row never has both `transfer_peer_id`
and `fee_of_id`; one with `rest_of_id` has `transfer_peer_id`.
Indexes: `(account_id, date)`, `(household_id, date)`, `(payee_id, date)`, `(import_hash)`,
`(account_id, external_ref)`, `(transfer_peer_id)`, `(status)`, `(is_history, date)`, `(fee_of_id)`,
`(repays_transaction_id)`, `(rest_of_id)`, `(event_id)`.

The indexes on `external_ref`, `fee_of_id`, `repays_transaction_id`, `rest_of_id` and `event_id` hold only the rows that
have one.

### Entity: TransactionSplit

*Phase: MVP-1 · Synced: yes · Every transaction that is not a transfer leg has at least one split. A simple purchase
has exactly one. Budgets and reports read splits, never transactions.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `transaction_id` | TEXT | no | References `Transaction.id` |
| `category_id` | TEXT | yes | References `Category.id`. Null = uncategorised |
| `amount_minor` | INTEGER | no | Same sign and currency as the transaction |
| `original_amount_minor` | INTEGER | yes | What was typed for this part, in `Transaction.original_currency`. Set on every split of a divided purchase in another currency, and nowhere else. They add up to `Transaction.original_amount_minor`, and `amount_minor` is worked out from them at each new rate, never from its own last rounding |
| `memo` | TEXT | yes | |
| `category_source` | TEXT | no | `user`, `rule`, `payee_default`, `learned`, `words`, `starter`, `imported`, `none`. `words` and `starter` come from `ENG-026`; `imported` is a category the user had already chosen in the app they came from |
| `confidence_bp` | INTEGER | yes | 0 to 10000 when the category was set automatically |
| `confirmed_at` | INTEGER | yes | When the user chose the category of this split, or confirmed the one the app found. Empty for `payee_default` and `rule`, which were chosen for all. Set at import for `imported`, which counts as confirmed. A row of before 2026-12-30 may lack it for a choice: its `created_at` stands in |
| `sort_order` | INTEGER | no | |
| `proposed_category_id` | TEXT | yes | References `Category.id`. What the app applied by itself, kept when the user corrects it, to know how often it was right (`RUL-004`) |
| `evidence` | TEXT | yes | JSON list of the words that pointed to the category, for "why this category?". Not worked out again: the words may point elsewhere since |
| `person_id` | TEXT | yes | References `Person.id`. For whom this part was paid (`LED-016`). Only on a part of money that left, never on a fee; and on the one part of a loan, whichever way it went (`LED-020`) |

Indexes: `(transaction_id)`, `(category_id)`, `(person_id)`.

The index on `person_id` holds only the rows that have one.

### Entity: Person

*Phase: MVP-1 · Synced: yes · Someone an expense was paid for (`LED-016`). A name, and nothing else about them.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | Unique per household, without regard to case or accents, like the one of a `Tag` |

### Entity: LoanChange

*Phase: MVP-1 · Synced: yes · What changed what a person owes, and is no entry of an account (`LED-020`).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `person_id` | TEXT | no | References `Person.id` |
| `currency` | TEXT(3) | no | References `Currency.code` |
| `day` | TEXT | no | |
| `amount_minor` | INTEGER | no | What it adds to what the person owes, never zero: below zero lowers it |
| `reason` | TEXT | no | `start` or `settled`. Owed before the app, or brought to zero |

Index: `(household_id, person_id, currency)`.

### Entity: Event

*Phase: MVP-1 · Synced: yes · A trip, a party, a move: expenses that belong together (`LED-021`).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | Two events may have the same: a feast comes back each year |
| `kind` | TEXT | no | `trip`, `party`, `move` or `other` |
| `first_day` | TEXT | no | |
| `last_day` | TEXT | no | The first one or later |
| `currency` | TEXT(3) | no | References `Currency.code`. That of its total |
| `planned_minor` | INTEGER | yes | Above zero. Null when nothing was planned |
| `is_out_of_usual` | INTEGER | no | 1 = its expenses are occasional (`LED-013`) |
| `is_proposed` | INTEGER | no | 1 = it is proposed for the new expenses of its dates |

Index: `(household_id, first_day)`.

### Entity: Tag

*Phase: MVP-1 · Synced: yes.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | Unique per household, without regard to case or accents. `store` compares the names when it writes one, as SQLite cannot |

### Entity: TransactionTag

*Phase: MVP-1 · Synced: yes.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `transaction_id` | TEXT | no | References `Transaction.id` |
| `tag_id` | TEXT | no | References `Tag.id`. Unique with `transaction_id` |

### Entity: Conversion

*Phase: MVP-1 · Synced: yes · One row per transfer between accounts of different currencies. The cost of the
conversion is computed from it, never stored.* Source: research 07 §3.d.

| Column | Type | Null | Notes |
|---|---|---|---|
| `leg_out_id` | TEXT | no | References `Transaction.id`. The transaction that left the source account |
| `leg_in_id` | TEXT | no | References `Transaction.id`. The transaction that arrived, with the amount actually received |
| `realised_rate` | TEXT | no | Derived: received amount divided by sent amount, in major units |
| `reference_rate_id` | TEXT | yes | The yardstick, an `FxRate` row of this phone. Null leaves the cost unknown, never zero. A yardstick that takes two rates is a row of its own, of kind `derived` |
| `method_label` | TEXT | yes | The user's own free text for how they converted. The app ships no preset labels |

Indexes: `(leg_out_id)`, `(leg_in_id)`.

### Entity: DeclinedTransfer

*Phase: MVP-1 · Synced: yes · Two entries that the user said are not one transfer, so that nobody proposes it again
(`ENG-006` rule 8).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `outgoing_id` | TEXT | no | References `Transaction.id` |
| `incoming_id` | TEXT | no | References `Transaction.id` |

Unique: `(outgoing_id, incoming_id)`.

### Entity: Attachment

*Phase: MVP-1 · Synced: yes (the row; the file itself stays on the device until v2). Step 1 stores receipt photos
only (`CAP-007`, `DCN-026`); every other kind arrives in v1 (`LED-012`). The file is encrypted on the phone with
a key derived from the database key, and is unreadable when copied off the phone.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `transaction_id` | TEXT | yes | References `Transaction.id`. Null while its receipt is a draft |
| `file_path` | TEXT | no | Relative to the app's private attachments folder. The file is stored encrypted |
| `mime` | TEXT | no | |
| `sha256` | TEXT | no | Of the reduced photo, or of the PDF as it was given, before it is sealed |
| `byte_size` | INTEGER | no | Size of the stored file: a reduced photo, or a PDF as it was given. Above zero |
| `kind` | TEXT | no | `receipt`, `invoice`, `exchange_slip`, `statement`, `other`. A plain document type; no meaning is attached to it. Only `receipt` is written in step 1 |

Index: `(transaction_id)`.

### Entity: FxRate

*Phase: MVP-1 · Synced: no · Fetched by the device, kept on the device. Never bundled with the app and never served
from a project server, because the Tunisian central bank's terms allow personal use only.* Source: research 07 §4.

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | TEXT | no | Primary key |
| `rate_date` | TEXT | no | The date this rate applies to |
| `published_date` | TEXT | no | The date printed on the source's own table |
| `base` | TEXT(3) | no | |
| `quote` | TEXT(3) | no | |
| `rate` | TEXT | no | Units of `quote` for **one** unit of `base`, already divided by the published unit where there is one |
| `published_value` | TEXT | yes | The figure exactly as printed in the source's own table, kept for audit. Null when the rate came from a service that already gives it per one unit |
| `published_unit` | INTEGER | yes | 1, 10, 100 or 1000 as printed. Null together with `published_value` |
| `provider` | TEXT | no | `bct`, `ecb`, `blend`, `user` |
| `rate_kind` | TEXT | no | `reference_interbank`, `reference_cash`, `indicative`, `derived`, `user`. A `derived` row measures one conversion and never converts another amount |
| `fetched_at` | INTEGER | no | |
| `is_carried_forward` | INTEGER | no | 1 when `rate_date` had no publication and the previous one was used |

Unique: `(rate_date, base, quote, provider, rate_kind)`.

Index: `(provider, base, quote, published_date)`.

A newer table replaces the one that was carried forward to its day; the row keeps its identifier.

### Entity: CashCount

*Phase: MVP-1 · Synced: yes · The user counts a cash account; the difference is booked to "Untracked cash".*

| Column | Type | Null | Notes |
|---|---|---|---|
| `account_id` | TEXT | no | References `Account.id`. A `cash` account |
| `counted_on` | TEXT | no | |
| `counted_minor` | INTEGER | no | |
| `expected_minor` | INTEGER | no | The computed balance at that moment |
| `adjustment_transaction_id` | TEXT | yes | References `Transaction.id`. Null when the two matched |

### Entity: KeptAmount

*Phase: MVP-1 · Synced: yes · Money of an account that the user could still use after its last day (`LED-015`).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `account_id` | TEXT | no | References `Account.id` |
| `expired_on` | TEXT | no | The last day that had passed |
| `kept_on` | TEXT | no | The day the user said so, after `expired_on` |
| `amount_minor` | INTEGER | no | How much of it, above zero, in the currency of the account |
| `until_on` | TEXT | no | Its new last day, not before `kept_on` |

Index: `(account_id)`.

## 5. Capture and import

### Entity: ImportProfile

*Phase: MVP-1 · Synced: yes · A saved mapping for one source of files: a bank's export, or another money
manager's export.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | |
| `kind` | TEXT | no | `statement` or `migration`. The first is one account's movements from a bank (`ENG-015`), the second many accounts in one file, each row naming its own (`ENG-027`) |
| `preset_key` | TEXT | yes | The `ImportPreset.key` this profile was started from, when any |
| `account_id` | TEXT | yes | References `Account.id`. Default target. Always null for a `migration` profile |
| `format` | TEXT | no | `csv` or `xlsx` in the first build; `ofx` and `qif` are added in v1 |
| `encoding` | TEXT | yes | e.g. `windows-1252`. Null = detect |
| `delimiter` | TEXT | yes | |
| `decimal_sep` | TEXT | yes | |
| `date_format` | TEXT | yes | e.g. `dd/MM/yyyy` |
| `skip_rows` | INTEGER | no | |
| `sign_convention` | TEXT | no | `signed`, `debit_credit_columns`, `inverted`, `direction_column`: the amounts have no sign, and another column says which way the money went |
| `column_map` | TEXT | no | JSON: column index or header per field. For a statement: `date`, `amount`, `debit`, `credit`, `direction`, `label`, `ref`, `balance`. For a migration, also: `account`, `type`, `category`, `subcategory`, `currency`, `amount_in_account_currency`, `payee`, `transfer_account`, `transfer_amount`, `transfer_currency`, `note`, `tags`, `transaction_id`, `split_index` |
| `type_values` | TEXT | yes | JSON: the texts that mean expense, income, transfer out and transfer in in this source, e.g. `{"expense": ["Exp.", "Dépense"]}`. Keys of a migration: `expense`, `income`, `transfer`, `transfer_out`, `transfer_in`, `opening`. Keys of a statement with a column of direction: `debit`, `credit` |

### Entity: ImportPreset

*Phase: MVP-1 · Synced: no · A ready-made starting point for a known source, shipped as data with the app. A file is
recognised by its header row, never by its name.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `key` | TEXT | no | Primary key with `version`, e.g. `money_manager_realbyte` |
| `version` | INTEGER | no | |
| `display_name` | TEXT | no | |
| `kind` | TEXT | no | `statement` or `migration` |
| `format` | TEXT | no | `csv` or `xlsx` |
| `header_signatures` | TEXT | no | JSON list of header sets. A file matches when its header row contains every name of one set, in any order, ignoring case and accents. One set per language the source exports in |
| `column_map` | TEXT | no | Same shape as `ImportProfile.column_map`, by header name |
| `type_values` | TEXT | yes | Same shape as `ImportProfile.type_values` |
| `date_format` | TEXT | yes | Null when the source writes real date cells |
| `is_verified` | INTEGER | no | 0 until the layout has been confirmed on a real file from that source. An unverified preset says so on the mapping screen |

### Entity: ImportAlias

*Phase: MVP-1 · Synced: yes · What a name in a source file stands for here, so the same source imports the same way
next time.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `profile_id` | TEXT | no | |
| `kind` | TEXT | no | `account` or `category` |
| `source_text` | TEXT | no | The name exactly as the file writes it. For a sub-category: parent and child joined by ` > ` |
| `target_id` | TEXT | yes | The `Account` or `Category` it maps to. Null = leave out (account) or leave uncategorised (category) |

Unique: `(profile_id, kind, source_text)`.

### Entity: ImportBatch

*Phase: MVP-1 · Synced: yes · One imported file. Undoing an import deletes exactly its transactions, and the
accounts and categories it created when nothing else uses them.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `profile_id` | TEXT | yes | References `ImportProfile.id` |
| `kind` | TEXT | no | `statement` or `migration` |
| `account_id` | TEXT | yes | References `Account.id`. The one account of a `statement` batch. Null for a `migration`, whose rows carry their own account |
| `file_name` | TEXT | no | |
| `file_sha256` | TEXT | no | Importing the same file twice is refused, unless the first import was undone |
| `imported_at` | INTEGER | no | |
| `period_start` | TEXT | yes | |
| `period_end` | TEXT | yes | |
| `row_count` | INTEGER | no | |
| `created_count` | INTEGER | no | |
| `duplicate_count` | INTEGER | no | |
| `matched_count` | INTEGER | no | Rows that completed an existing pending or estimated transaction |
| `left_out_count` | INTEGER | no | Rows the user left out or that could not be completed, each listed in the batch report |
| `created_account_count` | INTEGER | no | Migration only |
| `created_category_count` | INTEGER | no | Migration only |
| `coverage_bp` | INTEGER | yes | `ENG-007` rule 1, as it was when the file came in. Null when the file held no money, for a `migration`, and for an import older than this column |

### Entity: ImportMerge

*Phase: MVP-1 · Synced: yes · What an import, or the user who made two entries one transfer, changed in a transaction
that was there, so that it can be put back (`ENG-015` rule 5, `ENG-006` rule 8).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `batch_id` | TEXT | yes | References `ImportBatch.id`. Null for two entries that the user made one transfer (`ENG-006` rule 8) |
| `transaction_id` | TEXT | no | References `Transaction.id` |
| `previous_id` | TEXT | yes | References `ImportMerge.id`: the import that completed the same transaction before this one |
| `former` | TEXT | no | JSON: before the import, each column of `Transaction` that a merge may change (`ENG-006` rules 5 and 6), and the amounts of its splits. Or, for each of two rows made one transfer (`ENG-006` rule 8), `transfer_peer_id`, the splits put aside, and, when the user joined them, the note and the tags |
| `written` | TEXT | no | JSON: the same, as the import left them |

Indexes: `(batch_id)`, `(transaction_id)`, `(previous_id)`.

The index on `previous_id` holds only the rows that have one.

### Entity: ImportTouched

*Phase: MVP-1 · Synced: yes · What an import from another app made or changed in any table, so that it can be put back
(`ENG-043` rule 16). The transactions it made are not here: they name their import.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `batch_id` | TEXT | no | References `ImportBatch.id` |
| `touched_table` | TEXT | no | The table, by its name in the database |
| `row_id` | TEXT | no | The row in it. No link: it may be of any table. For a person of the file who is not here, the import itself: an earlier row of the same person says nothing more. An expense that was said, before the import, to have taken off what was past is listed with nothing changed |
| `former_ref` | TEXT | yes | The account of the file that it became, by its identifier there: a later file of the same app is compared by it. For an account, and for an entry that was here and is a row of the file: then the identifier of that row |
| `former` | TEXT | yes | JSON: each column that was changed, with what it was and what the import wrote, so that what the user changed since is seen. Null for a row that the import made |

Indexes: `(batch_id, touched_table, row_id)`.

### Entity: PendingCapture

*Phase: MVP-1 · Synced: no · A captured message waiting for one-tap confirmation. Nothing captured automatically is
ever committed silently.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | TEXT | no | Primary key |
| `template_id` | TEXT | yes | Null when the text matched no template |
| `account_id` | TEXT | yes | |
| `sender_key` | TEXT | no | The app the message came from, needed to build a template from an unparsed one |
| `source_key` | TEXT | no | The system's notification key and its time. The same notification read twice is ignored, also after it was confirmed or dismissed |
| `received_at` | INTEGER | no | |
| `raw_text` | TEXT | no | Kept only until the capture is confirmed or dismissed, then erased |
| `amount_minor` | INTEGER | yes | |
| `currency` | TEXT(3) | yes | |
| `payee_text` | TEXT | yes | |
| `external_ref` | TEXT | yes | |
| `balance_after_minor` | INTEGER | yes | |
| `state` | TEXT | no | `pending`, `confirmed`, `dismissed`, `duplicate`, `unparsed` |
| `transaction_id` | TEXT | yes | Set on confirmation |

Unique: `(source_key)`.

### Entity: Receipt

*Phase: MVP-1 · Synced: yes · What was read from one receipt photo. Every field is what the reader found and the user
confirmed; a field the reader was not sure of stays null.* Source: research 02 §5.3, 07b §5.

| Column | Type | Null | Notes |
|---|---|---|---|
| `transaction_id` | TEXT | yes | References `Transaction.id`. Null while the receipt is a draft |
| `attachment_id` | TEXT | yes | References `Attachment.id`. The kept photo. Null when the user keeps no photos (`DCN-026`) |
| `is_photo_kept` | INTEGER | no | 1 once it was saved with its photo. A receipt that is taken off its entry and given to another keeps the photo, whatever the setting says by then |
| `state` | TEXT | no | `draft`, `saved`, `discarded` |
| `reader` | TEXT | no | `tesseract`, `system` (the reader built into iPhone), `pdf` (the text that a PDF holds) or `none` (typed by hand from the photo) |
| `reader_languages` | TEXT | yes | The language data used, e.g. `fra+ara`. Null when nothing read the photo |
| `text_raw` | TEXT | yes | The lines exactly as read, kept so the receipt can be searched and read again by a newer parser |
| `payee_text` | TEXT | yes | The shop name as read |
| `receipt_date` | TEXT | yes | As printed or as the user corrected it. The entry it goes with may have the later day of the bank |
| `total_minor` | INTEGER | yes | Unsigned, in `currency`. Includes the stamp duty |
| `currency` | TEXT(3) | yes | References `Currency.code`. Read from the receipt, else the chosen account's currency |
| `stamp_duty_minor` | INTEGER | yes | The Tunisian fiscal stamp, when printed. Part of the total, never a line |
| `vat_lines` | TEXT | yes | JSON list of `{rate_bp, amount_minor}` as printed. Recorded, never recomputed |
| `payments` | TEXT | yes | JSON list of `{label, amount_minor}`: each way to pay as printed, what was given back below zero |
| `total_confidence_bp` | INTEGER | no | 0 when no total was found |
| `unread_line_count` | INTEGER | no | Printed lines that carried an amount the parser could not use |

Indexes: `(transaction_id)`, `(attachment_id)`.

### Entity: ReceiptLine

*Phase: MVP-1 · Synced: yes · One printed line of a receipt that the parser could read. A help for splitting, never a
promise that the list is complete.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `receipt_id` | TEXT | no | References `Receipt.id` |
| `sort_order` | INTEGER | no | Order on the receipt |
| `label_raw` | TEXT | no | The line's text without its amount, as it was read |
| `label` | TEXT | yes | The same without what cannot have been printed (`ENG-025` rule 16). Null when nothing was changed |
| `label_said` | TEXT | yes | The name the user gave it, which is shown before the others. It is proposed on the next receipt of the same payee where the same text is printed |
| `quantity_milli` | INTEGER | yes | Quantity times 1000, when printed (`2 x` = 2000; `0,350 kg` = 350) |
| `amount_minor` | INTEGER | no | Signed: a discount is negative. As the user corrected it, if they did |
| `amount_read_minor` | INTEGER | yes | What was read, when the user said another amount. Null otherwise |
| `unit` | TEXT | yes | `piece`, `kilogram` or `litre`: what the quantity counts, when the price of one is printed (`ENG-025` rule 17) |
| `unit_price` | TEXT | yes | The price of one as printed, a decimal number in the currency of the receipt |
| `kind` | TEXT | no | `item` or `discount` |
| `category_id` | TEXT | yes | References `Category.id`. Set when the user moved the line to a category |

Index: `(receipt_id, sort_order)`.

### Entity: PaymentName

*Phase: MVP-1 · Synced: yes · Which account a way to pay stands for, as receipts print it: "TITRES RESTAURANT" is the meal
card (`CAP-007` acceptance 11). Written when the user says so, and proposed on the next receipt.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `name_key` | TEXT | no | The printed name in capitals, without accents, spaces or figures |
| `account_id` | TEXT | no | References `Account.id` |

Unique: `(household_id, name_key)`.

## 6. Rules

### Entity: Rule

*Phase: MVP-1 · Synced: yes.* Source: research 04 §2.2.

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | |
| `priority` | INTEGER | no | Lower runs first |
| `conditions` | TEXT | no | JSON list of `{field, op, value}`; all must hold. Fields: `payee`, `description`, `amount_minor`, `currency`, `account_id`, `source`, `weekday`. Operators: `eq`, `contains`, `starts_with`, `lt`, `gt`, `between` |
| `actions` | TEXT | no | JSON list of `{set, value}`. Settable: `category_id`, `payee_id`, `tag`, `note`, `is_reimbursable` |
| `origin` | TEXT | no | `user` or `learned` (proposed from the user's corrections and accepted) |
| `is_enabled` | INTEGER | no | |
| `stops_processing` | INTEGER | no | 1 = no later rule runs after this one matches |
| `hit_count` | INTEGER | no | |
| `last_hit_at` | INTEGER | yes | |

## 7. Budgets

### Entity: Budget

*Phase: MVP-1 · Synced: yes.* Source: research 04 §2.3, 07 §5.2.

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | e.g. "France", "Tunisia" |
| `mode` | TEXT | no | `limits`, `envelope`. Only the first in the MVP; the second arrives in v1 on the same tables |
| `period` | TEXT | no | `monthly`, `weekly`, `pay_cycle`, `custom` |
| `start_day` | INTEGER | no | Day of month (1 to 28) or of week the period starts. 1 with `pay_cycle` |
| `scope_jurisdiction` | TEXT(2) | yes | Limits the budget to spending in one country |
| `planning_rate` | TEXT | yes | The declared rate used only to show a combined view. Null = period-average reference rate |
| `planning_rate_base` | TEXT(3) | yes | The currency that one unit of is worth `planning_rate`. The three are set together, and the rate holds for these two currencies only. References `Currency.code` |
| `planning_rate_quote` | TEXT(3) | yes | The currency the planning rate is told in. References `Currency.code` |
| `is_active` | INTEGER | no | |
| `income_series_id` | TEXT | yes | With `pay_cycle` only: the income whose days begin each period. References `Series.id` |

### Entity: BudgetCycle

*Phase: MVP-1 · Synced: yes · Another kind of period, valid from a day until a newer row replaces it (`ENG-011` rule 14).
What `Budget` says holds until the oldest one: a budget that never changed has none.* Source: ruling of 2026-12-29.

| Column | Type | Null | Notes |
|---|---|---|---|
| `budget_id` | TEXT | no | References `Budget.id` |
| `effective_from` | TEXT | no | First day of the first period of this kind. The period before ends the day before it |
| `period` | TEXT | no | `monthly`, `weekly`, `pay_cycle`, `custom` |
| `start_day` | INTEGER | no | Day of month (1 to 28) or of week the period starts. 1 with `pay_cycle` |
| `limits` | TEXT | no | JSON: what each limit said before this change and what the change made of it, so that it can be taken back until it begins |
| `income_series_id` | TEXT | yes | With `pay_cycle` only: the income whose days begin each period. References `Series.id` |

Unique: `(budget_id, effective_from)`.

### Entity: BudgetLine

*Phase: MVP-1 · Synced: yes · One limit for one category in one currency, valid from a period until a newer row for
the same category replaces it. A budget is never copied month by month.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `budget_id` | TEXT | no | References `Budget.id` |
| `category_id` | TEXT | no | A group or a child category. References `Category.id` |
| `currency` | TEXT(3) | no | The line's own currency. Spending is compared in this currency only. References `Currency.code` |
| `span` | TEXT | no | `period` (the limit of each period of the budget) or `year` (that of a calendar year, `BUD-008`) |
| `effective_from` | TEXT | no | First day of the first period this limit applies to |
| `limit_minor` | INTEGER | yes | Above zero. Null = no limit from that day on: the periods before keep theirs |
| `count_basis` | TEXT | no | `account_amount` (what left the account, the default) or `original_amount` (what the merchant charged) |
| `rollover_policy` | TEXT | no | `none` (the default), `carry_surplus`, `carry_both` |
| `origin` | TEXT | no | `user` or `proposed` (it came from an accepted budget proposal) |

Unique: `(budget_id, category_id, currency, span, effective_from)`. A `year` row has `effective_from` on 1 January and
`rollover_policy = 'none'`.

## 8. Obligations

### Entity: Series

*Phase: MVP-1 · Synced: yes · One table for bills, subscriptions, recurring income and recurring transfers. When and how much is
in `SeriesTerms`.* Source: research 04 §6, 07 §3.b.

| Column | Type | Null | Notes |
|---|---|---|---|
| `kind` | TEXT | no | `bill`, `subscription`, `income`, `transfer` |
| `name` | TEXT | yes | Null: the name of the payee, or of the account a transfer goes to |
| `category_id` | TEXT | yes | References `category.id` |
| `is_autopay` | INTEGER | no | 1 = charged automatically; 0 = the user must pay it |
| `notice_period_days` | INTEGER | yes | |
| `commitment_ends_on` | TEXT | yes | |
| `planned_end_on` | TEXT | yes | The user intends to cancel by this date. Drives a reminder; changes no forecast until the series is ended |
| `ended_on` | TEXT | yes | Nothing is expected after it |
| `is_estimate_counted` | INTEGER | no | 1 by default: when the amount varies, the usual one counts in the balance from its day on, to be checked (`ENG-035`). Says nothing of a transfer, of a fixed price, nor of an income the user does not count on |
| `is_use_asked` | INTEGER | no | 1 by default: once a month the app asks how much it is used (`WTH-002`). Says nothing of anything but a subscription |
| `asked_from` | TEXT | yes | The day the series was made, or the day the version of the app that asks first opened the ledger, whether the amount varies or not: no date before it is asked about (`ENG-035`). Never changed after. Null when it is not known: nothing is asked |
| `is_income_guaranteed` | INTEGER | no | The user counts on this income: only such income ends a window of `ENG-009` and is in the line of `ENG-010`. 1 unless they say otherwise; read for an income only |
| `is_reminder_on` | INTEGER | no | 1 by default when the user pays by hand, 0 when `is_autopay` = 1. |
| `reminder_lead_days` | INTEGER | no | 3 by default. Used for bills paid by hand; an automatic charge is announced the day before. |
| `origin` | TEXT | no | `user` or `detected`. Comes with `WPK-050` |
| `detection_confidence_bp` | INTEGER | yes | Comes with `WPK-050` |

A savings contribution is a transfer to a savings account.

### Entity: SeriesTerms

*Phase: MVP-1 · Synced: yes · What is agreed for a series from a day on, until the next row. A change leaves the past as it was.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `series_id` | TEXT | no | References `series.id` |
| `effective_from` | TEXT | no | The first day these terms hold for |
| `anchor_date` | TEXT | no | The first date they give, on `effective_from` or after it |
| `rrule` | TEXT | no | Recurrence rule in RFC 5545 form, e.g. `FREQ=MONTHLY;BYMONTHDAY=5` |
| `account_id` | TEXT | no | References `account.id`. The account it is paid from or into |
| `to_account_id` | TEXT | yes | References `account.id`. For a `transfer`, and for nothing else |
| `payee_id` | TEXT | yes | References `payee.id`. For everything but a `transfer` |
| `charge_currency` | TEXT(3) | no | References `currency.code`. The currency the merchant bills in. May differ from the account's |
| `is_charge_currency_unknown` | INTEGER | no | 1 = only the account amount is known; price-change detection is switched off, with a visible reason |
| `amount_minor` | INTEGER | no | In `charge_currency`, above zero. The price the user accepted: the one that lasts, after any trial |
| `is_amount_variable` | INTEGER | no | 1 for bills that differ each time (energy, water) |
| `careful_minor` | INTEGER | yes | In `charge_currency`, above zero, when `is_amount_variable` is set: the least that an income can be, never above `amount_minor`, or the most that a bill can be, never below it (`ENG-035`) |
| `amount_tolerance_bp` | INTEGER | no | How far a payment may differ and still match. 3000 (30 %) by default, wide enough for a price rise to match its own bill |
| `trial_ends_on` | TEXT | yes | Its last day |
| `trial_amount_minor` | INTEGER | yes | The price until then, zero when it is free. Null exactly when `trial_ends_on` is |

Unique: `(series_id, effective_from)`.

### Entity: Occurrence

*Phase: MVP-1 · Synced: yes · What the user said of one date of a series. The dates themselves have no row, nor their state: they are
worked out from the terms at each read (`ENG-008`).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `series_id` | TEXT | no | References `series.id` |
| `due_on` | TEXT | no | |
| `decision` | TEXT | no | `skipped`, `matched` (the user said which payment it was) or `settled` (what had settled it by itself when the terms changed) |
| `matched_transaction_id` | TEXT | yes | References `transaction.id`. Null exactly when `skipped` |

Unique: `(series_id, due_on)`.

### Entity: SeriesRefusal

*Phase: MVP-1 · Synced: yes · A payment that never settles a date of this series by itself: the user said so.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `series_id` | TEXT | no | References `series.id` |
| `transaction_id` | TEXT | no | References `transaction.id` |

Unique: `(series_id, transaction_id)`.

### Entity: Snooze

*Phase: MVP-1 · Synced: yes · The user's "remind me later" on anything that reminds.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `target_type` | TEXT | no | `occurrence`, `series`, `suggestion`, `rating`, `cash_count`, `last_day` |
| `target_id` | TEXT | no | An occurrence is named by its series and its day: `<series>/2026-03-10`; a last day by its account and itself |
| `until_on` | TEXT | no | The day it comes back, at the user's reminder time, wherever the phone is then |

Unique: `(target_type, target_id)`.

### Entity: ScheduledNotification

*Phase: MVP-1 · Synced: no · What is scheduled with the operating system on this device, and what happened to it.
It is both the schedule and the audit log behind "was any reminder missed?".* Source: research 06 R7.

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | TEXT | no | Primary key |
| `platform_id` | INTEGER | no | The integer the operating system knows the notification by |
| `notification_kind` | TEXT | no | The notification item's identifier in [05-ux.md](05-ux.md) |
| `target_type` | TEXT | no | `series`, `budget_line`, `pocket`, `account`, `zakat` |
| `target_id` | TEXT | no | For a pocket, the code of its currency |
| `about_on` | TEXT | no | The date it speaks of |
| `step` | TEXT | no | Which one of those about that date: how many days before, or `later` and the day it was put off to |
| `fire_at` | INTEGER | no | |
| `state` | TEXT | no | `scheduled`, `delivered` (in the notification tray when the app last looked), `opened`, `missed` (its time passed and the app has no trace of it, which does not prove it was never shown) |
| `checked_at` | INTEGER | yes | When the app last compared this row with what the system actually delivered |
| `acknowledged_at` | INTEGER | yes | When the user closed the "You may have missed" card that listed it |

Unique: `(notification_kind, target_type, target_id, about_on, step)`.

Unique: `(platform_id)`.

One that is no longer wanted before its time is gone from here. A restore empties the table, and no backup holds it.

## 9. Intelligence

### Entity: PocketSetting

*Phase: MVP-1 · Synced: yes · One row per currency the user holds.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `currency` | TEXT(3) | no | References `Currency.code`. Unique per household |
| `buffer_minor` | INTEGER | no | Money the user never wants safe-to-spend to count. 0 by default |
| `sort_order` | INTEGER | no | Order of pockets on the home screen |
| `is_hidden` | INTEGER | no | 1 hides the pocket from the home screen; its accounts stay in the ledger |

### Entity: Suggestion

*Phase: MVP-1 · Synced: yes · One action that was proposed, once it was shown, with what the user answered. The
lifecycle is `ENG-018`. What could be proposed, and the facts it is said with, are worked out from the ledger each time
and never stored.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `suggestion_type` | TEXT | no | The identifier of the suggestion item in [04-intelligence.md](04-intelligence.md) |
| `target_id` | TEXT | no | A series, a payment, or one date of a series as `<series>@2026-03-10`. With the type, it is the key of `ENG-018` rule 2 |
| `currency` | TEXT(3) | yes | References `Currency.code`. Currency of the estimated impact |
| `estimated_impact_minor` | INTEGER | yes | Over a year, as it was estimated when it was shown, then when it was answered. Null when nothing can be said |
| `shown_on` | TEXT | no | The first day it was shown |
| `was_urgent` | INTEGER | no | 1 = it was said at once, whatever was said that week |
| `state` | TEXT | no | `shown`, `accepted`, `dismissed`, `snoozed`, `expired` |
| `decided_on` | TEXT | yes | The day of the answer, or the day it held no more |
| `decided_at` | INTEGER | yes | The instant of the answer: it orders the answers of one day. Null when it held no more by itself |
| `until_on` | TEXT | yes | The day a snoozed one comes back |
| `is_forgiven` | INTEGER | no | 1 = the user asked for this type again after they dismissed it |

Unique: `(household_id, suggestion_type, target_id)`. Among those that are shown or snoozed only.

The type's own switch is in the setting of the insights that are off (`GRD-010`), and the 90 quiet days after three
dismissals are read from the answers. A saving and what the ledger says of it (`ENG-019`) are worked out from the series,
the payments and the accepted suggestions each time: none of the two has a table.

### Entity: Rating

*Phase: MVP-1 · Synced: yes · The user's own judgement of a purchase, or how much a subscription was used.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `target_type` | TEXT | no | `transaction`, `series`. |
| `target_id` | TEXT | no | |
| `period_start` | TEXT | yes | For a series: the first day of the month the answer is about. Unique with the target |
| `value` | TEXT | yes | `worth_it`, `okay`, `regret`. For a purchase. Null when the user passed |
| `use_level` | TEXT | yes | `often`, `sometimes`, `never`. For a series, when the user gives no number. Null too when they passed |
| `use_count` | INTEGER | yes | For a series: uses in the period, when the user gives a number |
| `prompt_on` | TEXT | no | The date the question became due |
| `rated_at` | INTEGER | no | When the user answered or passed |

A row is an answer: what could be asked is worked out (`ENG-036`), never kept.

Unique: `(target_type, target_id, period_start)`. Among the rows that are not deleted only.

Unique: `(target_id)`. The same, among those of a purchase, which have no period.

### Entity: Goal

*Phase: MVP-2 · Synced: yes · Something to save for. Progress is computed by `ENG-024`.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `name` | TEXT | no | |
| `currency` | TEXT(3) | no | |
| `target_minor` | INTEGER | no | |
| `target_date` | TEXT | yes | |
| `starting_minor` | INTEGER | no | What was already saved when the goal was created |
| `series_id` | TEXT | yes | The transfer that feeds it |
| `account_id` | TEXT | yes | Where the money is kept |
| `status` | TEXT | no | `active`, `reached`, `paused`, `archived` |
| `icon` | TEXT | yes | |

### Entity: AskHistory

*Phase: MVP-2 · Synced: no · The questions asked on this device, so they can be asked again in one tap.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `id` | TEXT | no | Primary key |
| `asked_at` | INTEGER | no | |
| `question_text` | TEXT | no | |
| `pattern` | TEXT | yes | The identifier of the matched question pattern; null when none matched |
| `plan` | TEXT | yes | JSON: the query plan that was run |
| `was_answered` | INTEGER | no | |

### Entity: ZakatThreshold

*Phase: MVP-1 · Synced: yes · The nisab, as the user typed it for a country and a time (`ENG-032`).*

| Column | Type | Null | Notes |
|---|---|---|---|
| `country` | TEXT(2) | no | `FR`, `TN` |
| `currency` | TEXT(3) | no | `EUR` for France, `TND` for Tunisia. References `Currency.code` |
| `amount_minor` | INTEGER | no | Above zero |
| `valid_from` | TEXT | no | The first day it applies, until a later one of the same country |
| `note` | TEXT | yes | Where the figure comes from, in the user's words |

Unique: `(country, valid_from)`.

### Entity: ZakatItem

*Phase: MVP-1 · Synced: yes · What counts for zakat and is in no account: gold, cash kept elsewhere, money lent, a debt
that is due.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `label` | TEXT | no | |
| `kind` | TEXT | no | `owned`, `owed`. The first adds to the total, the second lowers it |
| `currency` | TEXT(3) | no | References `Currency.code` |
| `amount_minor` | INTEGER | no | Above zero |
| `held_from` | TEXT | no | The first day it counts |
| `held_until` | TEXT | yes | The last day it counts. A new value ends the row and starts another, so that past days keep theirs |

### Entity: ZakatRecord

*Phase: MVP-1 · Synced: yes · What was due on one day, kept by the user. Never worked out again.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `started_on` | TEXT | no | The first day of the lunar year |
| `due_on` | TEXT | no | The same Hijri day one year later |
| `currency` | TEXT(3) | no | That of the threshold. References `Currency.code` |
| `threshold_minor` | INTEGER | no | |
| `total_minor` | INTEGER | no | |
| `due_minor` | INTEGER | no | |
| `rates` | TEXT | yes | What the amounts in another currency were converted at, a line for each: the code of the currency, what one unit was worth, the day of that rate (`EUR 3.4 2026-06-17`). Null: nothing was converted |
| `paid_transaction_id` | TEXT | yes | References `Transaction.id` |

Unique: `(due_on, currency)`.

## 10. Device-local state

### Entity: Setting

*Phase: Foundations · Synced: no · Key and value for preferences that belong to one device.*

| Column | Type | Null | Notes |
|---|---|---|---|
| `key` | TEXT | no | Primary key, e.g. `lock.timeout_seconds`, `privacy.hide_amounts`, `capture.keep_receipt_photo` |
| `value` | TEXT | no | |
| `updated_at` | INTEGER | no | |

## 11. Derived values

| Value | Computed from | Engine |
|---|---|---|
| Account balance | Opening balance plus transactions | `ENG-001` |
| Converted amount for display | Stored amount, `FxRate`, the two currencies' exponents | `ENG-002` |
| Conversion cost | `Conversion` legs against the reference rate, plus linked fee rows | `ENG-003` |
| Budget line spent, remaining, pace | Splits in the line's category and currency within the period | `ENG-011` |
| Dates of a series, their state, what settled them | `SeriesTerms`, `Occurrence`, transactions, today | `ENG-008` |
| Safe-to-spend per pocket | Balances, upcoming occurrences, transfers to savings, buffer | `ENG-009` |
| Horizon and low point | The same plus the variable-spending model | `ENG-010` |
| Feed coverage per account | Share of a statement's total that the user had typed or captured | `ENG-007` |
| Result of a month | Splits by direction, less what was paid back | `ENG-029` |
| End of the month and of the year | The horizon, the results so far, the bills to come, usual spending, the budgets | `ENG-030` |
| Hijri date | The date, and the starts of months that the user moved | `ENG-031` |
| Zakat | Balances of each day, typed items, the threshold, the reference rates | `ENG-032` |
| Proposed category of a new expense | Rules, payee history, the words of the confirmed splits, the starter list of the app | `ENG-005`, `ENG-026` |
| How often a word went with a category | The labels of the user's confirmed splits, counted when they are asked for | `ENG-026` |
| Receipt fields and lines | The lines read from the photo | `ENG-025` |
| Suggestions to show this week | Candidates, what was shown and answered, the weekly cap | `ENG-018` |
| Proof state and realised saving | Ended and cheaper series, accepted suggestions, later transactions | `ENG-019` |
| Own price index | Paid occurrences of the same series a year apart | `ENG-023` |
| Goal progress and projected date | `Goal`, paid and upcoming occurrences of its series | `ENG-024` |

## 12. Schema changes and seeds

1. The schema has a version number. Every change is a numbered migration with a test that migrates a database
   built from the previous version's exported schema and checks the data survives.
2. A "kill switch" test changes a column in a copy of the schema and must make the migration tests fail. This
   proves the tests notice a change.
3. `Currency` and `CurrencyFormat` are regenerated by a build script from the pinned ISO list and CLDR version.
   The generated file is committed; a changed list shows up as a reviewed diff.
4. If ISO ever changes a currency's exponent, existing amounts migrate under the pair
   (`code`, `iso_list_version`).
5. `ImportPreset` ships as a data file with a version. A newer file replaces the rows of an older version; it never
   touches `ImportProfile` or `ImportAlias`, which are the user's. The starter words of `ENG-026` are a list in the code
   (`packages/engines/lib/src/categories/starter_words.dart`): no row holds them, so nothing has to be replaced.
6. Soft-deleted rows are kept for 90 days on a single device, then purged. Once sync exists (v2) the purge waits
   for the server's confirmation.

### 12.1 Seeded categories

The list a new user starts with. It is data, fully editable (`LED-003`), and one of the starting values the
user accepted ([07-delivery.md](07-delivery.md) §6). The nature matters more than the name: only `discretionary`
categories are ever questioned (`GRD-008`). The key is the English path in lower case, e.g. `food.groceries`; French
and Arabic names ship beside it. An amount may sit on a group when no category fits. A group starts as `essential`,
so nothing questions it, except Leisure, which starts as `discretionary`.

| Group (kind) | Categories and their nature |
|---|---|
| Housing (expense) | Rent or mortgage, Building charges, Home insurance: `fixed`. Energy, Water, Repairs: `essential`. Furniture and decoration: `discretionary` |
| Food (expense) | Groceries, Bakery: `essential`. Restaurants, Coffee: `discretionary` |
| Transport (expense) | Public transport, Fuel, Parking and tolls, Car upkeep: `essential`. Car insurance: `fixed`. Taxi: `discretionary` |
| Health (expense) | Pharmacy, Doctor, Health insurance: `essential` |
| Phone and internet (expense) | Phone, Internet: `fixed` |
| Family (expense) | Childcare, School: `essential`. Money sent to family: `essential`. Gifts: `discretionary` |
| Personal (expense) | Clothes, Care, Household goods: `essential`. Pets: `essential` |
| Leisure (expense) | Streaming and apps, Outings, Sport, Books and games, Travel: `discretionary` |
| Money (expense) | Bank fees, Taxes and duties, Loan payments: `fixed`. FX and fees (system): `essential` |
| Other (expense) | Untracked cash (system), Uncategorised (system): `essential` |
| Income (income) | Salary, Refunds and benefits, Other income: `essential` |
| Transfer (transfer) | Transfer (system): `essential` |

## 13. Tables that arrive later (outline)

| Phase | Tables | Purpose |
|---|---|---|
| v1 | `EnvelopeAssignment`, `EnvelopeMove` | Envelope budgeting, including moves between a EUR and a TND envelope at a stated rate |
| v1 | `Warranty`, keep-until dates, attachments of every kind | Proof vault with legal clocks. It builds on the `Attachment` and `Receipt` tables of step 1 |
| v1 | `TaxProfile`, `TaxTag`, `TripLog`, `ExpenseReport` | French frais réels and expense reports, FR-scoped only |
| v1 | `ReferenceNote` | Dated cross-border reference notes, shown with source and date, never as rules |
| v2 | `SharedExpense`, `ShareAllocation`, `Settlement`, member invitations | Household sharing and settle-up |
| v2 | Institution links and consent records | Bank sync through an aggregator |
