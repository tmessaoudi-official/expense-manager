# 04 — Intelligence

Everything in the app that explains, warns, proposes or answers. It is built from four kinds of item:

| Kind | What it is | Where it appears |
|---|---|---|
| **Guardrail** (`GRD`) | A rule every other item here must respect, with a build-time test | Nowhere: it constrains the rest |
| **Insight** (`INS`) | A fact worth knowing, with its drill-down | Home, insight feed, month in review |
| **Suggestion** (`SUG`) | An insight plus one action and an estimated impact | Insight feed |
| **Question pattern** (`QRY`) | A question the app can answer from the ledger | Ask screen |

How they are computed is in [03-engines.md](03-engines.md). All of them work on the device, with no model, no
network and no paid service, in every planned phase (`DCN-021`). The evidence behind the choices is research
`08-intelligence.md`.

Reading a receipt and proposing a category are capture features, not items of this chapter. They are specified
in `CAP-007`, `RUL-004`, `ENG-025` and `ENG-026`, and the guardrails below bind them too.

## 1. How an item reaches the screen

1. An engine computes **facts** (`ENG-017`): a value, its currency and basis, the period, the count of data
   points behind it, and a stored query that returns the rows.
2. An item's **trigger** is a condition on facts. No facts, no item.
3. The item's **text** is a template in French and English with named placeholders. The app fills each
   placeholder with a fact. A template never contains a digit of its own.
4. Insights go straight to their place. Suggestions pass through the lifecycle of `ENG-018`: dedupe, order,
   weekly cap, the user's switches.
5. Everything shown can be opened to see the transactions behind it, and "why am I seeing this?" lists the
   facts and the rule.
6. History is not news. A transaction recorded more than 14 days after its own date counts in every fact, and
   is never what an item is about (`GRD-016`).

Text examples below are in English and use sample values in braces to show the placeholders.

## 2. Guardrails

Each guardrail has a test that runs in the build. The tests live in the work packages named in
[07-delivery.md](07-delivery.md).

### GRD-001 — Every figure is a fact
- **Rule:** No text shown to the user contains a number that is not a fact from the registry with a working
  drill-down.
- **Check:** `guard_no_free_digits` scans every template in every language for a digit outside a placeholder,
  and renders every item against a fixture to check each placeholder resolves and each drill-down returns rows.

### GRD-002 — No provider, no product
- **Rule:** No item names, ranks or links to a bank, card, exchange or transfer service, lender, insurer,
  investment or any other financial product or provider. The only link an action may open is the cancel link the
  user saved themselves.
- **Check:** `guard_no_provider_names` checks every template against a deny-list of provider and product terms,
  and checks that the closed list of actions of `ENG-018` contains no action that opens an external address
  other than the user's own.

### GRD-003 — No timing signal on exchange rates
- **Rule:** No item says or implies when to convert money, that a rate is good or bad, or that it will move.
  Rates are shown as dated reference values only.
- **Check:** `guard_no_fx_timing` checks every template for timing and judgement terms next to rate facts
  ("now", "wait", "good rate", "better", "cheaper", and their French forms), and fails on any trigger that reads
  a rate's change over time.

### GRD-004 — Facts, not advice
- **Rule:** Text states what the ledger shows and what an action would change. It never says "you should",
  never gives tax, legal, investment, credit or insurance advice, and never says something is suitable for the
  user.
- **Check:** `guard_wording` checks every template in every language against a list of forbidden forms
  ("you should", "we recommend", "tu devrais", "vous devriez", "il faut", "conseil", "suitable", "adapté à").

### GRD-005 — One currency per figure
- **Rule:** Every figure carries its basis. Amounts of different currencies are never added, compared or
  ranked by amount. A combined figure is a display value labelled with its rate basis. One exception: the zakat total
  (`DCN-031`), on its own page, at the rate of each day and labelled as an estimate.
- **Check:** `guard_basis_declared` fails when an item has no basis, when a fact is built from rows of two
  currencies, or when a template shows a combined figure without the basis placeholder. It also fails when the zakat
  total is read outside its page.

### GRD-006 — Not enough data means silence
- **Rule:** An item below its minimum data is not shown. Its place shows the cold-start state, which says what
  is missing. No item ever shows a guess.
- **Check:** `guard_min_data` runs every item against fixtures just below and just at its floor: below, the item
  must be absent and the cold-start text present; at the floor, the item must appear.

### GRD-007 — "Saved" only when the ledger proves it
- **Rule:** The words "saved" and "bought back" are used only for verified proof entries. An estimate is called
  an estimate. A category that costs less is an "observed change".
- **Check:** `guard_verified_wording` fails when a template uses those words and is not bound to a proof entry
  in state `verified`.

