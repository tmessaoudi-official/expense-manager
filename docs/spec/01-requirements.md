# 01 — Requirements

Every requirement of the first build has acceptance criteria that a test or a person can check. Items of v1 and
later are at feature level: a title, a phase and a short description.

"Same" in the `iOS` field means the behaviour is identical on iPhone.

## 1. Foundations

### FND-001 — The project builds for Android and iPhone
- **Phase:** Foundations
- **Data:** none
- **Android:** A debug and a release build are produced by one command and by the build server.
- **iOS:** The same code builds for iPhone on the build server, unsigned. Installing it waits until step 1 is done
  (`DCN-029`).
- **Acceptance:**
  1. Given a clean checkout, when the documented setup command is run, then the tests pass and an Android
     package is produced without manual steps.
  2. Given a macOS build machine with the pinned toolchain, when the iOS build command is run, then an iPhone build is
     produced without manual steps.
  3. The Flutter version and every package version are pinned as listed in [06-architecture.md](06-architecture.md);
     a build with another version fails with a clear message.
- **Source:** DCN-001; research 06 §2.2

### FND-002 — Money is whole minor units with a currency
- **Phase:** Foundations
- **Data:** `Currency.storage_exponent`
- **Android:** One `Money` type holds an integer and a currency code. Conversion and rounding follow `ENG-002`.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-002` passes.
  2. A static check fails the build when a floating-point type is used for an amount or a rate, or when a literal
     division or multiplication by 100 or 1000 appears in money code.
  3. Adding or comparing two amounts of different currencies is a compile-time or run-time error, never a result.
- **Source:** research 07 §3.e

### FND-003 — Encrypted database with tested migrations
- **Phase:** Foundations
- **Data:** `Household`, `Member`, `Setting`
- **Android:** The database file is encrypted. Its key is random, created on first start and kept in the
  Android Keystore.
- **iOS:** Same, with the key in the Keychain, not included in device backups.
- **Acceptance:**
  1. Opening the database file with a plain SQLite tool fails.
  2. Every schema version has a migration test that starts from the previous version's exported schema.
  3. Changing a column in a copy of the schema makes the migration tests fail.
  4. Every synced table has the five sync columns of [02-data-model.md](02-data-model.md) §1.2.
- **Source:** research 05 §2, 03 §3

### FND-004 — Currency table generated from the standards
- **Phase:** Foundations
- **Data:** `Currency`, `CurrencyFormat`
- **Android:** The currency seed is generated at build time from the pinned ISO 4217 list and CLDR version.
- **iOS:** Same
- **Acceptance:**
  1. TND has exponent 3, EUR 2, JPY 0, CLF 4; IQD stores 3 decimals and displays 0.
  2. A test fails when the generated seed differs from the committed one.
  3. The 13 codes without a minor unit have `is_accountable = 0` and cannot be chosen for an account.
- **Source:** research 07 §3.a

### FND-005 — Amounts are displayed correctly in each locale
- **Phase:** Foundations
- **Data:** `CurrencyFormat`, `Member.locale`, `Member.digits_style`
- **Android:** Amounts are formatted from `CurrencyFormat`, never from the device's default formatter alone.
- **iOS:** Same
- **Acceptance:**
  1. 14500 millimes shows as "14,500 DT" in `fr-TN`; 1450 cents shows as "14,50 €" in `fr-FR`.
  2. The dinar is never shown with the symbol "din".
  3. In a right-to-left locale the direction marks of the pattern are kept, checked by a golden-image test.
- **Source:** research 07 §2

### FND-006 — Amounts are parsed by currency, not by device locale
- **Phase:** Foundations
- **Data:** `Currency.storage_exponent`, `Member.current_country`
- **Android:** Every place that reads an amount from text uses `ENG-004`.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-004` passes, as a table-driven test over a corpus file.
  2. An ambiguous parse is echoed in words before it can be saved.
- **Source:** research 07 §3.c

### FND-007 — The stack is proven before features are built
- **Phase:** Foundations
- **Data:** none
- **Android:** A throwaway app proves the encrypted database, a migration, a background task and a local
  notification work together [VERIFY: VER-001].
- **iOS:** The same app builds for iPhone. The proof on a real one comes after step 1 (`DCN-029`).
- **Acceptance:**
  1. The proof's result is written down as go or no-go with the versions used.
  2. On no-go, the fallback named in [06-architecture.md](06-architecture.md) is taken before any feature work.
- **Source:** research 03 §10, 06 decision D1

### FND-008 — App shell, navigation and two languages
- **Phase:** Foundations
- **Data:** `Setting`
- **Android:** The four tabs and the add button of [05-ux.md](05-ux.md) exist with empty states. The interface
  is in French and English and follows the system setting, with a choice in Settings. The light or dark theme
  follows the system setting too.
- **iOS:** Same, with the platform's own back gesture and safe areas.
- **Acceptance:**
  1. Every visible string comes from a translation file; a test fails on a hard-coded string in a widget.
  2. Light and dark themes both meet a contrast of 4.5 to 1 for text and controls.
  3. Layouts do not assume left-to-right: a test renders each screen in a right-to-left test locale without
     overflow.
- **Source:** DCN-019; research 04 §2.15

## 2. Ledger

### LED-001 — Accounts
- **Phase:** MVP-1
- **Data:** `Account`, `PocketSetting`
- **Android:** Create, edit, reorder and archive accounts of type cash, current, savings, card, wallet or loan,
  each with one currency, a country, an opening balance and an on-budget switch. An account can say whom it belongs
  to.
- **iOS:** Same
- **Acceptance:**
  1. The currency of an account cannot be changed once it has a transaction, the balance of a statement or a count
     of cash; the field explains why.
  2. Creating the first account in a new currency creates that currency's pocket.
  3. An archived account disappears from pickers and pockets and keeps its history.
  4. Balances follow `ENG-001`, checked with its test vectors.
  5. The owner is a name the user types; without one the account is their own. It is shown beside the name wherever the
     account is named, exports included, so that one bank can hold an account of each of the family. The names already
     given are offered. No total, budget or figure depends on it.
- **Source:** research 04 §2.1, 07 §3; ruling of 2026-12-30

### LED-002 — Transactions
- **Phase:** MVP-1
- **Data:** `Transaction`, `TransactionSplit`
- **Android:** Add, edit, duplicate and delete an expense, an income or a refund, with date, amount, account,
  payee, category, note and tags.
- **iOS:** Same
- **Acceptance:**
  1. Deleting shows an undo for 10 seconds, or until the next message when a screen reader is on, and is a soft delete.
  2. A refund is a positive amount in an expense category and lowers that category's spending.
  3. Every saved transaction that is not a transfer leg has splits that add up to its amount (invariant 1).
  4. Editing an amount re-runs matching (`ENG-006`, `ENG-008`) and refreshes every figure that depends on it.
- **Source:** research 04 §2.1

### LED-003 — Categories in two levels
- **Phase:** MVP-1
- **Data:** `Category`
- **Android:** A seeded two-level list the user can rename, reorder, add to, merge and archive. Each category has
  a nature: fixed, essential or discretionary.
- **iOS:** Same
- **Acceptance:**
  1. Seeded names appear in the interface language; a renamed category keeps the user's text in every language.
  2. Merging moves all splits and budget lines to the kept category in one database transaction. Where both have a limit, the
     user says what holds from the running period on: the sum of the two, offered first, the limit of the kept category, or
     another amount. It is asked for each currency and each span, and the merge is not done without an answer. Periods that
     are over add the two up (`ENG-011` rule 13).
  3. The four system categories cannot be deleted.
- **Source:** research 04 §2.2

### LED-004 — Splits
- **Phase:** MVP-1
- **Data:** `TransactionSplit`
- **Android:** One purchase can be divided between several categories.
- **iOS:** Same
- **Acceptance:**
  1. The form shows what is left to assign and cannot be saved while it is not zero.
  2. "Split equally" uses the largest-remainder method, so the parts always add up exactly.
- **Source:** research 04 §2.1

### LED-005 — Transfers between own accounts
- **Phase:** MVP-1
- **Data:** `Transaction.transfer_peer_id`
- **Android:** A transfer creates two linked transactions and is never counted as spending or income.
- **iOS:** Same
- **Acceptance:**
  1. Editing or deleting one leg changes the other.
  2. A cash withdrawal is offered as a transfer to a cash account.
  3. Two matching rows in two own accounts are proposed as one transfer (`ENG-006` rule 8), also when both have been in
     the ledger for long. A no is remembered, and the two are not proposed again.
  4. A transfer made from two rows can be made two entries again by hand. Each gets back what was put aside: its
     category, its parts and its payee.
- **Source:** research 04 §2.1, 07 §6

### LED-006 — Transfers between currencies
- **Phase:** MVP-1
- **Depends:** LED-005, CUR-002
- **Data:** `Conversion`, `Transaction.fee_of_id`
- **Android:** The user types what left one account and what arrived in the other. The rate is derived from the
  two amounts. A fee is its own row.
- **iOS:** Same
- **Acceptance:**
  1. The form never asks for a rate first; typing a rate is an optional helper that fills the second amount.
  2. The cost against the reference rate is shown with the reference's source and date (`ENG-003`).
  3. With no reference rate the cost reads "unknown", never zero.
  4. The optional "how I converted" field is free text; the app offers no list of services.
- **Source:** research 07 §3.d

### LED-007 — Payees and their aliases
- **Phase:** MVP-1
- **Data:** `Payee`, `PayeeAlias`
- **Android:** Raw bank text is mapped to a clean payee name. The user can rename, merge and set a default
  category.
- **iOS:** Same
- **Acceptance:**
  1. Renaming a payee offers to apply the name to every transaction with the same raw text and saves an alias.
  2. Merging two payees keeps both sets of aliases.
- **Source:** research 04 §2.2

### LED-008 — Tags
- **Phase:** MVP-1
- **Data:** `Tag`, `TransactionTag`
- **Android:** Free tags on transactions, with autocomplete.
- **iOS:** Same
- **Acceptance:**
  1. Tag names are unique without regard to case or accents.
  2. A tag can be used as a filter everywhere a category can.
- **Source:** research 04 §2.1

### LED-009 — Search and filters
- **Phase:** MVP-1
- **Data:** `Transaction`, `TransactionSplit`, `Payee`
- **Android:** Search by text, amount, date range, account, category, tag, status and currency, and among what is still
  expected back (`LED-011`).
- **iOS:** Same
- **Acceptance:**
  1. Search ignores case and accents and finds text in the payee, the note and the raw description.
  2. With 20,000 transactions, results appear within the limit of `NFR-001`.
  3. The list shows totals per currency for the current filter, never one mixed total. A repaid purchase and what repaid
     it both count; a line says how much of the total was paid back.
- **Source:** research 04 §2.1

### LED-010 — Reconciliation and cash counts
- **Phase:** MVP-1
- **Data:** `Account.last_reconciled_on`, `CashCount`
- **Android:** The user types a statement's closing balance, or counts a cash account. The app shows the
  difference and what could explain it.
- **iOS:** Same
- **Acceptance:**
  1. Nothing is adjusted without the user's action.
  2. A cash difference creates one transaction in "Untracked cash" (`ENG-007` rule 5).
  3. Reconciled transactions ask for confirmation before they can be edited. The question comes when the change is
     saved, or the transaction deleted: reading one asks nothing.
  4. A transaction the statement does not show yet can be left out: it stays open, and waits for the next statement.
  5. A new entry of a cash account that is dated up to the day of a count asks whether the count already held it. A yes
     lowers the difference that the count booked by the same amount; a no leaves the count as it is. A changed entry
     never asks. When nothing is asked is in `ENG-007` rule 5.
- **Source:** research 07 §6

### LED-011 — Money expected back
- **Phase:** MVP-1
- **Data:** `Transaction.is_reimbursable`, `Transaction.repays_transaction_id`
- **Android:** A purchase can be marked "I expect this back". The app lists what is still outstanding and links
  each repayment when it arrives: the health insurance, then the mutuelle.
