# 03 — Engines

The algorithms. Each engine is pure logic over the tables of [02-data-model.md](02-data-model.md): given the same
rows and the same "today", it returns the same result. None of them calls the network at computation time and none
uses a floating-point number for money.

All engines take `today` as an input (a calendar date in the device's time zone) so tests can fix it.

Numbers in the test vectors are synthetic. They show the arithmetic and are not quotes from any bank or provider.

## 1. Money

### ENG-001 — Balances
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Account.opening_balance_minor`, `Account.is_on_budget`, `Account.convertibility`, `Transaction.amount_minor`
- **Inputs:** `Account`, `Transaction` rows that are not soft-deleted; a date `d`.
- **Outputs:** the balance of one account on `d`; the spendable balance of one pocket on `d`.
- **Rules:**
  1. `opening_balance_minor` is what the account held when `opening_date` began. The balance on `d`, that day or
     later = `opening_balance_minor` + the sum of `amount_minor` of its transactions dated from `opening_date` to `d`,
     whatever their status. The balance on an earlier `d` = `opening_balance_minor` − the sum of those dated after
     `d` and before `opening_date`. So a transaction older than the account changes no later balance: the one the
     user typed already holds it. While `is_opening_known = 0` nothing was typed, and every transaction with
     `date` ≤ `d` counts.
  2. A pocket is one currency. Its spendable balance = the sum of the balances of accounts in that currency with
     `is_on_budget = 1`, not archived, of type other than `loan`, and with convertibility other than `blocked`. Its total
     = every account in that currency that is not archived, savings and debts included, but for money that does not work
     everywhere: an account with limits or a place (`LED-014`, `LED-015`) that the user leaves out of what can be spent.
     What those hold is a figure of its own, said beside the total.
  3. Pockets are never added together. A combined figure exists only for display (`ENG-002`, rule 7), and says apart too what
     does not work everywhere.
  4. An account with convertibility `local_only` counts in its own pocket and is labelled "local only" wherever its
     pocket is shown.
- **Test vectors:**
  1. Opening 100,00 EUR on 1 March; −14,50 on 2 March; −5,00 on 4 March. Balance on 3 March = 8550; on 4 March = 8050.
  2. EUR current account 8050 (on budget) + EUR savings 500000 (off budget) + TND cash 120000 (on budget): EUR
     pocket = 8050; TND pocket = 120000.
  3. A soft-deleted transaction changes no balance.
  4. Opening 100,00 EUR typed on 10 March; −14,50 dated 5 March; −5,00 on 12 March. Balance on 10 March = 10000, on
     12 March = 9500, on 5 March = 10000, on 4 March = 11450. With no opening balance given, on 12 March = −1950.
  5. EUR current account 1500,00 + savings 5000,00 + a meal card 80,00 and a gift card 40,00, both left out of what can
     be spent → total 6500,00, apart 120,00, spendable 1500,00. The meal card counted in what can be spent → in the total.
- **Source:** research 04 §6.3, 07 §5.3

### ENG-002 — Conversion and rounding
- **Phase:** Foundations
- **Basis:** none
- **Data:** `Currency.storage_exponent`, `FxRate`
- **Inputs:** an amount in minor units and its currency; a target currency; a rate with its direction; the two
  `Currency.storage_exponent` values.
- **Outputs:** the amount in the target currency's minor units, or the state `unconverted`.
- **Rules:**
  1. With a rate `r` meaning "units of target per one unit of source":
     `target_minor = round_half_even(source_minor × r × 10^(e_target − e_source))`.
  2. When only the opposite direction is stored (units of source per one unit of target), **divide** by it:
     `target_minor = round_half_even(source_minor × 10^(e_target − e_source) ÷ r)`. Never multiply by a rounded
     inverse.
  3. All arithmetic is exact decimal arithmetic on integers. Rounding happens once, at the end, half to even.
  4. Rate choice for showing an amount of date `d` in another currency: the pinned provider's rate for `d`; failing
     that, its latest earlier published rate, flagged as carried forward and shown with its age; failing that, a
     rate derived through EUR or TND, labelled "derived"; failing that, the latest one the user typed; failing that,
     `unconverted`. The two halves of a derived rate are always of the same day, the latest one that has both.
  5. Pinned providers: any pair that includes TND uses the Tunisian central bank's interbank average; pairs among
     the currencies the European Central Bank publishes use it; anything else uses the blended rate, always labelled
     "indicative". The European Central Bank publishes rates against the euro only, so a pair without the euro is
     the ratio of its two euro rates, computed here and labelled "derived".
  6. An `unconverted` amount is left out of converted totals and carries a visible badge. It is never treated as
     converted at 1.
  7. A converted figure is a display value. It is labelled with its basis and is never written to a transaction.
  8. Splitting an amount between parts uses the largest-remainder method in the amount's own currency, so the
     parts always add up exactly. Conversion happens after splitting.
  9. A booked amount taken from a statement is a fact and is stored as given, never recomputed.
- **Test vectors:**
  1. 12,50 EUR at 3.3565 TND per EUR → 41.95625 → **41956** millimes.
  2. 41956 millimes back to EUR by dividing by 3.3565 → 12.49992… → **1250** cents.
  3. Half to even: 2,50 EUR at 1.01 → 2.525 → **252**, not 253.
  4. 5000 JPY (exponent 0) at 0.0189938 TND per JPY → **94969** millimes.
  5. 10000 millimes split in three → 3334 + 3333 + 3333.
  6. No rate on or before the date, and no derivable rate → `unconverted`; a test asserts the result is never
     equal to the source number.
  7. An amount in IQD keeps three stored decimals while its display shows none.
  8. A CLF amount (exponent 4) and an XOF amount (exponent 0) each survive a save and reload unchanged.
- **Source:** research 07 §3.e, §4; 07a §7

### ENG-003 — Conversion cost
- **Phase:** MVP-1
- **Basis:** account currency (of the receiving leg, or of the paying account for a card payment)
- **Data:** `Conversion`, `Transaction.original_amount_minor`, `Transaction.fee_of_id`, `FxRate`
- **Inputs:** a `Conversion` with its two legs, or a transaction with `original_currency`; the reference `FxRate`;
  fee transactions linked through `Transaction.fee_of_id`.
- **Outputs:** the cost as an amount and in basis points, the reference rate used with its source and date, or
  "unknown".
- **Rules:**
  1. Transfer between own accounts: `reference = convert(sent, reference rate)`; `cost = reference − received`,
     in the receiving currency. A negative cost is shown as a gain, not hidden.
  2. Card payment in a foreign currency: `reference = convert(original amount, reference rate)` into the account's
     currency; `cost = amount paid − reference`.
  3. `cost_bp = cost × 10000 ÷ reference`, rounded half to even.
  4. Linked fee rows are listed beside the cost and added to the total in the account's currency when they share
     it; a fee in another currency is shown separately. A fee that was worked out with a reference rate says that it is
     an estimate, and is in no total.
  5. With no reference rate the cost is "unknown". It is never zero.
  6. The cost is computed on demand and never stored. It appears in the "FX and fees" view; it is not a budget
     line unless the user books it as a split.
  7. The screen names the reference: provider, kind and date. It never suggests where or how to convert.
- **Test vectors:**
  1. 500,00 EUR sent, 1 650,000 TND received, reference 3.3565: reference amount 1678250, cost **28250** millimes,
     **168** basis points.
  2. Card payment of 100,000 TND, 30,55 EUR left the account, reference 3.3565: reference 2979, cost **76** cents,
     **255** basis points.
  3. Same payment with no stored rate: cost "unknown".
- **Source:** research 07 §3.d, §8

### ENG-004 — Amount parsing
- **Phase:** Foundations
- **Basis:** none
- **Data:** `Currency.storage_exponent`, `CaptureTemplate.currency`, `Member.current_country`
- **Inputs:** a text; a context: the account (if known), the capture template's fixed currency (if any), the
  user's current country, the interface locale.
- **Outputs:** `(amount_minor, currency, is_ambiguous)` and the text that is left, or "no amount". Never a float. A
  malformed amount gives "no amount" too.
- **Rules:**
  1. The answer is certain only when everything beside the number was understood. Otherwise it is **ambiguous**, and
     echoed in words before saving ("14,500 DT = 14 dinars 500 millimes"), or "no amount". It never guesses. An
     amount typed on the app's own keypad is never ambiguous.
     Beside the amount, only a plain word or nothing is understood. These make it ambiguous: another currency, a
     minor-unit word left over (`Montant en millimes : 45900`), a joiner or a multiplier next to it
     (`mille 500 dt`), a sign or a calculation mark next to it (`2,50 €/kg`), a fraction (`12 1/2 dt`), an unknown
     currency sign, a country after a shared currency word (`dinars algerien`), and a currency spelled out before its
     number, since `dinar 200` is often 1,200.
  2. Split the text into tokens. A digit inside a word made of letters is a letter: in `9ahwa 2.500` only `2.500` is a
     number. A number stuck to a word is taken whole and is ambiguous: `taxi12,500` is 12.500, never 500. When a
     number is refused, no part of it is read as an amount.
  3. Decide the currency **first**, in this order: a currency word, symbol or code in the text (`DT`, `د.ت`, `€`,
     `usd`, …), beside the number or, when there is only one, elsewhere (then ambiguous if
     it is not the account's); the template's fixed currency; the account's
     currency; the main currency of the user's current country. Never from the phone's locale alone. Case, accents and
     Arabic vowel signs do not count.
     - A word shared by several currencies means the one the template holds, else the one the account holds, else the
       usual one: `dinar` TND, `dollar` and `$` USD, `£` GBP, `¥` JPY. `dirham`, `franc`, `livre` and `riyal` have no
       usual one: no amount. The country never decides.
     - A code other than EUR, TND, USD, GBP and CHF is ambiguous unless the account holds it. One that is also a word
       on a receipt (`MUR`, `PEN`, `TOP`, …) is left to the text when it stands before the number.
     - Two different currencies, each beside a number or both elsewhere: no amount.
  4. A minor-unit word wins: `500 millimes` or `مليم` gives 500 minor units of TND; `50 centimes` or `50 cents` gives
     50 of the account's currency when it has two decimals, else of EUR. Nothing is multiplied again afterwards. A
     short form (`cts`, `c`, `mlm`) is ambiguous.
  5. The form "major, currency word, minor" is read as two parts: `15 DT 500` → 15500; `15 € 50` → 1550. The major
     part has no decimals. The minor part ends the text or is followed by its unit. Longer than the currency's
     exponent, it is rejected; shorter, it counts minor units: `15 DT 50` → 15050. The result is certain when
     the unit of the minor part is spelled out, or when the text holds nothing else and the minor part is complete. It is
     ambiguous otherwise: `Table 4 DT 450`. After a code, or when the currency touches the second number only, there is
     no amount: `VISA 4321 EUR 45`, `Table 4 €45`. A unit that is not the currency's
     (`3 DT 50 centimes`) gives no amount.
  6. A multiplier (`mille`, `millions`, `k€`, `ألف`) or a fraction (`et demi`, `نصف`) after the number: no amount.
     A fraction that is a product keeps the price beside it: `1 demi 4€`.
  7. Two different separator characters in one number: the last one is the decimal separator, the others group
     thousands. One separator character used several times groups thousands.
  8. One separator used once, followed by `k` digits, for a currency of exponent `e`: if `k` = 3 and `e` = 3 it is
     the **decimal** separator; if `k` = 3 and `e` is 0 or 2 it groups thousands; both are ambiguous. If `k` ≤ `e` and
     `k` ≠ 3 it is the decimal separator and the number is padded; any other case is rejected. Nothing before the
     separator means zero: `.50` is 0,50.
     A file whose decimal separator is known has no such doubt: only that one holds decimals, and
     zeros beyond the currency's decimals are dropped.
  9. A space of any width between digits always groups thousands. Every group holds three digits, whatever the
     separator: `1.23.456` and `5 0000` are rejected, and in `2 12,50` the 2 is another number. A
     number that starts with a zero has no thousands: `05 120,50`. Two numbers held
     together by anything else (`12;50`, `14, 500`) are rejected together. An amount with ordinary spaces
     right after a word is ambiguous: `le 12 125,50 €`.
  10. Arabic-Indic digits are accepted and mapped to Latin digits before parsing. Their own separators have one
      meaning each: `٫` is decimal and `٬` groups thousands. The Arabic comma between digits is a comma.
  11. Several numbers: one that carries a certain currency wins over the others, and is ambiguous when it touches
      another number or a calculation (`2 x 5 DT`). When two could still be the amount, the answer is "no amount".
  12. A date, a time, a percentage and a quantity with its unit (`12/03`, `15 mars`, `12:30`, `50 %`, `2.5 kg`) are not
      amounts. What carries decimals or a currency is not a year nor minutes: `1 mars 1200 €`, `2h 10,50`. A letter that
      belongs to a name is not a unit: `45 H&M`, `30 L'Oréal`.
  13. A minus sign, whatever dash is printed, makes the amount negative when it opens or ends the text, stands between
      the number and its currency, or touches the amount with a space on its other side: `CARREFOUR -45,90 €`. A dash
      between two spaces before the amount is not a sign, and makes it ambiguous. An amount alone in brackets is
      negative and ambiguous.
  14. Everything `FND-005` displays is read back as the same amount in an account of the same currency, except in the
      currencies that hide decimals.
- **Test vectors:**
  1. `14,500` with TND, `fr-TN` → 14500, ambiguous.
  2. `14,500` with USD, `en-US` → 1450000, ambiguous.
  3. `1.500` with TND → 1500. `1,500 DT` → 1500. `1 500,000` with TND → 1500000.
  4. `15 DT 500` → 15500. `د.ت 12,350` → 12350 TND. `500 millimes` → 500 TND.
  5. `9ahwa 2.500` with TND → 2500; the word `9ahwa` is left for the payee.
  6. `14,50` with EUR → 1450. `14.5` with EUR → 1450. `1 234,56 €` → 123456. `1,234.56` with EUR → 123456.
  7. `12,3456` with EUR → rejected.
  8. `1 000` with JPY → 1000. `10.5` with JPY → rejected.

  More cases, one line each: `packages/engines/test/fixtures/amounts.txt`.
- **Source:** research 07 §3.c, 07b §5.2

## 2. Capture

### ENG-005 — Categorisation
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `PayeeAlias`, `Rule`, `Payee.default_category_id`, `TransactionSplit.category_source`, `TransactionSplit.confidence_bp`, `Category.seed_key`
- **Inputs:** a new or changed transaction, with the lines of its receipt when it has one; `PayeeAlias`, `Rule`,
  `Payee`, and the user's confirmed splits of the last 12 months.
- **Outputs:** a payee, a category with its `category_source` and `confidence_bp`, tags; optionally a proposal to
  create a rule.
- **Rules:**
  1. Clean the raw text: upper case, remove card prefixes, dates, runs of four or more digits and repeated spaces.
  2. Find the payee through `PayeeAlias`: an `exact` match beats `prefix`, which beats `contains`; among equals
     the longest pattern wins.
  3. Run enabled rules in `priority` order. The first rule to set a field wins that field. A rule with
     `stops_processing = 1` ends the run. A category set by a rule has source `rule`.
  4. Still no category: use `Payee.default_category_id`, source `payee_default`.
  5. Still none: look at confirmed splits for this payee in the last 12 months. If there are at least 2 and one
     category holds at least 70 % of them, use it, source `learned`, confidence = that share.
  6. Still none: ask `ENG-026` about the words of the cleaned label, and of the receipt when there is one. If
     its best category reaches the floor, use it: source `words` when the evidence is the user's own history,
     `starter` when it is the shipped word list, with the confidence it returns.
  7. Steps 3 to 6 never give an archived category, nor one of the other direction: money that leaves gets an expense
     category, money that comes in an income one. Still none: leave it uncategorised, source `none`. Whatever `ENG-026`
     ranked below its floor is offered as up to three choices marked "suggested". None of them is applied.
  8. Sources `learned`, `words` and `starter` show an "auto" marker until the user confirms. Saving an entry with its
     category on the screen confirms it. Sources `user`, `rule`, `payee_default` and `imported` need no confirmation.
  9. When the user sets the same category for the same payee a second time by hand, or corrects two entries or more at
     once, propose once: "Always put this payee in this category?" Accepting sets the payee's default; "More options"
     makes a rule (`RUL-002`).
  10. The engine never changes a category the user set by hand.
- **Test vectors:**
  1. `CB CARREFOUR 1234 PARIS 12/03` with alias `CARREFOUR` (contains) → payee Carrefour.
  2. Rule A (priority 1: payee contains "SNCF" → Transport) and rule B (priority 2: amount under 20,00 → Coffee):
     a 12,00 SNCF payment → Transport.
  3. Payee with 5 confirmed splits, 4 in Groceries → Groceries, source `learned`, confidence 8000.
  4. Payee with 2 confirmed splits in 2 different categories, and no word of its label known to `ENG-026` →
     uncategorised.
  5. Second manual correction to the same category → one proposal; a third correction does not ask again if the
     proposal was declined.
  6. Unknown payee `BOULANGERIE DU PORT`; 6 confirmed labels hold `BOULANGERIE`, 5 of them in Bakery → Bakery,
     source `words`, confidence 8333, "auto" marker.
  7. Unknown payee `PHARMACIE CENTRALE`, no history at all; the starter list maps `PHARMACIE` to Pharmacy → Pharmacy,
     source `starter`, "auto" marker.
  8. Unknown payee `ZXQ 4471`, no word known anywhere → uncategorised, no choice offered.
  9. A payee with a default category whose label also holds a word that points elsewhere → the payee's default
     wins: rule 4 runs before rule 6.
- **Source:** research 03 §6.4, 04 §2.2

### ENG-006 — Duplicate guard and matching
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Transaction.import_hash`, `Transaction.external_ref`, `Transaction.fx_status`, `Transaction.transfer_peer_id`
- **Inputs:** an incoming row (import line, confirmed capture, manual entry) and the existing transactions of the
  same account within 10 days of it.
- **Outputs:** one of: "new"; "same as an existing transaction" (merge); "possible duplicate" (ask).
- **Rules:**
  1. Same account and same non-empty `external_ref` → same transaction. Some banks write one word in every line, and a
     standing order has one reference for all its months: a reference counts within 10 days, and one that comes back
     in the file or in those days names nothing. Money that goes the other way is another payment.
     With another amount, or when an earlier file showed that transaction under another text, it is asked about.
  2. Each import line gets `import_hash` = hash of account, date, amount, cleaned label and its **ordinal among
     identical lines in the file**. Two identical coffees on one day in one file are both kept; importing the same
     period again creates nothing. A line the user deleted stays known, so the next file does not bring it back;
     what an undone import created is forgotten, so its file may come in again.
  3. Otherwise score each candidate with the same sign: amount equal in the account's currency, or the candidate
     is `estimated` and its original amount equals the incoming original amount (required); date between 1 day
     before and 3 days after the candidate's date (required); same payee or overlapping cleaned label (raises the
     score). Labels overlap when every word of the shorter one is in the other, without the words of banks. A
     transaction that a file has already shown is no candidate for another line: that would be the same shop the
     next day.
  4. Exactly one candidate with a matching payee → merge without asking. Several candidates, or none with a
     matching payee → ask. One with a matching payee beside others that name another shop is one, unless nothing but
     the shop speaks for it: one of the very amount is then asked about beside it. A transaction is
     given to one line only, the nearest in days. Also asked: an estimate of the same payee within 10 % of the
     line when the file does not say what was charged; a purchase that waits for a rate, of the same payee, when the
     file does not say what was charged; and a transaction an earlier file showed on the same day for the same amount
     under another text, which this file does not hold.
     A purchase that waits for a rate and has the original amount and currency that the file says is taken as an
     estimate is: the bank's amount settles it (rule 6). When two fit, the app asks.
  5. A merge keeps what the user wrote (category, splits, note, tags, attachments) and takes what the bank knows
     (amount, `booked_on`, `external_ref`, `description_raw`, `balance_after_minor`). Status becomes `cleared`.
  6. Merging into an `estimated` foreign-currency transaction sets the realised amount and
     `fx_status = realised`. The splits are rescaled to the new amount with the largest-remainder method. The gap
     between the realised amount and the reference stays visible through `ENG-003`.
  7. A manual entry that scores against an existing transaction shows "Looks like a duplicate" and lets the user
     keep both.
  8. Two rows in two of the user's own accounts with opposite amounts in the same currency within 3 days are
     proposed as one transfer. An ATM withdrawal is proposed as a transfer to a cash account, never as an expense.
     A row is proposed when a transfer can hold all it has: none with a fee, with an amount in another currency,
     expected back, occasional, or in a repayment, none that a count of the cash wrote, and none that pays a series or has
     the account and the payee of one: the series would lose its payment; none that another account pays in part (`LED-014`), and none that takes off money that nobody used in time (`LED-015`). The transfer keeps the note and the tags of the row that was there; the splits and the payees of the two are put aside. Two rows that are both in the
     ledger already are proposed the same way, in "to confirm", when neither is history. A no is kept in
     `DeclinedTransfer`; so is a line that the user keeps as an entry of its own beside the row it was proposed with. The
     user can make such a transfer two entries again: each gets back what was put aside. When it was turned round
     meanwhile, the expense of before is money that came in: it is for no one and in no event, and
     the undo of that gives both back.
  9. A receipt (`CAP-007` acceptance 6) is looked for in all the accounts, for it seldom says which one paid: a purchase
     of the same amount, in the currency of the account or in the one the shop charged, dated from 1 day before the
     receipt to 3 days after. Those whose payee or bank text names the shop of the receipt come first, then those of all
     the purchase, then the nearest in days. The user is always asked, a matching payee included: the receipt joins the entry, or the two are kept.
     An entry that has a receipt already is not proposed.
     When exactly two ways to pay are printed and they make the total, once the money given back is taken off the cash
     that was given, the bank shows only what its own card paid: a purchase of one of the two amounts, that no other
     account pays in part, is proposed too.
     On a yes it becomes the whole purchase, of which the other account pays the rest (`LED-014`). When an entry of the
     other amount is proposed too, on another account or on the same one, the user is asked first whether it is the other part: with a yes
     neither changes. When the two ways paid as much, the one whose name is known for the account of the entry paid it;
     when nothing tells, no name is kept.
- **Test vectors:**
  1. Manual −14,50 "Boulangerie" on 3 March; import line −14,50 `CB BOULANGERIE` booked 4 March → merge; the
     category is kept; `booked_on` = 4 March.
  2. A file with two identical lines (−1,20, same day, same label) → 2 transactions; re-import → 0 new, 2 duplicates.
  3. Estimated −30,00 EUR for 100,000 TND; statement line −30,55 EUR with original 100,000 TND → amount −3055,
     `fx_status` realised; a 60/40 split becomes 1833 + 1222.
  4. Two manual −5,00 entries on the same day; one import line −5,00 → ask.
  5. −200,00 in the current account and +200,00 in savings one day apart → proposed transfer.
  6. A purchase of 100,000 TND on a EUR account waits for a rate; statement line −30,55 EUR with original 100,000 TND →
     amount −3055, `fx_status` realised. Two such purchases → ask.
  7. The transfer of vector 5 is declined → the two rows are never proposed again; a third row that fits one of them is.
  8. A receipt of 23,50 EUR of 31 December, shop "LIDL LYON"; the ledger has −23,50 "Lidl" that day → proposed. Of −23,51
     → not. Of −23,50 dated 3 January → proposed; 4 January → not.
  9. A receipt of 18,00 paid `TITRES RESTAURANT 8,00` and `CB 10,00`; the ledger has −10,00 of the bank that day →
     proposed as a part of 10,00. Without the two lines, or when they do not make 18,00 → not.
- **Source:** research 02 §4.1, 04 §2.1, 07 §3.d, §6

### ENG-007 — Feed coverage and reconciliation
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `ImportBatch`, `Account.last_reconciled_on`, `Account.last_reconciled_balance_minor`, `CashCount`
- **Inputs:** an `ImportBatch` with its period, or a statement closing balance typed by the user.
- **Outputs:** coverage in basis points; a balance difference.
- **Rules:**
  1. Coverage of a batch = the sum of absolute amounts of its lines that matched a transaction the user had typed or
     captured, divided by the sum of absolute amounts of all its lines. A line that an earlier file brought, to any account, is left out
     of both sums: it says nothing of what was typed. One that could not be read has no amount, and is not counted. The share is cut to a whole basis point, so 100 % says that
     nothing was missing.
  2. An account's coverage is that of its latest batch, shown beside the account with the batch date.
  3. Reconciling compares the computed balance on the closing date with the stated closing balance. The difference is
     the stated one less the computed one. It is shown with the unmatched lines of the period, and the user leaves out
     those the statement does not hold yet. Nothing is adjusted without the user's action.
  4. On agreement, transactions up to the closing date become `reconciled` and the account stores
     `last_reconciled_on` and `last_reconciled_balance_minor`. A line left out stays as it was, and so does a purchase
     without a rate, whose amount is not known. An estimated purchase becomes `realised`: no rate moves it any more.
     The closing date is not to come, nor before the last one, nor before `opening_date` when the opening balance is
     known. What is older than `opening_date` is not compared: the opening balance holds it (`ENG-001` rule 1).
  5. For a cash account the same idea is a count: the user types what they hold; a difference creates one
     transaction in "Untracked cash" and a `CashCount` row. The count is of today, and the difference is what was
     counted less the balance at the end of today. A count that agrees keeps its row and creates no transaction. When
     the balance is no longer the one the user was shown, nothing is written. A count confirms no other line, and a
     purchase without a rate is not in it: the screen says so. When the opening balance was never given, the app offers
     to set it so that the account agrees, as on a statement. A new entry with a date up to the day of a
     count asks whether that count already held it. A yes changes the difference that the count booked by the amount of
     the entry, so that the balance does not move; the difference goes to zero, not past it. Nothing is asked when the
     account comes to what was counted without a yes, on that day or at a later count, or when a later count would see
     something else of the entry. A changed entry never asks: the app sees amounts and days, not why an account is
     off, and a change can put a slip right. For the same reason an entry deleted and typed again can be asked about
     though the count held it; a yes then moves the balance, until the next count.
  6. A single line can explain the difference: the statement does not hold it yet; another one of the same amount is
     within three days of it; its double is the difference, so it is on the wrong side; it is dated within seven days
     after the closing date. Each is a proposal, never a correction.
  7. A `reconciled` transaction whose amount or account changes, whose day passes the last closing date, or which is
     estimated again, goes back to `pending`. The stored date and balance stay: they are what the bank said. When the
     opening balance and the `reconciled` transactions no longer come to it, the account says so.
- **Test vectors:**
  1. A statement of 10 lines totalling 500,00 in absolute value, of which lines worth 350,00 were already present
     → coverage 7000.
  2. Computed 812,40, stated 800,00 → difference −12,40, shown; no transaction created until the user chooses.
  3. Cash expected 43,500 DT, counted 40,000 DT → "Untracked cash" −3500 and a `CashCount` row.
  4. After vector 3, a forgotten −2,000 DT dated before the count, already held by it → "Untracked cash" −1500, balance
     still 40,000 DT.
  5. The file of vector 1 imported again under another name → no line counts, and coverage is not measured.
- **Source:** research 01 §6.7, 07 §6

### ENG-015 — Import parsing
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `ImportProfile`, `ImportBatch`, `ImportMerge`, `Transaction.import_batch_id`
- **Inputs:** a CSV or Excel (`.xlsx`) file of one account's movements and an `ImportProfile`, or none on first
  use. OFX and QIF join the same pipeline in v1.
- **Outputs:** a preview of parsed lines with date, amount, label, reference and balance, each marked new, merge or
  duplicate by `ENG-006`; then an `ImportBatch`.
- **Rules:**
  1. Detect the format from content, not from the file extension. The first build accepts CSV and Excel
     `.xlsx`. A file in another format, the old Excel `.xls` included, is refused with a message naming the
     formats that work.
  2. For CSV without a profile: detect the encoding (UTF-8, then Windows-1252), the delimiter (`;`, `,`, tab), the
     header row and the date format; show a mapping screen with the first 10 lines; save the result as a profile.
     What the file does not settle is asked, never guessed: the order of the dates when no day is above 12, the
     decimal separator when each amount has two meanings, and which way the money went when no amount is below zero
     and there is neither a debit nor a credit column, nor one that says it line by line. Such a column of direction
     (`D` and `C`, `Débit` and `Crédit`, `DB` and `CR`) is recognised when each of its cells is one of two texts; the
     two texts are shown, and kept in the profile. When all its cells hold the same text, its header must say so too.
  3. Amounts go through `ENG-004` with the account's currency and the profile's decimal separator. A debit is money
     out whether the file writes it with a minus or not; one written the other way round from the others is listed
     as unreadable.
  4. Nothing is written until the user confirms the preview. The whole import is one database transaction.
  5. Undoing a batch soft-deletes exactly the transactions it created and reverts the ones it merged into. What the
     user changed since in one of those stays: the amount, its rate and its splits go back together, each other
     value alone. An estimate that comes back follows its rate again. When a statement confirmed something of the
     batch, or the other side of a transfer it made, the undo asks first, as a deletion does, and what is confirmed
     keeps its amount; it does not ask about a transaction the user deleted. A transaction that a later import completed too stays as that one
     wrote it, and undoing the later one then gives back what was there before both. A transfer that an import made
     with a row that was there, and that has a row of the batch, becomes two transactions again first: the one that
     the batch did not create stays, with its splits back, at the amount and on the account of its side as they are
     now.
  6. The same file (same `file_sha256`) is refused with the date it was first imported, unless that import was undone.
  7. A line that cannot be parsed is listed with its line number; the rest of the file is still importable.
  8. An Excel file is read from its first sheet that has a header row. A date cell becomes a calendar date,
     in the 1900 date system or the 1904 one when the file says so. A number cell is read from its stored text
     as an exact decimal, never through a floating-point type. Excel stores some amounts with noise
     (`12.499999999999998` for 12,50), so the decimal is first rounded to 6 places; after that it must have no
     more decimals than the account's currency allows, or the line is listed as unreadable.
  9. A file whose rows name more than one account is not a statement. It is handed to `ENG-027`.
- **Test vectors:**
  1. A semicolon-delimited Windows-1252 file with `dd/MM/yyyy` dates and decimal commas parses with no profile and
     shows accents correctly.
  2. A file with separate debit and credit columns gives negative and positive amounts.
  3. A CSV column mapped to `ref` becomes `external_ref`.
  4. A file with one broken line out of 50 imports 49 and reports line numbers.
  5. Undo after an import that created 40 and merged 9 → 40 soft-deleted, 9 restored to their state before.
  6. An `.xlsx` number cell storing `12.499999999999998`, EUR account → 1250. A cell storing `14.5`, TND
     account → 14500. A cell storing `12.345`, EUR account → unreadable line.
  7. An `.xlsx` date cell storing `46093` in the 1900 system → 2026-03-12.
  8. A file ending in `.xlsx` that is really the old `.xls` format → refused, by content.
  9. Amounts `12,50` and `100,00` with `D` and `C` in the column "Sens" → −1250 and 10000. A cell of that column that is
     neither text → unreadable line.
- **Source:** research 02 §4.1; DCN-023

## 3. Obligations

### ENG-008 — Series schedule and matching
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Series`, `SeriesTerms`, `Occurrence`, `SeriesRefusal`, `Transaction`
- **Inputs:** the series with their terms, what the user said of their dates, the transactions, `today`.
- **Outputs:** the dates of each series with their state and what settled them; price-change and
  exchange-rate-effect figures; the cancel-by date of a series.
- **Rules:**
  1. Supported recurrence: weekly, monthly and yearly, with an interval, a day of month (including "last day") or
     days of the week. A day that does not exist in a month falls on that month's last day. A series may also
     be one-off: a single dated occurrence.
  2. The dates of a series are those of its terms, each from its anchor date to the day before the next terms, none
     after its end, up to `today` + 90 days and the one after that; and each date the user said something of. They are worked out at each
     read and never kept: a state that is kept would be wrong the next day. A date that costs nothing, in a free
     trial, expects nothing.
  3. State: `upcoming` while the date is after `today`; `due` from that day for 5 days if unmatched; `missed`
     after that; `paid` once matched; `skipped` by the user's choice.
  4. A transaction matches an occurrence when it is on the account of its terms, its date lies from 5 days before to
     10 days after the due date, the payee matches (for a transfer, the account it goes to), and the amount is within
     `amount_tolerance_bp` of the price. The amount test uses the charge currency when the transaction carries an
     amount in that currency. When
     `is_amount_variable` is set it says nothing, but for a date that is asked about (`ENG-035` rule 1): there it is between half of
     the price and twice the price, or no farther than the careful one, since the refund of a small expense is no salary. Without an amount in the charge currency, it says nothing. A fee, the
     repayment of a purchase and a payment refused to this series never match.
  5. One transaction settles one occurrence, over all the series. What the user said comes first. Then, of all that
     could match: the exact amount before another one, so that two contracts with one company are not taken for each
     other; then the nearest date; then the oldest.
  6. New terms hold from the first date after the last one that was settled, never before. The user sees that date
     and can move it, and says whether the open dates before it stay. What had settled a date by itself keeps
     settling it. A date that was skipped ahead moves to the nearest new date within 10 days, or is said to be back.
     Terms that were agreed for later keep what they say otherwise than the ones that are changed; the date the user picks
     is always the next one. Of an income that begins the periods of the budget, an open date that is over is skipped, not
     removed (ENG-011 rule 15), unless the income was written down the same day; no day before the one that is picked comes
     back.
  7. `price_change_bp` = (charged − price) ÷ price, **in the charge currency**. It is not computed when the
     charge currency is unknown or the amount is variable.
  8. `fx_effect_bp` = the change of the implied rate (account amount ÷ charged amount) against the previous paid
     occurrence. It is shown as "exchange-rate effect" and never as a price rise.
  9. A price change is raised to the user when the last payment is at least 200 basis points or at least one major unit
     of the charge currency away from the price of its date, and from the price of the next date too, once a
     payment came at the agreed price. The end of a trial raises nothing. "Keep" gives the terms the new price from
     the next date on.
  10. Cancel-by date = the next renewal or `commitment_ends_on`, minus `notice_period_days`. Null when the notice
      period is unknown.
  11. Until `trial_ends_on`, that day too, the price is `trial_amount_minor`; after it, `amount_minor`.
- **Test vectors:**
  1. Monthly on the 31st, anchored 31 January → 28 or 29 February, 31 March, 30 April.
  2. Subscription at 13,49 EUR; charged 15,99 → `price_change_bp` = 1853; raised.
  3. USD subscription 10,00 paid from a EUR account: 9,20 EUR one month, 9,45 EUR the next, charged amount
     unchanged → `price_change_bp` = 0, `fx_effect_bp` = 272; no price alert.
  4. Bill due on the 5th, unmatched on the 11th → `missed`.
  5. Yearly renewal on 1 September with 30 days' notice → cancel-by date 2 August.
  6. Variable energy bill expected 80,00, charged 96,40 → matched, no price alert.
- **Source:** research 04 §2.4, 07 §3.b

### ENG-012 — Reminder scheduler
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `Occurrence`, `Series.is_reminder_on`, `Series.reminder_lead_days`, `Series.planned_end_on`, `Snooze`,
  `ScheduledNotification`, `Setting`
- **Inputs:** occurrences, series dates, `Snooze`, reminder settings, `ScheduledNotification`, `today` and the
  current time zone.
- **Outputs:** the set of notifications scheduled with the operating system, and the audit rows.
- **Rules:**
  1. Reminders are **derived**, not stored: the wanted set is recomputed from the database every time.
  2. Recompute on: app start, any change to a series, occurrence, snooze or reminder setting, and once a day from a
     background task. On Android also on a device restart and on a time-zone change. iPhone is assumed to tell a
     closed app of neither (not tested; observed after step 1, `DCN-029`), so there the correction comes at the next
     opening or refresh.
  3. Wanted set for the next 60 days: a bill the user must pay, `reminder_lead_days` before
     and on the due date; an automatic charge, the day before; both only when `Series.is_reminder_on` is set; an amount that is asked about (`ENG-035`), of an income
     too and whatever that switch says, on the day it is asked for: it takes the place of the one of the due date and of the one
     that says it is absent, unless its kind is switched off; nothing else of an income whose amount is fixed, but that it is absent; a
     trial ending, 3 days and 1 day before; a cancel-by date, 7 days and 1 day before; a planned cancellation
     (`Series.planned_end_on`), 3 days before; a missed occurrence, once; an expected shortfall, when
     `ENG-010` expects a day below zero after today and within 10 days: at the first reminder time after it is seen, once
     for the days around it (`FOR-004`), and taken back without a word when the money is there again. One that waits for
     its hour of today holds when the day below zero has become today, whatever was said before. One whose hour has passed
     counts as said, whatever the phone tells of it. Of two that were said, the one whose day is still to come stays.
     When the user asked for it (`BUD-003`), a limit whose pace is "runs out": at the first reminder time after it is seen,
     once per limit and period, and not at all when the pace is right again, or the limit is passed, before that time.
     The last day of use of an amount (`ENG-034`), 30 days and 7 days before, while something is left of it; and the day after
     it, or the day its question was put off to. The day a lunar year is complete (`ENG-032`), until it is kept. An account
     whose card must be used in the month (`ENG-039`), on the 20th and 5 days before the last day, until it is done; for a later month nothing counts yet.
     Once both have passed, the account alone says it. The accounts to check (`ENG-044`), once a month on its day, while one is left and the user did not put the month off.
  4. Reminders fire at the user's reminder time (default 09:00 local). Quiet hours are 22:00 to 08:00 unless
     changed. A reminder falling inside them moves to their end. When that time is moved to an hour that is gone, what
     was still to come today comes at once, or at the end of the quiet hours. A warning that they bring to the next
     day, of a pace or a shortfall, comes that day at the time chosen; a shortfall is not said when its day has passed by
     then: the first page says it.
     "Later" puts a date off to a day, once: its reminders before that day are not wanted any more, and one comes on that
     day, at the reminder time.
  5. Compare the wanted set with `ScheduledNotification`: a row still to come that is no longer wanted is deleted and
     taken back from the phone, what is new is added, the rest stays. What the phone holds is made equal to the rows, and
     never the other way round. What became of a reminder is kept for 400 days, so that none comes twice.
  6. Only the nearest 48 are handed to the system at once; the rest follow at the next recompute
     [VERIFY: VER-006].
  7. On app open, a row whose time has passed is `opened` when the user tapped it and `delivered` when it is still
     in the notification tray. Any other is marked `missed`, one that was seen in the tray before and is not there any
     more too: the system does not tell why, so this does not prove that the user never saw it. The "You may have
     missed" card lists the `missed` rows whose bill, trial or date is still open (a limit is not there: the first page
     says by itself which ones will not last), until it is settled, the user closes the card (`acknowledged_at`) or puts
     the date off to a later day than that of the reminder: the one of that day takes its place. A payment is one line
     there, however many of its reminders passed: "absent" once it was said, and that stays when the date is put off.
     A reminder that the phone still holds as waiting is given two hours after its time before it counts as passed.
     One that is tapped while the app is locked is `opened` once the lock is, when it is answered; each one is, when
     several were tapped.
  8. Amounts are left out of the notification text unless the user turned them on. When amounts are hidden in the app,
     a reminder that says one is taken back from the phone, also one that is already shown.
  9. On Android the scheduler uses exact alarms where the system allows them and tells the user when it does not
     [VERIFY: VER-006].