### GRD-008 — Only discretionary spending is questioned
- **Rule:** A suggestion to spend less, a rating prompt or a value insight only ever concerns categories of
  nature "discretionary". Rent, health, food staples and other fixed or essential costs are never questioned.
- **Check:** `guard_discretionary_only` runs each such item against a fixture of fixed and essential spending
  and requires that nothing is produced.

### GRD-009 — Quiet by default
- **Rule:** At most three new suggestions a week without an urgency date. Suggestions and insights never push.
  The only pushes are the notification items of [05-ux.md](05-ux.md).
- **Check:** `guard_weekly_cap` replays a fixture of 20 candidates over four weeks and checks the cap, and
  checks that no code path from an insight or suggestion reaches the notification scheduler.

### GRD-010 — The user can switch any of it off
- **Rule:** Every suggestion type and every prompt has a switch. A type dismissed three times in a row goes
  quiet for 90 days.
- **Check:** `guard_type_switch` checks that every suggestion item has a row in the settings screen and that a
  disabled type produces nothing.

### GRD-011 — Nothing leaves the phone
- **Rule:** No intelligence item and no capture feature makes a network request or sends data anywhere, in any
  planned phase. The receipt reader runs on the phone and contacts nobody. The one thing of the ledger that may leave the
  phone is a sealed backup, to the user's own Google Drive, once they asked for it (`TRU-008`).
- **Check:** `guard_no_network` runs every engine, every item, a receipt read and a file import with a network
  layer that fails the test on any request.

### GRD-012 — Estimates look like estimates
- **Rule:** A forecast, an estimated impact and an estimated conversion are marked as such. A range is called a
  "typical range" and never a probability or a confidence level.
- **Check:** `guard_estimate_labels` fails when a template shows a forecast or estimate fact without the
  estimate marker, or uses the words "probability", "chance", "confidence" or "sure".

### GRD-013 — Calm tone
- **Rule:** No blame, no alarm, no streaks, no scores, no comparison with other people. A problem is stated with
  what can be done about it. A warning may be seen, by a colour, an icon and a figure (`DCN-033`): it says what is so, and
  never judges it.
- **Check:** `guard_tone` checks every template against a list of forbidden terms ("overspent", "bad", "fail",
  "streak", "score", "other users", and their French forms) and for exclamation marks.

### GRD-014 — Country rules stay in their country
- **Rule:** An item that depends on a country's rules is shown only for spending in that country, and only when
  that country's rule pack is enabled. Its figures come from dated parameters with their source.
- **Check:** `guard_jurisdiction_scope` runs country-bound items against spending in another country and
  requires that nothing is produced.

### GRD-015 — No paid service, no cloud model
- **Rule:** The app depends on nothing that costs money to run and on no model or recognition service outside
  the phone. The only hosts it may contact are the public exchange-rate sources and the Google Drive of the user, which
  is free and asked for (`DCN-034`). A model that runs on the phone
  at no cost is not forbidden, but nothing may require one (`DCN-021`).
- **Check:** `guard_no_paid_service` fails the build when the dependency list holds a package from the
  deny-list (cloud model clients, hosted recognition clients, analytics, crash upload, advertising, and
  recognition kits that report usage to their publisher), when the network allow-list holds a host that is
  neither of these, or when the Android or iOS manifest declares a key for such a service.

### GRD-016 — History is not news
- **Rule:** A transaction recorded more than 14 days after its own date counts in balances, budgets, matching,
  duplicate detection, typical values and category learning. It is never the subject of a prompt, an insight,
  a suggestion, a reminder or a notification (`DCN-027`). What a limit of the running period has left is said for any
  expense the user types into that period (`BUD-009`): that is about now. A file that is brought in says nothing of the kind.
- **Check:** `guard_history_inert` imports a fixture of 2,000 history rows that holds a doubled charge, an
  unusual amount, a price rise on a recurring charge and discretionary purchases. It requires no prompt, no
  insight, no suggestion and no scheduled notification, and it requires that typical values and category words
  are no longer empty.

## 3. Insights

### INS-001 — Low point ahead
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Occurrence`
- **Trigger:** Always, on the home screen, once the pocket has an account.
- **Text:** "Lowest point: {low_amount} on {low_date}, after {main_outflow} and before {next_income}."
- **Min data:** One on-budget account and one upcoming occurrence.
- **Cold start:** "Add your bills and your next income to see what is coming."
- **Drill-down:** The occurrences between today and the low point.
- **Guardrails:** GRD-001, GRD-005, GRD-012

### INS-002 — Shortfall expected
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Occurrence`, `PocketSetting.buffer_minor`
- **Trigger:** `ENG-010` reports `shortfall expected` or `at risk` for a pocket.
- **Text:** "Your {currency} pocket is expected to be {shortfall_amount} short on {low_date}." With `at risk`:
  "Your {currency} pocket may dip below your buffer around {low_date}."