- **iOS:** Same
- **Acceptance:**
  1. An incoming amount equal to what is still missing is proposed as a repayment. Nothing is linked without the user's
     tick, and any other money that came in since the purchase can be picked by hand.
  2. In every figure of spending a purchase counts for what it cost less what came back, on the day of the purchase, and
     never for less than zero. A repayment is not income. What came back beyond the purchase is: it counts in the
     category and on the day of the last repayment.
  3. A purchase can have several repayments, and is expected back until they add up to it. One incoming transaction
     repays one purchase. Only one that is there and is money that came in counts. What is missing is said. While
     the purchase itself waits for a rate, nobody knows what is missing, and it stays expected back.
  4. Taking off "I expect this back" ends the wait and keeps the links: what came back still lowers the spending.
  5. What comes back for a divided purchase lowers each part by its share, with the largest-remainder method.
  6. A repayment in another currency is compared at the reference rate of its own day (`ENG-002`), and every figure that
     rests on it says "estimated". Without a rate it lowers nothing, and the app says so.
  7. 50,00 paid; 35,00 then 15,00 come back: still expected after the first, repaid after the second, spending 0. 50,00
     paid, 60,00 back: spending 0, money in 10,00. 50,00 divided 30,00 and 20,00, 25,00 back: 15,00 and 10,00.
- **Source:** research 04 §2.1

### LED-013 — Occasional expenses
- **Phase:** MVP-1
- **Data:** `Transaction.is_occasional`, `Setting`
- **Android:** An expense can be marked "occasional": a repair, a wedding, a move. Three switches in Settings say what the
  mark does.
- **iOS:** Same
- **Acceptance:**
  1. The three switches: out of usual spending (`ENG-016`), on at first; out of reports, off at first; out of budgets
     (`ENG-011`), off at first. A report has its own switch too, which changes that view only.
  2. The mark never changes a balance or the result of a month (`FOR-006`).
  3. A figure that leaves occasional expenses out says so, with how much it left out.
  4. Only money that left can be marked, and never a leg of a transfer. A fee has no mark of its own: it follows what it
     was taken for.
- **Source:** DCN-030

### LED-014 — The limits of an account
- **Phase:** MVP-1
- **Data:** `Account`, `Transaction.rest_of_id`
- **Android:** In the form of an account, "This account has limits" opens: a most per day; the days of the week when it does
  not work; the public holidays of a country, France at first; and what happens beyond, "Stop me" or "Take the rest from"
  an account the user picks. A button fills in what French meal cards have today, and every value can be changed.
- **iOS:** Same
- **Acceptance:**
  1. The limits hold for a purchase the user types or changes, and are worked out by `ENG-033`. A change that touches
     neither the amount, nor the day, nor the account is never judged. Neither are income, transfers and fees, an entry of
     a file or one the bank confirmed, even changed by hand, nor the entries of a series: they happened, or they are
     planned.
  2. "Take the rest from": while the amount is typed, the form shows what each account pays, and why: when it is the
     balance that decides, "12,00 € left on it in the app". The user can change the share, take the rest from another
     account for this purchase only, or give all of it back to the first account. When the first account pays nothing that day, the purchase is one of the other account, and nothing
     links the two.
  3. Saved, it is one purchase of the first account, with its whole amount: one line in the lists, one in the budget and
     in the month, one count, whole in a search. The other account covers its part: a transfer from it to the first one,
     which goes with the purchase, is on its day, and is never listed by itself. So each account loses its own part. It
     shows that part in its own list, "7,00 of 32,00", and in the balance a statement is compared to, and one touch opens
     the purchase. Editing, deleting and undoing act on all of it at once. An export has the two lines, as the bank does.
  4. "Stop me": the entry is not saved, the reason is said with what is left of the day, and "It was really paid" saves it
     whole on this account.
  5. The other account has the same currency, is neither a loan nor put away nor archived. When it became one of these,
     the limits stop instead and the form of the account says so. Its own limits, if it has some, are not looked at, and
     what it covers does not count in its own day.
  6. A purchase that is covered is in the currency of both accounts, and is never taken for one side of a transfer. A
     purchase in another currency beyond a limit is stopped, whatever was chosen.
  7. Turning the limits on takes the account out of what can be spent, whatever its type. The switch is right beneath, and
     the user can turn it back. What another account covers still counts as spent, from that account. The first page then
     shows, on a line of its own, what the account holds and what it still pays today.
  8. "Stop me", and a purchase within the limits but above what the account holds: a line says so while it is typed,
     "more than the 10,00 € left on it in the app", and it is saved. The bank may have more than the app knows.
- **Source:** DCN-035

### LED-015 — Money that works in some places, or until a date
- **Phase:** MVP-1
- **Depends:** LED-014
- **Data:** `Account.only_at`, `Account.expiry_unit`, `Account.expiry_count`, `Account.expiry_on`,
  `Account.opening_expires_on`, `KeptAmount`, `Snooze`, `Transaction.expires_on`
- **Android:** Among the limits of an account, "Only at" takes one short text: "Amazon", "the offers of
  the works council". An amount that arrives on an account with limits can have a last day of use.
- **iOS:** Same
- **Acceptance:**
  1. The place is one more limit of `LED-014`, on any account, and enough by itself: the money is left out of what can be
     spent, has its own line with where it works, and what it cannot pay is stopped or taken from another account, by its
     balance alone. It is a label: no purchase is ever refused for the name of its shop. The total of its currency leaves it
     out too, and a line under it says how much there is.
  2. Its purchases count in the budgets and in the month. Money that moves from one such account to another, such as a
     works council that becomes a gift card, is a transfer.
  3. A gift card bought for less than it holds: the transfer form of an account with a place asks what arrived when it is
     more, and what was gained is saved beside the transfer as an income of that account.
  4. The last day of use is optional, for each amount received: an income, the arrival of a transfer, and the balance the
     account started with. What was received first is used first (`ENG-034`).
  5. The account says the nearest date and what is left to use by then; its page lists every date that is left. The user is
     told a month and a week before (`NTF-009`), and nothing is said once that money is used.
  6. After its date, what is left is said apart, and stays in the balance until the user says what became of it: shops do
     extend dates, and the app never removes money by itself.
  7. "What arrives here works until" is one more limit of the account, enough by itself, that stops no purchase. It is a
     day of the same or of the next year, or a time after the arrival. It fills in the last day of all that arrives there,
     in the forms and in what is saved without one: a date of a series that is paid, a file, a starting balance given
     later. A day that the user changed or took away stays so. When the entry moves to another account with a rule, a day that the user chose stays, and so does one that has passed. One of the old rule, or none, gives way to the new rule.
     What a count of the cash found has none.
  8. When the rule is set or changed and money is there, the app says how much has no day, or one of the old rule that has
     not passed, and which part of it would have passed already. It asks before it dates it, all at once, and that can be
     undone. A rule that is taken away leaves each day as it is.
  9. What has passed is asked about on the first page and on the page of the account: "What became of it?" Kept: until a
     day that the rule fills in and that can be changed. Removed: one expense takes it off, on the day after the last day,
     or after the last statement or count when that is later. A part was kept: the user types how much, and the rest is
     removed. Asked again in a week. Each answer can be undone. An entry of the bank that may have removed it already is
     shown, and can be named instead. An answer that does not fit any more changes nothing, and the app says so.
  10. What was kept passes again on its new day and is asked about again; the question then says how much of it was kept
     once already. The page of the account lists what was kept, and there its day can be changed, or the answer taken back.
  11. When a purchase of before is typed after the rest was removed, too much was removed: the page of the account says how
     much, and one touch corrects it.
- **Source:** DCN-036, DCN-038

### LED-016 — For whom an expense was paid
- **Phase:** MVP-1
- **Depends:** LED-004, FOR-006
- **Data:** `Person`, `TransactionSplit.person_id`
- **Android:** An expense can carry the name of whom it was for. "Divide" gives each part an amount, a category and a name.
- **iOS:** Same
- **Acceptance:**
  1. The name is on a part of a purchase; a purchase that is not divided has one for the whole. Income, transfers and fees
     have none; a loan has its own (`LED-020`). Every part of a divided entry has an amount.
  2. A name changes no balance, budget, result or estimate, and says nothing of who owes what.
  3. Names are unique without regard to case or accents. The ones used at this shop are offered first, the latest first,
     then the others. None is ever filled in: a tap says it. The copy of an entry shows the names of the first.
  4. Two parts may have the same category for two names, and one name may have several parts. All of such
     an entry is still of its category, for a bill (`ENG-035` rule 7) as elsewhere.
  5. A name is a filter of the list of entries. The totals then count only the parts with that name, less what was paid
     back for them; with a category as well, only the parts that have both.
  6. The totals of a month by name (`ENG-038`) say "noted for", and how much has no name.
  7. A name can be changed: given the name of another one, the two become one, after a question. It can be removed: it
     leaves its expenses, whose number is said before, and they stay as they are.
- **Source:** DCN-039

### LED-017 — An entry to come back to
- **Phase:** MVP-1
- **Data:** `Transaction.is_to_review`
- **Android:** Any entry can be marked "to review": a doubt, something to ask, a detail to find later. The marked ones have
  their list.
- **iOS:** Same
- **Acceptance:**
  1. The mark is put in the form of an entry and on its page, and taken off the same way. Both legs of a transfer have it, or
     none: two entries joined into one have it when either had it, and both keep it when they are parted.
  2. It changes no figure at all: no balance, budget, result or estimate.
  3. The transactions say how many are marked, in the list and in the calendar, and a tap shows only them. Without any,
     nothing is said.
  4. It never goes away by itself, and nothing reminds of it. A copy of an entry does not have it.
  5. It is not the amount that varies, "to check" (`OBL-009`), nor what the app proposed alone, "to confirm" (`RUL-004`): each has its own word.
- **Source:** DCN-040

### LED-018 — An account that is free only if its card is used
- **Phase:** MVP-1
- **Data:** `Account.monthly_use`, `Account.monthly_fee_minor`, `Account.monthly_use_said_on`, `Transaction.is_by_card`
- **Android:** In the form of an account: "Needs a card payment every month", or "a card payment or a withdrawal", with what
  it costs otherwise if the user knows it. The app says whether it was done this month, and by which payment.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-039` passes.
  2. Where such an account pays an expense, or what another one leaves, the form has a switch "Paid by card". It starts as
     the last answer for the same bill, or for the same name. Without one it is on, unless the category is that of bank
     fees or the entry settles an automatic charge. The button that saves says under its word what is written, since the switch
     may be out of sight. Where the text of the bank tells it already, nothing is asked. What was said of one account is not kept for another.
  3. An entry of which nobody said how it was paid (from a file whose text does not tell, or older than the rule) never ends
     the reminder by itself. The page of the account lists those of the month and asks: "By card" or "Not by card". The
     answer holds for the next payments of the same bill, or to the same name. Such an entry, once opened, asks the same in place of
     the switch, and saving something else of it answers nothing.
  4. "Already done this month" can be said without an entry, and taken back. It holds for that month only.
  5. The account says it on its line and on its page until it is done, with the cost when it is known; once done, only its page does.
  6. It is reminded of (`NTF-013`), with a switch of its own. The help says to pay some days before the end of the month: a bank may
     count a payment on the day it receives it, and the app cannot know its rule.
  7. A current account, a card and a wallet can have it. Another type, once chosen, takes it away. An archived account says and
     reminds of nothing.
- **Source:** DCN-040

### LED-019 — Which card now
- **Phase:** MVP-1
- **Data:** `Account`, `Transaction`
- **Android:** In the form of an expense, "Which card?" beside the account opens the user's accounts, the one to use first at the
  top, each with its reason in words. A tap takes it.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-040` passes.
  2. The button is there when at least two accounts of that currency can pay and one of them has a reason to come first. It
     says nothing before it is touched, and the account of the form never changes by itself.
  3. The reasons are those of the user's own accounts: money that will be lost after a day, a card not used yet this month, money that
     only works for some purchases and already paid this kind. No offer, no comparison with an account they do not have.
  4. An account that holds nothing, that pays nothing on that day, or that cannot pay the amount when it is typed, is never
     first for a reason.
  5. The app does not know which shop takes which card, and says so of an account whose money only works in some places.
  6. Only the accounts that belong to the same person as the one of the form are listed.
  7. What the account does not pay in full goes to the other one as `LED-014` says.