- **Test vectors:**
  1. A manual bill due on the 10th with a lead of 3 days → notifications on the 7th and the 10th at 09:00.
  2. Marking it paid on the 8th cancels the one on the 10th.
  3. Changing the time zone by +7 hours keeps both at 09:00 local.
  4. 70 wanted reminders → 48 scheduled; after 10 have fired and the app recomputes → the next 10 are scheduled.
  5. A row with a passed time, not in the tray and never opened → `missed`. Its bill is unpaid → listed in the card,
     also after a restart. The user closes the card → not listed again. Its bill is already marked paid → not
     listed.
- **Source:** research 03 §4.2, 06 R7

## 4. Foresight

### ENG-009 — Safe-to-spend per pocket
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Account`, `Occurrence`, `Series.is_income_guaranteed`, `PocketSetting.buffer_minor`
- **Inputs:** `ENG-001` pocket balance; upcoming and missed occurrences; the pocket's buffer; `today`.
- **Outputs:** for each pocket: the safe-to-spend amount, the amount per day, what is left for today, the end of
  the window, the last day that the amount per day lasts to, a state, and the lists of items added and subtracted.
- **Rules:**
  1. A window runs from `today` to the day before an occurrence of a **guaranteed** income series paid into an on-budget
     account of this pocket. There is one for the next income, when it is at most 90 days away, and one for each other
     income of the next 45 days. When the next one is among those 45 days, a last window holds them all, day 45 included. The
     figure is that of the window that leaves least, the soonest of those that leave as little: a small income hides no bill that comes
     after it. With no income within 90 days, a window is 30 days, and another holds day 45 when something is to be paid after those
     30 days; the figure is labelled "no income planned". An income of today that
     has not come yet makes a window of one day. One that is late is listed, and neither counted nor waited for. So is
     one whose amount is asked for and that the balance does not hold (`ENG-035`), from its own day on.
  2. `safe = balance + earned − committed − owed − buffer`. `earned` is the sum of the guaranteed incomes that come inside
     the window, before the income that ends it, each on a line of its own: the first window has none. One without
     a rate adds nothing, and the screen says so. `committed` is the sum of occurrences that take money out of the pocket (bills,
     subscriptions, transfers out, savings) due inside the window and not yet paid, and `owed` is the sum of the occurrences
     before today that are neither paid nor skipped. A transfer between two accounts of the pocket changes nothing; one that
     comes from elsewhere is listed and not added.
  3. An occurrence charged in another currency is counted at the account amount of its last paid occurrence, or,
     with none, at the reference conversion marked as an estimate. The last paid one counts when its price was the same.
     Without a rate either, it is not subtracted, and the screen says so.
  4. `per_day` is the smallest of `floor(what a window leaves ÷ its days)`, with at least 1 day, over all the windows of
     rule 1: the most that can go every day without any of them falling below zero. It is never below zero. Its window is the
     one of the figure or a later one; when it is later, the screen says until when it lasts, and lists what it adds and takes off.
  5. `left_today = per_day at the start of today − variable spending recorded today`. Variable spending is every
     outflow of an on-budget account that is neither matched to an occurrence nor a transfer.
  6. State: `short` when `safe` is negative, and what is `missing` is `-(safe + buffer)`, never below zero: the reserve is
     there to be used, so what only takes some of it is said so, and nothing is missing. `careful` when `per_day` is under half the user's typical daily
     variable spending (`ENG-016`), once that is known; otherwise `calm`. Never colour alone: state always has a
     word and an icon.
  7. A pocket is computed alone. A shortfall in one pocket is shown even when another pocket has plenty.
  8. The combined figure is the sum of pockets converted at the planning rate, labelled "combined, at" plus the
     rate basis. Money in a `local_only` account is never shown as available to another pocket. Covering a
     shortfall from another pocket is described only as "needs a conversion".
  9. Income not marked guaranteed is never added.
  10. An entry that the user dated after today is in no balance yet. It counts like a planned date of its day: money
      out is subtracted, money in is income the user counts on, and a repayment or a transfer from elsewhere is
      added to the horizon only. One that settles a date of a series is counted once.
      A transfer between two accounts of the pocket that has left and not arrived is like one from elsewhere. One that has yet
      to leave, and arrives on a later day, changes nothing here; the horizon misses it between the two days. One that arrived
      before it leaves is taken off: until then the balance holds it twice.
  11. A series paid from or into a closed account is not waited for.
  12. What varies is counted with care. An open date of a bill whose amount varies counts the most that it can be, when the
      user gave it (`SeriesTerms.careful_minor`). An income that is estimated in the balance (`ENG-035` rule 3) is added
      with the least that it can be, on a line of its own; it is not late, and the window runs to the next one. So is an
      income inside the window (`earned`). `ENG-010` counts the usual amount of all three.
- **Test vectors:**
  1. EUR pocket 1 240,00; rent 650,00 due in 4 days; phone 19,99 due in 9 days; buffer 100,00; salary in 12 days →
     window 12 days; safe 470,01 → 47001; per day 3916.
  2. Same day after spending 12,50 on lunch → left today 3916 − 1250 = 2666.
  3. TND pocket 80,000 with a 120,000 bill due tomorrow, EUR pocket as above → TND `short` by 40000 millimes;
     the EUR pocket is unchanged; the combined view shows the TND shortfall line.
  4. No income series, and nothing to pay between day 30 and day 45 → window 30 days, label "no income planned".
  5. A missed 35,00 bill from last week is still subtracted.
  6. EUR 600,00 recorded; a salary of today of usually 2 400,00 and at least 2 200,00 that is estimated; an electricity bill
     of usually 80,00 and at most 120,00 in 4 days; no reserve; the next salary in 30 days → safe 2 680,00 → 268000.
  7. EUR 1 000,00; no reserve; 20,00 to come in 2 days; rent 900,00 in 5 days; salary in 12 days → 12 days; safe 120,00 → 12000;
     per day 1000, as the salary is of 2 000,00. The window of 2 days would have said 1 000,00.
  8. The same without the salary → 46 days, day 45 included; safe 120,00 → 12000.
  9. EUR 500,00; no reserve; 100,00 to come in 2 days; a bill of 90,00 in 20 days; the salary in 30 days → 2 days; safe 500,00 →
     50000; per day 510,00 ÷ 30 → 1700, and not 250,00: that would leave 10,00 for the 28 days after.
  10. EUR 1 000,00; no reserve; no income; rent 900,00 in 31 days → 46 days, label "no income planned"; safe 100,00 → 10000; per day 217.
- **Source:** research 04 §2.5, 07 §5.3

### ENG-010 — Horizon and low point
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Occurrence`, `PocketSetting.buffer_minor`
- **Inputs:** `ENG-001` pocket balance; occurrences of the next 45 days; the variable-spending model from
  `ENG-016`; optional hypothetical entries (date, amount) for "what if".