- **Min data:** One upcoming outflow larger than the balance left at that date.
- **Cold start:** Absent.
- **Drill-down:** The payments due before the low point, largest first.
- **Guardrails:** GRD-001, GRD-005, GRD-012, GRD-013

### INS-003 — Budget pace
- **Phase:** MVP-1
- **Basis:** line currency
- **Data:** `BudgetLine`, `TransactionSplit`
- **Trigger:** A budget line is `runs out` or `over` (`ENG-011`).
- **Text:** Over: "{category}: over the limit by {excess}." Runs out: "{category}: at this month's pace, runs out on
  {run_out_date}." A limit of the year names its year. What was spent and the limit stand on the page it opens.
- **Min data:** A quarter of the period elapsed.
- **Cold start:** The line shows spent and remaining only.
- **Drill-down:** The splits counted in the line this period.
- **Guardrails:** GRD-001, GRD-005, GRD-012, GRD-013

### INS-004 — Price change on a recurring charge
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `SeriesTerms`, `Transaction`
- **Trigger:** `ENG-008` rule 9. The user keeps the new price at one touch, and it is not said again.
- **Text:** "{series} went from {old_price} to {new_price} ({change_percent}). Over a year that is {yearly_difference}."
- **Min data:** One paid occurrence at the agreed price and one at the new price, both in the charge currency.
- **Cold start:** "Tell us the currency this is billed in to watch its price."
- **Drill-down:** The two occurrences and their transactions.
- **Guardrails:** GRD-001, GRD-005

### INS-005 — Exchange-rate effect on a foreign charge
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `SeriesTerms`, `Transaction`
- **Trigger:** A foreign-currency series whose price is unchanged cost at least 3 % more or less on the account
  than last time. The payment is of the last 30 days, and is not history.
- **Text:** "{series} is still {charge_price}. It cost {account_amount} this time instead of {previous_account_amount}
  because of the exchange rate."
- **Min data:** Two paid occurrences with both the charged and the account amount.
- **Cold start:** Absent.
- **Drill-down:** The two occurrences.
- **Guardrails:** GRD-001, GRD-003, GRD-005

### INS-006 — What a conversion cost
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Conversion`, `FxRate`, `Transaction.fee_of_id`
- **Trigger:** On the entry: a cross-currency transfer or a realised foreign purchase is saved with a reference rate.
  On a card: those of the last 30 days cost something together, once for each month that has one. History and estimates
  are left out.
- **Text:** On the entry: "Against the reference rate of {rate_date} ({rate_source}), this cost {cost_amount}
  ({cost_percent}), plus {fee_amount} in fees." On the card: "{count} conversions in {days} days, fees included:
  {cost_amount} more than at the reference rate", with one sum for each currency, and "Cost not known yet for {unknown}
  others" for those without a rate, or with a fee that has none or is still an estimate: they are in no sum.
- **Min data:** A reference rate on or before the date.
- **Cold start:** "Cost unknown: no reference rate for that date."
- **Drill-down:** The two legs, the fee rows and the rate used. Of the card: the conversions of the same 30 days, under
  the same sums.
- **Guardrails:** GRD-001, GRD-002, GRD-003, GRD-005

### INS-007 — Unusual amount at a familiar payee
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Transaction`, `Payee`
- **Trigger:** A payment of the last 30 days is "unusual" for its payee (`ENG-016` rule 2), and more than usual by
  at least a quarter. Less than usual is said to nobody. What came back of a payment is taken off first. A payment
  is judged by those before it, never by a later one. An occasional expense is neither judged nor counted.
  While one is typed, nothing is said of a day more than 14 days ago (`GRD-016`), nor of an entry a part of which came
  back.
- **Text:** "{payee}: {amount} on {day}, while you usually pay about {typical_amount} there, based on {count}
  payments." While one is typed, before it is saved: "You usually pay about {typical_amount} there."
- **Min data:** Six earlier payments to that payee in the same currency.
- **Cold start:** Absent.
- **Drill-down:** The payment and the earlier ones its typical value rests on. They follow the ledger: once a
  correction makes the payment ordinary, the page says that nothing is left to point out.
- **Guardrails:** GRD-001, GRD-005, GRD-006, GRD-013