- **Source:** DCN-040

### LED-020 — Money lent and borrowed
- **Phase:** MVP-1
- **Depends:** LED-016
- **Data:** `Transaction`, `TransactionSplit.person_id`, `TransactionSplit.category_id` (the built-in transfer one), `LoanChange`
- **Android:** In the form of an entry, "Loan" beside expense, income and transfer: "I give" or "I receive", the person, the amount.
  A page lists the persons, each with what is owed and by whom; the page of a person is the trail.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-041` passes.
  2. A loan moves the balance of its account on its day and nothing else: it is in no expense, income, budget, limit per day, usual week,
     result or estimate of a month or year, and is neither a bill, a repayment (`LED-011`), a transfer to propose nor a card payment.
     What left or came back with a day to come is in the forecast, and is no income.
  3. A loan names one person. It has no category and no shop to give, is never divided, and is neither expected back, occasional nor paid by card in
     the sense of `LED-011`, `LED-013` and `LED-018`. Its amount is the one typed: a loan in another currency is owed in that one.
  4. The form says what the person owes, or is owed, before and after.
  5. An expense or an income, typed or from a file, can become a loan and be one no more, in its form, with the undo of any other change: all that
     it had comes back. It is refused, with why, when a repayment is linked to it, it settles a bill
     (given by the user or found by `ENG-008` rule 4), another account covers it, it is a fee or has
     one, it paid a zakat, or it comes from a count of cash or from money that passed. Nor is a loan proposed
     as what took money that passed.
  6. "Settled" brings what is owed to zero on that day. It is neither spent nor earned, and the page says so. It is not offered while a loan or a
     return with a day to come is written: the page names it.
  7. "It was a gift" is for what the person owes, and for whole loans: those that `ENG-041` rule 7 finds are ticked by the user, for no more than what is
     owed. Each becomes an expense of the category of gifts, for that person, on the day it was made, and the question names the months that
     change. It can be undone, and the page goes on saying what was given to the person as a gift. What came back in part stays a loan: the rest of
     it is settled, and the page says so where no gift can be chosen.
  8. What a person owed before the app is typed on their page: an amount, who owes it, and a day, without an account, with an undo. The last line that is no
     entry, settled or owed before, can be taken back; the one before it only once that is done.
  9. What is owed is said by currency, apart from what the user has and from what can be spent. Those who owe nothing are folded.
  10. A loan that is deleted while what it is owed for stays, or the reverse: the message of the undo says what is owed now.
  11. Against `LED-016` acceptance 7, a name that is in a loan, a deleted one too, or in what was settled, cannot be removed, and the app says why.
     Two names made one have one trail.
  12. An entry of the list and of the calendar says the name, and "lent", "came back", "borrowed" or "given back". A search by the name finds
     it. The totals of a search leave it out, and say so. An export says what it is (`ENG-028` rule 2).
- **Source:** DCN-041

### LED-021 — Events
- **Phase:** MVP-1
- **Depends:** LED-013, CUR-004
- **Data:** `Event`, `Transaction.event_id`
- **Android:** An event has a name, one of four kinds (trip, party, move, other), a first and a last day, a currency and, if wanted, a planned amount. The form of a new
  expense of these dates shows it, with a cross. The page of the event says what it cost.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-042` passes.
  2. An expense is in an event only because the user saved it with it, or ticked it on the page of the event. What a file, a payment noticed or a
     series brings is in none until then.
  3. The form of a new expense proposes the event whose dates hold its day, and says why. The save button names it, as it can be out of sight. Of two, the one that began last; of two that began together,
     the one that was written last. The proposal follows the day, until the user chose or removed one. None is proposed for an expense that
     pays a date of a series, or whose shop is that of a series with a date that waits near its day (`ENG-008` rule 4), nor while the switch of the
     event "Propose it for the expenses of its dates", on at first, is off. A draft keeps whether the event was proposed, chosen or removed.
  4. The form of an expense that exists proposes nothing. Any event can be chosen there, the nearest dates first, so that what was paid before the first day can be added,
     a bill too. Settling a date of a series later takes nothing out of its event.
  5. The page of an event says how many expenses of its dates are in no event, leaving out those that settle a date of a series, and opens them with ticks. All are ticked
     while the event has none, and none later. One that settles a date by itself is left out too (`ENG-008` rule 4).
  6. Only an expense has an event: no income, transfer, loan or fee, and not the leg by which another account covers its part. A fee follows what it was taken for: that of a withdrawal or an exchange is in
     none. An expense that becomes another kind leaves its event, and the undo brings it back. One that is in an event is not offered as a side of a transfer.
  7. An event changes no balance, month, limit or estimate. Its switch, on at first, makes each of its expenses occasional in the sense of `LED-013`,
     without changing the mark of the expense itself; the three switches of `LED-013` say what that does. A week of a trip is then not one in which
     little was bought (`ENG-016` rule 3).
  8. An event that is deleted leaves its expenses where they are, in no event. The undo brings all of it back, with the expenses that were changed meanwhile.
  9. The first page shows the event that goes on, and only then: what was spent, out of the planned amount when there is one. Of two, the one of acceptance 3.
  10. An entry of a list says the name of its event. A search by that name finds it. An export has its name (`ENG-028`).
  11. "Do it again" opens the form of a new event with the name, the kind, the currency and the planned amount of this one, without dates.
  12. What is planned for an event is not set aside from what can be spent (`FOR-001`), and its form says so.
- **Source:** DCN-042

### LED-022 — The accounts checked once a month
- **Phase:** MVP-1
- **Depends:** LED-010
- **Data:** `Account.last_reconciled_on`, `CashCount`, `Category.system_key`, `Setting`
- **Android:** Once a month the app lists the accounts, one by one: what it says, and whether the bank says the same. "It is the same" is one touch. Another amount opens the
  page that exists, where a forgotten expense can be found. What nobody can explain can be written down as "not explained".
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-044` passes. Nothing is adjusted without the user's action.
  2. "It is the same" does what a statement of today with that balance does, or a count of today for cash. It says first how many entries it confirms. When something came in
     since the user saw the amount, nothing is written and the page says so.
  3. It is not offered while an amount of the account is to be checked (`OBL-009`), when a cash account is below zero, when its first day is after today, while the amounts are
     hidden, nor while the entries or the amounts to check cannot be read: the page says which. A last statement dated after today was written while the clock was ahead: one of
     today takes its place.
  4. It can be undone for a few seconds: every entry is as it was, an estimate too, which then follows its rate again; the account has the statement it had; the count is no more.
     An amount that was changed in the meantime stays as it is; a word of an entry too, but it is not confirmed any more.
  5. On the page of a statement, a difference that stays can be written as one entry of the day of the statement in "not explained": neither spent nor earned (`ENG-043` rule 2).
     A question says the amount first. The statement is then confirmed, in one write, and the undo takes both back.
  6. That is not offered while an amount up to that day is to be checked, waits for a rate or is an estimate that the user did not put right, nor when the opening balance is not
     known: the page says what to do first. The difference may be that amount, and would count twice.
  7. A new entry of that account dated up to the day of such a difference, and which it can hold whole, asks whether the difference already held it. A yes takes it off the
     difference, and the statement holds the entry. A no changes nothing. The undo of the entry gives it back.
  8. A card on the first page says which accounts are left to check, from the day of `ENG-044` rule 5. "Not this month" hides it until the next one, with undo. It has a switch, on
     the page of the accounts to check; the reminder (`NTF-014`) has its own.
  9. The undo of an import takes back the differences that were written since on the accounts it changed, as it does with the counts (`ENG-043` rule 16).
- **Source:** DCN-044

### LED-012 — Attachments
- **Phase:** v1
- Any photo or file attached to any transaction, kept in the app's private storage. Step 1 already keeps the photo of a receipt (`CAP-007`); this adds every other kind of document.

## 3. Capture

### CAP-001 — Quick add
- **Phase:** MVP-1
- **Depends:** FND-006
- **Data:** `Transaction`, `Payee.default_category_id`
- **Android:** From the add button: amount keypad first, then one tap on a suggested category, then save. The
  account and currency default to the last used.
- **iOS:** Same
- **Acceptance:**
  1. A typical purchase is saved in three taps after the amount.
  2. The keypad shows the currency's own decimals: three for TND, two for EUR, none for JPY.
  3. Typing a payee already known fills its usual category.
  4. Quick add works with no network and survives the app being killed mid-entry (the draft is restored).
  5. A foreign-currency purchase on a card account asks for the charged amount and stores it as estimated
     (`CUR-003`).
- **Source:** research 04 §2.1, 07 §3.c

### CAP-002 — Import a bank file (CSV or Excel)
- **Phase:** MVP-1
- **Data:** `ImportProfile`, `ImportBatch`
- **Android:** Pick a CSV or Excel file of one account's movements, or share one to the app. A mapping screen
  appears the first time; later files from the same bank reuse the saved profile.
- **iOS:** Same, through the Files picker. Receiving a file from another app's share sheet
  arrives in v1.
- **Acceptance:**
  1. Every test vector of `ENG-015` passes.
  2. Nothing is written before the user confirms the preview, which marks each line new, merge or duplicate.
  3. An import can be undone as a whole.
  4. The same file cannot be imported twice.
  5. An Excel file in the old `.xls` format is refused with a sentence that says how to save it again as
     `.xlsx` or CSV.
  6. A file whose rows name several accounts is handed to `CAP-012` instead of being forced into one account.
- **Source:** research 02 §4.1

### CAP-003 — No duplicate, whatever the entry path
- **Phase:** MVP-1
- **Data:** `Transaction.import_hash`, `Transaction.external_ref`
- **Android:** Manual entries, captures and imports all pass through `ENG-006`.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-006` passes.
  2. A merge never loses a category, split, note or tag the user entered.
  3. When the app cannot decide, it asks; it never drops a line silently.
- **Source:** research 02 §4.1, 04 §2.1

### CAP-004 — Capture payments from notifications
- **Phase:** MVP-1
- **Depends:** CAP-003, CAP-005
- **Data:** `PendingCapture`, `CaptureTemplate`
- **Android:** With the user's permission, a listener reads notifications of the apps the user selected, parses
  them with the templates and offers each payment for one-tap confirmation [VERIFY: VER-002]
  [VERIFY: VER-003].
- **iOS:** Not available: iPhone does not let an app read other apps' notifications. The capture settings screen
  says so and points to quick add and CSV import (`DCN-013`).
- **Acceptance:**
  1. Nothing captured is saved as a transaction without the user's confirmation.
  2. Only the apps the user ticked are read; every other notification is ignored without being stored.
  3. The raw text is erased when the capture is confirmed or dismissed.
  4. A notification that matches no template is kept as "unparsed" for the user to map or dismiss, and never
     guessed.
  5. Switching capture off stops the listener and deletes pending captures.
- **Source:** research 02 §5.1, 07 §6

### CAP-005 — Capture templates
- **Phase:** MVP-1
- **Data:** `CaptureTemplate`, `Account.capture_sender_key`
- **Android:** Templates ship as data. The user can build one from a real message by marking the amount, the
  payee and the reference [VERIFY: VER-004].
- **iOS:** Templates are stored and editable, for use by Shortcuts capture later; nothing reads them in the
  first build.
- **Acceptance:**
  1. A template made by the user parses its source message back to the marked values.
  2. A template with a fixed currency never takes the currency from the device locale.
  3. Each bundled template has at least 5 real, anonymised sample messages as tests.
- **Source:** research 07 §6