- **Outputs:** for each pocket and each of the next 45 days: the expected balance and the low and high edge of its typical range; the low
  point (amount and date); a state; and, with hypothetical entries, the change they cause.
- **Rules:**
  1. `expected(d) = balance today + scheduled inflows up to d − scheduled outflows up to d − variable(d)`.
  2. Scheduled flows are unpaid occurrences. Guaranteed income is in the expected line. Other income is drawn as a
     separate dashed marker and is not in the line. A payment that is late counts today; an income that is late, or asked about and not in the balance, does not
     count, but one that is estimated in the balance (`ENG-035` rule 3) counts today. A transfer that comes from another pocket, or from money put aside, is in the line.
  3. `variable(d)` = typical weekly variable spending ÷ 7 × days from today to `d`. The low edge uses the high
     weekly figure and the high edge the low weekly figure from `ENG-016`.
  4. Until the model has enough data the horizon shows scheduled flows only, labelled "bills only, still learning
     your spending" with the progress: full weeks out of 4 and purchases out of 20, the two conditions of
     `ENG-016`.
  5. The low point is the day with the smallest expected balance. Ties take the earliest day.
  6. State: `shortfall expected` when the expected line goes below zero; `at risk` when only the low edge does, or
     the expected line goes below the buffer; otherwise `clear`.
  7. Hypothetical entries are added to the scheduled flows of a copy; nothing is saved. The result reports the new
     safe-to-spend, the new low point and how both moved. One that comes after the window leaves the safe-to-spend as
     it was, unless it makes a later window leave less (`ENG-009` rule 1), and the amount per day has a window of its own; the result
     says which of the two did not change. It can be of today or of any day that the horizon holds.
  8. The horizon is recomputed from the ledger at each reading, on any change and on a new day. It is stored nowhere.
  9. The band is called a "typical range" everywhere. It is never called a probability or a confidence level.
- **Test vectors:**
  1. Balance 1 240,00; rent 650,00 on day 4; salary 2 100,00 guaranteed on day 12; typical week 210,00 (30,00 a
     day) → expected on day 4 = 1 240 − 650 − 120 = 470,00; day 11 = 260,00 (low point, day 11); day 12 = 2 330,00.
  2. Same with a hypothetical −600,00 on day 2 → low point −340,00 on day 11; state `shortfall expected`.
  3. Fewer than 4 full weeks or 20 purchases → the line has no variable part and carries the "still learning" label.
  4. High weekly figure 280,00 → low edge on day 11 = 590 − 440 = 150,00.
- **Source:** research 04 §2.5, §3 item 7

### ENG-011 — Budget period and pace
- **Phase:** MVP-1
- **Basis:** line currency
- **Data:** `Budget`, `BudgetLine`, `TransactionSplit`
- **Inputs:** `Budget`, the `BudgetLine` in force, splits of the period, the same category's last three periods.
- **Outputs:** for each line: period bounds, spent, remaining, a pace state, the projected total and, when it
  applies, the date the line runs out.
- **Rules:**
  1. The line in force for a period is the row of its span with the latest `effective_from` not after the period's first
     day. A line of the period and one of the year for the same category are two lines, each with its own rows.
  2. `spent` = the sum of expense splits in the line's category (and its children when the line is on a group)
     whose transaction date is in the period, counted in the line's currency only: by the account amount when
     `count_basis = account_amount` and the account is in that currency, or by the original amount when
     `count_basis = original_amount` and the purchase was in that currency. Refunds reduce `spent`, and so does what was
     paid back, on the day of the purchase (`LED-011`): from an original amount it is taken in proportion. Occasional
     expenses are in it unless the user switched them off: how much that leaves out is said, in what was carried too. What
     left without a category is in the line of "uncategorised" and of its group. Nothing after today is in it.
  3. Transfers, and the conversion cost that `ENG-003` works out, are never in `spent`. A fee that was booked is an expense
     of its own category.
  4. `remaining = limit + carried − spent`. What a period leaves goes to the next one as the `rollover_policy` in force in
     that next one says, from the first period of the line on. A period without a limit leaves nothing.
  5. Daily rate: with at least 3 earlier complete periods of history, `rate = f × (spent ÷ days elapsed) + (1 − f) ×
     typical daily spend of earlier periods`, where `f` is the elapsed share of the period, today included. Typical is the
     median of the last three (`ENG-016` rule 1); one that began before the first entry of the ledger is not complete.
     With less history, `rate = spent ÷ days elapsed`. A rate below zero counts as zero.
  6. `projected = spent + rate × days left`. Run-out date = today + floor(remaining ÷ rate) when that falls
     before the period ends.
  7. State: `over` when `remaining` is below zero; `runs out` when a run-out date exists at least 3 days before
     the period ends; otherwise `on track`.
  8. No pace state other than `over` is reported before a quarter of the period has passed.
  9. A limit is crossed by the save that takes `remaining` from zero or more to below zero. What an expense will leave is
     rules 2 to 4 with it among the splits: one that is corrected takes the place of what it was, and counts once. The
     crossing is said once, right after the save (`BUD-009`). Coming back under the limit is silent. A push notification
     for pace exists only as an opt-in setting (`DCN-012`).
  10. A line in TND is never marked `over` because the exchange rate moved: nothing in rules 2 to 7 converts. Two
     estimates can enter, and the line then says "estimated": what an account paid for a price in another currency, until
     the bank gives the amount, and a repayment in another currency.
  11. A yearly line runs from 1 January to 31 December and follows rules 2 to 10 with these differences: nothing is
     carried; the typical daily spend of rule 5 is that of the last 12 complete months, from 3 on; it says nothing but
     `over` before 1 April; and `runs out` needs a date at least 30 days before the end of the year.
  12. The total over the limits of a period is one figure per currency, over the lines of the period only. For a group with a
     limit it is the larger of what the group is over and of the sum of what its categories are over, and what is left is
     what the group has left. Without a limit on the group, its categories are added.
  13. When a category goes into another (`LED-003`), the limits of the two become one per currency and span. Where one of them
     has none, the other holds. Where both have one, a period that is over takes the sum, for the spending of the two is in
     it; from the running period on, the user's answer holds for as long as both have one. What counts and what is
     carried is as the kept one says, and the page says so when the two differ. Nothing is carried into the running period
     when the figures behind it are no longer those of one limit: something was spent on one that had none then, or the two
     did not count or carry the same way. A category that goes into its own group changes nothing to the group, with a
     limit or without: the limit of the category ends.
  14. Another kind of period, or another first day (`BUD-002`), begins after today: on the last of the new first days that the
     running period reaches, up to the day after its end, or on the first one after that when it reaches none. The period it
     cuts ends the day before, with the limit it had. What was said of the period after that one holds from there on, and
     what was planned for later from the first new period not before it. Between months and weeks an amount is proposed in
     proportion, a month being a twelfth and a week 7 of the 365 days of a year, in whole units of the currency unless
     nothing would be left; the user confirms or corrects each. What the cut period leaves is carried as rule 4 says. Until
     it begins, a change can give its place to another or be taken back: the limits are then what they were before it, with
     what was planned for later, and one that began or changed since is told in proportion. Another amount given to a limit
     before that day is followed by its proportion from that day on.
  15. From payday to payday, a period begins on each day the chosen income is due, by what was agreed of it, and not by the day
     it was paid. Each agreement holds from its day on: the periods of before do not move. Until the first date of a new
     one, the days of the former go on as long as a whole period of theirs fits. An income of each quarter or year, or one that comes
     once, gives the day of the month. One that ended or was deleted goes on giving its days. When the income changes, a period
     that is over stays, and the one that runs keeps its first day; put off again before it came, a payday gives back the
     days of before that are whole by then. A change of kind that is still to come moves
     with its payday, and its limits with it: it begins where it would if it were chosen that day. In proportion, a period
     of weeks is their days of the 365 of a year, any other a twelfth. When the user changes how often the income comes, the limits keep their amounts, and the form says so.
- **Test vectors:**
  1. Limit 400,00, 30-day period, day 10, spent 200,00, no history → rate 20,00 a day; projected 600,00; runs out
     in 10 days (day 20); state `runs out`.
  2. Same on day 5 with spent 100,00 → no state (under a quarter of the period).
  3. Limit 300,000 TND; a 100,000 TND purchase on a EUR card with `count_basis = account_amount` is **not**
     counted in this TND line; with `original_amount` it counts 100000.
  4. A 20,00 refund in the category lowers `spent` by 2000.
  5. Day 15 of 30, spent 150,00 of 400,00, earlier periods typical 10,00 a day → rate 10,00; projected 300,00;
     `on track`.
  6. Yearly limit 1 200,00; 700,00 spent on 1 May, day 121 of 365, no earlier month → rate 5,79 a day; projected
     2 111,57; runs out in 86 days; state `runs out`. The monthly line of the same category is not touched.
  7. A purchase of 50,00 in March, 35,00 of it paid back in April → March counts 15,00, April nothing.
  8. Limit 100,00, 90,00 spent. A new expense of 10,00 leaves 0,00 and crosses nothing; one of 10,01 crosses, 0,01 over; a
     second one of 5,00 crosses nothing, 5,01 over. The one of 10,01 corrected to 12,00 leaves the limit 7,00 over, and
     crosses nothing.
  9. A group over by 50,00 holds a category over by 30,00 and one with 20,00 left → 50,00 over, nothing left. The same group
     with 40,00 left → 30,00 over, 40,00 left.
  10. Limits of 300,00 and 30,00 from 1 November, joined in December with the first kept → 330,00 in November, 300,00 from
     December on.
  11. 400,00 a month from the 1st, changed on 8 December 2026 for weeks from Monday → the first week begins on 28 December
     with 92,00; December ends on the 27th with 400,00.
- **Source:** research 04 §2.3, 07 §5.2

## 5. Shared machinery

### ENG-013 — Rate fetch and cache
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `FxRate`
- **Inputs:** the currencies in use; the pinned provider per pair; the dates of transactions lacking a rate.
- **Outputs:** `FxRate` rows.
- **Rules:**
  1. Conversions read `FxRate` only. The network fills the table and is never consulted while converting.
  2. One fetch per provider per day, after its publication time, when the device is online. A failed fetch is
     retried at the next app start, not in a loop. The Tunisian bank's table can come out in the evening or the day
     after: while the newest one held is older than the last working day, it is asked for again at each start, at most
     once in three hours. A holiday looks the same, and costs a few questions.
  3. Each row keeps the source's own table date as `published_date`. A request for a day with no publication
     stores the previous table under the requested `rate_date` with `is_carried_forward = 1`. A table is one:
     when it comes again with another figure, every day it was carried to takes that figure in the same write.
  4. An adapter that reads a source's own table stores the figure and its unit as printed, and `rate` is the
     figure divided by the unit. An adapter whose service already gives the rate per one unit stores it unchanged
     and leaves `published_value` and `published_unit` null; it is never divided a second time
     [VERIFY: VER-005]. The rate is read from the response text as a decimal, never through a float.
  5. Dates of imported transactions with no rate are back-filled in one range request per provider and currency.
     A range answer leaves out the days with no publication, so the request starts 10 days earlier than the first
     date needed and the engine carries the previous rate forward itself. Later questions start 7 days before the
     last table held, and 31 days before for a blend: the service works a blend out again for a month.
     Rates are asked for as one unit of the foreign currency in TND, or one euro in the other currency: the
     opposite direction comes back as a rounded inverse, which `ENG-002` rule 2 forbids.
  6. With no network on first use the user may type a rate, or amounts stay `unconverted`. The form proposes the day of
     the oldest purchase that waits for a rate of the same two currencies, and says so: a rate never serves a day
     before its own (`ENG-002` rule 4). A typed rate that is more than half as high again as the one a bank gave for that day,
     or as much lower, is said to be far from it, with the known one. It is taken all the same.
  7. Each provider is an adapter behind one interface; a provider can be replaced without touching `ENG-002`.
  8. The rates screen names the sources. Rates are fetched by the device for the user's own budgeting and are
     never uploaded or shared.
  9. When a rate arrives for a date that had `unconverted` amounts, their display values refresh by themselves. So does
     every estimate that rested on a rate that is corrected, published again, or replaced by the table of its day,
     however late that table comes. It is one write with the rate: the app can be stopped between two.
- **Test vectors:**
  1. A provider response of "1000 JPY = 18,9938" → `published_value` 18.9938, `published_unit` 1000, `rate`
     0.0189938. A test that removes the division must fail. The division is a pure function kept in step 1, so
     that an adapter reading a printed table can be added without new rules.
  2. A request for a Saturday answered with Thursday's table → `published_date` Thursday,
     `is_carried_forward` = 1.
  3. Offline for 5 days → conversions use the last stored rate and show "rate of" its date.
  4. A pair with no provider → no row; amounts stay `unconverted`.
  5. A service response of 0.0190967 TND for one JPY → `rate` 0.0190967, `published_value` and `published_unit`
     null. A test that divides it by 1000 must fail.
  6. A range answer holding Friday the 18th and nothing after it, asked for Sunday the 20th → `published_date` the
     18th, `rate_date` the 20th, `is_carried_forward` = 1.
  7. Wednesday 19:00 UTC, the newest dinar table held is Tuesday's, asked for at 17:00 → not asked again. At 20:00 →
     asked again. Once Wednesday's is held → not before Thursday's is due. A euro table held in the same way → not
     asked again on Wednesday.
- **Source:** research 07 §2, §4

### ENG-014 — Integrity check
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `Transaction`, `TransactionSplit`, `Conversion`, `Account`
- **Inputs:** the whole database.
- **Outputs:** a list of breaches of the invariants in [02-data-model.md](02-data-model.md) §1.3, each with the
  rows involved.
- **Rules:**
  1. Runs once a day in the background and on demand from Settings.
  2. Checks invariants 1 to 3, 6 and 7. The rows cannot show the two others: a currency that changed on an account
     (4) is seen as a breach of 2, and an amount that was settled and computed again (5) leaves no trace; tests hold it.
     An estimate without a rate is a breach of 6. A conversion whose two entries are deleted is none.
  3. A breach is never repaired silently. It is shown in Settings under "Data health" with the affected
     transaction. The day of the last check and the number of breaches are kept in `Setting`; the system's log gets
     nothing. The line goes once the ledger is whole again.
  4. A backup is refused while a breach of invariant 1, 2 or 3 is open, with the reason shown, so a damaged ledger
     is not what gets restored later.
  5. A broken row hides nothing else. A leg that lost the other one is shown as an entry and can be saved as one or
     deleted; an amount in another currency than its account counts for nothing, and the balance says it is not
     complete. Each breach names an entry that can be opened, and is gone once its entries are deleted; or, for 7, an
     account.
- **Test vectors:**
  1. A transaction of −30,00 with splits −20,00 and −9,00 → breach of invariant 1.
  2. A transfer leg whose peer is soft-deleted → breach of invariant 3.
  3. A clean database → empty list.
- **Source:** research 06 §5 (data-loss risk)

### ENG-016 — Typical values
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Transaction`, `TransactionSplit`, `Member.week_start`
- **Inputs:** variable spending of the trailing weeks or periods; a category's amounts; a payee's amounts.
- **Outputs:** a typical value, a low and a high value, a spread, and whether there is enough data.
- **Rules:**
  1. "Typical" is always the **median**, never the mean: one large purchase must not move it.
  2. Spread is the median absolute deviation (MAD). A value is "unusual" when it is more than 3.5 scaled
     deviations from the median: `|x − median| × 0.6745 ÷ MAD > 3.5`. When the MAD is zero, a value is unusual
     only if it differs from the median by more than 50 %. The median and the MAD come from the earlier
     values, not from the value being tested.
  3. Weekly variable spending of a pocket: the last 8 complete weeks. Typical = median; low = the 2nd smallest;
     high = the 2nd largest. With 4 to 7 weeks: typical = median, low = smallest, high = largest. Weeks count from the
     first entry of the ledger, those without a purchase too. A week in which more came back than was spent is zero.
     A week is none of them when more than half of what was bought in it, in the currency of the pocket or in all of them, whatever the account, is in an event
     that is out of what is usual (`LED-021`), while the switch of rule 8 is on: an earlier one takes its place, up to 26 weeks
     back. A fee or a bill is no purchase here. So a trip paid in dinars is no week in which little was spent in euros.
     An event that is paid from afar, and is most of what is bought for months, leaves too few weeks: then there is no figure.
  4. Enough data: at least 4 complete weeks **and** at least 20 variable transactions for a pocket's weekly
     figure; at least 3 complete periods for a category; at least 6 earlier occurrences for a payee.
  5. Every output carries the count it was computed from, so the interface can say "based on 8 weeks".
  6. Without enough data the engine returns "not enough data" and the count so far. It never returns a guess.
  7. Weeks follow the user's `week_start`. The current, incomplete week is never used.
  8. An occasional expense is in none of these values while the switch "out of usual spending" is on (`LED-013`). What
     was paid back is taken off the purchase it repays. Beside what is usual at a payee, the sum of those left out between
     the payments it rests on is said.
  9. For a payee, at most the last 50 earlier payments count: what was usual years ago says little of a price today.
- **Test vectors:**
  1. Weekly totals 180, 195, 200, 205, 210, 215, 240, 620 → typical 207,50; low 195; high 240. The 620 week does
     not move the typical value.
  2. Earlier amounts 12, 13, 12, 14, 13, 13 for one payee, then 58 → median 13, MAD 0,5 → 58 is unusual.
  3. Three complete weeks → "not enough data, 3 of 4 weeks".
  4. Earlier amounts 10, 10, 10, 10, 10, 10, then 12 → MAD 0; 12 differs by 20 % → not unusual; 16 would be.
  5. Ten weeks of 200,00 each, all that was bought in the last three of them in an event out of what is usual → typical 200,00, based on 7 weeks.
  6. Ten weeks of 200,00 € in three purchases each, but for the last three, with 21 purchases in dinars in such an event and none in euros → typical
     200,00 €, low 200,00 €, based on 7 weeks. In no event, the last three are weeks without a purchase → "not enough data", 15 of 20 purchases.
- **Source:** research 08 §B.2 and §B.5. The floors are defaults, listed in [07-delivery.md](07-delivery.md)

### ENG-017 — Fact registry
- **Phase:** MVP-1
- **Basis:** none
- **Data:** none (the results of the other engines are the facts)
- **Inputs:** the result of any engine.
- **Outputs:** **facts**: the result as its engine gives it, with its type: the value with its unit and currency, the
  period, and a drill-down that returns the exact rows behind it. There is no list of keys beside it (ruled 2026-12-31).
- **Rules:**
  1. Every figure shown in an insight, a suggestion, an answer or a notification is the result of an engine.
     Text is assembled from facts; no sentence contains a number typed in or produced by a language model.
  2. A fact's drill-down asks the ledger again each time it changes (table, filters, period). It is not a kept list
     of identifiers, so it stays right when data changes.
  3. A fact knows its currency. Facts of different pockets are never added.
  4. A fact computed from too little data does not exist: the engine returned "not enough data", and whatever
     wanted the fact shows its cold-start state.
  5. Text templates name the facts they use. A template that refers to a fact that is missing is not shown.
  6. No model takes part in building text, in any planned phase (`DCN-021`). Templates are the only source of
     wording.
- **Test vectors:**
  1. The template "Groceries: {spent} of {limit}, runs out on {run_out}" with no `run_out` fact → not shown.
  2. A template holding a digit outside a placeholder, such as "You spent 40 % more" → refused at build time
     (`GRD-001`).
  3. Opening the drill-down of "spent on groceries this month" after adding a grocery transaction lists it.
- **Source:** decision DCN-006

## 6. Coach

### ENG-018 — Suggestion lifecycle
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Suggestion`, `Setting`, `Transaction.is_history`
- **Inputs:** candidates produced by the suggestion items of [04-intelligence.md](04-intelligence.md) (type,
  target, facts, estimated impact, urgency date); the suggestions that were shown; the types that are off; `today`.