### INS-008 — Possible double charge
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Transaction`
- **Trigger:** Two or more transactions of the last 30 days with the same payee, amount and account, each at most
  2 days after the one before, whatever their state: a day is all that is known of most of them. They are one insight.
  A habit is none: that amount was paid there on two other days of the two weeks before. One the user called normal is
  not said again.
- **Text:** "{payee}: {count} payments of {amount} between {first_date} and {last_date}: one may have been typed or
  charged twice." The app does not know which of the two happened, so it accuses nobody.
- **Min data:** Two such transactions.
- **Cold start:** Absent.
- **Drill-down:** The two transactions.
- **Guardrails:** GRD-001, GRD-005, GRD-013

### INS-009 — What subscriptions add up to
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Series`
- **Trigger:** At least two active subscriptions.
- **Text:** "{count} subscriptions: {monthly_total} a month, {yearly_total} a year." One line per charge currency.
  A week counts 52 times in a year, a trial at the price after it, and the month is a twelfth of the year.
- **Min data:** Two active series of kind subscription.
- **Cold start:** "Add your subscriptions to see what they add up to."
- **Drill-down:** The subscriptions, largest first.
- **Guardrails:** GRD-001, GRD-005

### INS-010 — Due this week
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Occurrence`
- **Trigger:** At least one occurrence due in the next 7 days, today included. What comes in, or moves between two
  accounts, is left out, and so is an amount that is to be checked: it has its own card. An amount charged in another currency stands beside the others, never added.
- **Text:** "{count} payments this week, {total} in all. Next: {next_name} on {next_date}." One line per pocket.
- **Min data:** One upcoming occurrence.
- **Cold start:** "Nothing due this week.", or, when a payment of before today is still open, that nothing else is due
  and how many are open.
- **Drill-down:** The occurrences of the week.
- **Guardrails:** GRD-001, GRD-005

### INS-011 — How complete the picture is
- **Phase:** MVP-1
- **Basis:** none
- **Data:** `ImportBatch`, `TransactionSplit.category_id`, `CashCount`
- **Trigger:** An account's coverage is under 80 %, or more than 10 transactions are uncategorised, or a cash
  account has not been counted for 30 days, or since it was opened. A transaction is uncategorised when a part of it
  has no category; history, transfers, fees, repayments and the entries of a closed account are left out. Put away, that
  one comes back once there are 10 more. Once 10 or fewer are left, that it was put away is forgotten.
- **Text:** "{account}: the app knew {coverage_percent} of your last statement." "{count} transactions have no
  category." "{account} was last counted {days} days ago."
- **Min data:** One import, or one uncategorised transaction, or one cash account.
- **Cold start:** Absent.
- **Drill-down:** The unmatched lines, the uncategorised transactions, or the cash account.
- **Guardrails:** GRD-001, GRD-013

### INS-012 — Detected recurring charge
- **Phase:** MVP-2
- **Basis:** charge currency
- **Data:** `Transaction`, `Payee`
- **Trigger:** `ENG-020` proposes a series.
- **Text:** "{payee} looks like a {period} charge of {amount} ({count} payments)."
- **Min data:** The floors of `ENG-020` rule 1.
- **Cold start:** "The app looks for repeating charges once it has a few weeks of history."
- **Drill-down:** The transactions the proposal rests on.
- **Guardrails:** GRD-001, GRD-005, GRD-006

### INS-013 — Month in review
- **Phase:** MVP-2
- **Basis:** pocket
- **Data:** `TransactionSplit`, `Category`
- **Trigger:** A budget period ends.
- **Text:** "{period}: {total_out} out, {total_in} in. Biggest: {top_category} ({top_amount})." Then, per category
  that moved: "{category}: {amount}, against a typical {typical_amount} — observed change."
- **Min data:** One complete period for the totals; three complete periods for the comparison with typical.
- **Cold start:** Totals only, with "Comparisons start after three full months."
- **Drill-down:** The splits of the period, by category.
- **Guardrails:** GRD-001, GRD-005, GRD-006, GRD-007, GRD-013

### INS-014 — Value by category
- **Phase:** MVP-2
- **Basis:** account currency
- **Data:** `Rating`, `TransactionSplit`
- **Trigger:** A discretionary category or payee has at least 8 rated purchases.
- **Text:** "{category}: {worth_amount} on purchases you rated worth it, {regret_amount} on ones you rated regret
  ({count} rated)."
- **Min data:** Eight rated purchases in the category and currency.
- **Cold start:** "Rate a few more purchases to see this ({count} of {needed})."
- **Drill-down:** The rated purchases, grouped by rating.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-006, GRD-008

### INS-015 — Own price index
- **Phase:** MVP-2
- **Basis:** charge currency
- **Data:** `SeriesTerms`, `Transaction`
- **Trigger:** `ENG-023` has a basket of at least 3 series.
- **Text:** "Your recurring charges in {currency} cost {change_percent} more than a year ago. Most of it:
  {top_series} ({top_difference})."
- **Min data:** Three series each paid now and about a year ago.
- **Cold start:** "This appears once three of your recurring charges are a year old."
- **Drill-down:** Each series with its amount then and now.
- **Guardrails:** GRD-001, GRD-005, GRD-006

### INS-016 — Goal progress
- **Phase:** MVP-2
- **Basis:** pocket
- **Data:** `Goal`, `Occurrence`
- **Trigger:** An active goal.
- **Text:** "{goal}: {saved} of {target}. At {per_period} a month you reach it on {projected_date}."
- **Min data:** A goal with a linked savings series.
- **Cold start:** "No plan yet: link a regular transfer to this goal."
- **Drill-down:** The paid and upcoming contributions.
- **Guardrails:** GRD-001, GRD-005, GRD-012

### INS-017 — A stay in another currency
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Transaction`, `Event`
- **Trigger:** Expenses typed in one and the same currency, which is not the usual one, at least 5 of them on at least 3 different days, with no more than 4 days
  between two of them; the last one is not older than 30 days, and no event holds any day of the stay. Those that settle a date of a
  series, or whose shop is that of a series, fees, and what was recorded as history are left out.