### CAP-006 — Feed coverage per account
- **Phase:** MVP-1
- **Data:** `ImportBatch`
- **Android:** After an import, each account shows what share of the statement the app already knew.
- **iOS:** Same
- **Acceptance:**
  1. Coverage follows `ENG-007` rule 1: only what the user typed counts as known.
  2. An account with no import shows "not measured yet", never 100 %.
- **Source:** research 01 §6.7

### CAP-007 — Read a shop receipt
- **Phase:** MVP-1
- **Depends:** CAP-001, CAP-003, RUL-001
- **Data:** `Receipt`, `Attachment`, `Transaction.source`
- **Android:** From the add button: take a photo, pick one from the gallery or a PDF from the files, or share either to the app. A
  reader that runs on the phone finds the shop, the date, the total, its currency, the VAT lines and the stamp
  duty. A review screen shows them with a proposed category, ready to confirm [VERIFY: VER-010].
- **iOS:** Same, from inside the app; sharing an image to the app arrives in v1. Which reader runs on
  iPhone is settled after step 1 (`DCN-029`); until then the iPhone build opens quick add with the photo attached.
- **Acceptance:**
  1. Every test vector of `ENG-025` passes.
  2. When the reader found the total, the expense is saved in two taps after the photo: confirm the category,
     save.
  3. Nothing is saved before the user confirms. Every field can be corrected. A field the reader was not sure of
     is left empty and marked; it is never filled with a guess. Without a date the day of today is proposed, as on any new
     entry, and the form says that it was not found until the user picks one.
  4. The currency is the one printed on the receipt, or else the chosen account's. It never comes from the
     phone's region. A dinar receipt keeps three decimals. When none is printed and another account or currency is chosen,
     the receipt is read again in it, because 12,500 is not the same amount in dinars and in euros; an amount that the
     user typed stays.
  5. Reading works with no network and makes no network request. The language data ships inside the app.
  6. A receipt for a payment that is already in the ledger, whether typed, captured or imported, is attached
     to that transaction through `ENG-006` and does not create a second one. It can be taken off again: it then waits as a
     draft, and the transaction does not change. When both payments of a receipt paid in two ways are there, the user is
     asked whether they are the two parts: then both stay as they are, and the receipt goes with the one that was picked.
  7. A receipt that cannot be read, for instance faded print or a script the reader handles badly, opens quick
     add with the photo attached and says the receipt could not be read.
  8. The kept photo is a reduced copy, at most 1600 pixels on its long side, encrypted on the phone. With "keep
     receipt photos" off, the photo is deleted as soon as the expense is saved or the draft is discarded
     (`DCN-026`). A photo that was kept with one entry stays when the receipt is given to another.
  9. A draft survives the app being killed. So does a photo when the phone closes the app to make room for the camera: it
     is opened at the next start, after the lock.
  10. The proposed category follows `ENG-005`, using the shop name and the words of the receipt.
  11. When two ways to pay are printed and add up to the total, the review screen proposes the split of `LED-014`
      between two accounts: what each one paid is filled in. The user says which account each printed name is; it is
      remembered with that name and proposed the next time. Two cards that print the same name are two all the same: the
     amount tells them apart, and nothing is remembered of them. The shop counts once in what was spent.
  12. A receipt that is a PDF is read as well, picked from the files of the phone or shared to the app. When the PDF holds its text,
      those lines go to `ENG-025` and no reader is used; when it holds only a picture, that picture is read as a photo. The PDF is
      kept as the shop gave it, sealed as a photo is and under the same setting, and its pages can be looked at, ten at most.
      A PDF of more than 10 MB, a picture of more than 40 MB, a PDF with a password and a file that is neither are refused, each
      with its reason and what to do instead. What is shared waits for the lock to open; before there is an account, one is asked for first.
  13. The name of a shop, or of an article, that was read wrong is put right by the user, and the one of an article with its price: a
      touch on the line. What was printed stays beside it. It is kept at once, so it outlives the form, the app, and an entry that
      is undone. The next receipt with the number of that shop, or the same words at that shop, has the name that the user gave. Only
      what the user said is remembered, never a proposal of the app. A price that a saved expense holds in another category is not changed there.
  14. A receipt that was read wrong can be given to who will look at it, by a button under it. A page first shows all that would go: the photo, or the
      pages of the PDF as pictures, and the text that was read; and it says what a receipt may tell of its owner. The user then picks the
      app that takes the file. The app itself sends nothing (`TRU-005`), and its copy is deleted once that is done. Android may still
      be reading the one it was lent: that one stays in the private files of the app until the next start, the next sharing, or the erasing.
- **Source:** DCN-022, DCN-024; research 02 §5.3, 07b §5; acceptance 11 and 12: the user, 2026-12-31; 13 and 14: `DCN-046`

### CAP-008 — OFX, QIF and PDF statement import
- **Phase:** v1
- More file formats through the same preview, duplicate guard and undo.

### CAP-009 — Capture on iPhone through Shortcuts
- **Phase:** v1
- The Shortcuts "Transaction" automation hands a payment to the app, which treats it like a captured notification.

### CAP-010 — Share a text or a price to the app
- **Phase:** v1
- Text shared from another app is parsed for an amount and offered as a new transaction or a question.

### CAP-011 — Receipt lines
- **Phase:** MVP-1
- **Depends:** CAP-007, LED-004
- **Data:** `ReceiptLine`, `TransactionSplit`
- **Android:** Under the total, the review screen lists the printed lines the reader could make out. Ticking
  some lines and choosing a category moves them out of the main category.
- **iOS:** Same
- **Acceptance:**
  1. The app never splits a receipt by itself. A split exists only for lines the user moved.
  2. The parts always equal the total. The main category keeps the total minus the moved lines, so the stamp
     duty, the VAT and the lines that were not read stay with it. A discount that is certainly of one article
     (`ENG-025` rule 15) goes where the article goes; any other stays with the main category, and the page says so.
  3. Moving lines worth more than the total is refused, and the two figures are shown.
  4. The list says how many printed lines could not be read. It is never presented as complete.
  5. A line the user moved teaches `ENG-026`: on the next receipt the same words arrive already ticked for
     that category, and one tap unticks them.
  6. A line without a readable amount is not listed.
  7. A line says how much was taken and what one costs, when it is printed: "0,175 kg × 6,99 €/kg", "3 × 0,99 €".
- **Source:** DCN-022; acceptance 7: `DCN-046`

### CAP-012 — Import from another money manager
- **Phase:** MVP-1
- **Depends:** CAP-002, CAP-003, LED-005, LED-006, RUL-001
- **Data:** `ImportProfile.kind`, `ImportPreset`, `ImportAlias`, `ImportBatch.kind`, `Transaction.is_history`
- **Order:** the backup of Money Manager comes first (`CAP-013` acceptance 5 to 12). The tables of other apps come in a later part of `WPK-015`.
- **Android:** Pick or share a CSV or Excel file in which each row names its own account, category and currency.
  Three steps follow: the columns, prefilled by a preset or a saved profile; the file's accounts and categories
  against the app's; the preview.
- **iOS:** Same, through the Files picker. Receiving a file from another app's share sheet
  arrives in v1.
- **Acceptance:**
  1. Every test vector of `ENG-027` passes.
  2. Each account named in the file is mapped to an existing account or a new one, and has a currency, before
     any amount is read.
  3. Each category named in the file is mapped to an existing category, a new one, or "leave uncategorised".
     A name equal to an existing or seeded category, ignoring case and accents, is prefilled. A new category
     starts as essential.
  4. A transfer in the file becomes one transfer between two accounts, never two expenses. When the two
     accounts have different currencies and the file gives only one amount, the row is shown for the user to
     complete or to leave out. The app never invents the missing amount.
  5. After the preview each account shows its computed balance and asks for the real balance today. The answer
     sets the opening balance. With no answer the opening balance is zero and the account says so.
  6. Nothing is written before the user confirms. The import is one database transaction and can be undone as a
     whole, including the accounts and categories it created and nothing else uses.
  7. Importing the same file again, or a later export that overlaps it, creates nothing twice.
  8. Rows left out or unreadable are listed with their line number and the reason.
  9. On the day of the import a payee or a word seen in the file already gets its usual category (`ENG-026`),
     and no imported row raises a prompt, an insight or a notification (`GRD-016`).
  10. A file of 20,000 rows is imported in under 60 seconds on the reference phone of `NFR-001`, with visible
      progress.
- **Source:** DCN-023

### CAP-013 — Money Manager (Realbyte): its backup, and a preset for its export
- **Phase:** MVP-1
- **Depends:** CAP-012
- **Data:** `ImportPreset.header_signatures`, `ImportPreset.is_verified`, `ImportBatch`, `ImportTouched`, `Transaction.former_category`
- **Android:** The user picks the backup file (`.mmbak`) of Money Manager. The app reads it, says what it found, proposes what each part becomes, and writes nothing before a yes. An
  Excel export from it is recognised by its header row, and its columns are mapped without the user's help [VERIFY: VER-011].
- **iOS:** Same
- **Acceptance:**
  1. A file whose header row holds Period, Accounts, Category, Subcategory, Note, Income/Expense, Description
     and Amount, in any order, is recognised [VERIFY: VER-011].
  2. A file that is not recognised, because of another language or another version, goes to the column mapper
     with nothing prefilled. No column is ever mapped by its position.
  3. While the preset is unverified the mapping screen says the layout has not been confirmed and shows the
     first 10 rows as the app understands them.
  4. The preset is data. Correcting it needs no change to the code.
  5. Every test vector of `ENG-043` passes.
  6. The backup is read on the phone, closed in itself: nothing of it can write or run anything, a file that is no such backup, that is damaged or too large is refused in words, and its copy is
     deleted once it was read.
  7. Each account, old category, person, gift, event, double and repeating entry is shown with what it would become, those that are least certain first. What the user chose is
     kept if the app is closed, and is found again when the file is picked again.
  8. Before the yes the user sees what each account will hold beside what the former app says, every entry of this app that goes out, and which of them the file does not have. What
     would be lost with one (a rating, what it paid back, who covered it) is named. A backup that is newer than the last change is asked for first.
  9. Nothing is written in part: one balance that does not agree, and the ledger is as it was.
  10. An entry that was taken out can be brought back alone.
  11. The import is undone as a whole, and every row is what it was, but for what the user changed since in rows of their own.
  12. 20,000 rows come in within 60 seconds on the reference phone of `NFR-001`, with visible progress.
  13. First the user chooses between a clean start and the whole history, each with what it gives and what it costs. The choice can be changed until the yes, and nothing that was said is lost.
  14. Accounts, categories and loans come first, then all the rest. In each list one can give another name, make several one, and remove several at once; what was removed stays listed, and comes back with one touch.
  15. The check says what each account will hold, those that the file does not have too, what goes into its starting sum, and who owes what, with what was said here and goes, before the yes.
  16. A clean start takes out nothing of this app, and asks for no backup. The whole history leaves in place what was written here after the file.
  17. A clean start, a month of use, its undo, and then the whole history with the same file give what the file and that month say.