- **Outputs:** the ordered list of suggestions to show, and their state changes.
- **Rules:**
  1. A candidate exists only when every fact its text needs exists in `ENG-017` and its minimum data holds.
  2. The dedupe key is the type plus the target. A candidate whose key matches an open suggestion (`candidate`,
     `shown` or `snoozed`) updates that row. A key the user dismissed stays quiet for 90 days, unless its
     estimated impact has since changed by at least 20 %.
  3. Order: suggestions with an urgency date within 7 days come first, nearest date first. The others are ordered
     by estimated yearly impact inside their own pocket, and the pockets are interleaved one by one. Impacts in
     different currencies are never compared by amount.
  4. Weekly cap: at most 3 suggestions without an urgency date move from `candidate` to `shown` per week (the
     user's `week_start`). Suggestions with an urgency date within 7 days are not counted, with at most one per
     target.
  5. A type that is switched off produces nothing. A type dismissed 3 times in a row is muted for 90 days; the
     app says so once and offers to undo it.
  6. States: `candidate` → `shown` → `accepted`, `dismissed`, `snoozed` or `expired`. Accepting runs exactly the
     one action of rule 8 and can be undone for 10 seconds. A candidate that was never shown is not stored.
  7. A suggestion whose condition no longer holds becomes `expired` silently. Those of a type that is switched off or
     muted wait as they are.
  8. The closed list of actions: `end_series`, `plan_cancel`, `accept_price`, `skip_occurrence`, `create_series`,
     `mark_duplicate`, `mark_reimbursed`, `set_budget_line`, `assign_goal`, `open_target`. No action moves money, sends a message or contacts anyone. Every action is a change inside the app's own
     data, or opens the cancel link the user saved for that payee.
  9. A suggestion that is shown can always say why: its facts are read from the ledger again, and each opens the
     rows it rests on.
  10. A candidate whose subject is a transaction with `is_history = 1` is dropped before rule 2. History still
      counts in every fact a candidate reads (`GRD-016`).
- **Test vectors:**
  1. Five candidates with no urgency date in one week → 3 shown, 2 remain candidates for the next week.
  2. A trial ending in 2 days plus the same five → 4 shown.
  3. "Price rose" dismissed on a series; the same price next month → nothing; the price rises again by 25 % → a
     new suggestion.
  4. One type dismissed three times in a row → muted for 90 days; no candidate of that type is shown.
  5. A shown cancel-by suggestion whose series the user then ends by hand → `expired`.
  6. Two EUR candidates (120,00 and 40,00 a year) and one TND candidate (90,000 a year) → EUR 120, TND 90, EUR 40.
  7. A charge that appears twice among rows imported today and dated last year → no candidate. The same pair
     dated yesterday → a candidate.
- **Source:** research 04 §2.12, 08 §2

### ENG-019 — Proof verification
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Suggestion`, `Series`, `SeriesTerms`, `Occurrence`, `Transaction`
- **Inputs:** the ended series and the lower prices; the accepted suggestions; the payments since; `today`.
- **Outputs:** each entry's state and its realised amount to date; per currency, the verified total and,
  separately, the list of observed changes.
- **Rules:**
  1. There is a proof when a series is ended, by a suggestion or by hand (`series_ended`, baseline = the
     price of the series); when the price of a series goes down (`price_reduced`, baseline = old price minus
     new price); or when a charge marked as a duplicate is refunded (`refund_received`, once).
  2. `series_ended` stays `pending` until `check_after_on`: the first due date the series would have had after it
     ended, plus 10 days. If no transaction matching the series (payee and amount tests of `ENG-008` rule 4, on
     any account) appeared by then, it becomes `verified`. If one appeared, it becomes `not_confirmed`. A due date of the
     trial, or one the user had skipped, would have cost nothing: it is none of these dates. They follow the terms that
     were agreed for later, each with its price; one in another currency than the first is left out of the sum. A charge at
     the price of before, or at one agreed for later, is one more. One that no fixed price explains is one more only when
     the date nearest to it had a price that varies or an unknown one. What settles another series that began before the day this
     one ended is no charge of this one; a series made since with the same payee is.
  3. Restart check: a verified entry is checked again at every recompute for 12 months. A matching charge from the
     same payee, including under a new alias of that payee, makes it `reversed` from that charge's date. The user
     is told once, and not when all that was charged was written down late (`GRD-016`): it counts, and it is no news.
  4. Realised amount of `series_ended` = the prices of the due dates of the series' own rule between
     `started_on` and the earliest of today, `reversed_on` and `started_on` plus 12 months. Counting stops after
     12 months: a saving is not counted for ever.
  5. `price_reduced` is verified by the next paid occurrence at the lower price. Realised = the difference × the
     paid occurrences since, for at most 12 months.
  6. `refund_received` is verified when a credit from the same payee for the same absolute amount is matched.
     Realised = that amount, once.
  7. A category that costs less than before is never proof. It is reported as an "observed change", never as a
     saving, and is never added to a verified total.
  8. For a series with a variable amount, the baseline is the median of its last 6 paid occurrences (`ENG-016`)
     and is labelled "about".
  9. Totals are per currency and are never added across currencies.
  10. The estimate made when the user acted and the realised amount are shown side by side. The realised amount
      is the one counted.
  11. Money the user gets back as a reimbursement is their own money returning. It is never a saving.
- **Test vectors:**
  1. A monthly 13,49 subscription ended on 10 March, next due 5 April; no charge by 15 April → `verified`. On
     20 June realised = 3 × 1349 = 4047 (due dates of April, May and June).
  2. The same, but a 13,49 charge from that payee on 6 April → `not_confirmed`; realised 0.
  3. Verified, then the payee charges again on 5 August → `reversed` on 5 August; realised stays at 4 × 1349 = 5396.
  4. A price lowered from 15,99 to 12,99 with two paid occurrences since → realised 600.
  5. Groceries cost 80,00 less than last month → no proof entry; listed as an observed change.
  6. A EUR entry worth 4047 and a TND entry worth 30000 → two totals.
- **Source:** research 08 §2 (attribution, restart, double counting)

## 7. Step 2 engines

### ENG-020 — Recurring-charge detection
- **Phase:** MVP-2
- **Basis:** charge currency
- **Data:** `Transaction`, `Payee`, `Series`, `Occurrence.matched_transaction_id`
- **Inputs:** transactions of the last 14 months that are neither transfers nor already matched to an
  occurrence, grouped by payee and by currency (the original currency when the transaction carries one).
- **Outputs:** proposed series with a period, an expected amount, whether the amount is variable, and a
  confidence.
- **Rules:**
  1. A group needs at least 3 transactions, or exactly 2 that are 360 to 370 days apart.
  2. Take the gaps in days between consecutive transactions. The period is accepted when the median gap falls in
     one window: weekly 6 to 8, fortnightly 13 to 15, monthly 28 to 32, quarterly 89 to 93, yearly 360 to 370;
     and no gap differs from the median by more than 4 days (2 for weekly).
  3. Amount: fixed when every amount is within 2 % of the median; variable when every amount is within 35 %;
     otherwise the group is not recurring. A relative test is used because identical amounts make the MAD zero.
  4. Confidence: 6000 for 3 transactions, 7500 for 4, 9000 for 5 or more; minus 1500 when the amount is variable.
     Two yearly transactions give 5000 and the wording "possibly yearly".
  5. A proposal is never turned into a series silently. The user accepts, edits or declines it. A declined
     proposal for a payee and period is not made again.
  6. Positive amounts are detected the same way and proposed as income. `is_income_guaranteed` is left off for
     the user to set.
  7. On acceptance the series is created with `origin = detected`, its past transactions are matched to
     occurrences, and the baseline is the latest amount.
  8. Detection runs after each import and once a week, never on every keystroke.
- **Test vectors:**
  1. Charges of 13,49 on 5 January, 5 February and 6 March from one payee → monthly, fixed, confidence 6000.
  2. Charges of 62,10, 71,40, 58,90 and 80,20 at 30-day gaps → monthly, variable, confidence 6000.
  3. Charges 31, 45 and 12 days apart → not recurring.
  4. 89,00 on 2 November 2025 and 89,00 on 3 November 2026 → "possibly yearly", confidence 5000.
  5. Three identical amounts 30 days apart already matched to a series → no proposal.
- **Source:** research 08 §B.1; windows and tolerances are defaults [VERIFY: VER-009]

### ENG-021 — Budget proposal
- **Phase:** MVP-2
- **Basis:** line currency
- **Data:** `BudgetLine`, `TransactionSplit`, `Category.nature`
- **Inputs:** spending per category and currency in the last 6 complete periods; the lines in force.
- **Outputs:** proposed limits for categories without a line, and proposed changes for lines that never fit.
- **Rules:**
  1. A proposal needs at least 3 complete periods with spending in that category and currency.
  2. Proposed limit = the median of those periods, rounded up to the next 5 major units (to the next 10 above
     200 major units).
  3. An existing line gets a proposal only when it was exceeded in at least 3 of the last 4 periods, or stayed
     under 70 % of its limit in at least 3 of the last 4.
  4. The text says what is typical ("typically 320 a month, limit 250"). It never says what the user should spend.
  5. Accepting writes a new `BudgetLine` row with `origin = proposed`, effective from the next period. The
     current period is never changed.
  6. At most one proposal per line every 3 periods. A declined proposal is not repeated for 3 periods.
  7. A proposal never converts: a TND line is proposed from TND spending only.
- **Test vectors:**
  1. Groceries 310, 322, 298, 341 over four months, no line → proposal 320 (median 316, rounded up to 320).
  2. Restaurants limit 100; spent 130, 145, 95, 150 → exceeded 3 of 4 → proposal 140 (median 137,50 → 140).
  3. Transport limit 120; spent 70, 75, 110, 60 → under 70 % in 3 of 4 → proposal 75 (median 72,50 → 75).
  4. A category with 2 complete periods → no proposal.
- **Source:** research 08 §2, §B.5; floors and rounding are defaults [VERIFY: VER-009]

### ENG-022 — Question patterns and query plans
- **Phase:** MVP-2
- **Basis:** none
- **Data:** `AskHistory`, `Category`, `Payee`, `Tag`, `Account`
- **Inputs:** a question typed in French or English; the user's own category, payee, tag and account names.
- **Outputs:** a **query plan**, or "no pattern"; then the answer assembled from facts.
- **Rules:**
  1. A plan is a small structure with a closed vocabulary: a metric (`sum`, `count`, `median`, `largest`, `last`,
     `remaining`, `due`, `conversion_cost`), a subject (`category`, `payee`, `tag`, `account`, `budget_line`,
     `series`, `pocket`) with its identifier, a period, an optional comparison period, an optional grouping and
     a currency. Nothing outside this vocabulary can be expressed, so nothing outside it can be run.
  2. Parsing is done on the device: lower-case, remove accents, find a period phrase ("ce mois", "last month",
     "en mars", "2026", "les 7 derniers jours"), find the subject by the longest match among the user's own
     names and the built-in synonyms of seeded categories, then pick the pattern whose keywords match.
  3. With no period, the current budget period is used and the answer says so.
  4. When two subjects match equally, the app asks which one, offering at most 3. It never picks silently.
  5. The plan is checked against the vocabulary and run through the fact registry with fixed, parameterised
     queries. No text from the question reaches the database.
  6. The answer shows the plan in plain words as editable chips ("Sum · Groceries · last month · EUR") above the
     figure, and the figure opens its transactions.
  7. An answer is per currency. When the subject has spending in two currencies the answer has two lines; a
     combined line appears only on request and carries its rate basis.
  8. A question that fits no pattern gets "I cannot answer that yet" with example questions. It never gets a
     guess.
  9. The plan vocabulary is closed and versioned. Recognising a question and running a plan are two separate
     steps, so another way of recognising questions would have to produce the same plans.
- **Test vectors:**
  1. "combien j'ai dépensé en courses le mois dernier" → sum, category Courses, last month.
  2. "how much did I spend at Carrefour in March" → sum, payee Carrefour, March of the current year.
  3. "restaurants ce mois vs le mois dernier" → sum, category Restaurants, this period, compared with the last.
  4. "what is due before the 15th" → due, pocket, from today to the 15th.
  5. "should I buy bitcoin" → no pattern.
  6. A category and a payee both named "Free" → the app asks which.
  7. Groceries bought in EUR and in TND last month → two lines, no sum.
- **Source:** research 08 §D

### ENG-023 — Own price index
- **Phase:** MVP-2
- **Basis:** charge currency
- **Data:** `Series`, `SeriesTerms`, `Transaction`
- **Inputs:** paid occurrences of active series whose amount is not variable.
- **Outputs:** per charge currency: the change in the cost of the same basket of recurring charges over 12
  months, in basis points, with each series' contribution.
- **Rules:**
  1. The basket is every series with a paid occurrence in the last 35 days and another one 11 to 13 months
     earlier, in the same charge currency.
  2. Change = (sum of the recent amounts − sum of the earlier amounts) ÷ sum of the earlier amounts.
  3. At least 3 series are needed. With fewer, the result is "not enough recurring charges yet".
  4. When no series is 11 months old, a 6-month window is used and labelled "over 6 months".
  5. Series with a variable amount are left out and listed as left out.
  6. The figure is described as "what your own recurring charges did". It is not compared with any official
     inflation figure.
  7. One currency per figure. A subscription billed in USD is measured in USD.
- **Test vectors:**
  1. Three series at 13,49, 19,99 and 9,99 a year ago, now 15,99, 19,99 and 10,99 → 4347 before, 4697 now →
     +805 basis points; the first series contributes 250 of the 350 increase.
  2. Two eligible series → "not enough recurring charges yet".
  3. Series only 7 months old → the 6-month figure, labelled.
- **Source:** research 08 §4

### ENG-024 — Goal projection
- **Phase:** MVP-2
- **Basis:** pocket
- **Data:** `Goal`, `Series`, `Occurrence`
- **Inputs:** a goal; the paid and upcoming occurrences of the transfer that feeds it; `today`.
- **Outputs:** saved so far, remaining, the projected date, the amount per period needed for the target date,
  and a state.
- **Rules:**
  1. Saved = `starting_minor` + the paid occurrences of the linked series.
  2. Projected date = the due date of the upcoming occurrence at which the running total reaches the target.
     With no linked series the goal shows "no plan yet".
  3. Needed per period for a target date = remaining ÷ periods left, rounded up.
  4. State: `reached`; `on track` when the projected date is on or before the target date, or when there is no
     target date; otherwise `behind`.
  5. The transfer that feeds a goal is already subtracted from safe-to-spend by `ENG-009`. A goal subtracts nothing more.
  6. Skipping a saving occurrence moves the projected date and says by how much.
- **Test vectors:**
  1. Target 1 200,00, starting 200,00, 100,00 a month, 4 paid → saved 600,00, remaining 600,00, reached at the
     6th upcoming occurrence.
  2. The same with a target date 4 months away → `behind`; needed 150,00 a month.
  3. A goal with no series → "no plan yet".
- **Source:** research 04 §2.6

## 8. Capture intelligence and migration

These four engines carry the three capture features of [00-product.md](00-product.md) §4 and the export. None of
them uses a model, a network request or a paid service.

### ENG-025 — Receipt reading
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Receipt`, `ReceiptLine`, `Attachment`
- **Inputs:** the lines of text a reader returned for one photo, from top to bottom; the chosen account and its
  currency; the payee aliases; `today`. The reader itself, which turns a photo into lines, is a replaceable part
  outside this engine [VERIFY: VER-010].
- **Outputs:** a draft `Receipt`: shop, date, total, currency, VAT lines and stamp duty; the ways it was paid; the
  lines that could be read; the count of lines that could not.
- **Rules:**
  1. The engine works on text lines only and never sees the image, so every rule below is tested from text.
     Before reading, the photo is turned upright, cropped to the paper, turned to grey, its lines of print made level,
     and sharpened. A paper that is bent has lines that slope, each its own way, and prices that stand higher or lower
     than their names: a reader then takes them for other lines. [Verified: 7 real receipts, each in 9 ways, tilted,
     dark, blurred or small, 2027-01-01: the right total on 63 of 63 in place of 59, the right day on 47 in place of
     21, and no wrong one.]
  2. Each line is cleaned: runs of spaces become one. The usual reading mistakes inside an amount are repaired,
     the letter O read for a zero, the letters l or I or a bar read for a one, a space inside the decimals, only
     when at least one digit was read and the result is a well-formed amount. A line ends with an amount also when
     up to three marks of one or two letters follow it, the tax or meal-card letters of a supermarket (`1,40 A T`). On a receipt that prints `€`, an amount
     at the end of a line with a third decimal 8 has two: a small `€` is read as an 8. A dash that stands apart from
     its amount only separates (`CAFE - 2,50`), but for a discount. A long dash against a figure is a minus. A number of more than 11 figures is no amount, and
     a line is read up to its 200th sign.
  3. Currency: a code or symbol printed on the receipt (`EUR`, `€`, `TND`, `DT`, `د.ت`) decides. With none, the
     account's currency is used, and with two of them too. An amount has exactly the decimals of that currency; one
     after a total word that has others is parsed by `ENG-004`. So on a dinar receipt
     `12,500` is twelve dinars and five hundred millimes.
  4. Total: a line may be the total when its label starts with a total word (`TOTAL TTC`, `TOTAL A PAYER`,
     `NET A PAYER`, `MONTANT TTC`, `PRIX TTC`, `RESTE A PAYER`, `SOMME DUE`, `SOLDE A PAYER`, `GRAND TOTAL`, `PRIX TOTAL`,
     `SOMME A PAYER`, `NET TTC`, `TOTAL`, `A PAYER`, `MONTANT`, `TTC`, and the same with
     `REGLER`), a number of articles before it or after it left out (`2 TOTAL`, `TOTAL (2 ARTICLES)`). It never is when the label holds `SOUS`, `HT`, `TVA`, `NET` without `PAYER`, `REMISE`,
     `RENDU`, `MONNAIE`, `ESPECES`, `CARTE`, `CB`, `CHEQUE`, `POINTS`, `ELIGIBLE`, `TR`, `PROMOTION`, `RECU`,
     `ENERGIES` or another word of the same kinds. The word lists are data. `H.T.`, `HTVA` and
     `HORS TAXES` are `HT`, `TOT.` and `T O T A L` are `TOTAL`, one letter of a word of
     five or more may be misread, and so may the first one or two of `TOTAL`. One letter at the edge of the paper is no part of it
     (`y, Total`), but for an S, which is that of a subtotal. An amount alone in the line under the
     word belongs to it. A line under a payment is the slip of a card, or what was left to pay, and never the total;
     and a total is never smaller than a slip. Three things prove a total:
     - *the things bought*: the item lines above it add up to it, with the stamp duty;
     - *what was paid*: the payments under it add up to it, all of them, or those before the slips when each slip
       tells one of them again;
     - *the taxes*: the rows of their table do, or the price without tax with the taxes added, and the stamp duty.
     Among several, one that was paid wins, then the one that most things prove; then the first of those paid, the
     last of the others. With none proven, one value alone is the total, and two different ones leave the field
     empty. When no line that may be the total is proven, and the things bought and one of the other two agree on
     another amount, that amount is given: a figure of the total was misread. The lowest line does not simply win:
     under its total a supermarket prints the total of the discounts and the slip of the bank [Verified: first real
     receipts, 2026-12-31]. A total without decimals, where other prices have them, was not read.
     A hypermarket prints its discounts under its total, and then what is left: when `RESTE A PAYER` or `NET A PAYER` is
     to the smallest unit the total without those discounts, it is the price, and the total above it a sub-total. A
     voucher (`BON D'ACHAT`) is no discount: it paid a part.
  5. With no total line, or none whose amount was read: if an amount on the receipt that is no item line equals the
     item lines plus the stamp duty, it is the total. Otherwise there is no total and the field stays empty.
  6. Confidence of the total: 9500 when it is proven and all that was read around it is accounted for; 7000 when it is
     the only value, nothing proves it, and the same holds; 6000 in every other case where there is one, from rule 5 too.
     A list of bad words is never complete, so what is not understood takes the certainty away. All of these must hold:
     - *each other total* is the same amount, or the same without the stamp duty; above it, one that the item lines
       between the two explain; under it, one of the payments, or what was left after each of them;
     - *each amount taken away above it*, printed with its minus or as a discount without one, is a discount: its label
       holds a discount or a reward word, or a rate and nothing but names of things bought; and no word of a payment
       (`ACOMPTE`, `DEPOT`, `AVANCE`, `CADEAU`, `TICKET`), whatever stands beside it. A line that takes back the price of
       one above it (`ANNULATION PAIN -1,20`) is one too. `SWILE -8,00`
       is a part that was paid in another way, so what is left is not what was spent; so is a sub-total that is more
       than the total, when the item lines do not explain it;
     - *no other payment* stands above it, read or not: then the line of the total itself was not read;
     - *each amount under it*, wherever it stands in its line and `50 €` too, is told again (the total, a discount, a
       payment), a tax, the price without tax, a part of it (`DONT ...`), a row of three amounts of which
       two make the third, the version of the program of the till (a number with a point and no currency, right after `version` or the colon that follows it, and no word for a tip in that line), what a meal card may pay, an equal share for each person with no other word beside it, or the capital of the company: a tip is none of these. Points, rewards and good news count only when
       what was paid makes the total: `CAGNOTTE 15,00` alone does not say whether it was won or used. So does the part
       that meal vouchers paid, told again (`TOT. PAIEMENTS PAR TR`);
     - *the payments* are ways of the user: their labels hold only known words, ways to pay and names of banks
       (`CHEQUE ASSURANCE` is none), and no line holds the name of an insurance (`CPAM`, `MUTUELLE`, `AMO`);
     - all that was paid could be read and is that sum, no thing bought makes more than one payment that is its only
       proof, and the taxes make no other price;
     - it is not what was left to pay (`RESTE A PAYER`), but for the price after discounts of rule 4, and not below zero; no money was given back (`REMB…` down to the
       first payment or beside an amount, but for `NON REMBOURSE` and a rule of the shop that counts `JOURS`; `ANNUL…`,
       `RETOUR ARTICLE`, `JEAN RENDU`, `NOTE DE CREDIT`,
       `TRANSACTION CREDIT`, `AVOIR`, or `RETOUR` in a title), no payment was refused, and the title is not that of
       another paper (`DEVIS`, `PRO FORMA`, `BON DE COMMANDE`, `ESTIMATION`, `RACHAT`, `RETRAIT`). A figure
       read in place of a letter hides none of these words (`AC0MPTE`);
     - no currency is printed that no account has. A small `€` is often read as `£`: that counts only when no `€` is there.
     0 when there is none. Below 6000 the field is shown empty; at 6000 and 7000 it is filled and marked to be looked at.
  7. A payment line (`ESPECES 20,00`, `RENDU 5,50`, `CB 15,40`, `TITRES RESTAURANT 5,90`) is never the total and
     never an item line, nor is any line under it. Each one under the first total line, or anywhere without one, is given with its label and
     its amount, what was given back below zero: one purchase may be paid by two cards. A payment whose amount
     could not be read proves nothing; the name of a way to pay with no figure is not one. `CARTE POSTALE` is bought,
     and so is a `TARTE`. Change is also `RETOUR`, `A RENDRE` or `ESPECES RENDUES`. `TICKET RESTO -8,00`, printed as
     taken away, is a payment of 8,00. Payments told again after they made the total are given once.
     What each way paid: cash is one sum, and a way of 0,00 is none. The money given back is taken off the cash
     (`ESPECES`, one letter of which may be misread), or off the only way that was read when what is left of it is the
     total; cash that all came back paid nothing. In every other case nobody can say which way it came back: the ways
     are given as printed.
  8. Date: the first text that reads as a real day, the day before the month or `yyyy-MM-dd`, with `/`, `-` or
     `.` between the three and a year of two or four digits; the month may be a French or English word, whole or
     cut (`31/DEC/26`, `3 mars 2026`). One figure that touches a letter is no day (`t4/12/2026`): another was misread. The letter O is a zero there too. A date after `today`, or more than two years before
     it, is dropped and the next one is tried; with none the field stays empty.
  9. Shop: the longest payee alias found in the first 6 lines. With none, the only one found in the other lines
     that are not item lines, since the name at the top is often a drawing. The label is told by several clues, the first
     of these that gives one:
     - *a well known shop* of the list of the app, above the first amount: its name begins the line (`GRAND FRAIS SETE`). A
       name of 8 letters or more may have one misread, of 12 or more two. One that is also a word (`BUT`, `CASINO`) is alone
       in its line. `CARREFOUR DES SAVEURS` is a shop of its own, `GALERIE AUCHAN` a place where one stands;
     - *the same* further down, when one only is named, and in a way that only the shop itself uses: alone in its line, with its
       number, `VOTRE MAGASIN ...`, `LE CLUB ...`, `AVEC ... PLUS`, or its web address;
     - *the line* of the first 6 just above the address, or else the first. It has at least 3 Latin letters and is not an
       address, a title, an amount, a telephone number, a tax number or the town of the address, holds no sign that a name has
       not, and has a word of four letters unless it is one word. The hours of the shop and a sentence are no names, and the
       number of the shop, its till and what the edge of the paper adds are left out;
     - *the company* that keeps it (`SARL LE JARDIN VERT`), without its form. When the line above is the same name read worse,
       the company gives it;
     - *the merchant* on the slip of a card, which is the line under the day and the hour, and the next one its town: a line at the
       top that only holds that town is no name either;
     - *the only web address* printed (`www.chezlea.fr`).
     What does not look like a name is none: a word of more than five letters without a vowel, capitals or figures inside a
     word, bits of one or two letters, a country, the title of a paper. Then the field stays empty. A drawing is often read as
     words, at the very top. [Verified: 7 real receipts, each cut in 20 ways, 2027-01-01: the right name on 134 of 140 in place of
     46, a wrong one on 2 in place of 77.]
  10. Stamp duty: on a receipt in dinars, a line holding the word `TIMBRE` gives `stamp_duty_minor`. It is never an
      item line. Above the total it is part of it. Under it, it is added when that is what was paid, or is only told
      again when the item lines and it make the total; otherwise the total is not certain.
  11. VAT: each line holding `TVA` with a rate and an amount gives one entry of `vat_lines`, and so does each row
      of a table: a rate and three amounts of which two make the third, the smallest being the tax; or a rate and
      any two of the three that the rate ties to each other, to the smallest unit. The sign of the rate may stand in
      the head of the table alone: then the rate has to give the tax, to one smallest unit for each thing bought. A discount in % is none. Rates are
      recorded as printed and are not checked against any list.
  12. Item lines: every remaining line above the total that ends with an amount and has at least 2 letters before
      it. A line holding `SOUS`, `HT`, `TVA`, a row of the table of taxes, a line that begins with a total word, a payment line
      and the stamp-duty line are not item lines. A quantity written as `2 x 1,50` or `0,350 kg x 12,90`, in the
      line or in the line just above, is kept. It is of the line above it when it makes that amount and not the one of the line
      under it, and of none when it makes both. So is the number between a price and an amount that is their
      product (`0,80 6 4,80`). When only that product was misread, it is worked out. A negative amount, or a label
      holding `REMISE`, `REDUCTION` or `RABAIS`, or a first word `PROMO`, `PROMOTION` or `DISCOUNT`, makes the line a
      discount. A pump prints the
      litres, and under them the price of one (`1,850 €/`): their product, rounded to the smallest unit, is the
      amount of the name above, when the receipt prints that amount somewhere. A name may stand alone, and under it
      how many there were with the price (`6 X 1,24 EUR 7,44 EUR`), or a bar code with the price: they are one item line. The
      title of a shelf (`>> EPICERIE`) is no name. `3X500G` in a name is no quantity. `DT` in front of a line is `DONT`
      where the money is no dinar. The letter of the tax and a number of pieces may stand before the name (`A 1X LAIT`):
      they are no part of it. That letter is known by the table of the taxes, where it stands before a rate, or by
      three lines or more that begin with it when a number of pieces follows it in one of them: three `T SHIRT` keep
      theirs. More than half of the lines have to begin with such a letter, and where it stands after the prices too
      (`T SHIRT 10,00 T`) none is taken off. It is taken off the name alone, of a discount told under what was paid
      too: what kind of line it is, and its amount, are read with it, so that `A PROMO YAOURT 2,50` is no discount. A weight alone in
      its line with the price of a kilo (`0,175kg X 6,99Eur/kg`) is of the one of the two lines around it
      whose amount it makes, to one smallest unit, and of none when it makes both.
  13. A line above the total, after the first item line, that has digits where its amount should be and cannot be
      parsed adds one to the unread count.
  14. The engine writes no transaction. The draft goes to the review screen, and saving passes through
      `ENG-006`.
  15. A discount is of one article when that is certain: the article that it names (when several bear that name, the
      one of the size that it says, `1L5` being `1,5 L`, or else the one just above it; one of another size is another article, and then no looser name counts), or the one just above it when another follows (under
      the last one it may be of all). An article whose amount was not read counts too: a discount that names it, or
      stands just under it, is of no other; what the head of the receipt holds is no article, unless it ends as a price does, nor is the title of a shelf. Nor is one of the article above it when another one is nearly called as it
      says ("YAOURTS" for "YAOURT").
      The discounts of a hypermarket under its total are told again under what was paid, one by one, each with the
      name of its article: when those lines add up to them, each takes its place under its article, and the same part
      of it under each of those that bear the same name. A discount never takes more than the article cost. In every
      other case it is of the whole receipt.
  16. The name of an article is given as printed, and put right beside it where it cannot be what was printed: a bracket or
      a bar between two capitals (`HU(LE`), a zero between two capitals in a word with no other figure, a hat on an I where
      French has none, a hook in place of an l, the signs at both ends. What could be printed so stays (`YAOURT (X2)`, `CO2`,
      `RIZ(BIO`, `7 UP`): only the user knows better. When half of the names have something before them, and four of those, a
      third of all, begin with a number of three figures or with a bit that is no word, that column is not of the names, and every
      one loses it. A count or what one holds (`6 OEUFS`, `1,5L EAU`) is no reason, nor a mark that comes again (`CRF`). A fuel has the name of one that exists (`SF98`, `SP9B`,
      `spBSE10`).
  17. The price of one is given with its unit, a piece, a kilogram or a litre, when it is printed and the quantity times it makes
      the amount, to half the smallest unit. Otherwise a figure was misread and there is none. One piece has none. What one pack
      holds is no quantity: `RIZ 5KG 2 x 4,50` is two pieces.
  18. A shop is known again by what all of its receipts print: the number of its company and of this shop of it (a SIRET whose
      last figure is right), then its telephone. Lines that name a client, a fax or a service of the chain give none.
      The payee that the user gave in place of the name that was read, on the last such receipt that holds one of them, is proposed, before
      every clue of rule 9. A telephone counts when all of them have one payee. A name that was read and that nobody put right
      proves nothing: it serves only when the new receipt gives none.
- **Test vectors:** (a `/` separates two lines of the receipt)
  1. `CARREFOUR CITY / 12/03/2026 14:02 / PAIN 1,20 / LAIT 0,95 / TOTAL TTC 2,15 / CB 2,15`, alias `CARREFOUR`,
     EUR account → shop Carrefour, date 2026-03-12, total 215, confidence 9500, 2 item lines.
  2. `MONOPRIX / 05/11/26 / YAOURT 2,300 / EAU 0,900 / TIMBRE FISCAL 0,100 / TOTAL 3,300 / ESPECES 5,000 /
     RENDU 1,700`, TND account → total 3300, stamp duty 100, 2 item lines, confidence 9500.
  3. `ARTICLE 18,40 / SOUS-TOTAL 18,40 / REMISE -2,00 / TOTAL 16,40` → total 1640, one item line of 1840, one
     discount line of −200, confidence 9500. The sub-total is neither the total nor a line.
  4. `TOTAL 1O,5O` → total 1050: the letter O is repaired because the result is a well-formed amount.
  5. No total word; item lines 3,00 and 4,50; one other amount 7,50 → total 750, confidence 6000.
  6. No total word; item lines 3,00 and 4,50; no amount equal to 7,50 → no total; the field is empty.
  7. `31/02/2026` → no date. `12/03/2031` with `today` in 2026 → no date.
  8. `TVA 20,00% 0,36 / TVA 5,50% 0,11` → two VAT entries: rate 2000 with 36, and rate 550 with 11.
  9. `2 x 1,50 / CROISSANT 3,00` → one item line, quantity 2000, amount 300.
  10. `TOTAL 12,500` on a receipt for a TND account → 12500. The same line for a EUR account → 1250000, marked
      ambiguous by `ENG-004` and echoed in words before it can be saved.
  11. Lines with no Latin letter and no amount that parses → every field empty; the review screen opens quick
      add with the photo attached.
  12. A supermarket receipt of 21 lines with `A payer 15,50`, `Titres Restaurant 5,90` and `Carte 9,60`, a VAT table,
      then `Total Promotion 0,30` and a bank slip `MONTANT 5,90 EUR` → total 1550, confidence 9500, 4 item lines
      of which one is a discount, two payments of 590 and 960, two VAT entries, and the shop from the last lines.
  13. `PAIN 1,20 / TOTAL 9,00 / TOTAL 8,00` → no total. With 9,00 twice → total 900, confidence 7000.
  14. `PAIN 1,20 / LAIT 0,9S / TOTAL 2,15 / CB 2,15` → total 215, confidence 9500, one item line, one unread line.
  15. `PAIN 1,20 / TOTAL 1,20 / TOTAL 1,00 / CB 1,00` → total 100, confidence 6000.
  16. A grocer's receipt with `2 TOTAL 3.88€`, or `2TOTAL` and `3.88€` alone in the next line, `Carte Bancaire 3.88€`,
      or `3,888` for it, a table row `1 5.50% 3.68€ 3.88€` and `21/DEC/26` → total 388, confidence 9500, 2 item
      lines, one payment of 388, one VAT entry of rate 550 with 20, date 2026-12-21.
  17. `YAOURT 12,00 / VIN 8,00 / TOTAL 20,00 / TITRES RESTAURANT 8,00 / RESTE A PAYER 12,00 / CB 12,00` → total 2000,
      confidence 9500, payments of 800 and 1200, also when one item line was not read. Without the line of the
      total, 1200 never has 9500.
  18. `PULL 20,00 / TOTAL 20,00 / REMISE FIDELITE -5,00 / CB 15,00` → total 2000, confidence 6000: it is not what was
      paid. The same with a tip.
  19. `PNEU 100,00 / TOTAL H.T. 100,00 / T.V.A. 20% 20,00 / T.T.C. 120,00 / CB 120,00` → total 12000, confidence 9500.
  20. TND: `PAIN 3,200 / TOTAL 3,200 / TIMBRE 0,100 / ESPECES 5,000 / RENDU 1,700` → total 3300, confidence 9500; without
      the last two lines, 3200 and 6000. In euros, `TIMBRE 1,50` is an item line.
  21. `CREME 8,5S / TOTAL 8,50 / MONTANT RECU 20,00 / ESPECES 20,00 / RETOUR 11,50` → total 850, confidence 9500.
  22. `JEAN 30,00 / TOTAL REMBOURSE 30,00 / CB 30,00` → total 3000, confidence 6000. `CAFE - 2,50 / THE - 3,00 /
      TOTAL - 5,50 / CB - 5,50` → total 550, confidence 9500.
  23. `SP98 EXC / pompe 04 / 20,00 / 1,850 €/ / Total 37,00€` → total 3700, confidence 9500, one item line of 3700,
      quantity 20000. With `29,00` litres → no item line, confidence 7000.
  24. `CHIPS 1,49 / RIZ 2,39 / 2 TOTAL 33,88 / CB 3,88` → total 388, confidence 6000: the figure of the total was misread.
  25. `PLAT 45,00 / TOTAL 45,00 / POURBOIRE 5,00 / DEBIT 50,00` → total 4500, confidence 6000: no word tells that `DEBIT`
      was a payment, and still nothing explains it.
  26. `VIN 20,00 / TOTAL 20,00 / TICKET RESTO -8,00 / NET A PAYER 12,00 / CB 12,00` → total 2000, confidence 9500, payments
      of 800 and 1200. With `AVOIR -8,00` → confidence 6000.
  27. `TICKET REMBOURSEMENT / JEAN 30,00 / TOTAL 30,00 / CB 30,00` → total 3000, confidence 6000. With the words in the last
      line, `REMBOURSEMENT SOUS 30 JOURS`, and no title → 9500.
  28. `VIN 20,00 / SOUS-TOTAL 20,00 / SWILE -8,00 / NET A PAYER 12,00 / CB 12,00` → total 1200, confidence 6000: 20,00
      was spent. With `REMISE -8,00` → 9500.
  29. `PULL 120,00 / TOTAL HT 100,00 / TVA 20% 20,00 / TOTAL TTC 120,00 / REMISE FIDELITE 20,00 / NET A PAYER 100,00` →
      confidence 6000, though the item lines and the taxes agree on 12000.
  30. `VIN 20,00 / REMISE CARTE CADEAU 8,00 / NET A PAYER 12,00 / CB 12,00` → total 1200, confidence 6000: 20,00 was
      spent. So with `ACOMPTE 40% - 8,00`. With `REMISE 8,00` or `REMISE -40% - 8,00` → 9500.
  31. `PULL 50,00 / TOTAL 50,00 / CAGNOTTE 15,00` → total 5000, confidence 6000. With `CB 50,00` under the total, or with
      `SOIT PAR PERSONNE 25,00` in place of the reward → 9500.
  32. `JEAN 30,00 / TOTAL 30,00 / CB 30,00 / PAIEMENT REFUSE` → total 3000, confidence 6000. So with the title
      `BON DE COMMANDE`, and with `CHEQUE ASSURANCE 20,00 / CB 10,00` as the payments.
  33. `CHAMBRE 102,00 / AC0MPTE 30% -30,60 / NET A PAYER 71,40 / CB 71,40` → total 7140, confidence 6000.
      `JEAN 30,00 / TOTAL 30,00 / CB 30,00 / TAUX HT TVA TTC / 1 25,00 5,00 30,00` → total 3000, confidence 9500;
      with `RETOUR MARCHANDISE` as its last line → 6000.
  34. `THE BIO 9,30 / PAIN 2,00 / TOTAL 11,30 / BON IMMEDIAT 3,10 / RESTE A PAYER 8,20 / CB 8,20 / BONS DE REDUCTION /
      BON IMMEDIAT 3,10 / THE BIO / TOTAL BON IMMEDIAT 3,10` → total 820, confidence 9500, three item lines, the discount of
      −310 is of `THE BIO`. With `BON D'ACHAT 3,10` under the total → never 820 with 9500.
  35. `FONTAINE EAU / 6 X 1,24 EUR 7,44 EUR / TOTAL 7,44 EUR / CB 7,44` → one item line `FONTAINE EAU` of 744,
      quantity 6000.
  36. `FROMAGE 1,79 / REMISE -0,36 / PAIN 1,00 / TOTAL 2,43` → the discount is of `FROMAGE`. `FROMAGE 1,79 / PAIN 1,00 /
      REMISE -0,36 / TOTAL 2,43` → it is of the whole receipt.
  37. `BELLEVILLE / PAIN 1,20 / TOTAL 1,20 / CB 1,20 / LE 25/07/26 A 16:00:01 / BELMARCHE BELLEVILLE /
      95130 BELLEVILLE` → the shop is `BELMARCHE`. Without the last line nothing says that it is a town: `BELLEVILLE`.
  38. `LE PRE VERT / 12/12/2026 17:10:22 / A 1X LAIT FERME 1.50€ / A 2X YAOURT NATURE F 4.20€ / 0,250kg X 8,00Eur/kg /
      A FETA COUPE 2.00€ / A 1X HUILE OLIVE 6.30€ / SOUS-TOTAL 14.00€ / TOTAL 14.00€ / CARTE 14.00€ /
      A 5.50% 13.27 0.73 14.00 / TillSoft version Store-Pos :8.27Z` → total 1400, confidence 9500, 4 item lines named
      without the `A` and the `1X`, quantities 1000, 2000, 250 and 1000, one VAT entry of rate 550 with 73.
  39. `VE: Oissapinte / SARL LE JARDIN VERT / 3 RUE DES ARTS / 34000 SETE / ...` → the shop is `LE JARDIN VERT`. So with
      `FRANCE`, `LF JARDIN VFRT` or `LE JARDIN VERT /` in place of the first line.
  40. `se ’A Bois / ... / Avec Lid] Plus, |` → the shop is `Lidl`. So with `LIDL 2875`, or `Modalités sur lidl.fr`. With
      `GALERIE AUCHAN` in the last line, and `CHEZ LEA` at the top → `CHEZ LEA`.
  41. `HU(LE TOURNESOL` → `HUILE TOURNESOL`; `OLÎVES` → `OLIVES`; `(hocolat noir` → `Chocolat noir`. `DÎNER`, `CAROTTES (KG`,
      `H2O` and `1664 BLONDE` stay.
  42. `OLIVES 1,22€ / 0,175kg X 6,99Eur/kg` → 6.99 a kilogram. `3 x 0,99 / YAOURT 2,97` → 0.99 a piece; with `3 x 0,89` → none.
      `YAOURT 2,97 / 3 x 0,99 / PAIN 1,00` → 3000 and 0.99 for the yogurt, no quantity for the bread. With `PAIN 2,97` → none for both.
  43. A receipt with a SIRET was read `W LE JARD` and saved as `Le Jardin vert` → the next one with that SIRET is of `Le Jardin vert`,
      whatever is read at its top. Had it been saved as it was read → only when the next one gives no name.
- **Source:** DCN-022, DCN-024; research 02 §5.3, 03 §4.3, 07b §5. The word lists and the confidence figures are
  defaults, listed in [07-delivery.md](07-delivery.md), and are checked on real receipts [VERIFY: VER-013]

### ENG-026 — Category words
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `Transaction.description_raw`, `Payee.display_name`, `Category.seed_key`, `Category.merged_into_id`, `TransactionSplit.category_source`, `TransactionSplit.confirmed_at`
- **Inputs:** the cleaned label of a transaction (`ENG-005` rule 1), and the labels of its receipt lines when it
  has a receipt; how often each word went with each category, counted from the user's confirmed splits; the starter list.
- **Outputs:** up to three categories, the most likely first, each with a share in basis points and the words
  behind it; and whether the first one reaches the floor.
- **Rules:**
  1. Words: the cleaned text is cut at spaces and punctuation, put in upper case and stripped of accents. A word
     is kept when it has at least 3 letters, is not a number and is not on the stop list (`CARTE`, `PAIEMENT`,
     `ACHAT`, `FACTURE`, `SARL`, and the like). The stop list is data.
  2. Learning: a split teaches when it is confirmed, because the user chose or confirmed its category or because
     it arrived as `imported`, and when that was after the moment of "forget the learned words", if there is one. Each word of its label is one hit of (`label`, word, category). The label is the
     text of the bank, or the name of the payee when there is none. A receipt line the user moved is one hit of
     (`line`, word, category). A fee and the difference of a cash count teach nothing: the app itself chose where they go.
  3. Scoring: only words with at least 2 hits in all categories together count. A category's score is the sum,
     over the words of the new label, of that word's hits in the category divided by its hits in all
     categories. A category's share is its score divided by the sum of all scores.
  4. A word that has hits in more than 5 categories says nothing and is ignored.
  5. Floor: the first category is applied only when its share is at least 6000 and the words behind it have at
     least 3 hits in that category between them. Otherwise nothing is applied and the ranking is only offered. A
     category the user archived is neither applied nor offered, and keeps its share: the next one is no surer.
  6. The user's own history comes first. The starter list is read only when rule 3 found no word that counts. A
     starter match reaches the floor when every matching starter word points to the same category; its share
     is reported as 5000, and its source is `starter`.
  7. The starter list comes with the app: a generic, a French and a Tunisian pack, all read together, since one user may
     have accounts in both countries. It is in the code, not in a table. A word is in it only when it says one thing
     wherever it stands, so it names one category and stands in one pack. It finds that category through
     `Category.seed_key`. If the user merged that seeded category into another, the match follows the merge. If the user
     archived it, the match is dropped.
  8. Receipt lines are scored the same way in scope `line`. A word with no `line` hits falls back to its
     `label` hits.
  9. The hits are not stored. They are counted from the confirmed splits and the moved receipt lines each time
     they are asked for, so a split that is changed, deleted or brought back needs nothing more.
  10. A history row teaches like any other confirmed row.
  11. Merging two categories adds their hits together, since their splits are together.
- **Test vectors:**
  1. 6 confirmed labels hold `BOULANGERIE`: 5 in Bakery, 1 in Restaurants. New label `BOULANGERIE DU PORT`, where
     `PORT` is unknown and `DU` is too short → Bakery with share 8333, Restaurants with 1667; the floor is
     reached.
  2. `PRESSING` seen twice, both times in Clothes → share 10000 but 2 hits → not applied; Clothes is offered.
  3. `MARKET` has hits in 6 categories → ignored.
  4. No word known from the user; the starter list has `PHARMACIE` → Pharmacy → applied, source `starter`.
  5. `STATION SERVICE`, no history; with starter words `STATION` → Fuel and `SERVICE` → Car upkeep → nothing applied;
     both are offered.
  6. The user has `PHARMACIE` 4 times in Pets; the starter list says Pharmacy → Pets, source `words`.
  7. The count over all the splits is the same as the hits added one by one.
  8. An import brings 400 confirmed rows holding `MONOPRIX`, 380 of them in Groceries. The same day a new label
     `MONOPRIX GAMBETTA` → Groceries, share 9500.
  9. The user moves 3 receipt lines holding `COUCHES` to Baby. On the next receipt a line `COUCHES T4` arrives
     ticked for Baby.
- **Source:** DCN-025. The floors are defaults, listed in [07-delivery.md](07-delivery.md), and are measured on the
  user's own history [VERIFY: VER-012]

### ENG-027 — Migration import
- **Phase:** MVP-1
- **Built:** no. It is for the CSV and Excel files of other apps. The backup of Money Manager is read as it is, by `ENG-043`: an export has no identifiers, no second side of a transfer and no
  repeating entries.
- **Basis:** account currency
- **Data:** `ImportProfile.kind`, `ImportProfile.type_values`, `ImportPreset`, `ImportAlias`, `ImportBatch.kind`, `ImportBatch.left_out_count`, `Transaction.is_history`, `Transaction.source`
- **Inputs:** a CSV or `.xlsx` file read as in `ENG-015` rules 2 and 8; an `ImportPreset` or an `ImportProfile` of
  kind `migration`, or neither; the existing accounts and categories; `today`.
- **Outputs:** a mapping for the user to confirm, a preview, then one `ImportBatch` of kind `migration`.
- **Rules:**
  1. Recognition: the header row is compared with every `ImportPreset.header_signatures`. A match prefills the
     column map by header name. With no match the column mapper opens with nothing prefilled. A column is never
     mapped by its position.
  2. Needed columns: a date, an account, an amount, and either a type or a signed amount. Used when present:
     category, sub-category, currency, payee, note, tags, the amount in the account's currency, the other
     account and the other amount of a transfer, a transaction identifier.
  3. Accounts first. Every distinct account name is mapped to an account before any amount is parsed. A new
     account needs a currency: it is proposed from the file's currency column when every row of that account
     agrees, and chosen by the user otherwise. The engine refuses to parse an amount for an account that has
     no currency. Mappings are saved as `ImportAlias`.
  4. Amounts are parsed by `ENG-004` with the currency of the mapped account. When a row carries a currency
     other than its account's, its amount is the original amount, and the amount in the account's currency must
     come from the file. If the file does not give it, the row is "to complete".
  5. Type: the type column is read through `type_values`. An expense is negative, an income positive. With no
     type column the sign of the amount decides. A row of type opening sets its account's opening balance and
     opening date.
  6. Categories: each distinct pair of category and sub-category is mapped to a category, to a new one, or to
     none. A name equal to an existing or seeded name in any interface language, ignoring case and accents, is
     prefilled. A new category takes its kind from the row type and the nature `essential`. The split gets the
     source `imported` and counts as confirmed.
  7. Transfers: a transfer row names two accounts and becomes one transfer of two linked legs. When the file
     writes a transfer as two rows, one out and one in, the two are paired by date, by the two account names
     and by amount, and become one transfer.
  8. A transfer between accounts of different currencies needs both amounts. When the file gives both, one
     `Conversion` row is written. When it gives one, the row is "to complete": the user types the amount
     received or leaves the row out. The second amount is never computed from a rate.
  9. Rows that share a transaction identifier become one transaction with one split each. A row whose
     identifier already exists in the app is that same transaction and creates nothing.
  10. Every other row passes `ENG-006` against its mapped account. Its `import_hash` is built from the mapped
      account, the date, the amount, the cleaned label and its ordinal among identical rows of the file, so a
      second import of the same file or of a later, overlapping export creates nothing.
  11. Rows are written with source `migration` and status `cleared`. `is_history` follows the 14-day rule: a
      row dated within the last 14 days before `today` is not history.
  12. Opening balances: after parsing, each account's balance is computed from zero. The user may type the real
      balance today; the difference becomes the opening balance, dated the day before the account's first row.
      Nothing is adjusted without that answer.
  13. The whole import is one database transaction. Undo soft-deletes the batch's transactions, and the
      accounts and categories it created unless something outside the batch now uses them.
  14. After the write, `ENG-026` learns from every imported split and the typical values of `ENG-016` are
      recomputed. No reminder is scheduled and no candidate is produced for a history row.
  15. Recurring bills are not imported, because the file does not carry them. The user records them
      (`OBL-001`).
  16. A row that cannot be read, for lack of a date or an amount or because its account was left unmapped, is
      left out and listed with its line number and the reason.
- **Test vectors:**
  1. Header `Period, Accounts, Category, Subcategory, Note, Income/Expense, Description, Amount` → the preset
     `money_manager_realbyte` is recognised. The same names in another order → recognised.
     `Date, Compte, Catégorie, Montant` → not recognised; the mapper opens empty.
  2. Account name `Cash TN` mapped to a new TND account; amount cell `14.5` → 14500. Asking for that amount
     before the account has a currency → refused.
  3. Type `Exp.`, amount `12.3`, account Courant in EUR, category Food, sub-category Groceries → −1230, one split
     in "Food > Groceries", source `imported`, confirmed.
  4. One transfer row, 200.00 from Courant to Livret, both EUR → two legs, −20000 and +20000, linked.
  5. The same transfer written as two rows on one day → one transfer, not two.
  6. A transfer of 100.00 from Courant (EUR) to Cash TN (TND) with one amount → "to complete". The user types
     335,000 → legs of −10000 EUR and +335000 TND and one `Conversion`. Left out instead → no transaction, and
     `left_out_count` is 1.
  7. The same file imported twice → the second run creates 0.
  8. 3,000 rows dated from 2023 to today, 12 of them within the last 14 days → 2,988 history rows, for which
     no prompt, insight, suggestion or notification is produced.
  9. Courant computed at 1 840,00; the user types 2 000,00 → opening balance 16000, dated the day before the
     first row.
  10. Undo → every transaction of the batch is soft-deleted; a category the batch created and a later manual
      entry uses is kept.
  11. A category `Loisirs` created by the import → nature `essential`.
  12. A row in USD on a EUR account, with the EUR amount given → `original_amount_minor` and
      `original_currency` set, `fx_status` realised. Without the EUR amount → "to complete".
- **Source:** DCN-023, DCN-027. The Money Manager layout is not confirmed [VERIFY: VER-011]

### ENG-028 — Export and round trip
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Transaction`, `TransactionSplit`, `Account`, `Category`, `Attachment`
- **Inputs:** a filter: everything, or a period, some accounts, some categories; a format: CSV, `.xlsx` or JSON.
- **Outputs:** one file. For CSV and Excel: one row per split in the app's own layout, which `ENG-027` recognises.
- **Rules:**
  1. Columns, in this order: `date`, `account`, `account_currency`, `type`, `amount`, `currency`,
     `original_amount`, `original_currency`, `payee`, `category`, `subcategory`, `note`, `tags`,
     `transfer_account`, `transfer_amount`, `transfer_currency`, `transfer_date`, `status`, `transaction_id`,
     `split_index`, `paid_for`, `event`. The header names are the same in every interface language. `status` is empty for a transfer:
     each of its two sides has its own.
  2. `type` is `expense`, `income`, `transfer`, `opening`, `loan_given` or `loan_received`. The last two are of `LED-020`, with the person in `paid_for` and no
     category: what was lent or given back, and what was borrowed or came back. A transfer is one row: `account` is where the money
     left, `transfer_account` where it arrived, `amount` what left, `transfer_amount` and `transfer_currency`
     what arrived, `transfer_date` the day it did. One leg that lost the other (`ENG-014`) is an `expense` or an
     `income` row without a category. An account's opening balance is one row of type `opening` on its opening date, when nothing but
     accounts was chosen; it is the one amount with a sign, for a debt.
  3. The other amounts are unsigned, in major units, with a dot as decimal separator, no thousands separator and exactly
     the currency's number of decimals. The direction is in `type`. A refund is an `income` row in an expense
     category.
  4. CSV: UTF-8 with a byte-order mark, comma-delimited, quoted where needed, dates as `YYYY-MM-DD`. Excel:
     dates as date cells, amounts as number cells with the currency's decimals, everything else as text cells.
  5. A transaction with several splits gives one row per split with the same `transaction_id`; `amount` is the
     split's amount.
  6. A text that starts with `=`, `+`, `-`, `@` or one of their full-width forms is written so that a spreadsheet
     cannot run it as a formula: with an apostrophe before that character in CSV, as a text cell in Excel. The start
     of a text is also what follows a semicolon, a tab or the end of a line, where a spreadsheet may cut it, and
     blanks and double quotes in between change nothing. The import removes one apostrophe in the same places only. A
     text that already has apostrophes there gets one more, so that it comes back as it was. A text with a comma, a
     semicolon, a tab, a quote, the end of a line, or a space at an end is quoted. In Excel, characters that no such
     file may hold are left out, `_x0041_` is written so that it stays that text, and a text of more than 32,767 units
     of UTF-16, all that a cell can hold, is cut there and ends with `…`.
  7. The app's own layout ships as an `ImportPreset` with the key `expense_manager`, already verified, so an
     export is recognised when it comes back.
  8. Soft-deleted rows are not exported, nor what is a part of one, in JSON as well. Archived accounts are.
  9. CSV and Excel carry the ledger. They do not carry fee links, rules, budgets, series, ratings or settings.
     JSON carries every synced table, one array per table, with the schema version and the app version at the
     top. Caches are left out, and so are the settings that only this phone may know, the PIN among them. Its form:
     `{"app": "expense_manager", "app_version": …, "schema_version": …, "tables": {"account": [{…}, …], …}}`, each row
     with the columns of 02-data-model.md, amounts in minor units and instants in milliseconds. It has no filter.
  10. When photos are asked for, the export is a zip file holding the data file and a `receipts` folder with
      the photos, decrypted, named by `transaction_id`.
  11. The file is written where the user picks. The app keeps no copy: what the phone needed meanwhile is erased once
      the file is saved or refused, and each time the app starts. With a lock on, it asks who is there first, and opens
      no dialog when the app was left or locked while the file was made: it says so instead. A dialog that was open already belongs to the phone: the lock of the
      app cannot cover it.
  12. A transfer is in the file of either of its accounts, on the day it left the one or reached the other, and in
      none when categories were chosen: it has none. A chosen category lets through the parts that have it, not the
      whole transaction; a group stands for all that is in it, and the parts without a category are in the one that
      says so. What the bank wrote stands for a payee without a name. Tags are joined by `; `.
- **Test vectors:**
  1. An expense of 14,500 DT → `14.500` with `TND`. An expense of 12,30 € → `12.30` with `EUR`.
  2. A split of 30,00 € into 18,00 and 12,00 → two rows with the same `transaction_id` and `split_index` 0 and
     1. Imported into an empty install → one transaction of −3000 with two splits.
  3. A transfer of 100,00 € received as 335,000 DT → one row of type `transfer` with `100.00`, `EUR`, `335.000`,
     `TND`, and the day it arrived. Imported into an empty install → two legs and one `Conversion`.
  4. Everything exported, then imported into an empty install → every account has the same balance.
  5. Everything exported, then imported into the same install → 0 created.
  6. A note holding a comma, a double quote and a line break comes back unchanged from CSV.
  7. A payee named `=SUM(A1)` → written as `'=SUM(A1)` in CSV, read back as `=SUM(A1)`. A note `a;=1` →
     `"a;'=1"`, read back as `a;=1`.
  8. A filter on March and one account → only rows of that account dated in March, and no `opening` row.
- **Source:** DCN-023; research 05 §3

## 9. The month, the year and zakat

Added on 2026-12-27 (`DCN-030`, `DCN-031`).

### ENG-029 — Result of a month
- **Phase:** MVP-1
- **Basis:** pocket (every account of the currency, on budget or not)
- **Data:** `Transaction`, `TransactionSplit`, `Category`
- **Inputs:** the entries of a calendar month in one currency; what was paid back (`LED-011`).
- **Outputs:** money in, money out, the difference, a verdict, how much of it was occasional, what left for or came from
  another currency, and how many entries have no known amount.
- **Rules:**
  1. Money in = parts in an income category, and parts of money that came in without a category. The category
     "uncategorised" is none.
  2. Money out = parts in an expense category, and parts of money that left without a category. A refund lowers it, and
     so does what was paid back, on the day of the purchase. When refunds pass the expenses, money out is below zero and
     is shown so. What came back beyond the purchase is money in, in the currency of the purchase, on the day of the last
     repayment whose amount is known.
  3. The legs of a transfer are in neither. For a transfer between two currencies the leg of this currency is shown apart,
     as "went to" or "came from" the other one. Fees are money out.
  4. Difference = money in − money out.
  5. Verdict, for a month that is over: `about even` when the difference is within 2 % of money in, the limit included;
     otherwise `saved` or `more out than in`. With no money in: `nothing came in` when something went out and every amount
     is known (rule 7), and none otherwise. The month that runs says "so far".
  6. Occasional expenses are in every figure, and their sum is said (`LED-013`). A fee is occasional when what it was
     taken for is.
  7. A purchase without a rate has no known amount: it counts for nothing, and the result says how many there are. A
     repayment without a rate is one of them, in the currency of its purchase. Both are said in the month of the purchase
     and in each month where money came back for it: what is beyond the purchase, and of which month, is not known before.
     The result also says how many amounts it counts that are estimated.
  8. Nothing dated after today counts, repayments included. An entry from before the opening day of its account counts:
     it happened, though no balance holds it.
  9. A correction of a balance (`ENG-043` rule 2) is in neither. What they come to in the month, those that lower it taken off those that raise it, is a line of its own: "not explained".
- **Test vectors:**
  1. In 2 000,00; out 1 700,00 → +300,00, `saved`.
  2. In 2 000,00; out 1 960,00 → +40,00, exactly 2 %, `about even`; out 1 959,99 → `saved`; out 2 040,01 → `more out
     than in`.
  3. Salary 2 000,00, 500,00 moved to savings, 100,00 of food → in 2 000,00, out 100,00.
  4. 300,00 EUR changed into dinars, with a fee of 3,00 → EUR: out 3,00, "went to TND" 300,00.
  5. A purchase of 50,00 in March, 50,00 back in April → 0 in both months. 60,00 back → April has 10,00 in.
  6. 100,00 of food, and corrections of −7,50 and +2,00 → out 100,00, not explained −5,50.
- **Source:** DCN-030, DCN-043

### ENG-030 — End of the month, end of the year
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Series`, `Occurrence`, `Budget`, `BudgetLine`, `Transaction`
- **Inputs:** `ENG-010` for the days left in the month; `ENG-029` for the months of the year; the schedule of each
  series up to 31 December (`ENG-008`), beyond the 90 days that are stored; typical weekly spending (`ENG-016`); the
  budget lines in force.
- **Outputs:** the balance expected on the last day of the month, with its range; the result the year may end with, at
  the usual pace and if the budgets are kept, each with its range and what it is made of.
- **Rules:**
  1. End of the month = the expected balance of `ENG-010` on the last day of the month, with its two edges. While
     `ENG-010` knows bills only, so does this figure, and it says so. On the last day it is the balance of the day.
  2. End of the year = result since 1 January, today included, + income to come that is guaranteed, or estimated in the balance (`ENG-035`) − bills to come −
     usual spending × days left ÷ 7. The two edges use the high and the low week of `ENG-016`.
  3. "If the budgets are kept" puts the limits in place of usual spending, for the categories that have one: what is left
     of the current period or year, plus the limits of the periods to come, cut to the days they have in the year. Usual
     spending is then that of the other categories. No line in this currency: this second figure is absent. A bill or an
     entry of the days to come that is in a category with a limit is inside that limit, and is counted once. A category
     under a group that has a limit too is held by the tighter of the two. A limit that ends before the year, or that
     counts prices and not what leaves the account, is not used here. When what is over is taken off the next period, it
     is taken off here too. Money that is to come back for a purchase can be spent again in its limit, when it comes
     before that limit is over, or later when what is left is carried from period to period
     until then.
  4. Income that is not guaranteed is said apart and is in no figure.
  5. Silent before 3 complete months with entries in this currency, or while `ENG-016` has not enough data: it says what
     is missing. From 1 December on it is shown with the end of the month, which is the same day.
     An entry dated after today is in both figures, and so is money that comes back later for a purchase of the year. The
     days since 1 January begin with the first entry of the ledger when that is later, and the figure says from which day.
  6. Occasional expenses of the past are in the result. None is foreseen: the figure says so when some were marked.
- **Test vectors:**
  1. The first vector of `ENG-010` with day 12 as the last of the month → 2 330,00.
  2. On 30 September: result since January +1 800,00; guaranteed salary 3 × 2 000,00; rent 3 × 650,00; usual week 210,00
     (low 180,00, high 240,00); 92 days left → 1 800 + 6 000 − 1 950 − 2 760 = 3 090,00; range 2 695,71 to 3 484,29.
  3. Same, with one monthly limit of 600,00 that covers all usual spending and nothing left of September → 1 800 + 6 000 −
     1 950 − 1 800 = 4 050,00.
  4. Two complete months → silent, "2 of 3 months".
- **Source:** DCN-030

### ENG-031 — Hijri dates
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `Setting`
- **Inputs:** a day; the starts of months that the user moved.
- **Outputs:** the Hijri day, month and year; the day a Hijri date falls on; the same Hijri day a year later.
- **Rules:**
  1. The arithmetic calendar: months of 30 and 29 days in turn; in a cycle of 30 years, the years 2, 5, 7, 10, 13, 16, 18,
     21, 24, 26 and 29 have a last month of 30 days. 1 Muharram of year 1 is 16 July 622 of the Julian calendar (19 July of
     the Gregorian one).
  2. The user can move the start of a month by −2 to +2 days from the calculated one. A month never has fewer than 29 or
     more than 30 days: the months around move by as little as that needs, the calculated ones only. A move that two
     starts set by the user make impossible is refused, and says why.
  3. The same day a year later is the same day of the same month; 30 becomes 29 when that month has 29 days.
  4. A date is worked out from whole days, never from the clock or a time zone. The Hijri day is the one of the
     calendar day; that it begins at sunset is not shown.
- **Test vectors:**
  1. 2024-07-08 → 1 Muharram 1446. 2026-06-17 → 1 Muharram 1448. 2026-12-27 → 17 Rajab 1448. 2000-01-01 → 24 Ramadan
     1420. 1970-01-01 → 22 Shawwal 1389.
  2. 1 Ramadan 1448 → 2027-02-08. Moved by +1 → 2027-02-09: Sha'ban has 30 days, Ramadan 29, Shawwal does not move.
  3. Moved by −1 → 2027-02-07: Sha'ban would have 28 days, so it starts a day earlier too; Shawwal starts on 2027-03-09.
  4. Every day from 1900 to 2100 gives the date of a second implementation, and comes back to itself.
- **Source:** DCN-030. The vectors were read from the `islamic-civil` calendar of ICU 79 on 2026-12-27

### ENG-032 — Zakat on money
- **Phase:** MVP-1
- **Basis:** rate of the day (one total in the currency of the threshold, labelled as an estimate; `DCN-031`)
- **Data:** `Account.is_zakat_counted`, `ZakatThreshold`, `ZakatItem`, `ZakatRecord`, `FxRate`, `Setting`
- **Inputs:** the balance of each chosen account at the end of each day; the typed items; the thresholds of the chosen
  country; the rule for a fall below; if the user typed one, the day their year starts.
- **Outputs:** the total of a day; the day the year started; the day it ends; what is due; or what is missing to say it.
- **Rules:**
  1. Total of a day = balances of the chosen accounts + items `owned` − items `owed` that count on that day. Each is
     converted at the reference rate of that day (`ENG-002`) into the currency of the threshold, then added. A balance below
     zero lowers the total.
  2. The threshold of a day is the last one typed for that country with `valid_from` not after it. A day before the first
     one uses the first one, and the page says so.
  3. A day on which an amount has no rate is not known: it neither starts a year nor breaks one. The page says how many.
  4. The year starts on the first known day the total is at or above the threshold, and ends on the same Hijri day a year
     later (`ENG-031` rule 3). That day is the due day, and the first of the next year.
  5. Rule "start again", the first choice: a known day below the threshold before the due day ends the year. Another starts
     when the total is back. Rule "start and end": the days between do not count. Under both, below the threshold on the
     due day itself nothing is due, the year is over, and another starts when the total is back. A due day that is not known
     still ends its year and starts the next one: only its sum waits for the rate.
  6. Due = 2.5 % of the total of the due day, half to even, in the currency of the threshold. Before that day the page shows
     what it would be on the total of today, called "if it were today".
  7. A start typed by the user replaces the one that was found, from that day on. Rules 4 to 6 go on from there, and no
     year before that day is told any more. It may be older than the balances: the days before they are known break nothing.
  8. Everything is worked out from the ledger each time: an entry added later with an older date can move the start. The
     page says from which day the balance of every chosen account is known. A day before that can start a year, when the
     others are enough by themselves and none of the missing ones is a debt; it breaks none, and a year that ends on it has no
     sum: the page names the accounts. A year that was found on a day after one that is not known may be older: the page
     says so, and that its start can be typed. An archived account counts until the day before it was archived.
  9. A kept record is never worked out again. When an amount was converted, the year and its record are called an estimate,
     with each rate and its day. The next year starts on its due day. A year can be kept once its due day is
     over: until then its total can still change.
- **Test vectors:**
  1. Threshold 30 000,000 TND. Total 32 000,000 from 2025-06-27 (1 Muharram 1447) → due on 2026-06-17 (1 Muharram 1448),
     800,000 TND.
  2. Same, and 29 999,999 on 2026-01-10 only → "start again": the year starts on 2026-01-11 and nothing is due on
     2026-06-17. "Start and end": 800,000 TND are due on that day.
  3. 20 000,000 TND and 3 000,00 EUR at 1 EUR = 3,35 TND → 30 050,000: at or above. At 3,33 → 29 990,000: below.
  4. No rate at all for the euro → the total is not known, no year starts, the page names the currency.
  5. An item `owed` of 5 000,000 on the due day → 2.5 % of 27 000,000 when the threshold is 25 000,000 → 675,000.
- **Source:** DCN-031. The rate of 2.5 %, the lunar year and the two rules for a fall below: zakat.org, read on 2026-12-26.
  Schools differ on more than this; the page says so

### ENG-033 — What an account still pays
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Account`, `Transaction`
- **Inputs:** the limits of an account; a day; the purchases of that account on that day and its balance on that day, both
  without the one that is edited and without what covers it; the amount of the purchase.
- **Outputs:** what the account still pays on that day, or no limit, or why it pays nothing; for an amount, its share and the
  rest.
- **Rules:**
  1. An account pays nothing on a day of the week it does not work, nor on a public holiday of the chosen country. The day
     of the week is named first.
  2. Else, with a most per day, it pays that most less what its purchases of that day took from it, and never less than
     zero. Purchases are money that left, without transfers and fees, each less what another account
     covered of it. Money that came back on that day gives nothing back.
  3. When another account pays the rest, the share of the account is also never more than its balance on that day, when its
     opening balance is known; a balance below zero is none. When the account stops, the
     balance stops nothing, unless its money only works in some places (`LED-015`): nobody lends there.
  4. Share = the smaller of the amount and what the account still pays. The rest is the amount less the share. A purchase
     within the limits has no rest and is not mentioned.
  5. Public holidays of France (code of work, art. L3133-1): 1 January, Easter Monday, 1 May, 8 May, Ascension Day, Whit
     Monday, 14 July, 15 August, 1 November, 11 November, 25 December. Easter is that of the Gregorian calendar. The two
     more days of Alsace and Moselle are not among them.
- **Test vectors:**
  1. A most of 25,00 EUR; 32,00 on a Tuesday with nothing bought → share 2500, rest 700.
  2. The same with 15,00 bought that day → share 1000, rest 2200. With 30,00 bought → share 0, rest 3200.
  3. Closed on Sundays; 32,00 on 2026-12-27 → share 0, rest 3200, because of the Sunday. Holidays of France; 2026-07-14 →
     share 0, because of the holiday.
  4. Easter Monday: 2027-03-29, 2028-04-17, 2038-04-26. Ascension Day 2027-05-06, Whit Monday 2027-05-17.
  5. A most of 25,00 EUR, balance 12,00, another account pays the rest; 20,00 → share 1200, rest 800. The account stops:
     within the limits. It stops and only works in one place: share 1200, rest 800.
- **Source:** DCN-035, DCN-036. Days: legifrance.gouv.fr, art. L3133-1 [Unverified: known, not opened]. Easter: the computus of
  Meeus, Jones and Butcher, checked against the dates of vector 4

### ENG-034 — What is left of each amount that has a last day
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Account`, `KeptAmount`, `Transaction`
- **Inputs:** the rule of the account, if it has one; what an account with limits started with and its last day of use, if any; each amount that arrived on it and
  each that left it, up to `today`, with its day and, for one that arrived, its last day of use, if any; what the user kept
  after a last day; the balance.
- **Outputs:** the last day of what arrives on a day; for each last day, what is left to use by then, the nearest first,
  and how much of it was kept once already; what is left of those that have passed; what was taken off beyond that.
- **Rules:**
  1. Of one day, what arrived comes before what left. What left, whatever it was, is taken from what arrived first.
  2. An amount whose last day has passed on the day something leaves is taken last: the shop would not have taken it. The
     entry that takes off what has passed names that last day, and is taken from what had it first.
  3. More than all that was there: the lack is taken from the next amount that arrives.
  4. The balance has the last word, since a count or an opening balance can be corrected: when less is there than what the
     amounts leave, the difference is taken in the order of rules 1 and 2; when more is there, the difference has no date.
  5. An amount can be used on its last day. It has passed the day after.
  6. The entry that takes off what has passed is an expense in the budgets and in the month: that money is lost. It is no
     purchase of its day: it takes nothing of what the account still pays (`ENG-033`).
  7. The rule of an account is a day of the year, that of the arrival or of a later one, or a number of days, months or
     years after the arrival. A day that the month does not have is its last one, so the 31st of February is the 28th or the
     29th. Money that arrives after the day of its own year has that day of the next one.
  8. What the user kept has a new last day from the day they said so on, in the place it had: it is still the older money.
     What moved on that day moved before. More was kept than is left now: what is left is kept. Less: the difference has
     passed as before. The day proposed is the first later one of the rule that has not passed, counted from the old day.
  9. When the entry that takes off what had passed takes more than was left of it, the difference is said: a purchase of
     before was typed later. The same when less is left than what the user said they kept: they saw that amount on the
     day of their answer, so that entry took too much, at most all of it. What was bought that day with what had passed is
     no such lack: it may have been typed after the answer. What lacks because of an excess that was said already, on an
     earlier last day, is not said again.
  10. An entry that left after a last day may be what took the rest off: it is all that would have been left without it.
- **Test vectors:**
  1. 30,00 on 2026-12-01 until 2027-03-31, then 40,00 on 2026-12-10 without a date; 20,00 left → 1000 until 2027-03-31.
  2. The same, 45,00 left → nothing with a date.
  3. 10,00 without a date on 2026-12-01, 30,00 on 2026-12-05 until 2027-03-31; 25,00 left → 1500 until 2027-03-31.
  4. 30,00 until 2026-12-15 and 40,00 until 2027-06-30, both on 2026-12-01; 20,00 left on 2026-12-20 → 2000 until
     2027-06-30, and 3000 passed.
  5. 20,00 left on 2026-12-02 from nothing; 50,00 on 2026-12-03 until 2027-01-31 → 3000 until 2027-01-31.
  6. 30,00 until 2027-03-31, and a balance of 12,00 → 1200 until 2027-03-31. A balance of 45,00 → 3000.
  7. 30,00 until 2026-12-15 and 40,00 until 2027-06-30, both on 2026-12-01; 30,00 that names 2026-12-15 leaves on
     2026-12-20 → 4000 until 2027-06-30, and nothing passed.
  8. The last day of February of the next year: arrived 2026-12-30 → 2027-02-28; arrived 2027-01-02 → 2028-02-29; kept
     after 2027-02-28 → 2028-02-29. 31 March of the same year: arrived 2027-04-01 → 2028-03-31.
  9. 3 months from 2026-11-30 → 2027-02-28. 1 year from 2028-02-29 → 2029-02-28. 90 days from 2026-12-30 → 2027-03-30.
  10. 60,00 until 2027-02-28, kept on 2027-03-01 until 2028-02-29 → 6000 until 2028-02-29, all of it kept before. On
      2028-03-02 → 6000 passed, all of it kept before; kept again until 2029-02-28 → 6000 until then.
  11. The same with 40,00 of 2027-01-02 until 2028-02-29; 35,00 taken off and 25,00 kept on 2027-03-01 → 6500 until
      2028-02-29, 2500 of it kept before. 30,00 left on 2027-03-05 → 3500, and nothing of it was kept.
  12. 60,00 kept, then a purchase of 10,00 of 2027-02-20 is typed → 5000 until 2028-02-29. Then 5,00 more that had the first
      last day → 500 passed.
  13. 60,00 until 2027-02-28 and 40,00 without a day; 60,00 taken off on 2027-03-01; a purchase of 10,00 of 2027-02-20 →
      1000 taken off too much. One of 2027-03-10 → nothing.
  14. 60,00 until 2027-02-28; 20,00 taken off on 2027-03-01 and 40,00 kept on 2027-03-02; a purchase of 10,00 of 2027-02-20
      → 1000 taken off too much. One of 50,00 → 2000. One of 10,00 of 2027-03-02 → nothing.
- **Source:** DCN-036, DCN-038

### ENG-035 — Amounts to check
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Series`, `SeriesTerms`, `Snooze`, `Transaction`
- **Inputs:** the series whose amount varies with their dates and what settled them; what the user put off; `today`.
- **Outputs:** the dates that are asked about; the estimates that count in each balance; a better usual amount.
- **Rules:**
  1. A date is asked about when it is of a bill, a subscription or an income, its amount varies, it is open, and it is not
     before `Series.asked_from`. A transfer never is, nor a date in a trial: its price is known.
  2. It is asked about on its own day, or on the day it was put off to when that one is later, and from then on until the
     user answers or an entry settles it (`ENG-008`).
  3. From its own day on, the usual amount of such a date counts in the balance of its account: an income is added, a bill taken off.
     Not when its switch is off, when it was put off to a later day than its own, when the user does not count on the income, when the price
     is in another currency than the account, when the account was counted or its statement confirmed on that day or later, when its opening
     balance is of a later day, or when an entry may be it (rule 7). The date is asked about all the same. Nothing is asked of an account
     that is closed.
  4. An estimate is no entry. It is worked out at each read and kept nowhere. The balance that a statement or a count is compared
     with, the month, the budgets, the search, the export, what an account with limits still pays and the total of the zakat hold
     entries only. Where such a balance is shown and an amount of the account is to be checked, the screen says that it is without it.
  5. "It is right" writes the entry with the usual amount, on the day of the date. "The real amount" writes what the user types. "Not received"
     and "not paid yet" put the date off to tomorrow. "None this time" skips it. "It is another entry" says which one settled
     it. Each is what the user can say of any date (`OBL-002`), with its undo.
  6. A better usual amount is the median of the last 6 payments since the price was agreed, once there are 3, to the nearest minor
     unit, half away from zero. It is said when it is at least 300 basis points away from the usual one. Once accepted, it holds from the
     next date on; a careful amount that it passes is dropped.
  7. An entry may be the one of a date when it settles nothing, the user did not say that it is something else, it moves the
     account of the date the same way, and its day is from 5 days before the date to 30 days after: one of the same payee,
     whatever its amount; or one of anybody whose amount rule 4 of `ENG-008` takes, for an income, and for a bill when all of it
     is of the category of the series. What a count of the cash could not explain never is, nor a fee. An entry that may be the
     one of two dates is asked about for both, and takes the place of one estimate only: as many estimates give way as there
     are dates that can each have an entry of their own. The app asks about the nearest
     one first: "Is this it?". A yes settles the date with it. After a no it is not asked about again. Until
     then such an income is not added to what can be spent, and such a bill is still taken off.
- **Test vectors:**
  1. Salary of usually 2 400,00 on the 28th, open. The 27th → neither asked about nor counted. The 28th, and any day after →
     asked about, +240000 in the balance.
  2. The same, put off to the 29th. The 28th → neither. From the 29th on → asked about, not counted. Put off to the 26th,
     from an earlier reminder → as in vector 1.
  3. The switch is off, the 28th → asked about, not counted. The same for an income that nobody counts on, for a price in
     another currency. The account was closed → not asked about.
  4. `asked_from` is the 29th → never asked about, never counted.
  5. An electricity bill of usually 80,00, open since yesterday → −8000 in the balance. An entry of 96,40 of its payee today →
     the date is settled, nothing is counted.
  6. The same bill; a refund of 5,00 → the date stays open and counted. A payment of 12,00 to the payee → still asked about, with
     that payment, and not counted; the user says that it is something else → counted again. At most 200,00 was given, and 190,00
     was paid → settled.
  7. Checked amounts 2 310,00, 2 290,00 and 2 305,00 for a usual 2 400,00 → 2 305,00 is said (396 basis points). 2 390,00,
     2 380,00 and 2 385,00 → nothing. Two amounts → nothing.
  8. The salary of vector 1; 1 100,00 comes from its payer on the 30th, or 2 315,00 from another name → asked about with that entry,
     not counted. 45,00 from another name → counted.
  9. Cash wages of usually 300,00 on the 28th; the cash is counted on the 28th or later → asked about, not counted.
  10. The bill of vector 5, of the category "Energy"; 96,40 is spent in that category with nobody named → asked about with that
     entry, not counted. In another category or in none, or 12,00 → counted.
- **Source:** DCN-037

### ENG-036 — What the weekly review asks
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Transaction`, `TransactionSplit`, `Category`, `Series`, `SeriesTerms`, `Rating`
- **Inputs:** the purchases of the week before with what each cost, less what came back of it; the subscriptions with their first
  and last days; what the user answered; `today`; the first day of the user's week.
- **Outputs:** the purchases to ask about; the month whose use is asked about; what one use cost; two months in a row without
  any use.
- **Rules:**
  1. The purchases of the seven days before this week are asked about, all through this week. Then they are not any more.
  2. A purchase can be asked about when every part of it is of a category of nature "discretionary" (`GRD-008`), it is no history
     (`GRD-016`), it settles no date of a series, what it cost and what came back of it are known, and that is at least 20
     whole units of its own currency. One that has its answer stays when that is not
     known any more, and no amount is said of it.
  3. At most five, the largest first, in whole units whatever the currency: no rate is needed to put them in order. One that was
     answered or passed keeps its place, so nothing new comes up behind it.
  4. Passing is an answer that says nothing. It is counted nowhere.
  5. The use of a subscription is asked about for the last whole month, when it ran from the 15th of it at the latest to its last
     day, and its switch is on. It ran from its first date on. A first date that is less than a period after the day it was
     recorded is a renewal: it ran since that day at the latest. A trial begins on its first date. What was over and began
     again leaves a gap before its new first date, and so does a date that moved far: a month with 15 days of it is not
     asked about. What comes only once is not asked
     about, nor is one whose account is closed.
  6. What one use cost is the price of a month, the twelfth of what it costs in a year at the price that held on the last day
     of the month asked about, divided by the number of uses, to the nearest minor unit. It is said only when the user gave a number above zero.
  7. "Never", or zero uses, for two months in a row is not used. The last of the two is the month asked about, or the one before
     while that one has no answer.
- **Test vectors:**
  1. 19,99 EUR → no. 20,00 EUR, 20,000 TND and 20 JPY → yes, and 19,999 TND → no.
  2. On the week of Monday 2026-12-21: 14 to 20 December are asked about, the 13th and the 21st are not.
  3. Seven purchases that can be asked about → the five largest.
  4. Four of five are answered and a larger one is typed later → it is asked about in place of the fifth. One of 5,00 that was
     answered before most of it came back keeps its place.
  5. In December, November is asked about. A subscription from 2026-11-15 on → yes, from the 16th on → no. One that ended on
     2026-11-30 → yes, on the 29th → no.
  6. 13,49 a month and 4 uses → 337. No use, or "often" → nothing.
  7. October and November never → not used, also in January while December has no answer; no more in February. November alone, or
     October never and November often → used.
- **Source:** DCN-015

### ENG-037 — The days of a month
- **Phase:** MVP-1
- **Basis:** pocket (every account of the currency, on budget or not, for what was recorded)
- **Data:** `Transaction`, `TransactionSplit`, `Category`, `Series`
- **Inputs:** the entries of the month, as `ENG-029` takes them; the planned dates of `ENG-010`; `today`.
- **Outputs:** for each day and each currency, money in and money out; for each day to come, what is planned in and out; the
  days that hold something that is in none of these figures.
- **Rules:**
  1. What was recorded on a day is counted by the rules of `ENG-029`, for that day alone. So the days until today add up to
     the figures of the month.
  2. An entry that is dated after today counts on its own day, and changes nothing of the days until today: a purchase of
     yesterday that is expected back tomorrow still cost what it cost. Of what comes back beyond a purchase, the part
     that is here today keeps its day, and what is dated after it adds only the rest.
  3. Planned out = the dates of bills, at their usual amount. Planned in = the income the user counts on, and the income
     that waits for its amount (`ENG-035`). What is late is planned today. A date that was paid is recorded, and not
     planned any more.
  4. In no figure, and marked: a move between own accounts, a repayment, an income nobody counts on or that is not waited for
     any more, what has no rate, and what is in another currency.
  5. What is planned is known for 45 days (`ENG-010`). The calendar opens no month after the one of that last day, and says
     which day it is.
  6. With the figures of a month come how many entries and how many planned dates are missing from them for want of a rate,
     and how many amounts in them may still move.
- **Test vectors:**
  1. 12,00 and 8,00 of food on the 3rd, a salary of 2 000,00 on the 5th → 3rd: out 20,00; 5th: in 2 000,00; the days add up to
     the month.
  2. A purchase of 50,00 on the 3rd, 50,00 back on the 9th → 3rd: 0; the 9th has a mark. 60,00 back → 9th: in 10,00.
  3. Today is the 22nd. That purchase was made on the 20th, and the 50,00 are dated the 27th → 20th: out 50,00.
  4. A rent of 700,00 on the 28th, a move to savings on the 29th and an income nobody counts on on the 30th → 28th: planned
     out 700,00; the 29th and the 30th have a mark.
  5. A bill of 30,00 that was due on the 20th and is not paid → planned out 30,00 today.
- **Source:** DCN-030

### ENG-038 — What was paid for each person
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Transaction`, `TransactionSplit`, `Person`
- **Inputs:** the entries of a calendar month in one currency, the names of their parts, what was paid back (`LED-011`).
- **Outputs:** a sum for each name, one for what has no name, and how many entries have no known amount.
- **Rules:**
  1. What counts, and on which day, is what counts as money out of `ENG-029`. So the sums of a month, the one without a name
     included, add up to its money out.
  2. What was paid back for a purchase lowers its parts as in `LED-011`, and with them the sums of their names.
  3. A refund and a fee have no name.
  4. Names come by their sum, the largest first, then by name. What has no name comes last.
- **Test vectors:**
  1. 40,00 for Lea and 60,00 without a name → Lea 40,00, no name 60,00; money out 100,00.
  2. One purchase of 30,00 in one category, 18,00 for Lea and 12,00 for Sami → Lea 18,00, Sami 12,00.
  3. 50,00 for Lea in March, 20,00 of it paid back in April → March: Lea 30,00. April: nothing.
  4. 40,00 for Lea and a refund of 10,00 → Lea 40,00, no name −10,00; money out 30,00.
- **Source:** DCN-039

### ENG-039 — Whether the card of an account was used this month
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `Account`, `Transaction`, `Category`
- **Inputs:** the rule of the account, the day the user said it was done, the payments of the account until `today` with what was said of
  each, a month, `today`.
- **Outputs:** done, by which entry or by the user's word, or not; and the entries of the month of which it is not known.
- **Rules:**
  1. Only what is dated in the month, and not after today, can make it done. Nothing does for a month to come.
  2. What could: money that left by a purchase, one that waits for its rate too, and the part of a purchase of another
     account that this one covered (`LED-014`). With `purchase_or_withdrawal`, a transfer to a cash account too. Never a fee,
     an entry of the category of bank fees, money that came in, any other transfer, nor what takes off money that has passed (`ENG-034`).
  3. A purchase makes it done when it was paid by card. The text of the bank comes first, when it tells: what the bank takes for
     itself ("CB COTISATION", "FRAIS") tells nothing; a withdrawal is one, whatever else the text says ("CB RETRAIT 12/12"), then a direct debit, a transfer or a cheque is no card, then a card is one. Else what the
     user said of it. Else the last answer the user gave, in the 365 days before it, of a payment from the same account: of
     the same series when it settles a date of one, else to the same name among those that settle none. An entry without
     either has no earlier answer. A withdrawal makes it done where the rule takes one, a transfer to cash or not.
  4. Of a purchase that none of these tells, it is not known: it makes nothing done, and it is asked about.
  5. The first one that makes it done, by day then by when it was written, is the one that is said. An entry comes before the user's word.
  6. The user's word holds for the calendar month of its day.
- **Test vectors:**
  1. `purchase`, today 20 January; a purchase by card on the 4th → done, by it. The same dated the 25th → not done.
  2. Only a purchase by card of 31 December → not done.
  3. A purchase of which nothing was said on the 3rd → not done, and it is asked about. The user says "by card" → done, by it. The
     next month, another to the same name → done, by it, without a question.
  4. Rent said "not by card" on the 4th → not done, no question. The rent of the next month → the same.
  5. A withdrawal on the 5th: `purchase` → not done, no question; `purchase_or_withdrawal` → done, by it.
  6. The user said it was done on 7 January → done on the 31st, not done on 1 February.
  7. A meal card pays 25,00 of 32,00 and this account covers 7,00, by card → done, by that purchase.
  8. The bank's own fee of 9,00, in the category of bank fees → not done, no question.
  9. From a file, "PRLV SEPA EDF" → not done, no question; "CB CARREFOUR" → done, by it.
  10. Today 31 January, the month of February → not done, no question.
  11. Said "by card", and the text of the bank is "PRLV SEPA EDF" → not done, no question.
  12. A phone bought at Orange on the 4th, by card; the bill of Orange, a series, on the 9th of the next month → not done, and
     it is asked about. Said "not by card", the next one is not either.
  13. An expense "CB RETRAIT DAB" → the same as vector 5.
- **Source:** DCN-040

### ENG-040 — Which account to pay with
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Account`, `Transaction`, `Category`
- **Inputs:** the accounts of one currency that are not archived nor blocked, of type cash, current, card or wallet, of the same person, in the user's order; for
  each, its balance when it is known, what it still pays on that day (`ENG-033`), what is left with a last day (`ENG-034`), whether its card must still be used
  this month (`ENG-039`), and whether it already paid such a purchase; the day of the purchase, its amount once typed, `today`. An entry that is being changed is
  left out of all of them, with what covers it.
- **Outputs:** the accounts in order, each with its reasons, and whether the first one has a reason to be first.
- **Rules:**
  1. First, an account with money whose last day is from that day to 60 days later, the nearest day first; then one whose card must still be used
     this month, the dearest fee first and one without a known fee last; then one with a most per day or that works in some
     places; then the others, in the user's order. Equal ones stay in the user's order.
  2. An account that pays nothing on that day comes last, with why. So does one whose balance is known and is zero or less,
     except a card without limits: what it spent may be taken later.
  3. An account with a most per day, or that works in some places only, comes after the ones without limits unless it already paid such a purchase
     in the last 365 days: one to the same name when it works in some places only, one of the same category or of its group
     otherwise. That is said. Without a name, or a category, it has not. So does, once the amount is typed, an account that
     cannot pay all of it while no other pays the rest: what it pays that day, or its known balance, is less.
  4. All its reasons are told, not only the one that placed it: what is lost after which day, what the month costs otherwise, what it still pays today,
     where it works.
  5. An account has a reason to be first when it is placed by one of the first three cases of rule 1, and rules 2 and 3 do not hold it back.
  6. Money past its last day, on the day of the purchase or today, is no reason. The card that must be used is a reason only for a purchase dated in the month of today.
- **Test vectors:**
  1. A meal card with a most of 25,00 per day and 40,00 until 28 February, a current account, 10 January, food, which the card already paid → the
     meal card, "40,00 are lost after 28 February".
  2. The same for clothes, which the card never paid, or without a category → the current account first; no reason.
  3. Two current accounts, the second needs a payment and costs 9,00 otherwise → the second.
  4. Two need one, 3,00 and 9,00 → the one of 9,00.
  5. The meal card on a Sunday when it does not work → last, because of the Sunday.
  6. The second account of vector 3 was used by card on the 4th → the user's order, no reason.
  7. A gift card that works at one shop and holds 0,00, which paid that shop before → last, nothing left.
  8. The same with 30,00 left, at another shop → after the current account; at that shop → first.
  9. The meal card of vector 1 holds 40,00 without a last day → first, because it only works for some purchases.
  10. Vector 3 for a purchase dated in the month before → the user's order, no reason.
  11. Vector 3, the second account holding 0,00 → last, nothing left. Holding 5,00 for 60,00 → after the first, no reason. Its
     balance not known → first.
  12. The meal card of vector 9 for 32,00, without another account for the rest → after the current account; with one → first.
- **Source:** DCN-040

### ENG-041 — What a person owes
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Transaction`, `TransactionSplit`, `LoanChange`
- **Inputs:** for one person and one currency, the loans and returns, each with its day, when it was written and its amount, above zero when it was given by
  the user; the starts and what was settled, each with its day and its amount; `today`.
- **Outputs:** what is owed today, what is expected after today, the lines in order, each with what was owed after it, and the pairs.
- **Rules:**
  1. The amount is the one that was typed: in another currency than that of the account, the original one. So nothing owed waits for a rate, or moves with one.
  2. Owed today is the sum of all that is dated today or before. Above zero the person owes the user, below zero the user owes the person. What is dated later
     is expected, and said apart.
  3. Order: by day, then by when it was written, then by identifier: the lines of one file were written at one moment. Each line says what was
     owed after it, or what will be when its day is to come. A line after which nothing is owed says so.
  4. Given while the user owes nothing is "lent"; received while the person owes nothing is "borrowed". Received while the person owes is "came back"; given
     while the user owes is "given back". One that goes past zero is called by what it did first.
  5. A line that pays back is the pair of an earlier one of the other direction when it has its exact amount, and no other one of that amount, since nothing was
     owed last or since what is owed changed sides, is without a pair. Both say it, with the day of the other. Two that fit are not certain: no pair. A pair changes no sum.
  6. What was settled pays back nothing: it is in no pair.
  7. A loan may have been a gift when it was lent, today or before, since nothing was owed last, is without a pair, and is no more than what was owed
     after each line from its own to the last: less was still out at a time when it is more, so a part of it came back or was owed the other way. Several may be one together when the same is
     true of all of them at once. None may be, and nothing can be settled, while a line with a day to come is written.
- **Test vectors:**
  1. Given 200,00 on 3 January; received 200,00 on 12 March → owed 0,00, settled on 12 March, one pair.
  2. Given 100,00 and 50,00; received 100,00 → owed 50,00; the 100,00 are a pair.
  3. Given 50,00 twice; received 50,00 → owed 50,00, no pair.
  4. Received 300,00 → -300,00, "borrowed"; given 100,00 → -200,00, "given back".
  5. Given 200,00; today 10 January, received 200,00 dated 1 February → owed 200,00, expected -200,00; on 1 February → owed 0,00.
  6. A start of 80,00, given 20,00, settled -100,00 → owed 0,00. The loan of 20,00 is deleted → -20,00.
  7. Given 100,000 TND from an account in euro, its rate not known → owed 100,000 TND.
  8. Given 50,00; received 80,00 → -30,00, "came back"; given 30,00 → 0,00, "given back".
  9. Nothing → nothing is owed, no line.
  10. Given 100,00 in January and 50,00 in March; received 50,00 in April → owed 100,00; only the loan of January may have been a gift.
  11. A start of 80,00, given 50,00, received 60,00 → owed 70,00; the loan of 50,00 may have been a gift. Of vector 5, on 10 January: none.
  12. Given 50,00 in January; received 30,00 in February; given 40,00 in March → owed 60,00; only the loan of March may have been a gift.
  13. Given 50,00 in January; received 80,00 in February; given 100,00 in March → owed 70,00, and none may have been a gift: part of what was given in March
      paid a debt. Received 50,00 in April → owed 20,00, no pair.
- **Source:** DCN-041

### ENG-042 — What an event cost
- **Phase:** MVP-1
- **Basis:** rate of the day
- **Data:** `Event`, `Transaction`, `TransactionSplit`, `FxRate`
- **Inputs:** the event; its expenses and their fees, with what came back for each (`LED-011`); the stored rates; `today`.
- **Outputs:** what was spent and what is to come, by category; what was paid in each currency; what is left, and for each day; the rates used and the entries that are left out.
- **Rules:**
  1. What an expense cost in the currency of the event: what its account paid when that is the currency of the account; otherwise its price when it was typed in that
     currency; otherwise what its account paid, converted at the reference rate of its own day (`ENG-002`). The total then says "about", and the rate: one for a currency
     when all its expenses used the same, otherwise "at the rate of each day". It says "about" as well while an amount it rests on is an estimate (`CUR-003`).
  2. What came back is taken off as in `LED-011`. An expense costs never less than zero, and what came back beyond it is no part of the event.
  3. An expense to which rule 1 gives no worth is left out of the total, and the event says how many: no rate is known for its day, or its account waits for
     one and its price is not in the currency of the event. Money that came back and has
     no known worth is not taken off, and the event says so as well.
  4. Spent is what is dated today or before. What is dated later is to come, and said apart.
  5. Left is the planned amount less what was spent and what is to come. Below zero it is not "left": the event says by how much it is above what was planned.
  6. For each day: what is left divided by the days from today, or from the first day when that is later, to the last day, both counted, rounded down to the smallest unit of the
     currency. None after the last day, or when nothing is left.
  7. The categories add up to what was spent: each expense is rounded once, and its parts share it (largest remainder). The largest comes first, then by name.
  8. What was paid in each currency is the price as it was typed, less what came back in proportion, without a conversion. It is said when any of it is in another currency than the event.
- **Test vectors:**
  1. An event in euro, 900,00 planned, 19 December to 3 January; today 22 December; 320,40 EUR, and 400,000 TND paid by an account in dinar at 1 EUR = 3,3353 TND → spent
     440,33; left 459,67; 35,35 for each of 13 days; paid 320,40 EUR and 400,000 TND.
  2. 66,706 TND typed and paid by an account in euro for 20,15 EUR → 20,15 in an event in euro, without a conversion; 66,706 in an event in dinar.
  3. 100,00, of which 30,00 came back → 70,00. 120,00 came back → 0,00.
  4. 1 284,60 spent of 1 200,00 planned → 84,60 above; nothing for each day.
  5. 300,00 planned, 1 to 10 June; today 20 May; 60,00 paid on 15 May, 40,00 dated 5 June → spent 60,00, to come 40,00, left 200,00, 20,00 for each of 10 days.
  6. 10,00 in dinar without a rate, and 5,00 EUR → spent 5,00, one left out.
  7. One expense of 100,000 TND divided 33,333, 33,333 and 33,334, worth 29,98 EUR → the three categories add up to 29,98.
  8. A fee of 1,20 taken for an expense of 40,00 of the event → spent 41,20.
  9. No expense → spent 0,00; with 300,00 planned over 10 days that begin today, 30,00 for each.
  10. 66,706 TND typed on an account in euro that waits for the rate → 66,706 in an event in dinar; left out of one in euro.
  11. 20,15 EUR that an account in euro is thought to have paid for 66,706 TND, before the bank says it → "about 20,15" in an event in euro.
- **Source:** DCN-042

### ENG-043 — Moving in from a former app's own backup
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `ImportBatch`, `ImportTouched`, `Transaction.former_category`, `Transaction.external_ref`, `Category.system_key`, `Account.opening_balance_minor`
- **Inputs:** what the backup of another app holds: accounts, categories in two levels, rows, repeating entries; the day of the import; the accounts and categories that are here;
  what the user confirmed.
- **Outputs:** what each row is; a proposal for each old category, person, gift, event, double and repeating entry; then a plan: the entries to write, what each account holds, and what is owed.
- **Rules:**
  1. Each account is taken in the currency the backup gives it, and becomes one of the same currency that is here, or a new one, of the kind that its name says (cash, savings, card), or else its group. Its opening balance is zero on the day of its first row, but for what was
     removed (rule 20): the rows are all there is.
  2. A row is money spent, money that came in, a transfer whose two sides are named by the file, or a correction of a balance. A correction is neither spent nor earned: it moves the balance and
     has a line of its own, "not explained".
  3. A transfer of which the two sides differ in one currency is written for the smaller amount, and the difference is a correction. Two currencies keep both amounts.
  4. What was typed in another currency than the one of its account is the price, and what the account paid is known.
  5. Left out, and listed with the reason: a row of zero, one dated after the day of the import, a transfer from an account to itself or without its other side, a row whose kind, day, amount or
     account cannot be read, and an amount that no entry can hold. Both sides of a transfer are left out together.
  6. An old category is proposed a category in this order: one that is here under the same name; its whole name in the list of common names; a word of its name; the words of `ENG-026`; the
     general name of a group; the proposal of its group; a new category with its own name, when it has 10 rows or 2 % of what was spent in its currency; otherwise no category. What came in and what went
     out are two questions. The user can send one text of an old category elsewhere. Under somebody, or where no category was found, a text of 3 words at most is
     proposed one by the same names, unless it says that something is still to be looked at. An old category that is a word of the names of two accounts is somebody: what went out is for them.
  7. A category named after loans, and each one under it, is lent and borrowed money (`LED-020`), with the person that the category names. Rows that name nobody stay loans, with somebody to be named.
     Two names that are equal without case, accents and what stands in brackets are one person. Two of 6 letters or more that differ by one letter are proposed as one, never joined without a yes.
  8. A loan that says a birth, a wedding or a gift is proposed as a gift, ticked. One that says nothing is proposed without a tick, when 5 people or more gave within 60 days, and nothing had been
     lent to that person in the year before. What was ticked stays listed, whatever is said afterwards, and counts in nobody's loans. Both ways in show this list: what is owed rests on it.
  9. Everybody starts settled at the last day of the file, except those the user marks as still owing or owed, in the currency that was lent. What was lent here since is not settled with it.
     What was written here as "owed before the app" up to that day goes: the history has it. The user sees each such sum before the yes. Two names are one person here when they are equal without case, accents
     and signs.
  10. An old category that names a wedding, an engagement, a birth, a trip, a pilgrimage or a move is proposed as an event. Trips are cut where 45 days or more lie between two rows; one of fewer
     than 3 rows is not ticked.
  11. Two rows of one day, account, amount, category and text may be one typed twice; so may money given to somebody that also arrived on an account with their name, 3 days away at most: the user sees them. One that is taken out is written as a correction, for the other app counted it in its balance.
     A correction is no double. One that is ticked and is a double no more is counted again.
  12. A repeating entry is proposed from its next date that is not before the import, at the pace the backup gives: every week, 4 weeks, month, 6 months or year. One that is filed under a loan, or whose
     pace, day, amount or account is not known, is listed for the user to set.
  13. Habits are learned from the first day of the months in which most expenses are in the currency of today (`ENG-026`), when there are 3 months of it and 3 before it. The user can change that day, or choose that nothing is
     learned. No figure of what is usual rests on an entry from before that day, nor, when nothing is learned, on any that was brought in: categories from words, the usual amount at a place, the usual week,
     the month of a budget, what is bought often, a stay that is noticed.
  14. Every entry that is here is taken out, but for the later ones (rule 22): the other app is the truth. One is the same as a row of the file when account and amount are equal and the day is the same, or one day away. As many here
     as there are paired in order; otherwise it is "several possible". An entry that stays and that paid back one that goes now pays back its row, or is named as a loss. What the user added to it goes to its row: receipt, payee, person, parts, tags, note, event, and the date of the series it paid.
  15. Everything is written at once. An account that would not hold what the file says stops the import, and nothing is written. It is refused as well when the ledger changed since the
     user saw what would happen, and when such an import is there already.
  16. Undo puts every row back as it was, but for what the user changed since in rows that the import did not make. It also takes back what was confirmed, counted, settled or said to be gone at
     its last day since the import on what it brought, and says so, never what was said before it; an expense that a bank or the user wrote, and that was said to have taken off what was past, stays and says so no more. A statement that completed a row of the import, or that brought again one that was taken out, typed ones as well, is undone first; so is the import, before a statement
     that was there before it.
     An account that the import made and that was used since stays, with its sum; so does what somebody owed before, while a later loan or return rests on it. The app says what stays. A later import knows again the
     accounts and the people of the one before, whatever their name is now, and with whomever a person was made one. A person is known by what says in the file that it is them: a category of loans, a row, a category or a text that was for somebody; never by the name alone, for
     two may have changed names. Who is here keeps the name that they have here, in the corrections too: another name is given in the app. Somebody new of the file can become one of them; two who are here are made one in the app. Where the user
     now says that a row, a category or a text is of somebody else, it is, and it stays so when that import is undone. Of two that were made one in the app, what was settled of one stays settled, until the user says of both what is owed. The user can
     say that they are several again: who is here stays the one of that name, or else the first, and a loan that names nobody goes back to whom the user gave it. The page says when a part of what somebody owes is settled, and counts it at a touch.
  17. After the import, an entry that was taken out can be brought back one by one, but for those that a row of the file stands for.
  18. There are two ways in. A clean start writes no row: each account begins with what it holds today, the balance of the file with the later entries that are here (rule 22), or the one the user typed. One that is made opens
     today. One that is here keeps its entries and its first day, and its opening balance moves by what is missing; when that was not known, its first day is the one of its earliest entry. An account whose
     balance moves forgets its last statement and its counts. The accounts that are closed in the other app are left out, and can be taken in.
  19. In a clean start, who still owes or is owed is written as "owed before the app" (`LED-020`), one sum in each currency. When something is open with them here already, both are shown, the user says what is owed in all, and the
     difference is written. What comes back is offered, not ticked, and takes a category that is here, or none.
  20. What the user removes is not written: a category, one of its texts, a person, an account. What its rows moved goes into the opening balance of each account that stays, so that the balance of today is the same. When an account is
     removed, so does each transfer between it and another one; what was lent from it is still lent, and is written as owed before the app. What comes back on it is not offered.
     A clean start has no list of categories: one that was removed from the history is not removed there, for who owes what is asked of each person. The gifts among loans are listed in both ways in, those of an account that stays out too.
  21. What the user makes one becomes one: accounts of one currency, whose transfers between each other then go, and whose entries that come back between each other are not offered; categories; people; events; what comes back, of which one stays, under
     the name the user gave. A name that the user gave is the name written. Two accounts that are each one of here already are not made one: the money of the second would stay beside the sum of both. An event of which every row is removed
     is none.
  22. The day of the import is the one on which the file was first read: what was still to come then is not written later, when the same file is picked again. An entry that is here, that is no row of the file, and that
     is dated after its last day is later than the file; so is one of its last day that was written after the file was first read. Nothing of the other app says anything of it: it stays. Typed balances are asked again on another day, and, as what is owed in all, once an import was written: they were true before it.
- **Test vectors:**
  1. 2 000,00 in, 45,20 out, 200,00 moved to another account, and a correction of 7,50 down → 1 747,30 on the first account, 200,00 on the other; spent 45,20; not explained −7,50.
  2. 100,00 leave and 98,50 arrive, both in euro → a transfer of 98,50 and a correction of −1,50 on the account that sent.
  3. 10,00 EUR paid, typed as 33,500 TND → the price is 33,500 TND, known.
  4. A row of 0, one of tomorrow, a transfer with one side → three left out, each with its reason; no balance moves.
  5. `Loan › Karim`: 100,00 given, 60,00 came back → two loans with Karim, settled. Marked as still owing → 40,00.
  6. `Nora`, a word of the accounts `Nora 1` and `Nora 2`: 40,00 out → for Nora. 5,00 in → for nobody.
  7. 20,00 that came in under `Loan › Karim` with the text `Naissance` → proposed as a gift, ticked.
  8. Two rows of 12,00 on one day, same account, category and text → the second is shown as a double. Taken out → the balance stays, 12,00 less is spent.
  9. A bill every month whose next date was 3 November, imported on 10 January → its first date is 3 February.
  10. An entry of 12,00 on 5 May here, and a row of 12,00 on 6 May in the file → the same. Two rows of 12,00 on 5 May → several possible.
  11. The real balance of an account is typed as 9,00 and the file gives 10,00 → a correction of −1,00 on the day of the import.
  12. Undo → every row of the ledger is what it was before.
  13. Clean start: 1 747,30 and 200,00 in the file, nothing here → two accounts that open today with these sums, no entry, nothing spent.
  14. Clean start on an account that is here, opened with 50,00 on 1 December, 20,00 spent since; the user says that it holds 100,00 today → its opening balance is 120,00, still on 1 December.
  15. The category `Bets`, 300,00 out and 80,00 in on one account, is removed → its opening balance is −220,00, its balance of today is that of the file, and nothing of it is spent.
  16. An account is removed to which 200,00 went from another one → the other one opens with −200,00.
  17. Two accounts of 10,00 and 5,00 become one, 30,00 went from the one to the other → 15,00, and no transfer.
  18. The file ends on 31 December. Here: 12,00 on 31 December, a row of the file; 9,00 on 31 December, written before the file was read; 7,00 on 31 December, written after; 8,00 on 3 January → the first two go, the others stay, and the
     balance is that of the file less 15,00.
  19. Karim owes 50,00 in the file, and 20,00 that were lent here; the user says 70,00 in all → 50,00 owed before the app. 50,00 in all → 30,00.
  20. Clean start on 31 December with 100,00; an account renamed, 30,00 spent and 10,00 of a debt of 40,00 paid back in January; undone; the history with the same file on 1 February → the account of the file less 30,00 plus 10,00, under its new
     name, and 30,00 still owed.
  21. Nothing is learned → 200 rows of groceries on 30 weeks say no usual week, no usual amount and no category.
  22. Clean start on 31 December: Karim owes 40,00. He is given another name here, and 10,00 come back in January; undone; the history with the same file → 30,00, under the new name alone.
  23. Karim owes 40,00 in the file, which ends on 31 December. Here: 9,00 and, with Omar, 7,00 owed before the app; 10,00 that Karim gave back on 2 January; 6,00 lent to Sami on 3 January → shown before, and true after: Karim 30,00,
     Sami 6,00. Shown as going: 9,00 and 7,00.
  24. Two who came in with the file, Karim and Sami: here Karim becomes `Karim Ali` and Sami becomes `Karim`; undone; the file again → what was with Karim is with `Karim Ali`, what was with Sami is with `Karim`.
  25. A card whose 20,00 were said to be gone at their last day, before the import; an import brings a row on that card, and is undone → the 20,00 are still gone.
  26. Karim owes 40,00 and Sami, who borrowed 25,00, is settled; imported; Karim gives 10,00 back and Sami is made one with him here; undone; the file again → Karim owes 30,00, not 55,00.
- **Source:** DCN-043, DCN-045. The layout is that of a real backup of 31 December 2026, read on that day.

### ENG-044 — Which accounts are to be checked this month
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Account`, `CashCount`, `Transaction`
- **Inputs:** for each account in use: the day of its last check, whether what it confirmed still agrees, what it holds, how many recent entries nothing confirmed, when it was written; `today`.
- **Outputs:** for each one: to check, checked, or nothing to check.
- **Rules:**
  1. The last check is the later of the last statement and the last count. An opening balance that the user gave is a check of its day. One dated
     after tomorrow was written while the clock of the phone was ahead: it checked nothing.
  2. An account is checked when its last check is of this month or of the last day of the month before, when most statements close. One that no longer agrees is to be checked all the same: what the
     statement held was changed, or what was there when the cash was counted, or the opening balance. An entry that was found since, and that the count held, changes nothing of it. One that was
     found since, dated before the count, and that the count did not hold does: one of the two is wrong. What was written later and is of the day of the count may have come before it or after it: the count holds
     when all that is dated before it, and some or none of these, make exactly what was counted. What is dated after it is not in it, unless an earlier count of a later day held it: the phone
     went west, and the day began again.
  3. Otherwise it is to be checked when something moved since: an entry dated up to today that no statement holds; for cash, one dated after the last count, or written after it. An
     entry that was history when it was written (`GRD-016`) is no movement, nor one that waits for a rate, nor what the opening balance holds.
  4. An account that was never checked is to be checked too when it holds something. One that was written down this month is not, unless it no longer agrees: what it holds was typed
     or brought in a moment ago. An account that is closed never is.
  5. The card of the first page and the reminder come from one day of the month on, the 3rd: what was paid by card in the last days is at the bank by then. The user can check on any day.
- **Test vectors:**
  1. Today 5 February. A statement of 31 January, and 3 expenses since → checked. A statement of 30 January → to check.
  2. A statement of 20 December and nothing since → nothing to check. An expense of 2 February since → to check.
  3. Never checked, written in January, holds 50,57 → to check. Holds 0 and never moved → nothing to check.
  4. Written on 4 February, with entries → nothing to check; on 3 March → to check.
  5. Cash counted on 10 January; an expense dated 8 January typed on 20 January → to check.
  6. An entry that the statement of 1 February confirmed is deleted on 4 February → to check.
  7. 400 entries of past years brought by a file, the account at zero → nothing to check.
  8. An opening balance of 1 February, 3 expenses since → checked.
  9. The last statement is dated 6 February and the clock of the phone says 5 February → checked.
  10. Cash counted at 43,00 on 4 January; an expense of 2 December that was there then goes from 5,00 to 9,00 → to check, in January and in February. Back to 5,00 → checked.
  11. The same, and 10,00 bought later on 4 January → checked; the expense of December changes → to check.
  12. Cash counted at 50,00 on 4 January, as the app said; the day after, a forgotten expense of 20,00 of 20 December is typed → to check.
  13. The same, with 20,00 withdrawn later on 4 January and a forgotten expense of 5,00 → to check.
  14. An expense of 5,00 planned for 10 January; cash counted at 50,00 on 4 January, then at 50,00 on 5 January → checked, on 5 January and on 10 January.
- **Source:** LED-022

### ENG-045 — What a bill cost through time
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `SeriesTerms`, `Occurrence`, `Transaction`
- **Inputs:** the dates of a series with what paid each one; the payments of its category that settle no date of any series; `today`.
- **Outputs:** its prices, each with the day it began and the change from the one before; or the range of an amount that varies; and the last twelve months against the twelve before.
- **Rules:**
  1. A price is what was charged, in the currency of the price (`ENG-008`): a rate changes none. What was paid in a trial is no price, nor what is unknown or only estimated in that currency. When the currency of the
     price changes, the prices of the former one are another list, and nothing compares the two.
  2. Payments one after the other at the same price are one price. One single payment at another price, after which the former one came back, is said apart, "once", and is no change.
  3. The change is in the currency and in percent, as in `ENG-008` rule 7.
  4. Before its first paid date, or its first date when none is paid yet, the same bill is looked for one period after the other, going back: among the payments of the same account, category and
     direction that settle nothing, one within the days of `ENG-008` rule 4 around the date the period gives. In the days from one period to the next it must be the only one of the same name, or, when none
     has that name, the only one at all, and without a name. Its amount is from half to twice that of the next one. The first period without one ends the search. Nothing is looked for when it comes back
     by weeks: two dates are too near to be told apart. These are said to be found, never to be known.
  5. Of an amount that varies, and of one of which only what the account gave is known (`ENG-008`): the lowest, the highest and the average of the last twelve payments, from three on.
  6. What it cost in the twelve months up to the one of its last paid date is compared with the twelve before when both hold the same number of paid dates, by the month they were due, and at least one. While what was paid
     for one of them is not known, nothing is compared.
- **Test vectors:**
  1. 73,36 twice, then 84,20 three times, then 116,83 → three prices; +10,84 and 14,78 %, then +32,63 and 38,75 %.
  2. 9,99, 9,99, 14,99, 9,99 → one price, 9,99, and 14,99 once.
  3. 9,99 USD each month, at a rate that moves → one price.
  4. A trial at 0, then 11,99 → one price.
  5. Followed since March at 84,20; 73,36 on the same day of January and of February, same account and category, alone in their month → two prices, the first one found.
  6. The same, and another payment of 20,00 of that category in February → one price: February has two, and no name tells.
  7. An electricity bill that varies: 40,00, 55,00, 70,00 → lowest 40,00, highest 70,00, average 55,00.
  8. 12 payments of 10,00, then 12 of 12,00 → 144,00 against 120,00. With 11 in the first year → not compared.
  9. Every week at 10,00, followed since March, and 10,00 each week of February → one price, nothing found.
  10. A yearly bill due on 2 January, paid on 5 January 2026 and on 28 December 2026 for 2027, today 10 January 2027 → one in each year.
- **Source:** OBL-010