- **Text:** "You have been paying in {currency} since {first_day}: {count} expenses. Keep them together as an event?" When the last one is more than 4 days old: "You paid in
  {currency} from {first_day} to {last_day}: {count} expenses."
- **Min data:** The usual currency: that of more than half of the expenses of the 180 days before the stay, of at least 20. Those of a series and the
  history count there.
- **Cold start:** None: nothing is said.
- **Drill-down:** The form of an event: a trip, with the first day, the last one when the stay is over, and the usual currency.
- **Guardrails:** GRD-001, GRD-005, GRD-006, GRD-010, GRD-016

## 4. Suggestions

Each suggestion has one action from the closed list of `ENG-018` rule 8, an estimated impact where one
exists, and a statement of how it is proved afterwards.

### SUG-001 — A trial is about to turn into a paid plan
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `SeriesTerms.trial_ends_on`, `SeriesTerms.amount_minor`, `Payee.cancel_url`
- **Trigger:** The trial of a series ends within 3 days.
- **Text:** "{series} becomes {price} a {period} on {trial_end}."
- **Action:** "I cancelled it" ends the series (`end_series`); "Keep it" accepts the price (`accept_price`). A
  saved cancel link is offered beside both.
- **Impact:** The price for a year, labelled as an estimate.
- **Proof:** `series_ended`, verified when no charge arrives.
- **Min data:** A trial end date and the price after the trial.
- **Cold start:** Absent.
- **Drill-down:** The series.
- **Guardrails:** GRD-001, GRD-002, GRD-004, GRD-007, GRD-012

### SUG-002 — Last day to cancel is near
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Series.notice_period_days`, `Series.commitment_ends_on`, `Rating.use_level`, `Rating.use_count`
- **Trigger:** A subscription's cancel-by date is within 14 days, and the user said they plan to cancel it, or
  that they never used it in the last month they answered for (`ENG-036`). The reason that is given says which.
  An answer counts while the weekly review is on.
- **Text:** "{series}: {cancel_by_date} is the last day to cancel before it renews for {price}."
- **Action:** "I cancelled it" (`end_series`), or "Remind me on {cancel_by_date}" (`plan_cancel`).
- **Impact:** The renewal price, labelled as an estimate.
- **Proof:** `series_ended`.
- **Min data:** A notice period or commitment end, and the user's own answer or stated plan.
- **Cold start:** Absent.
- **Drill-down:** The series, its ratings and its last charges.
- **Guardrails:** GRD-001, GRD-002, GRD-004, GRD-007, GRD-008, GRD-012

### SUG-003 — A price went up
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `SeriesTerms`, `Transaction`
- **Trigger:** `INS-004` on a subscription or bill.
- **Text:** "{series} now costs {new_price} instead of {old_price}: {yearly_difference} more a year."
- **Action:** "Keep at the new price" (`accept_price`), or "I plan to cancel" (`plan_cancel`).
- **Impact:** The yearly difference, labelled as an estimate.
- **Proof:** `series_ended` if the user later ends it; nothing is claimed otherwise.
- **Min data:** As `INS-004`.
- **Cold start:** Absent.
- **Drill-down:** The occurrences before and after.
- **Guardrails:** GRD-001, GRD-002, GRD-004, GRD-005, GRD-012

### SUG-004 — A subscription that is not used
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Rating.use_level`, `Series`
- **Trigger:** The user answered "never", or no use at all, to the usage check two months in a row for the same
  subscription (`ENG-036` rule 7), and did not say that they plan to cancel it. Not while `SUG-002` is said of it, nor
  for 90 days after it was answered. It is, when that kind is switched off or paused, unless it was answered.