- **Source:** DCN-023, DCN-043, DCN-045. Layout of the backup: [Source: a real one, read on 2026-12-31]. Layout of the export: [Unverified: one third-party page, https://scripts-coral-six.vercel.app/tools/money-manager;
  the publisher's help site refused automated reading on 2026-11-29]

### CAP-014 — Receive a shared file or image on iPhone
- **Phase:** v1
- The app appears in the iPhone share sheet and takes an image, a CSV or an Excel file from it, as Android does in
  step 1 (`CAP-002`, `CAP-007`, `CAP-012`).

## 4. Currencies

### CUR-001 — Money is counted per pocket
- **Phase:** MVP-1
- **Data:** `PocketSetting`, `Account.currency`, `Account.convertibility`
- **Android:** Every total, balance and figure is shown per currency. A combined figure appears only where the
  user asks for it and always carries its basis.
- **iOS:** Same
- **Acceptance:**
  1. No screen shows a single number that mixes two currencies without the label "combined, at" and a rate basis.
  2. Money in an account marked "local only" is never shown as available to another pocket.
  3. A static check fails when code adds amounts of two currencies outside the conversion engine.
- **Source:** research 07 §5.3

### CUR-002 — Reference rates, fetched by the device
- **Phase:** MVP-1
- **Data:** `FxRate`
- **Android:** Rates are fetched once a day when online, kept on the device and used as a yardstick
  [VERIFY: VER-005].
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-013` passes.
  2. Conversion works offline from stored rates and shows the date of the rate used.
  3. The rates screen names each source and says rates are for the user's own budgeting.
  4. The user can type a rate; it is stored with provider "user".
- **Source:** research 07 §4

### CUR-003 — Foreign-currency purchases: estimated, then realised
- **Phase:** MVP-1
- **Depends:** CUR-002, CAP-003
- **Data:** `Transaction.original_amount_minor`, `Transaction.fx_status`, `Transaction.fx_rate`
- **Android:** A purchase in another currency is stored with what the merchant charged and an estimated account
  amount. When the bank's amount arrives it replaces the estimate.
- **iOS:** Same
- **Acceptance:**
  1. An estimated amount carries a visible "estimated" mark everywhere it is shown.
  2. Matching the bank's line sets the realised amount and rescales the splits (`ENG-006` rule 6).
  3. A realised amount is never recomputed when rates change.
  4. A purchase that waits for a rate is settled by the bank's amount when the file says the same original amount
     (`ENG-006` rule 4). When two purchases fit, the app asks.
  5. What the text of a new line says was charged abroad is proposed in the preview. It is written only when the user
     ticks it.
- **Source:** research 07 §3.d

### CUR-004 — See amounts in another currency
- **Phase:** MVP-1
- **Data:** `Member.reporting_currency`, `FxRate`
- **Android:** A view can show its amounts converted to the reporting currency. Nothing is written.
- **iOS:** Same
- **Acceptance:**
  1. An amount with no rate keeps its own currency and an "unconverted" badge, and is left out of the converted
     total, which says how many amounts it leaves out.
  2. A carried-forward rate shows its age.
- **Source:** research 07 §3.e

### CUR-005 — What conversions cost
- **Phase:** MVP-1
- **Depends:** LED-006, CUR-003
- **Data:** `Conversion`, `Transaction.fee_of_id`
- **Android:** A view lists every conversion and foreign-currency purchase with its cost against the reference
  rate, and the fees.
- **iOS:** Same
- **Acceptance:**
  1. Costs follow `ENG-003` and its test vectors.
  2. The view never ranks or names ways to convert and gives no hint about timing.
- **Source:** research 07 §3.d, §8

### CUR-006 — Country rules apply only where they belong
- **Phase:** MVP-1
- **Data:** `Account.jurisdiction`, `Transaction.jurisdiction_override`, `RulePack`, `ParameterValue`
- **Android:** Each account and purchase has a country. A feature tied to a country's rules only applies to
  spending in that country.
- **iOS:** Same
- **Acceptance:**
  1. A purchase made in Tunisia is never offered a France-only feature.
  2. Every country-specific figure shown comes from `ParameterValue` with its source and date.
  3. The Tunisia pack is empty and the app says nothing about Tunisian rules.
- **Source:** research 07 §5.4

### CUR-007 — Reporting-currency switch per view, revaluation, reference notes
- **Phase:** v1
- A per-view currency switch, unrealised revaluation as a display, and dated reference notes with their source.

## 5. Categorisation

### RUL-001 — Automatic category and payee
- **Phase:** MVP-1
- **Data:** `PayeeAlias`, `Rule`, `TransactionSplit.category_source`, `TransactionSplit.confidence_bp`
- **Android:** Every new transaction gets a payee and a category through `ENG-005`.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-005` passes.
  2. A category chosen by learning, by words or from the starter list carries an "auto" mark until confirmed.
  3. A category the user set by hand is never changed automatically.
- **Source:** research 04 §2.2

### RUL-002 — Learning from corrections
- **Phase:** MVP-1
- **Depends:** RUL-001
- **Data:** `Payee.default_category_id`, `Payee.declined_category_ids`, `Rule`, `Rule.origin`
- **Android:** After the second identical correction, the app asks once whether to always use that category for
  that payee.
- **iOS:** Same
- **Acceptance:**
  1. Accepting applies the category to past uncategorised transactions of that payee, with an undo. The undo leaves what
     the user changed since. Money that came in is given no expense category, nor the reverse.
  2. Declining is remembered; the app does not ask again for that pair. Closing the question is not an answer.
  3. The question comes after the correction, or after an entry whose category was picked by hand is saved. One undo then takes
     back the answer and what it followed. One tap that corrects two entries or more asks at once. A category that the app
     filled in and the user saved as it was is no choice by hand.
  4. "More options" makes a rule of the entry: when the payee is this one, or the text holds these words, and if wanted
     only for this account or up to an amount, then this category. The rules are listed, switched off and deleted beside the
     payees. Writing any other rule waits for `v1`.
- **Source:** research 04 §2.2

### RUL-003 — Rule editor
- **Phase:** v1
- A screen to write, order and test rules with conditions and actions. The engine and the table exist already.

### RUL-004 — A category for a payee never seen
- **Phase:** MVP-1
- **Depends:** RUL-001
- **Data:** `Category.seed_key`, `TransactionSplit.category_source`, `TransactionSplit.confidence_bp`,
  `TransactionSplit.proposed_category_id`, `TransactionSplit.evidence`
- **Android:** A new expense at an unknown payee still gets a proposed category, from the words of its label or
  of its receipt: first against the user's own confirmed expenses, then against a starter list shipped with the
  app. Quick add shows up to three category chips, the most likely first.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-026` passes.
  2. A category is applied only at or above the floor of `ENG-026` rule 5. Below it the chips are marked
     "suggested" and nothing is applied. In quick add the one that is applied is marked "suggested" too: saving the entry
     with it on the screen confirms it, and another one picked instead counts as a proposal that was not kept. An answer that
     comes late never replaces what the user picked. When Save comes before the answer, the app looks once more while
     saving; what it finds was not seen, so it waits in "to confirm".
  3. "Why this category?" names the evidence: the words that matched, and whether they came from the user's own
     history or from the starter list.
  4. The user's own history always outranks the starter list.
  5. A "to confirm" list gathers every automatic category. All the transactions of one payee can be confirmed
     or corrected in one action. Confirming never asks about a statement; correcting what one confirmed does (`LED-010`).
  6. Settings shows how many of the last 100 proposals the user kept, among those they confirmed or corrected. It is a
     measurement, not a promise.
  7. It works offline and uses no model.
  8. "Forget the learned words" means: learn from today on. What was confirmed before teaches nothing any more, and keeps
     its category.
  9. For money that comes in from a payee the user bought from, the category of the last purchase there is offered as a
     chip, marked "refund". It is never applied by itself, neither in the form nor in a file.
- **Source:** DCN-025

## 6. Budgets

### BUD-001 — Budgets with one limit per category and currency
- **Phase:** MVP-1
- **Data:** `Budget`, `BudgetLine`
- **Android:** A budget holds lines. Each line is a limit for one category in one currency, valid until a newer
  one replaces it.
- **iOS:** Same
- **Acceptance:**
  1. Changing a limit applies from the chosen period and leaves earlier periods as they were.
  2. A line in TND counts TND spending only; nothing is converted to fill it.
  3. Spent and remaining follow `ENG-011` and its test vectors.
- **Source:** research 04 §2.3, 07 §5.2

### BUD-002 — Budget periods
- **Phase:** MVP-1
- **Data:** `Budget.period`, `Budget.start_day`, `Budget.income_series_id`, `BudgetCycle`
- **Android:** Monthly from any day 1 to 28, weekly, or from payday to payday. A new budget starts as monthly
  from day 1.
- **iOS:** Same
- **Acceptance:**
  1. A pay-cycle budget starts on each day the income the user chose is due (`ENG-011` rule 15).
  2. Changing the period type keeps past periods readable. Each amount is proposed in proportion, and the user confirms or
     corrects each (`ENG-011` rule 14).
- **Source:** research 04 §2.3

### BUD-003 — Pace instead of percentages
- **Phase:** MVP-1
- **Depends:** BUD-001
- **Data:** `BudgetLine`, `TransactionSplit`
- **Android:** Each line shows whether it is on track, and the date it runs out when it is not. This is shown in
  the app; no push notification is sent unless the user opts in.
- **iOS:** Same
- **Acceptance:**
  1. No pace state other than "over" appears before a quarter of the period has passed.
  2. A line never changes state because an exchange rate moved.
  3. The wording says how the date was computed ("at this month's pace").
- **Source:** DCN-012; research 08 §1, §B.4

### BUD-004 — Carry-over
- **Phase:** MVP-1
- **Data:** `BudgetLine.rollover_policy`
- **Android:** A line can carry its unspent amount, or both unspent and overspent amounts, into the next period.
- **iOS:** Same
- **Acceptance:**
  1. The carried amount is shown separately from the limit.
  2. Changing the policy applies from the period after the one it is said of, the running one or a later one.
- **Source:** research 04 §2.3

### BUD-005 — Combined view at a planning rate
- **Phase:** MVP-1
- **Depends:** BUD-001, CUR-002
- **Data:** `Budget.planning_rate`, `Budget.planning_rate_base`, `Budget.planning_rate_quote`
- **Android:** Budgets of two currencies can be viewed together at a rate the user declares.
- **iOS:** Same
- **Acceptance:**
  1. The combined view is labelled with the rate and its origin and changes no line.
  2. With no declared rate, the period's average reference rate is used and named.
  3. A purchase that is in a line of each currency counts once, in what was carried too. What the lines leave out or do not
     know is said here as well.
  4. A limit that is over, or runs out early, in its own currency says so here too, with the name of the currency when the
     category has a limit in several. The planning rate changes none of it (`BUD-003` acceptance 2).
- **Source:** research 07 §5.2

### BUD-006 — Budget proposals from the user's own history
- **Phase:** MVP-2
- **Depends:** BUD-001
- **Data:** `BudgetLine.origin`
- **Android:** The app proposes a limit for a category that has none, and a new limit for a line that never
  fits, from the user's own typical spending.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-021` passes.
  2. A proposal states the typical amount and how many periods it rests on, and never says what to spend.
  3. An accepted proposal starts with the next period.
- **Source:** research 08 §2

### BUD-008 — A yearly limit beside the one of the period
- **Phase:** MVP-1
- **Depends:** BUD-001
- **Data:** `BudgetLine.span`
- **Android:** A category can have a limit for the calendar year, alone or beside its limit for each period.
- **iOS:** Same
- **Acceptance:**
  1. Both are shown when both exist: one can be on track while the other is over.
  2. A yearly line follows `ENG-011` rule 11. It carries nothing into the next year.
  3. A purchase counts in both. Changing one limit never changes the other.
- **Source:** DCN-030

### BUD-009 — An expense says what it does to its limits
- **Phase:** MVP-1
- **Depends:** BUD-001
- **Data:** `BudgetLine`, `Transaction`, `TransactionSplit`
- **Android:** While an expense is written, one line under its amount says what will be left of the limit it counts in, or
  by how much it goes over. The message that follows the save says it too.
- **iOS:** Same
- **Acceptance:**
  1. The line names the limit, its period and the amount: what will be left, or, with a warning colour and an icon, what is
     over. It follows each key without reading the ledger again.
  2. When the expense counts in several limits, the one shown is, in this order, one that it crosses, one that is over
     already, the one with the smallest share left. How many others are over is said.
  3. Saving an expense that crosses a limit gives a message of its own, with the undo and a way to the budget. A correction
     that crosses has no undo there, like any correction. While the limit was over already, the usual message "saved" says
     by how much, and no message is added.
  4. Only an expense dated in a period that still runs, and not after today, says anything. One that is corrected is first
     taken out of what was spent, so nothing counts twice. What came back for it counts as it will once the form is saved:
     linked, no longer linked, and not before its day. Nothing is said while it cannot be taken off, being in a currency
     without a rate.
  5. An expense is always saved, whatever its limits say.
  6. The fees of an expense are not spoken of: the line and the message are about the expense itself.
- **Source:** DCN-033

### BUD-010 — What is over, now and in the periods before
- **Phase:** MVP-1
- **Depends:** BUD-001
- **Data:** `BudgetLine`
- **Android:** The first page has a card while a limit is over or will run out early. The budget page adds up what is over
  in the period, and shows the last six periods before the running one.
- **iOS:** Same
- **Acceptance:**
  1. The card of the first page holds the three limits that matter most, then how many others there are. Without any, there
     is no card, nor when the user switched that kind of advice off; one they hid is not in
     it (`SCR-016`).
  2. The total over the limits is one figure per currency, never converted. What is left in the others stands beside it and
     is never taken off.
  3. A limit on a group and one on a category inside it never count the same money twice: the larger of the two is what is
     over. Limits of the year are not in the total of a period.
  4. Each past period shows its total and its lines, with the limits that held then.
  5. A restored backup brings every limit back, those of past periods too.
- **Source:** DCN-033

### BUD-007 — Envelope budgeting
- **Phase:** v1
- Assign every unit of income to an envelope, with moves between envelopes, on the same tables.

## 7. Obligations

### OBL-001 — Bills, subscriptions and regular income
- **Phase:** MVP-1
- **Data:** `Series`
- **Android:** The user records anything that repeats: a bill, a subscription, a salary, a regular transfer or a
  savings contribution, with its amount, currency, schedule and account, and whether to be reminded: on for what
  must be paid by hand, off for what is charged automatically.
- **iOS:** Same
- **Acceptance:**
  1. The schedule picker covers weekly, monthly, quarterly and yearly, "last day of the month" and one-off.
  2. A subscription billed in another currency keeps its charge currency separate from the account's.
  3. Ending a series keeps its history and creates a proof entry (`COA-002`).
  4. A bill recorded when entries of the same payee are already in the usual week (`ENG-009`): its page says that the days
     ahead may look short for some weeks. The figure is not changed.
- **Source:** research 04 §2.4, 07 §3.b

### OBL-002 — Expected payments are matched to real ones
- **Phase:** MVP-1
- **Depends:** OBL-001
- **Data:** `Occurrence`
- **Android:** Each expected payment is matched to the transaction that paid it and becomes "paid".
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-008` passes.
  2. The user can match or unmatch by hand; a manual match is never undone automatically.
  3. An unpaid expected payment becomes "missed" after 5 days and stays in safe-to-spend until paid or skipped.
- **Source:** research 04 §2.4

### OBL-003 — Reminders that survive restarts and travel
- **Phase:** MVP-1
- **Depends:** OBL-002
- **Data:** `ScheduledNotification`, `Snooze`, `Series.is_reminder_on`, `Series.reminder_lead_days`
- **Android:** Reminders for bills to pay, trials, cancel-by dates and missed payments, at the user's chosen
  time [VERIFY: VER-006].
- **iOS:** Same reminders. At most 48 are handed to the system at once; the app tops them up when opened and
  from its daily background refresh. A real iPhone shows it after step 1 (`DCN-029`).
- **Acceptance:**
  1. Every test vector of `ENG-012` passes.
  2. After a restart or a time-zone change, the scheduled set equals the wanted set: at once on Android, at the
     next opening or background refresh on iPhone.
  3. A reminder whose time has passed, that the user did not open and that is no longer in the notification tray,
     appears in "You may have missed" while its bill, trial or date is still open. The card says the reminder may
     have been missed, never that it was. It goes when the item is settled, when it is put off
     before it was said to be absent, or when the user closes the card.
  4. Amounts are hidden in reminder text unless the user turned them on.
  5. Without notification permission the app shows the same items in an in-app list and says reminders are off.
- **Source:** research 03 §4.2, 06 risk R7

### OBL-004 — Price changes, without false alarms from exchange rates
- **Phase:** MVP-1
- **Depends:** OBL-002
- **Data:** `SeriesTerms`, `Occurrence`, `Transaction`
- **Android:** When a recurring charge costs more than the accepted price, the app says so, in the currency the
  merchant bills in.
- **iOS:** Same
- **Acceptance:**
  1. A foreign subscription whose price is unchanged never raises a price alert, whatever the rate did.
  2. The exchange-rate effect is shown under its own name.
  3. "Keep" accepts the new price from the next date on.
  4. A series whose charge currency is unknown shows why detection is off and how to turn it on.
- **Source:** research 07 §3.b

### OBL-005 — Trials, notice periods and cancel-by dates
- **Phase:** MVP-1
- **Depends:** OBL-001
- **Data:** `SeriesTerms.trial_ends_on`, `Series.notice_period_days`, `Series.commitment_ends_on`, `Series.planned_end_on`, `Payee.cancel_url`
- **Android:** A subscription can have a trial end, a notice period and a commitment end. The app computes the
  last day to cancel and keeps the user's own cancel link and notes.
- **iOS:** Same
- **Acceptance:**
  1. The cancel-by date follows `ENG-008` rule 10 and is blank when the notice period is unknown.
  2. The cancel link is one the user typed; the app ships none.
  3. "I plan to cancel" sets a reminder and changes no forecast until the series is ended.
- **Source:** research 04 §2.4

### OBL-006 — Upcoming list
- **Phase:** MVP-1
- **Depends:** OBL-002
- **Data:** `Occurrence`
- **Android:** A list of what is due, grouped by week, with totals per currency.
- **iOS:** Same
- **Acceptance:**
  1. Each row can be marked paid, skipped or snoozed in one swipe.
  2. Totals are per currency.
- **Source:** research 04 §2.4

### OBL-007 — Detection of recurring charges
- **Phase:** MVP-2
- **Depends:** OBL-001
- **Data:** `Series.origin`, `Series.detection_confidence_bp`
- **Android:** The app proposes series it found in the transaction history.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-020` passes.
  2. A proposal shows the transactions it rests on and is never applied without the user's action.
  3. A declined proposal is not made again.
- **Source:** research 08 §B.1

### OBL-008 — Proof vault with legal clocks
- **Phase:** v1
- Warranties and return windows from attached receipts, with dated French parameters, for France only.

### OBL-009 — Amounts to check
- **Phase:** MVP-1
- **Depends:** OBL-002, OBL-003
- **Data:** `Series.is_estimate_counted`, `Series.asked_from`, `SeriesTerms.careful_minor`, `Snooze`
- **Android:** A bill, a subscription or an income whose amount changes each time is asked about on its day. From then on the
  usual amount counts in the balance, to be checked, unless its switch is off; then nothing counts until the user answers.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-035` passes.
  2. On the day, at the reminder time, one notification asks for the amount (`NTF-010`), for an income too.
  3. What is to be checked is listed on the first page until it is answered. The answers are: it is right; the real
     amount and its day; not received, or not paid yet, which asks again the next day; none this time; or it is another
     entry that is there already. Each one can be undone. When a count of the cash may hold the payment that an answer writes,
     the app asks that first (`LED-010`), as for any date that is said to be paid.
  4. While an amount in it is to be checked, the balance of an account and the total of its currency say so, and so does the
     line of what is apart. A statement and a count say that they are compared without it.
  5. Beside the usual amount the user can give the least that an income can be, or the most that a bill can be. What can be
     spent counts that one until the amount is checked (`ENG-009` rule 12); every other figure counts the usual one.
  6. An entry that settles the date takes the place of the estimate, typed or imported: the money is never counted twice.
  7. After three checked amounts the app proposes a better usual amount (`SUG-014`). Nothing changes until the user agrees.
- **Source:** DCN-037

### OBL-010 — What a bill cost through time
- **Phase:** MVP-1
- **Depends:** OBL-002
- **Data:** `SeriesTerms`, `Occurrence`, `Transaction`
- **Android:** The page of a bill, a subscription or an income says its prices: since when each one, and how much more or less than the one before.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-045` passes.
  2. It only reads what was paid. Nothing is typed, kept or proposed.
  3. What was paid before the user followed it is there when nothing else can be meant, and the page says that it was found, and how.
  4. Nothing is shown before there are two prices, or three payments of an amount that varies.
- **Source:** DCN-044

## 8. Foresight

### FOR-001 — Safe-to-spend per pocket
- **Phase:** MVP-1
- **Depends:** OBL-002, CUR-001
- **Data:** `PocketSetting.buffer_minor`, `Occurrence`, `Series.is_income_guaranteed`
- **Android:** The home screen shows, for each pocket, what can be spent until an income, the one
  before which the pocket leaves least, per day and for today.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-009` passes.
  2. Tapping the figure lists every amount added or subtracted, each opening its source.
  3. A shortfall in one pocket is shown even when another pocket has plenty; covering it reads "needs a
     conversion".
  4. With no income recorded the figure says "no income planned" and looks 30 days ahead, and up to day 45 when something
     is to be paid after them: it says how many days it counts.
  5. State is shown with a word and an icon, never by colour alone.
  6. A small income that comes before a large bill does not hide the bill: the figure is that of the days that leave
     least, and the screen says until when it counts.
  7. The amount per day can go every day without any later bill of the next 45 days being short, by what is planned. When it
     has to last longer than the figure counts, the screen says until when, and lists what it rests on.
- **Source:** research 04 §2.5, 07 §5.3; milestone review of 2026-12-31

### FOR-002 — The horizon: the next 45 days with the low point marked
- **Phase:** MVP-1
- **Depends:** FOR-001
- **Data:** `Occurrence`, `PocketSetting.buffer_minor`
- **Android:** Under safe-to-spend, a chart of the pocket's expected balance for 45 days, with the lowest point
  and its date marked, and the bills and income that shape it.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-010` passes.
  2. Touching a day lists what is due that day.
  3. The chart has a text alternative: "Lowest point: 260 € on 11 March, after rent and before salary."
  4. The chart refreshes after any change to the ledger.
- **Source:** research 04 §3, 08 §1

### FOR-003 — Typical range, and honesty while learning
- **Phase:** MVP-1
- **Depends:** FOR-002
- **Data:** `Transaction`
- **Android:** Once there is enough history, the horizon shows a band for the user's typical spending. Before
  that it shows bills only and says so.
- **iOS:** Same
- **Acceptance:**
  1. The band appears only when `ENG-016` reports enough data; before that the screen shows progress ("3 of 4
     weeks, 12 of 20 purchases").
  2. The band is called a "typical range" and never a probability.
  3. One sentence under the chart explains the band, with the number of weeks it rests on. It is always shown: a pale
     band is not something people think of touching.
- **Source:** research 08 §B.3, finding 9

### FOR-004 — Shortfall warning
- **Phase:** MVP-1
- **Depends:** FOR-002, OBL-003
- **Data:** `Occurrence`, `ScheduledNotification`
- **Android:** When a pocket is expected to go below zero within 10 days, the app sends one notification and
  shows what causes it and what can be done.
- **iOS:** Same
- **Acceptance:**
  1. One notification per pocket and shortfall; it is not repeated daily. The first day below zero moves with each
     purchase: a warning covers the ten days around its own day, until that day has passed.
  2. The screen lists the payments before the low point and offers the actions that exist: skip or lower a
     savings transfer, mark a bill as already paid, or note that money must be converted.
  3. The warning disappears, without a notification, when the forecast is clear again.
- **Source:** DCN-012; research 08 §E (just-in-time alerts)

### FOR-006 — The result of each month
- **Phase:** MVP-1
- **Data:** `Transaction`, `TransactionSplit`
- **Android:** For each month and each currency: what came in, what went out, and the difference, in words: saved, about
  even, or more went out than came in. Bars show the last twelve months.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-029` passes.
  2. The month that is not over says "so far" and gets no verdict.
  3. Each figure opens its entries, under the figure itself. The difference opens through its two halves.
  4. Transfers between own accounts are in none of the figures; what left for another currency is said apart.
- **Source:** DCN-030

### FOR-007 — The end of the month and of the year
- **Phase:** MVP-1
- **Depends:** FOR-002, FOR-006, BUD-001
- **Data:** `Occurrence`, `Series`, `BudgetLine`
- **Android:** What may be left on the last day of the month, and what the year may end with: at the usual pace, and if
  the budgets are kept.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-030` passes.
  2. Both are called an estimate and shown as a range. The figure of the year waits for three full months, and says so.
  3. Each opens what it is made of: what happened, planned income, bills, usual spending.
  4. It never says what to do with the money (`GRD-004`).
- **Source:** DCN-030

### FOR-008 — The month as a calendar
- **Phase:** MVP-1
- **Depends:** FOR-002, FOR-006
- **Data:** `Transaction`, `Series`, `Setting`
- **Android:** The transactions can be seen as a list or as a calendar: what each day of the month cost and brought, and
  what the days to come are expected to.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-037` passes.
  2. A day that is over and a day to come do not look the same, without the help of a colour. What is planned is never
     added to what was recorded.
  3. A day shows whole units, and says so. Touched, it opens its own entries with their exact amounts, and what is planned
     that day. A screen reader reads the exact amounts of each day.
  4. One currency at a time, the user's own first. A day that holds something else, in another currency say, has a mark.
  5. The choice between the list and the calendar is remembered. The list is what the app starts with. Both can be reached
     before anything is noted, and when a month cannot be read.
  6. What is missing from the figures of the month for want of a rate is told under them (`ENG-037` rule 6). Of days too far
     ahead to be worked out (`ENG-010`), it says that they are not known yet, never that nothing is planned.
  7. An expense added from a day is of that day. A draft comes back on it too, and the form says so.
- **Source:** the user, 2026-12-31

### FOR-005 — Home-screen widgets
- **Phase:** v1
- Safe-to-spend and quick add on the home screen, on Android and iPhone.

## 9. Coach with proof

### COA-001 — Suggestions: a fact, an impact, one action
- **Phase:** MVP-1
- **Depends:** OBL-004, OBL-005
- **Data:** `Suggestion`
- **Android:** A suggestion states what the app noticed, what it would change in money terms, the evidence, and
  one action the user can take in one tap, with "not now" and "do not show this kind".
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-018` passes.
  2. Every figure in a suggestion opens the transactions behind it.
  3. Accepting runs one action from the closed list and can be undone.
  4. No suggestion names a provider or a financial product, and none uses the words "you should".
  5. Step 1 ships the eight suggestion types marked MVP-1 in [04-intelligence.md](04-intelligence.md).
- **Source:** research 04 §2.12, 08 §2, §F

### COA-002 — The proof ledger
- **Phase:** MVP-1
- **Depends:** COA-001
- **Data:** `Suggestion`, `Series`
- **Android:** A screen lists what the user acted on and whether the ledger confirmed it: pending, verified, not
  confirmed, or reversed, with the realised amount per currency.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-019` passes.
  2. The word "saved" appears only on verified entries. Anything else reads "observed change" or "estimate".
  3. Counting stops 12 months after the action.
  4. A charge that comes back reverses the entry and tells the user once.
- **Source:** research 08 §2

### COA-003 — A weekly limit and the user's switches
- **Phase:** MVP-1
- **Depends:** COA-001
- **Data:** `Suggestion`, `Setting`
- **Android:** At most three new suggestions a week, apart from those with a date in the next 7 days. Each type
  can be switched off.
- **iOS:** Same
- **Acceptance:**
  1. A type dismissed three times in a row goes quiet for 90 days and says so once.
  2. Suggestions never send a push notification.
  3. Suggestions to spend less only ever concern categories of nature "discretionary".
- **Source:** research 08 §2, §E

### COA-004 — Insight feed
- **Phase:** MVP-1
- **Depends:** COA-001
- **Data:** `Suggestion`, `Occurrence`
- **Android:** One screen gathers suggestions, then facts worth knowing (a price change, an unusual charge, what
  is due this week).
- **iOS:** Same
- **Acceptance:**
  1. Each insight states its basis and opens its transactions.
  2. An insight without enough data is absent; its place explains what is still being learned.
- **Source:** research 04 §2.11

### COA-005 — Month in review
- **Phase:** MVP-2
- **Depends:** COA-004
- **Data:** `TransactionSplit`, `Suggestion`
- **Android:** At the end of each budget period: where the money went, what changed against the user's typical
  month, what was verified in the proof ledger.
- **iOS:** Same
- **Acceptance:**
  1. A change in a category is called an observed change.
  2. Comparisons use the median of earlier periods and say how many periods.
  3. One page per currency; a combined page only on request.
- **Source:** research 04 §2.11

### COA-006 — Goals
- **Phase:** MVP-2
- **Depends:** OBL-001
- **Data:** `Goal`
- **Android:** Save for something with a target and an optional date, fed by a savings series.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-024` passes.
  2. After a proof entry is verified, the app may propose putting that amount toward a goal.
  3. A goal never counts money twice against safe-to-spend.
- **Source:** research 04 §2.6

### COA-007 — Wording refined by a model
- **Phase:** Later
- Not planned. Suggestion text rewritten by a model. It could return only through a model that runs on the phone at no cost (`DCN-021`).

## 10. Ask and Decide

### ASK-001 — Can I afford it?
- **Phase:** MVP-1
- **Depends:** FOR-002
- **Data:** `Occurrence`, `Series`
- **Android:** The user types an amount, a currency and a date. The app shows the consequences: the new
  safe-to-spend, the new low point, and whether any pocket goes short.
- **iOS:** Same
- **Acceptance:**
  1. The answer is the horizon with and without the purchase (`ENG-010` rule 7), never a bare yes or no.
  2. Nothing is saved unless the user chooses "plan this purchase", which creates a one-off series.
  3. A purchase in a currency other than the pocket's is converted as an estimate and labelled.
  4. The result states the range it rests on while the model is still learning.
- **Source:** research 08 §3

### ASK-002 — Questions in plain words
- **Phase:** MVP-2
- **Depends:** ASK-001
- **Data:** `AskHistory`
- **Android:** The user types a question in French or English. The app recognises a fixed set of patterns on the
  device and answers from the ledger.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-022` passes.
  2. The interpreted question is shown as editable chips above the answer.
  3. A question that fits no pattern gets "I cannot answer that yet" and examples.
  4. No network request is made.
- **Source:** DCN-008; research 08 §D

### ASK-003 — Free-form questions through a model on the phone
- **Phase:** Later
- Not planned. A question in free words turned into a plan in the closed vocabulary of the question patterns. It could return only through a model that runs on the phone at no cost (`DCN-021`).

## 11. Worth-it

### WTH-001 — Was it worth it?
- **Phase:** MVP-1
- **Data:** `Rating`
- **Android:** A week after a discretionary purchase of at least 20 major units of its own currency (20,00 EUR,
  20,000 TND), the app asks once: worth it, okay, or regret. Questions are gathered into one weekly review, which
  opens on the first day of the user's week.
- **iOS:** Same
- **Acceptance:**
  1. At most 5 purchases are asked about per week, the largest first.
  2. The question is asked inside the app, never by push notification.
  3. Skipping is always possible and is never counted against the user.
  4. Only purchases in categories of nature "discretionary" are asked about.
  5. A purchase recorded more than 14 days after its date is never asked about (`GRD-016`).
  6. The whole weekly review can be switched off in Settings.
- **Source:** research 08 §4

### WTH-002 — Is this subscription used?
- **Phase:** MVP-1
- **Depends:** OBL-001
- **Data:** `Rating.use_level`, `Rating.use_count`
- **Android:** Once a month, for each subscription, one tap: used often, sometimes, never; or a number of uses.
  The app shows the cost per use.
- **iOS:** Same
- **Acceptance:**
  1. Cost per use = the month's charge ÷ the number of uses, shown only when a number was given.
  2. Two months of "never" in a row produce a suggestion.
  3. The check can be switched off per subscription.
- **Source:** research 08 §4

### WTH-003 — Value by category
- **Phase:** MVP-2
- **Depends:** WTH-001
- **Data:** `Rating`, `TransactionSplit`
- **Android:** For each category and payee with enough ratings: how much went to purchases rated worth it, okay
  and regret.
- **iOS:** Same
- **Acceptance:**
  1. A category needs at least 8 rated purchases to appear.
  2. The view states counts and amounts and draws no conclusion.
- **Source:** research 08 §4

### WTH-004 — Own price index
- **Phase:** MVP-2
- **Depends:** OBL-004
- **Data:** `SeriesTerms`, `Transaction`
- **Android:** What the user's own recurring charges did over 12 months, per currency.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-023` passes.
  2. The figure is never compared with an official inflation rate.
- **Source:** research 08 §4

## 12. Trust

### TRU-001 — App lock
- **Phase:** MVP-1
- **Data:** `Setting`
- **Android:** Fingerprint or face unlock, with a PIN as a fallback, and a lock delay the user chooses. The lock is
  off until the user turns it on; the delay then starts at 1 minute.
- **iOS:** Same, with Face ID or Touch ID.
- **Acceptance:**
  1. The app shows no amount in the task switcher, whatever the other settings.
  2. After 5 wrong PINs the app waits 30 seconds. Each further wrong PIN doubles the wait, up to 15 minutes.
  3. The lock protects the screen; the database key stays in the system keystore.
- **Source:** research 05 §2.2

### TRU-002 — Encrypted backup and restore
- **Phase:** MVP-1
- **Data:** `Setting`, `Attachment`
- **Android:** One file, encrypted with a passphrase the user chooses, saved where the user picks.
- **iOS:** Same, through the Files picker.
- **Acceptance:**
  1. A backup restores on the other platform.
  2. A wrong passphrase fails cleanly and changes nothing.
  3. Restore asks before replacing data and keeps the replaced database until the next start. Data is anything that the
     first run did not write itself: an account without any entry too.
  4. A backup is refused while the ledger has an open integrity breach (`ENG-014` rule 4).
  5. The app reminds the user when the last backup is older than a month and something changed since. The delay can be
     changed, and the reminder switched off. What the app settles by itself when a rate comes does not count. A last
     backup dated after today, by a clock that was ahead, counts as made today. With no backup at all, the reminder comes
     once there has been something to lose for as long.
  6. The passphrase has at least 12 characters and is typed twice. A space at its end is pointed out: the user keeps it
     or takes it off.
  7. The backup holds the kept receipt photos. The app shows its size before saving and offers a backup
     without photos.
- **Source:** DCN-016; research 05 §2.3

### TRU-003 — Export everything
- **Phase:** MVP-1
- **Depends:** CAP-012
- **Data:** `Transaction`, `TransactionSplit`, `Attachment`
- **Android:** Export transactions as CSV or Excel: all of them, or a period, some accounts or some categories.
  Export the whole database as documented JSON. Kept receipt photos can be added, as a folder inside a zip file.
- **iOS:** Same, through the share sheet and the Files picker.
- **Acceptance:**
  1. Every test vector of `ENG-028` passes.
  2. An export imported into an empty install through `CAP-012` gives the same accounts, categories, transfers,
     splits, currencies and balances.
  3. An export imported back into the install it came from creates nothing.
  4. Amounts are in major units with a dot as decimal separator, and the currency code in its own column. In
     Excel, dates are date cells and amounts are number cells.
  5. The JSON export states its schema version.
  6. The app says that an exported file is not encrypted, before each one.
- **Source:** DCN-023; research 05 §3

### TRU-004 — Privacy on screen
- **Phase:** MVP-1
- **Data:** `Setting`
- **Android:** A "hide amounts" switch, off at first; amounts left out of notifications by default; and screenshots
  blocked while the option is on. Before Android 13 the same system switch hides the app in the task switcher and
  blocks screenshots, so there screenshots are always blocked and Settings says why. A hidden amount keeps its
  currency and loses its sign. An eye on each page, or a tap on an amount that stands alone, shows all of them until
  the eye is tapped again or the app is left. What the user types now stays readable, and so do bars, shares,
  rates and the words around an amount. A key pressed on an amount that was kept begins a new one: added to it, it
  would show all of it. A sheet or a dialog that hides one has an eye of its own. The photo or the PDF of a saved receipt
  is covered too, and a touch shows it with the amounts; the one that is being read is not, for it is compared to the paper.
- **iOS:** Same, except that screenshots cannot be blocked; the app blurs in the task switcher instead.
- **Acceptance:**
  1. With "hide amounts" on, no figure that the app kept is readable until tapped, a screen reader included.
  2. Notification text contains no amount unless the user turned it on.
  3. With "hide amounts" on, the photo of a saved receipt is covered on each page, and again once the app was left.
- **Source:** research 05 §2

### TRU-005 — Nothing leaves the phone
- **Phase:** MVP-1
- **Data:** `FxRate`
- **Android:** The only network requests are for public exchange rates, and for sealed backups once the user has
  connected their Google Drive (`TRU-008`). There is no analytics, no crash upload and no account of the app. What the user
  gives to another app by hand, an export or a receipt (`CAP-007` acceptance 14), is sent by that app.
- **iOS:** Same
- **Acceptance:**
  1. A test runs the app with a recording network layer and fails on any request to a host outside the allow-list.
  2. A rate request carries no identifier and no amount.
  3. Settings lists every host the app can contact.
  4. The build holds no package and no host from the deny-list of `GRD-015`.
- **Source:** DCN-003; research 05 §1

### TRU-006 — Delete everything
- **Phase:** MVP-1
- **Data:** `Setting`
- **Android:** One action erases the database, the keys, receipt photos, learned words, pending captures and
  scheduled reminders.
- **iOS:** Same
- **Acceptance:**
  1. After deletion the app starts as on first install.
  2. The action asks for confirmation and offers a backup first.
- **Source:** research 05 §3

### TRU-007 — Data health
- **Phase:** MVP-1
- **Data:** `Transaction`, `TransactionSplit`
- **Android:** A daily check of the ledger's invariants, with any breach shown in Settings.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-014` passes.
  2. A breach is never repaired silently.
  3. The page advises to look at the entry first. When that does not help and a backup exists, it offers to restore it and
     says what would be lost: everything written since its date.
- **Source:** research 06 §5

### TRU-008 — Backups that go to Google Drive by themselves
- **Phase:** MVP-1
- **Depends:** TRU-002
- **Data:** `Setting`
- **Android:** The user connects a Google account, chooses a passphrase once and how often a backup goes: every day, every
  week, every month or never. The app lists what lies there, puts one back and deletes the ones chosen.
- **iOS:** Not there yet: the app does not speak of it.
- **Acceptance:**
  1. Nothing is sent before the user has connected an account and chosen how often, for this very ledger. A ledger that was
     put back, or a new one, starts with it off and says so.
  2. What leaves the phone holds no amount, no name and no passphrase outside the sealed bytes: only the date, the model of
     the phone and a number drawn at random for this install.
  3. A backup goes when the time has come and something changed since the last one, in the daily task or when the app is
     opened. An empty ledger is never sent.
  4. A backup counts as sent once Drive holds just the bytes that were sent. Only then do those of this install beyond the
     ten latest go to the trash of Drive. The app never deletes by itself the backup of another phone, nor the last one.
  5. The list shows the date, the size and the phone of each. One is deleted after a question; the last one is not.
  6. The passphrase and the token are never stored. Another passphrase sends a backup at once, unless "never" was chosen,
     which it leaves as it is; the app says that older ones keep theirs.
  7. A backup from there opens like any other, with the passphrase alone, on a phone that never saw it.
  8. When Drive refuses, is full or asks for the user again, or when one was due and nothing arrived for the time chosen and
     three more days, the settings and the page say so. The time counts from the last one that arrived, or from the day the
     user switched it on or gave another passphrase, and never from before the first entry. What changed must have waited
     for three days itself. No connection is not said: the app tries again.
  9. To disconnect, to choose "never" or to give another passphrase stops a backup under way before its bytes go.
- **Source:** DCN-034

## 13. Onboarding and settings

### SET-001 — First run
- **Phase:** MVP-1
- **Data:** `Member`, `Account`, `Series`
- **Android:** Language, home currency, a first account with its balance, the next income and up to three bills.
  Each step can be skipped.
- **iOS:** Same
- **Acceptance:**
  1. A first safe-to-spend figure appears in under two minutes.
  2. Skipping every step still leads to a usable app with clear empty states.
  3. A second currency can be added during onboarding or later.
  4. The first screen offers "I am coming from another app", which opens `CAP-012`. After it, onboarding skips
     the steps the import already answered.
- **Source:** research 04 §2.14

### SET-002 — Settings
- **Phase:** MVP-1
- **Data:** `Setting`, `Member`, `PocketSetting`
- **Android:** Language, currencies and buffers, week start, reminder time and quiet hours, capture, receipt
  photos, learned words, import profiles, privacy, backup, export, data health, the switch for each kind of
  notification and suggestion, the one for the weekly review, what "occasional" does, and Hijri dates.
- **iOS:** Same, without the capture listener.
- **Acceptance:**
  1. Every default listed in [07-delivery.md](07-delivery.md) can be changed here or on the item it belongs to, or
     is named as fixed.
  2. Changing a setting takes effect without restarting.
- **Source:** research 04 §2.15

### SET-003 — Empty and learning states
- **Phase:** MVP-1
- **Data:** none
- **Android:** Every screen has a designed state for no data, and every intelligence item has one for "still
  learning".
- **iOS:** Same
- **Acceptance:**
  1. No screen shows a zero, a blank chart or a spinner where data is simply missing.
  2. A learning state says what is missing and how far along it is.
- **Source:** research 08 §B.5

### SET-004 — Accessibility
- **Phase:** MVP-1
- **Data:** none
- **Android:** Text scales with the system, every control has a label, amounts are read as money by the screen
  reader, and nothing depends on colour alone.
- **iOS:** Same, with VoiceOver and Dynamic Type.
- **Acceptance:**
  1. Text and controls meet a contrast of 4.5 to 1 in both themes.
  2. Every screen works at the largest system text size without clipped amounts.
  3. Touch targets are at least 48 by 48 density-independent pixels.
  4. Charts have a text alternative.
- **Source:** research 04 §2.15

### SET-006 — Hijri dates
- **Phase:** MVP-1
- **Data:** `Setting`
- **Android:** The Hijri date is shown small beside the usual date of a day, in the list, in an entry and in "Upcoming".
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-031` passes.
  2. The user reads both dates at first, and can keep the usual ones only or the Hijri ones only; each choice shows what it
     gives for today. (Ruled 2026-12-31.)
  3. The months can be written in Arabic instead (« رجب 1448 »), in Latin letters until the user asks. The digits stay 1, 2, 3.
     It is a choice of its own, for these dates only: the app stays in its language. It holds for zakat too, which shows
     the Hijri date whatever the choice of 2. (Ruled 2027-01-01.)
  4. Where both are shown, today and yesterday carry their usual date too: "Today, Thursday, December 31 · 21 Rajab 1448".
     The word alone, as elsewhere in the app, would leave the Hijri date without the one it stands beside.
  5. With the Hijri ones only, the days above a list are written in that calendar. The day picked for an entry, a bill to come
     and a file that is exported keep the usual date too: a bank and a bill know no other.
  6. The user can move the start of a month by one or two days, for this month or any other. The page says that the dates
     are calculated and that the moon or an authority may say otherwise.
  7. No budget, bill or report follows the Hijri month. Only zakat does (`ZAK-001`).
- **Source:** DCN-030

## 14. Zakat

### ZAK-001 — Zakat on money
- **Phase:** MVP-1
- **Depends:** SET-006, CUR-002
- **Data:** `Account.is_zakat_counted`, `ZakatThreshold`, `ZakatItem`, `ZakatRecord`, `Setting`
- **Android:** A page of its own: the accounts that count, what the user types (gold, cash kept elsewhere, money lent,
  debts due), the threshold that applies, since when the total is above it, the day the lunar year ends, and 2.5 %.
- **iOS:** Same
- **Acceptance:**
  1. Every test vector of `ENG-032` passes.
  2. Nothing is counted before the user has chosen accounts and typed a threshold; the page says which one is missing.
  3. The total says "estimated", with the rate and its day, and appears on no other screen (`DCN-031`).
  4. When the total falls below the threshold, the page says so and says what the chosen rule does with it.
  5. The day that is due can be kept as a record, with the entry that paid it. A record never changes afterwards.
  6. The page says that it calculates and gives no religious ruling, and that schools differ on what counts.
  7. An authority's yearly figure is typed by the user, with its year. The app fetches none and proposes none.
- **Source:** DCN-031

## 15. Non-functional requirements

### NFR-001 — Speed
- **Phase:** MVP-1
- **Data:** none
- **Android:** Measured on a mid-range phone with a database of 20,000 transactions.
- **iOS:** Same
- **Acceptance:**
  1. Cold start to a drawn home screen in under 2 seconds.
  2. The add button opens the keypad in under 300 milliseconds.
  3. A search returns in under 500 milliseconds.
  4. The transaction list scrolls without dropped frames.
  5. Recomputing safe-to-spend and the horizon after a change takes under 200 milliseconds.
- **Source:** research 04 §2.1

### NFR-002 — Works offline
- **Phase:** MVP-1
- **Data:** none
- **Android:** Every feature of the first build works with no network, apart from fetching new rates.
- **iOS:** Same
- **Acceptance:**
  1. The whole test suite passes with the network disabled.
- **Source:** DCN-003

### NFR-003 — The engines are tested from this spec
- **Phase:** MVP-1
- **Data:** none
- **Android:** Every test vector in [03-engines.md](03-engines.md) is an automated test named after its engine
  and vector number.
- **iOS:** Same tests; they are pure logic and run once.
- **Acceptance:**
  1. A script lists the vectors of the spec and fails when one has no test.
  2. Engine code has no dependency on the interface or on the database driver.
- **Source:** research 06 §5

### NFR-004 — No lost data
- **Phase:** MVP-1
- **Data:** none
- **Android:** Every multi-row change is one database transaction. The app survives being killed at any moment.
- **iOS:** Same
- **Acceptance:**
  1. A test kills the app during an import and finds either the whole import or none of it.
  2. The integrity check passes after every test scenario.
- **Source:** research 06 §5

### NFR-005 — Supported systems
- **Phase:** MVP-1
- **Data:** none
- **Android:** The minimum Android version is the highest minimum required by the pinned toolchain and packages
  [VERIFY: VER-007].
- **iOS:** The minimum iOS version follows the same rule [VERIFY: VER-007].
- **Acceptance:**
  1. The two minimum versions are written in [06-architecture.md](06-architecture.md) and enforced by the build.
- **Source:** research 03 §2

### NFR-006 — Battery and size
- **Phase:** MVP-1
- **Data:** none
- **Android:** Background work is one daily task, plus, when capture is on, the notification listener and one
  short job after a captured message. A time-zone change starts the same short job.
- **iOS:** One daily background refresh, when the system grants it. Its length is measured after step 1 (`DCN-029`).
- **Acceptance:**
  1. The daily task finishes in under 10 seconds on the test database.
  2. The app works correctly when the system never runs the background task: everything is recomputed on open.
  3. The receipt reader's language data ships inside the app. Nothing is downloaded at first use.
- **Source:** research 03 §4

## 16. Later phases in outline

### NFR-007 — Sync, household and bank connections
- **Phase:** v2
- Multi-device sync, shared budgets with settle-up, and bank connections through an aggregator.

### NFR-008 — Store launch
- **Phase:** Later
- Store listings, billing, privacy documents and the review work, outside this spec's build phases.