- **Text:** "You said you did not use {series} in {month_one} or {month_two}. It costs {price} a {period}."
- **Action:** "I plan to cancel" (`plan_cancel`), or "I cancelled it" (`end_series`).
- **Impact:** The price for a year, labelled as an estimate.
- **Proof:** `series_ended`.
- **Min data:** Two consecutive usage answers of "never".
- **Cold start:** Absent.
- **Drill-down:** The answers and the charges.
- **Guardrails:** GRD-001, GRD-002, GRD-004, GRD-007, GRD-008, GRD-012

### SUG-005 — A savings transfer falls just before a shortfall
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Occurrence`, `Series`
- **Trigger:** `INS-002` with `shortfall expected`, and an unpaid occurrence of a savings series is due before
  the low point in the same pocket. A savings series is a transfer to an account of the type savings, no other.
- **Text:** "Your {currency} pocket is expected to be {shortfall_amount} short on {low_date}. A {saving_amount}
  transfer to {saving_name} is due on {saving_date}."
- **Action:** "Skip this one" (`skip_occurrence`). The series itself is unchanged.
- **Impact:** None claimed: the money is moved later, not saved.
- **Proof:** None. The horizon shows the new low point at once.
- **Min data:** A shortfall and a savings occurrence before it.
- **Cold start:** Absent.
- **Drill-down:** The payments before the low point.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-012, GRD-013

### SUG-006 — A charge that looks doubled
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Transaction`
- **Trigger:** `INS-008`.
- **Text:** "{payee} charged {amount} twice, on {first_date} and {second_date}."
- **Action:** "It is a mistake" marks the second as awaiting a refund (`mark_duplicate`); "Both are right"
  dismisses it for that pair.
- **Impact:** The amount, once, labelled as an estimate until refunded.
- **Proof:** `refund_received`, verified when the credit arrives.
- **Min data:** As `INS-008`.
- **Cold start:** Absent.
- **Drill-down:** The two transactions.
- **Guardrails:** GRD-001, GRD-002, GRD-004, GRD-007

### SUG-007 — Money you are still waiting for
- **Phase:** MVP-1
- **Basis:** account currency
- **Data:** `Transaction.is_reimbursable`, `Transaction.repays_transaction_id`
- **Trigger:** A purchase marked "I expect this back" is not repaid in full, and nothing came back for 30 days.
- **Text:** "{amount} from {date} ({payee}) has not come back yet. {count} such amounts are open: {total}."
- **Action:** "It came back" links the repayment (`mark_reimbursed`), or "Remind me in two weeks".
- **Impact:** None claimed: it is the user's own money.
- **Proof:** None.
- **Min data:** One purchase awaiting repayment for 30 days.
- **Cold start:** Absent.
- **Drill-down:** The open amounts.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-007

### SUG-008 — A yearly charge is coming
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `Series`, `Occurrence`
- **Trigger:** A yearly or quarterly series of at least a tenth of the pocket's typical monthly spending is due
  in 2 to 6 months and no savings series is linked to it. Until typical spending is known: any yearly series.
- **Text:** "{series}: {amount} is due on {due_date}. Putting aside {per_month} a month from now covers it."
- **Action:** "Set it aside" creates a monthly savings series ending on the due date (`create_series`).
- **Impact:** None claimed: it spreads a cost, it does not reduce it.
- **Proof:** None. The horizon shows the smoother line.
- **Min data:** One yearly or quarterly series with a future occurrence.
- **Cold start:** Absent.
- **Drill-down:** The series and its past occurrences.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-012

### SUG-009 — Turn a detected charge into a tracked one
- **Phase:** MVP-2
- **Basis:** charge currency
- **Data:** `Transaction`, `Series`
- **Trigger:** `INS-012` with a confidence of at least 6000.
- **Text:** "{payee} looks like a {period} charge of {amount}. Track it to see it in your forecast."
- **Action:** "Track it" creates the series (`create_series`).
- **Impact:** None claimed.
- **Proof:** None.
- **Min data:** As `INS-012`.
- **Cold start:** Absent.
- **Drill-down:** The transactions.
- **Guardrails:** GRD-001, GRD-005, GRD-006

### SUG-010 — A limit for a category that has none
- **Phase:** MVP-2
- **Basis:** line currency
- **Data:** `BudgetLine`, `TransactionSplit`, `Category.nature`
- **Trigger:** `ENG-021` rule 1 on a category with no line.
- **Text:** "{category}: typically {typical_amount} a {period} over {count} {period}s. Set that as its limit?"
- **Action:** "Set the limit" (`set_budget_line`), effective next period.
- **Impact:** None claimed.
- **Proof:** None.
- **Min data:** Three complete periods with spending in the category and currency.
- **Cold start:** Absent.
- **Drill-down:** The category's spending per period.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-006

### SUG-011 — A limit that never fits
- **Phase:** MVP-2
- **Basis:** line currency
- **Data:** `BudgetLine`, `TransactionSplit`
- **Trigger:** `ENG-021` rule 3.
- **Text:** "{category}: the limit is {limit}, and you typically spend {typical_amount}. Change the limit to
  {proposed_limit}?"
- **Action:** "Change the limit" (`set_budget_line`), effective next period.
- **Impact:** None claimed.
- **Proof:** None.
- **Min data:** Four complete periods with the line in force.
- **Cold start:** Absent.
- **Drill-down:** Spent against limit for the last four periods.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-006

### SUG-012 — Put a verified saving toward a goal
- **Phase:** MVP-2
- **Basis:** pocket
- **Data:** `Suggestion`, `Goal`, `Series`
- **Trigger:** A proof entry becomes verified, the user has an active goal in the same currency, and the pocket's
  horizon is `clear`.
- **Text:** "{series} is confirmed gone: {baseline} a {period}. Add it to {goal}? You would reach it on {new_date}
  instead of {old_date}."
- **Action:** "Add it" raises the goal's savings series by that amount (`assign_goal`).
- **Impact:** The goal date moves; no saving is claimed twice.
- **Proof:** The existing proof entry.
- **Min data:** A verified proof entry and a goal with a savings series.
- **Cold start:** Absent.
- **Drill-down:** The proof entry and the goal's contributions.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-007

### SUG-013 — A payee whose purchases you often regret
- **Phase:** MVP-2
- **Basis:** account currency
- **Data:** `Rating`, `Transaction`, `Category.nature`
- **Trigger:** At least 5 rated purchases at one payee in a discretionary category in 90 days, at least 60 % of
  them rated "regret".
- **Text:** "You rated {regret_count} of {count} purchases at {payee} as regret: {regret_amount} in {window_days} days."
- **Action:** "Show them" opens the purchases (`open_target`). The app proposes nothing further.
- **Impact:** None claimed.
- **Proof:** None.
- **Min data:** Five rated purchases at the payee.
- **Cold start:** Absent.
- **Drill-down:** The rated purchases.
- **Guardrails:** GRD-001, GRD-004, GRD-006, GRD-008, GRD-013

### SUG-014 — A usual amount that is no longer usual
- **Phase:** MVP-1
- **Basis:** charge currency
- **Data:** `SeriesTerms`, `Transaction`
- **Trigger:** `ENG-035` rule 6, on a bill, a subscription or an income.
- **Text:** "{series}: the last {n} were about {new_amount}, and you count on {old_amount}."
- **Action:** "Count on {new_amount}" (`accept_price`).
- **Impact:** None claimed: it is a better guess, not a saving.
- **Proof:** None.
- **Min data:** 3 checked amounts since the price was agreed.
- **Cold start:** Absent.
- **Drill-down:** The payments it was read from.
- **Guardrails:** GRD-001, GRD-005, GRD-006

## 5. Question patterns

Parsing and running are `ENG-022`. Every answer shows the interpreted question as chips and opens its rows.

### QRY-001 — Can I afford it?
- **Phase:** MVP-1
- **Basis:** pocket
- **Data:** `Occurrence`
- **Ask:** A form, not a sentence: amount, currency, date. In step 2 the sentences "can I afford {amount}" and
  "est-ce que je peux dépenser {amount}" open the same form filled in.
- **Answer:** "After {amount} on {date}: safe-to-spend goes from {sts_before} to {sts_after}, and your lowest point
  from {low_before} to {low_after} on {low_date}." Then the state: clear, at risk, or shortfall expected.
- **Min data:** One on-budget account in the pocket.
- **Cold start:** While spending is still being learned, the answer covers bills only and says so.
- **Drill-down:** The horizon with and without the purchase.
- **Guardrails:** GRD-001, GRD-004, GRD-005, GRD-012

### QRY-002 — How much did I spend on something?
- **Phase:** MVP-2
- **Basis:** account currency
- **Data:** `TransactionSplit`, `Category`, `Payee`, `Tag`
- **Ask:** "how much did I spend on {subject} {period}", "combien j'ai dépensé en {subject} {period}".
- **Answer:** "{subject}, {period}: {total} in {count} purchases." One line per currency.
- **Min data:** None.
- **Cold start:** "Nothing recorded for {subject} in {period}."
- **Drill-down:** The splits counted.
- **Guardrails:** GRD-001, GRD-005

### QRY-003 — How much is left in a budget?
- **Phase:** MVP-2
- **Basis:** line currency
- **Data:** `BudgetLine`, `TransactionSplit`
- **Ask:** "how much is left for {category}", "combien il me reste en {category}".
- **Answer:** "{category}: {remaining} left of {limit} until {period_end}."
- **Min data:** A budget line for the category.
- **Cold start:** "{category} has no limit yet."
- **Drill-down:** The splits counted in the line.
- **Guardrails:** GRD-001, GRD-005

### QRY-004 — What is due?
- **Phase:** MVP-2
- **Basis:** pocket
- **Data:** `Occurrence`, `Series`
- **Ask:** "what is due before {date}", "what is due this week", "qu'est-ce qui tombe avant le {date}".
- **Answer:** "{count} payments before {date}: {total}." One line per pocket, then the list.
- **Min data:** None.
- **Cold start:** "Nothing is due before {date}."
- **Drill-down:** The occurrences.
- **Guardrails:** GRD-001, GRD-005

### QRY-005 — What do my subscriptions cost?
- **Phase:** MVP-2
- **Basis:** charge currency
- **Data:** `Series`
- **Ask:** "what do my subscriptions cost", "combien coûtent mes abonnements".
- **Answer:** As `INS-009`.
- **Min data:** One active subscription.
- **Cold start:** "No subscriptions recorded yet."
- **Drill-down:** The subscriptions.
- **Guardrails:** GRD-001, GRD-005

### QRY-006 — Compare two periods
- **Phase:** MVP-2
- **Basis:** account currency
- **Data:** `TransactionSplit`, `Category`
- **Ask:** "{subject} this month vs last month", "{subject} ce mois vs le mois dernier".
- **Answer:** "{subject}: {total_a} in {period_a}, {total_b} in {period_b} ({difference})."
- **Min data:** Spending in at least one of the two periods.
- **Cold start:** "Nothing recorded for {subject} in either period."
- **Drill-down:** The splits of both periods.
- **Guardrails:** GRD-001, GRD-005, GRD-007

### QRY-007 — The last or the largest
- **Phase:** MVP-2
- **Basis:** account currency
- **Data:** `Transaction`, `Payee`
- **Ask:** "when did I last pay {payee}", "biggest purchases {period}", "mes plus grosses dépenses {period}".
- **Answer:** "Last payment to {payee}: {amount} on {date}." Or the five largest of the period.
- **Min data:** None.
- **Cold start:** "No payment to {payee} found."
- **Drill-down:** The transactions.
- **Guardrails:** GRD-001, GRD-005

### QRY-008 — What did conversions cost?
- **Phase:** MVP-2
- **Basis:** account currency
- **Data:** `Conversion`, `FxRate`
- **Ask:** "what did conversions cost me {period}", "combien m'ont coûté les conversions {period}".
- **Answer:** "{count} conversions in {period}: {cost_total} against the reference rate, {fee_total} in fees." One
  line per currency. Conversions with no reference rate are counted separately as "cost unknown".
- **Min data:** One conversion with a reference rate.
- **Cold start:** "No conversion recorded in {period}."
- **Drill-down:** The conversions.
- **Guardrails:** GRD-001, GRD-002, GRD-003, GRD-005

### QRY-009 — Free-form questions
- **Phase:** Later
- **Basis:** none
- Not planned. A question in free words turned into a plan in the same vocabulary. It could return only through a model that runs on the phone at no cost (`DCN-021`).

## 6. What is deliberately not here

| Idea | Why not |
|---|---|
| "You could save by switching to …" | Names a product or provider (`GRD-002`) |
| "Convert now" or "wait for a better rate" | A timing signal (`GRD-003`) |
| A spending score, streaks, badges | No evidence of lasting benefit; conflicts with `GRD-013` (research 08 §E) |
| Comparing the user with other people | The app has nobody else's data, and should not |
| "You saved 80 € on groceries" | A lower month is regression to the mean, not proof (`GRD-007`) |
| A yes or no to "can I afford it?" | Hides the uncertainty; the consequences are the answer |
| Push notifications for insights | Only just-in-time, actionable alerts showed a benefit (research 08 §E) |
| A cloud model that reads receipts, sorts expenses or writes the text | It costs money per use and sends the user's data off the phone (`DCN-021`, `GRD-015`) |
| A category applied on thin evidence | A wrong category corrupts every budget and insight after it; below the floor the app offers choices and applies nothing (`ENG-026`) |
| Questions about a purchase from last year | Imported history is for learning, not for prompting (`GRD-016`) |
