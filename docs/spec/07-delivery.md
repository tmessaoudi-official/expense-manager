# 07 — Delivery

What to build, in which order, what it costs, what is still unproven, and which small choices were made on the way.
Hours are focused hours of one experienced developer who is new to Flutter, written `optimistic / likely /
pessimistic`. All of them are estimates with no measured baseline, so read the likely figure as a middle, not as a
promise. No discount is taken for working with a coding assistant.

## 1. The plan on one page

### 1.1 Four milestones, each one usable

`DCN-028` rules the order. A milestone ends with a panel of reviewers on a frozen commit and a version for the user to
test. The next one starts at once (ruled 2026-12-27); the exits below that need weeks of use are met alongside, and what
the user remarks comes first. What needs a file of the user is skipped until it is there.

| Milestone | What the user has | Packages | Hours | Exit |
|---|---|---|---|---|
| Ground | An empty app installed on an Android phone, a passing iPhone build, and a proven stack | WPK-001 to WPK-006 | 112 / 184 / 306 | A written "go"; `VER-001`, `VER-007`, `VER-010` and `VER-011` closed |
| A, the notebook that knows you | Every expense in, by hand, by photo, by file, with years of history from the old app already sorted | WPK-010 to WPK-019 | 244 / 398 / 646 | The user's own export is in, the balances matched the old app four weeks in a row, and the app was then used for 14 days with the old one closed |
| B, the look ahead | Bills, budgets, a first screen that shows the next 45 days, and the result of each month and of the year | WPK-020 to WPK-029, WPK-057 to WPK-060 | 260 / 439 / 739 | One full month in which no bill came as a surprise and no wanted reminder was lost |
| C, the coach | Facts worth knowing, at most three suggestions a week, and proof when one worked | WPK-030 to WPK-034 | 88 / 146 / 240 | Thirty days of daily use, the `NFR` targets measured, no open bug on money |
| D, the lunar year | Hijri dates, and zakat on money | WPK-035, WPK-036 | 16 / 28 / 48 | The user's own figures, typed in, give the amount they worked out by hand |
| Across all four | The non-functional tests and the reserve | WPK-040, WPK-041 | 86 / 181 / 362 | Spent in each milestone, closed with D |

**Checkpoint A1, the first app worth opening every day.** Ground plus WPK-010, WPK-011, WPK-012, WPK-014, WPK-015,
WPK-016 and WPK-018: about 452 likely hours, or 526 with receipts, without the reserve. From that day the app is used
every day, beside the old one, and every later choice can be made on real use.

**The old app is a test instrument.** From checkpoint A1 until the balances have matched four weeks in a row, the user
keeps both. Once a week the balances and the month's total per category are compared. A difference is a bug with a
known date. This costs a few minutes and tests the ledger better than any invented data.

### 1.2 Seams between milestones

Some items of an early milestone need something built later. Each is split like this, so that no milestone waits for
the next. An item counts as done only when its last part is. The one exception is the iPhone row: step 1 and its
milestones are judged on Android, and that row closes in step 2 (`DCN-029`).

| Item | Part that arrives later | Until then | Closed by |
|---|---|---|---|
| `CAP-012` acceptance 9: no imported row raises a prompt | The prompts, insights and notifications | `is_history` is set at import and tested. Nothing exists that could prompt | Closed on 2026-12-31: `guard_history_inert` (`app/test/ledger/history_inert_test.dart`) runs 2,000 imported lines, a subscription that took money again after its end, and a bill in dollars typed late, against the real insights and suggestions, and the same lines dated these days do speak. What stays silent for a second reason too has its own test: the question of a purchase (`rating_test`), what is awaited (`repayment_test`), an odd amount (`eng_016_test`). A reminder is only ever about a day to come |
| `OBL-009` acceptance 6: a line of a bank file whose label names nobody the app knows takes the place of an estimate | The import screens | An entry of the same payee does it by itself, and an entry of an income near the date asks whether it is the one, and the user can say that another one is it | WPK-014: a line of the same account and sign, near a date that is asked about, asks "Is this your {name}?" |
| `ENG-027` rule 15: a table of another app names no recurring bill. Its backup does (`ENG-043` rule 12) | The import report, which says so | The first page offers it to a ledger that has none | WPK-015 |
| `TRU-002` acceptance 7: the photos in a backup, and the offer of one without them | Nothing: the photos exist since 2026-12-31 | The pages of the backup and of the export say that the photos are not in the file; what was read is in the backup. A receipt that came back without its photo says that the photo is not on this phone. The size of the file is shown before it is saved | WPK-017, its second part |
| `ENG-026` rules 8 and 9: what is learnt from the receipt lines that were moved | Receipts that were sorted by line | The lines are moved by hand; what the user moved is kept, so it is learnt from the first day | WPK-017, its second part |
| 02 §12 rule 6: a deleted entry, its receipt and its photo are purged after 90 days | A photo, the first thing that takes room | A deleted entry keeps its photo, sealed, for its deletion can be undone | WPK-017, its second part |
| `TRU-003`: photos in an export, and an export that comes back; the share sheet of the iPhone, and "share" on `SCR-023` | Kept receipt photos; the import of a former app (`CAP-012`); a real iPhone | The file is saved where the user picks, on both systems. The two readings that the layout needs are tested | WPK-017 for the photos, WPK-015 for the return, WPK-056 for the share sheet |
| `SET-002`: every section of Settings | Its feature | Only the sections whose feature exists are shown | Each package adds its own |
| `TRU-006`: erases pending captures | Capture | Everything that exists is erased. A test lists the tables and keys, so a new one cannot be forgotten | WPK-024 |
| Everything stated in an `iOS` field, the iPhone half of `OBL-003` acceptance 2, and `TRU-002` acceptance 1: a backup restores on the other platform | A real iPhone (`DCN-029`) | It is written, except the iPhone receipt reader (06 §6.2), its shared part is tested, and the iPhone build passes. Nothing is claimed about a real iPhone | WPK-056, by `VER-008` and `VER-014` |
| `ENG-017` rule 1: a figure in a notification comes from the registry | The fact registry | Reminder, shortfall and capture texts use templates filled by the engines | Closed on 2026-12-31: the result of an engine is the fact, so these texts already follow the rule |

The guards written by WPK-030 run again at the end of each package that adds something they watch. A guard that passed
because nothing existed yet has proved nothing.

### 1.3 Hours against what was ruled

| Phase | Ruled | Planned | Decision |
|---|---|---|---|
| **Foundations + MVP-1** | 562 / 958 / 1641 | 806 / 1376 / 2341 | `DCN-015`: committed to all of step 1 on 2026-12-27, six additions included; `DCN-033` added 14 likely hours, `DCN-035` 18, `DCN-036` 14, `DCN-037` 20, `DCN-038` 17, `DCN-039` 14, `DCN-040` 24, `DCN-041` 32, `DCN-042` 28, `DCN-044` 24 |
| **MVP-2** | 94 / 170 / 285 | 87 / 151 / 260 | Within `DCN-005` |

Of the planned total, Foundations is 112 / 184 / 306 and step 1 is 680 / 1168 / 1995.

| Pace | Checkpoint A1 | End of step 1 | End of step 2 |
|---|---|---|---|
| 10 focused hours a week | about 45 weeks | about 127 weeks | about 142 weeks |
| 35 focused hours a week | about 13 weeks | about 36 weeks | about 41 weeks |

Two warnings on these figures. The research estimated notification capture and receipts with ready-made packages.
Reading their source showed that capture needs a service of our own and that the iPhone reader may too
([06-architecture.md](06-architecture.md) §6). The hours of WPK-024 have not been raised for it, so read their
pessimistic figure first. The iPhone reader is built in WPK-056 (`DCN-029`) and is not estimated. And at ten hours a
week, step 1 takes about two years: the milestones matter more than the total.

### 1.4 The five moments of each feature

`DCN-033`: each feature answers five moments, or says why one does not apply. "Later" names the package that brings the
answer. The checker refuses an empty cell, and a package of step 1 that no row names.

| Feature | When one writes | At a glance | Over time | As advice | After a new install |
|---|---|---|---|---|---|
| Entries and accounts: WPK-010, WPK-012, WPK-013 | The balance follows the save; a purchase that is repaid is offered | A card for each currency, with its accounts | The list, by day and by search | What is odd in the ledger, on its own page | In the backup |
| Other currencies: WPK-011 | What the account gives, and at which rate | An amount that waits for a rate is said | What conversions cost | Later: WPK-031 | In the backup, with the rates in use |
| Files brought in: WPK-014, WPK-015 | Later: an entry that looks like one of the file is asked about, WPK-014 | Later: how complete each account is, WPK-014 | Later: the list of what was brought in, WPK-014 | None: a file is history, and history is not news (`GRD-016`) | In the backup, with what each file wrote |
| Categories: WPK-016 | A category is proposed, and why | None: a category has no figure of its own | Its entries with their total, and the last six periods of its limit | "Always?" is asked once | In the backup, with the words that were learned |
| Receipts: WPK-017 | The total, the date, the shop and the lines are read, and a payment that is there already is found | None: a photo belongs to its entry | The photo and the lines of an old entry, marked in the list | None: a photo gives no advice | Later: in the backup, or left out by choice, WPK-017 |
| Budgets: WPK-020 | What is left of the limit, or what is over | A card while a limit is over or runs out early | The total over the limits, and the last six periods | A limit that is over or runs out early, among the insights | In the backup, past limits too |
| Bills and income: WPK-021, WPK-022 | Later: a bill that was paid is recognised, WPK-021 | Later: what is due this week, WPK-021 | Later: the price of each through time, WPK-021 | Later: WPK-031 | Later: in the backup, WPK-021 |
| What is ahead: WPK-023, WPK-033 | Before it is made: what a purchase would change | What can be spent, and a warning when money will be missing | The 45 days ahead, day by day | Later: WPK-031 | None: it is worked out again from the ledger |
| Capture: WPK-024 | Later: it writes the entry itself, WPK-024 | Later: what waits to be confirmed, WPK-024 | None: once confirmed it is an entry | None: it only records | Later: its settings in the backup, WPK-024 |
| The month and the year: WPK-025 | The month on the first page follows the save | The difference of the month so far | Month by month, and what the month and the year may end with | One sentence on each month that is over | None: it is worked out again from the ledger |
| Limits of an account: WPK-026 | What each account pays, or why it stops | What the account still pays today | None: a limit is of one day | None: it says what the account pays, and nothing else | In the backup |
| Money with a place or a last day: WPK-027 | An income or a transfer can have a last day of use | Where the money works, and the nearest last day | None: it is worked out again from the ledger | A reminder a month and a week before | In the backup |
| Amounts to check: WPK-028 | "It is right", or the real amount | How many are to be checked, on the balance and on the first page | A better usual amount, after three | One on the day | In the backup |
| For whom: WPK-029 | The names used at that shop are offered, never filled in | None: a name has no figure of its own on the first page | What was noted for each name, month by month | None: the app does not judge what is spent for a person | In the backup |
| Cards and the mark: WPK-057 | Which card to use, when asked; the mark | The accounts whose card was not used yet, on their page | Which payment counted, for the month that runs | A reminder on the 20th and near the end | In the backup |
| Money lent and borrowed: WPK-058 | What the person owes, before and after | What is owed, on the line of its page among the accounts; never in what the user has | The trail of each person | None: the app does not remind anyone of a debt | In the backup |
| Events: WPK-059 | The event whose dates hold the day, with a cross | The event that goes on: what was spent, out of what was planned | What each one cost, by category and by currency | A stay in another currency, with the offer of an event | In the backup |
| The monthly check and the prices of a bill: WPK-060 | "It is the same", or the page that finds the difference | Which accounts are left to check, from the 3rd of the month | The day of the last check of each account; the prices of a bill since the first one | A reminder a month | In the backup: what was confirmed, and the month that was put off |
| Keeping and leaving: WPK-018, WPK-019 | None: writing changes nothing here | A line on the settings when a backup is due, or when Google Drive needs the user | The date of the last backup, and the list on Google Drive | It says when a backup is due | The backup itself, and the page that brings it back |
| Facts and suggestions: WPK-030, WPK-031, WPK-032, WPK-034 | While it is typed: what the user usually pays there | What is odd among the last payments, the newest three | What became of each choice, checked in the payments | The insights, what one can do about them, and each week what was worth it | What was put away, answered or switched off, in the backup |
| Hijri dates and zakat: WPK-035, WPK-036 | The Hijri date beside the day | The day the year is complete, on the line of its page and in a reminder | One sum for each year that was kept | None: the app calculates and gives no ruling (`DCN-031`) | In the backup: the months that were moved, the accounts, thresholds, items and records |
| For all of them: WPK-040, WPK-041 | None: tests, no feature | None: tests, no feature | None: tests, no feature | None: tests, no feature | None: tests, no feature |

## 2. Work packages

Each requirement, engine, insight, suggestion, question and guardrail of a build phase belongs to exactly one package,
and the checker proves it. A guard test is written by the package that lists its guardrail.

**Done, for every package:** its acceptance criteria are tests that pass; the simulated household still passes; the
screens it adds exist in French and English with their empty and learning states; nothing was added to the list of
packages, permissions or hosts without its row in [06-architecture.md](06-architecture.md); and the user has used it
on a real phone.

### Foundations

### WPK-001 — Toolchain and builds
- **Phase:** Foundations
- **Hours:** 18 / 32 / 54
- **Requirements:** FND-001

Builds: the repository layout of [06-architecture.md](06-architecture.md) §4, the two commands of §11, the build
server, the pins and the checks that hold them, the Android signing key, and the iPhone build on the build server.

Done when: a clean checkout builds and tests with one command, a build with another Flutter version is refused, an
empty app starts on an Android phone, and the iPhone build passes.

### WPK-002 — Stack proof and ramp-up
- **Phase:** Foundations
- **Hours:** 44 / 72 / 118
- **Requirements:** FND-007

Builds: a throwaway app that joins the encrypted database, one migration, the daily task and a reminder. Learning Dart
and Flutter is counted here.

Done when: the go or no-go of `FND-007` is written down with the versions used. Its code is deleted afterwards.

### WPK-003 — Money type, currency table, amount parsing
- **Phase:** Foundations
- **Hours:** 16 / 26 / 44
- **Requirements:** FND-002, FND-004, FND-005, FND-006, ENG-002, ENG-004

Builds: the money type, the generated currency table, display and parsing of amounts, conversion and rounding.

Done when: every vector of `ENG-002` and `ENG-004` passes, and no type in the package can turn an amount into a
floating-point number.

### WPK-004 — Encrypted database
- **Phase:** Foundations
- **Hours:** 16 / 24 / 40
- **Requirements:** FND-003

Builds: the Foundations tables, the key and its start-up states, the migration harness, the schema export.

Done when: the five start-up states of [06-architecture.md](06-architecture.md) §5.2 each have a test (restoring a
backup from there comes with WPK-018), and the "kill switch" test notices a changed column.

### WPK-005 — App shell in French and English
- **Phase:** Foundations
- **Hours:** 12 / 20 / 32
- **Requirements:** FND-008

Builds: the four tabs, the add button, themes, translation files, the right-to-left test locale.

Done when: no visible text is hard-coded, and every empty screen renders in three locales without overflow.

### WPK-006 — Reader comparison and Money Manager files
- **Phase:** Foundations
- **Hours:** 6 / 10 / 18
- **Requirements:** none of its own

Builds: two short measurements before their features are planned in detail: which receipt reader to use, and what a
real Money Manager file looks like.

Done when: `VER-010` and `VER-011` are closed. Serves `CAP-007` and `CAP-013`, which are built in milestone A. Waits
for files only the user has (§6).

### Milestone A

### WPK-010 — Ledger
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 40 / 60 / 90
- **Requirements:** LED-001, LED-002, LED-003, LED-004, LED-005, LED-007, LED-008, ENG-001

Builds: accounts, transactions, categories with the seeded list, splits, transfers, payees, tags, balances, and the
one write path.

Done when: a month of invented transactions gives the right balance on every account at every date.

### WPK-011 — Currencies
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 22 / 36 / 60
- **Requirements:** CUR-001, CUR-002, CUR-003, CUR-004, CUR-005, CUR-006, LED-006, ENG-003, ENG-013

Builds: pockets, the rate adapter and its cache, estimated then realised purchases, transfers between currencies, the
conversion-cost view, and the daily background task, to which later packages add their step.

Done when: every vector of `ENG-003` and `ENG-013` passes, and the app is fully usable with the network off.

### WPK-012 — Quick add
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 12 / 20 / 32
- **Requirements:** CAP-001

Builds: the keypad first, category chips, drafts that survive the app being killed.

Done when: a typical purchase is saved in three taps after the amount.

### WPK-013 — Search, reconciliation, cash, money expected back, coverage
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 12 / 22 / 36
- **Requirements:** LED-009, LED-010, LED-011, CAP-006, ENG-007

Builds: search, reconciling an account, counting cash, money expected back, how complete each account is.

Done when: a search over 20,000 rows answers in under half a second.

### WPK-014 — File import and the duplicate guard
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 22 / 34 / 56
- **Requirements:** CAP-002, CAP-003, ENG-006, ENG-015

Builds: CSV and Excel reading, the mapping screen, saved profiles, the duplicate guard used by every way in.

Done when: the same file imported twice changes nothing, and a payment typed by hand then imported stays one payment.

### WPK-015 — Moving in from another money manager
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 20 / 34 / 58
- **Requirements:** CAP-012, CAP-013, ENG-027, ENG-043

Builds, first part: the import of a backup of Money Manager, with what each of its parts becomes, the check before the yes, and undo of the whole. Second part, later: the tables of
other apps (`ENG-027`), with a preset for the export of Money Manager. Third part, before the second (`DCN-045`): the two ways in, and the lists put right before anything is written.

Done when: the user's own backup comes in, every balance is that of the former app, and undo gives back a ledger that is what it was, shown on random histories. Then both apps are
used for two weeks (`DCN-043`).

### WPK-016 — Categorisation, category words, starter list
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 24 / 40 / 66
- **Requirements:** RUL-001, RUL-002, RUL-004, ENG-005, ENG-026

Builds: rules, payee history, category words, the starter list in its generic, French and Tunisian packs, learning
from corrections.

Done when: every vector of `ENG-005` and `ENG-026` passes, and "why this category?" always has an answer.

### WPK-017 — Receipts
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 46 / 74 / 122
- **Requirements:** CAP-007, CAP-011, ENG-025

Builds: photo, preparation, the reader chosen by `VER-010`, reading of the lines, the review screen, item lines, the
kept photo.

Done when: every vector of `ENG-025` passes, a receipt for a payment already recorded is attached to it, and `VER-013`
is closed.

### WPK-018 — Trust core and export
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 26 / 44 / 70
- **Requirements:** TRU-001, TRU-002, TRU-003, TRU-004, TRU-005, TRU-006, TRU-007, TRU-008, ENG-014, ENG-028, GRD-011, GRD-015

Builds: App lock, the backup file, restore, the backups that go to Google Drive, export, screen privacy, delete everything, the ledger check, the network
door and its two tests.

Done when: a backup made on one Android phone or emulator opens on another, and `guard_no_network` and
`guard_no_paid_service` fail on their deliberate violations.

### WPK-019 — Onboarding, settings, empty states, accessibility
- **Phase:** MVP-1
- **Milestone:** A
- **Hours:** 20 / 34 / 56
- **Requirements:** SET-001, SET-002, SET-003, SET-004

Builds: first run, Settings, empty and learning states, accessibility.

Done when: someone who has never seen the app reaches their first balance in under two minutes, and skipping every
step still leads to a usable app.

### Milestone B

### WPK-020 — Budgets and pace
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 32 / 52 / 88
- **Requirements:** BUD-001, BUD-002, BUD-003, BUD-004, BUD-005, BUD-009, BUD-010, ENG-011

Builds: budget lines, periods, carry-over, pace, the combined view, what an expense does to its limits, the periods side by
side (the last two added 2026-12-29).

Done when: every vector of `ENG-011` passes.

### WPK-021 — Bills, subscriptions and income
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 24 / 38 / 62
- **Requirements:** OBL-001, OBL-002, OBL-004, OBL-005, OBL-006, ENG-008

Builds: bills, subscriptions, income, matching, price changes, trials and notice periods, the upcoming list.

Done when: every vector of `ENG-008` passes. A subscription in dollars raises no price alert when only the rate moved.

### WPK-022 — Reminders
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 14 / 22 / 36
- **Requirements:** OBL-003, ENG-012

Builds: the scheduler, permissions, the "You may have missed" card.

Done when: every vector of `ENG-012` passes, and reminders fire on an Android phone with the app closed.

### WPK-023 — Foresight
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 44 / 74 / 120
- **Requirements:** FOR-001, FOR-002, FOR-003, FOR-004, ENG-009, ENG-010, ENG-016

Builds: typical values, safe-to-spend (also as the end of first run), the 45-day horizon with its low point, the
shortfall warning.

Done when: every vector of `ENG-009`, `ENG-010` and `ENG-016` passes, and each figure opens onto what was subtracted.

### WPK-024 — Notification capture on Android
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 26 / 44 / 80
- **Requirements:** CAP-004, CAP-005

Builds: the capture service of [06-architecture.md](06-architecture.md) §6.1, templates, the confirmation list.

Done when: `VER-002`, `VER-003` and `VER-004` are closed on the user's own bank app. The first day goes to `VER-002`:
if the text is hidden, the package stops there.

### WPK-025 — The month, the year, occasional expenses
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 10 / 18 / 30
- **Requirements:** LED-013, BUD-008, FOR-006, FOR-007, FOR-008, ENG-029, ENG-030, ENG-037

Builds: the result of each month, what may be left at the end of the month and of the year, the yearly limit, the mark
for occasional expenses and its three switches.

Done when: every vector of `ENG-029` and `ENG-030` passes, and the result of a month equals the one of a naive list.

### WPK-026 — The limits of an account
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 10 / 18 / 30
- **Requirements:** LED-014, ENG-033

Builds: the most per day, the days without and the public holidays of an account, the stop with its way through, and the
purchase that another account covers in part.

Done when: every vector of `ENG-033` passes, and a naive ledger that plays covered purchases agrees with the app on each
balance, each day.

### WPK-027 — Money that works in some places, or until a date
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 18 / 31 / 53
- **Requirements:** LED-015, ENG-034

Builds: the place where the money of an account works, the last day of use of an amount received, what is left of it by
then, its reminder, and the gain on a gift card. Then, with `DCN-038`, the rule of an account for that day, the dating of
what is there already, the question about what has passed with its answers, and the list of what was kept.

Done when: every vector of `ENG-034` passes, the reminder of an amount that was used never comes, and no answer, undo or
purchase typed late leaves a balance that the entries do not explain.

### WPK-028 — Amounts to check
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 12 / 20 / 34
- **Requirements:** OBL-009, ENG-035, SUG-014

Builds: the usual amount that counts in a balance from its day on, the list and the answers, the reminder, the careful amount
in what can be spent, and the better usual amount.

Done when: every vector of `ENG-035` passes, and a naive ledger that plays estimates, answers and late payments agrees with
the app on each balance, each day.

### WPK-029 — For whom an expense was paid
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 8 / 14 / 24
- **Requirements:** LED-016, ENG-038

Builds: the names, the one page that divides a purchase by category and by name, the filter, the totals of a month by name,
and the change or the removal of a name.

Done when: every vector of `ENG-038` passes, and the sums of a random month add up to its money out in `ENG-029`.

### WPK-057 — A card to use each month, which card now, and the mark to review
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 14 / 24 / 40
- **Requirements:** LED-017, LED-018, LED-019, ENG-039, ENG-040, NTF-013

Builds: the mark on an entry and its list; the rule of an account whose card must be used each month, what is said of it, its
reminders; and the list of accounts by reason in the form of an expense.

Done when: every vector of `ENG-039` and `ENG-040` passes; the reminder of a month is taken back by the payment that counts;
and no figure of the ledger moves when an entry is marked.

### WPK-058 — Money lent and borrowed
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 18 / 32 / 54
- **Requirements:** LED-020, ENG-041

Builds: the loan in the form of an entry, the change of an expense or an income into one, the page of what is owed and the
trail of each person, with what was settled, what was a gift and what was owed before the app.

Done when: every vector of `ENG-041` passes; a naive ledger that plays loans, returns, gifts, settlements and what takes them back agrees with the app each day; and
a ledger with loans has the same expenses, income, budgets, usual weeks and results as without them.

### WPK-059 — Events, and a stay that is noticed
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 16 / 28 / 48
- **Requirements:** LED-021, ENG-042, INS-017

Builds: the events with their form, their list and their page; the proposal in the form of an expense; the expenses of its dates that are in none; the
card of the first page; and the insight that notices a stay.

Done when: every vector of `ENG-042` passes; the balances, months and limits of a ledger with events are those of the same ledger without, its switch off; and a naive
count agrees with the cost of each event after random changes.

### WPK-060 — The accounts checked once a month, and the prices of a bill
- **Phase:** MVP-1
- **Milestone:** B
- **Hours:** 14 / 24 / 40
- **Requirements:** LED-022, OBL-010, ENG-044, ENG-045, NTF-014

Builds: the page of the accounts to check, its card and its reminder; the check in one touch and the difference that nobody explains, with their undo; the question of an entry that the
difference already held; and the prices on the page of a bill.

Done when: every vector of `ENG-044` and `ENG-045` passes; and a naive ledger that plays checks, differences and what takes them back agrees with the app each day.

### Milestone C

### WPK-030 — Fact registry and guardrail tests
- **Phase:** MVP-1
- **Milestone:** C
- **Hours:** 20 / 32 / 52
- **Requirements:** ENG-017, GRD-001, GRD-002, GRD-003, GRD-004, GRD-005, GRD-006, GRD-012, GRD-013, GRD-014, GRD-016

Builds: the registry through which every figure reaches a text, the templates in French and English, and ten of the
guard tests.

Done when: each guard rejects its deliberate violation.

### WPK-031 — Insights
- **Phase:** MVP-1
- **Milestone:** C
- **Hours:** 20 / 34 / 56
- **Requirements:** COA-004, INS-001, INS-002, INS-003, INS-004, INS-005, INS-006, INS-007, INS-008, INS-009, INS-010,
  INS-011

Builds: the insight feed and the eleven insights of step 1.

Done when: each insight is right on three fixtures: one where it shows, one where it stays silent, and one with too
little data, where it behaves as its cold start says.

### WPK-032 — Suggestions and proof
- **Phase:** MVP-1
- **Milestone:** C
- **Hours:** 28 / 46 / 76
- **Requirements:** COA-001, COA-002, COA-003, ENG-018, ENG-019, SUG-001, SUG-002, SUG-003, SUG-004, SUG-005, SUG-006,
  SUG-007, SUG-008, GRD-007, GRD-009, GRD-010

Builds: the suggestion life cycle, the weekly limit, muting, the eight suggestions of step 1, the proof ledger.

Done when: every vector of `ENG-018` and `ENG-019` passes. "Saved" appears only on verified rows.

### WPK-033 — Can I afford it?
- **Phase:** MVP-1
- **Milestone:** C
- **Hours:** 8 / 14 / 24
- **Requirements:** ASK-001, QRY-001

Builds: one amount, one date, and what it changes.

Done when: the answer equals the horizon recomputed with the purchase in it.

### WPK-034 — Worth-it
- **Phase:** MVP-1
- **Milestone:** C
- **Hours:** 12 / 20 / 32
- **Requirements:** WTH-001, WTH-002, GRD-008, ENG-036

Builds: the weekly review, ratings, "is this subscription used?".

Done when: at most five purchases a week are asked about, all of them discretionary and none of them history.

### Milestone D

### WPK-035 — Hijri dates
- **Phase:** MVP-1
- **Milestone:** D
- **Hours:** 4 / 8 / 14
- **Requirements:** SET-006, ENG-031

Builds: the arithmetic calendar, the months the user moves, the small date beside the normal one, and the choice of both, of the normal one or of the Hijri one.

Done when: every day of two centuries agrees with a second implementation.

### WPK-036 — Zakat on money
- **Phase:** MVP-1
- **Milestone:** D
- **Hours:** 12 / 20 / 34
- **Requirements:** ZAK-001, ENG-032

Builds: the page, the thresholds, the typed items, the lunar year with its two rules, the records.

Done when: every vector of `ENG-032` passes, and no other screen can read the total.

### Across step 1

### WPK-040 — Non-functional requirements
- **Phase:** MVP-1
- **Milestone:** A, B and C
- **Hours:** 14 / 24 / 40
- **Requirements:** NFR-001, NFR-002, NFR-003, NFR-004, NFR-005, NFR-006

Builds: the speed, offline, crash and battery tests on a real phone, the list of vectors without a test, the simulated
household of [06-architecture.md](06-architecture.md) §10.2.

Done when: each target of `NFR-001` to `NFR-006` has a measured figure next to it. A part of this package is done in
each milestone.

Measured on 2026-12-31, on the computer that builds, with 20,000 entries. A real phone is still to be measured, and only
it can tell the cold start, the add button and the scrolling.

| Target | Measured |
|---|---|
| `NFR-001` acceptance 3: a search in under 500 ms | 15 ms |
| `NFR-001` acceptance 5: safe-to-spend and the days ahead in under 200 ms | 45 ms |
| `NFR-006` acceptance 1: the daily task in under 10 seconds | 1.6 s: the reminders 0.1, the look at the ledger 0.2, a sealed backup of 829 KiB 1.3; the network comes on top |
| `NFR-002` acceptance 1, without a phone | Every test passes with the network cut off: 5,859 of the app, 1,190 of the ledger, 1,551 of the calculations |
| `NFR-004` acceptance 1: an import that is killed | All of it or nothing, before each of its statements and killed for real at the last one: `import_killed_test.dart` |

Still open, each with what it waits for:

- `NFR-001` acceptance 1, 2 and 4, and every speed above: a real phone.
- `NFR-002`: airplane mode on a phone is not tried.
- `NFR-006` acceptance 2: the reminders, the alerts and the backup are looked at when the app opens, and tests hold it;
  a phone that never runs the background task is not tried. Acceptance 3: the receipt reader is not built (`WPK-017`).

Held by a check at each change, without a figure: `NFR-003` (`tool/check_vectors.dart`, `tool/check_engine_code.dart`),
`NFR-004` acceptance 2 (the simulated household looks at the integrity of the ledger every day) and `NFR-005`
(`tool/check_platforms.dart`).

### WPK-041 — Hardening of step 1
- **Phase:** MVP-1
- **Milestone:** A, B and C
- **Hours:** 72 / 157 / 322
- **Requirements:** none of its own

Builds: time set aside for what use brings up: bugs, awkward screens, odd files. It carries no requirement of its own,
so that nobody mistakes it for scope.

Done when: thirty days of daily use in a row with no lost data and no open bug on money. It is spent across the three
milestones.

### Step 2

It needs about a month of the user's own data, so it starts after step 1.

### WPK-050 — Detection of recurring charges
- **Phase:** MVP-2
- **Hours:** 14 / 22 / 36
- **Requirements:** OBL-007, ENG-020, INS-012, SUG-009

Builds: finding recurring charges in the user's own history and offering to track them.

Done when: every vector of `ENG-020` passes, and `VER-009` is closed for detection.

### WPK-051 — Budget proposals
- **Phase:** MVP-2
- **Hours:** 10 / 16 / 28
- **Requirements:** BUD-006, ENG-021, SUG-010, SUG-011

Builds: a proposed limit from past periods, and the two suggestions that use it.

Done when: every vector of `ENG-021` passes, and `VER-009` is closed for proposals.

### WPK-052 — Month in review
- **Phase:** MVP-2
- **Hours:** 12 / 20 / 32
- **Requirements:** COA-005, INS-013

Builds: one page per currency at the end of a period.

Done when: every figure on the page opens its rows.

### WPK-053 — Goals
- **Phase:** MVP-2
- **Hours:** 12 / 20 / 32
- **Requirements:** COA-006, ENG-024, INS-016, SUG-012

Builds: a target, a date, a savings series and the date it would be reached.

Done when: every vector of `ENG-024` passes.

### WPK-054 — Question patterns
- **Phase:** MVP-2
- **Hours:** 18 / 30 / 50
- **Requirements:** ASK-002, ENG-022, QRY-002, QRY-003, QRY-004, QRY-005, QRY-006, QRY-007, QRY-008

Builds: the question patterns in French and English, the editable chips, the answer with its rows.

Done when: every vector of `ENG-022` passes. A question outside the patterns gets an honest "I cannot answer that
yet".

### WPK-055 — Value by category and own price index
- **Phase:** MVP-2
- **Hours:** 10 / 18 / 30
- **Requirements:** WTH-003, WTH-004, ENG-023, INS-014, INS-015, SUG-013

Builds: what the ratings say per category, and what the user's own recurring charges did over a year.

Done when: every vector of `ENG-023` passes.

### WPK-056 — Hardening of step 2
- **Phase:** MVP-2
- **Hours:** 11 / 25 / 52
- **Requirements:** none of its own

Builds: the same reserve as `WPK-041`, for step 2, and the iPhone receipt reader of
[06-architecture.md](06-architecture.md) §6.2, which the iPhone build lacks until then.

It starts with the first install on a real iPhone, `VER-014` and `VER-008`. That work was planned inside `WPK-001` and
step 1; `DCN-029` moved it here and no hours were moved with it. The hours above do not cover the iPhone work: it is
not estimated (§5).

Done when: thirty days of daily use with step 2 switched on, and `VER-008` and `VER-014` are closed.

## 3. Facts still to confirm

Every marker for an unconfirmed fact in the other chapters points here. A task closes when its exit is written down
with the date, the phone and the versions. A "no" closes it as well as a "yes": the last sentence of each task says
what follows.

### VER-001 — Encryption, migration, daily task and reminder work together
- **Phase:** Foundations
- **Exit:** On one Android phone, a single app opens the encrypted database from the interface and from the daily
  task, migrates it once with its rows intact, and shows a reminder with the app closed. A plain SQLite tool cannot
  open the file. Package WPK-002.

If no: the first two rows of [06-architecture.md](06-architecture.md) §12.

**Provisional go, 2026-12-22, on emulators.** A throwaway release build ran on the build server on Android 7.0 (API
24) and Android 16 (API 36) [Verified: run 50943207141 of commit `3c2cf86`]. On both, with the app's process killed:
the background task ran after 35 seconds, opened the encrypted database and wrote a row; the reminder set for 60
seconds was in the tray at 60. At the next start the database moved to an invented version 2 with both rows intact.
The checks of the start (§2, WPK-004) had shown that a plain SQLite tool cannot open the file. Versions: Flutter
3.50.3, drift 2.36.0, sqlite3 3.9.3, workmanager 0.10.10, flutter_local_notifications 23.2.0, timezone 0.11.2,
flutter_secure_storage 11.2.0.

This does not close the task: an emulator does not save battery as a phone does. It closes when a real phone shows the
same, at the latest with the reminders of `WPK-022`. The throwaway app is deleted; commit `3c2cf86` still holds it.

### VER-002 — A bank's notification can be read
- **Phase:** MVP-1
- **Exit:** On the user's phone, ten real payment notifications from each bank app they ticked reach the queue. For
  each one it is written down whether amount, currency and payee are present, shortened or hidden by the system.
  Package WPK-024.

If no: capture is not offered for that bank, and file import carries it.

### VER-003 — Capture survives real life
- **Phase:** MVP-1
- **Exit:** Over 7 days, with the app closed from the task switcher every evening and the phone restarted twice, the
  number of payments in the queue equals the number in the bank app, and the time between each payment and the app's
  own notification is written down. Package WPK-024.

If no: the user is told which battery setting to change, and the count of missed days is shown in the capture
settings. If only the notification is late, the payment waits in the list to confirm and the settings say so.

### VER-004 — A template made by the user works
- **Phase:** MVP-1
- **Exit:** The user marks the amount, the payee and the reference in one real message, and the next five messages of
  the same kind are read without help. Package WPK-024.

If no: templates come only with the app, added from messages the user pastes.

### VER-005 — The daily rates are the bank's rates
- **Phase:** MVP-1
- **Exit:** On ten working days in a row, fetched from a phone, the euro, dollar and yen rates equal the figures
  printed by the Tunisian central bank divided by their unit, and each missing day is explained: no table that day, or
  a gap in the service. Package WPK-011.

Checked once, on 2026-12-21, for the euro and the yen of 18 December: equal. No row came back for 17 December. If no:
the bank-page adapter of [06-architecture.md](06-architecture.md) §7 is built.

### VER-006 — Reminders fire
- **Phase:** MVP-1
- **Exit:** With 70 wanted reminders, 48 are waiting on the Android phone and the rest follow at the next opening.
  Over 7 days with the app closed, every reminder due is seen within 15 minutes of its time with the permission
  granted. The delay without the permission is measured and written in the settings text. The time zone is changed
  once with the app closed, and the waiting reminders are seen to move. Package WPK-022.

If no: the "Exact reminders" row of [06-architecture.md](06-architecture.md) §12.

### VER-007 — The two minimum systems are real
- **Phase:** Foundations
- **Exit:** A release build with every pinned package installs and opens on Android 7.0 (an emulator is enough). The
  iPhone build passes with iOS 15.0 as its minimum. Both builds refuse a lower number. Package WPK-001.
- **Result:** Yes, 2026-12-22. The release with every package except the receipt reader starts on an Android 7.0
  emulator and opens its encrypted database. The iPhone build passes with 15.0. `tool/check_platforms.dart` refuses
  another number on either side.

If no: the minimum goes up and the table in [06-architecture.md](06-architecture.md) §3 is corrected.

### VER-008 — The daily refresh runs on iPhone
- **Phase:** MVP-2
- **Exit:** Over 14 days of normal use, the number of runs, their time of day and their length are written down, and
  each run finished in under 10 seconds. Package WPK-056, after step 1 (`DCN-029`).

There is no failing result: the app is right without it. The figure decides what the settings text may promise.

### VER-009 — Detection and proposals fit a real history
- **Phase:** MVP-2
- **Exit:** On the user's own year of data, at least 8 of 10 proposed series are real, no known monthly bill is
  missed, and the user would accept at least half of the proposed limits as they are. The windows of `ENG-020` and the
  floors of `ENG-021` are adjusted once, then frozen with these results. Packages WPK-050 and WPK-051.

If no after one adjustment: the feature proposes less, with stricter floors, rather than more.

### VER-010 — A reader is good enough
- **Phase:** Foundations
- **Exit:** On 20 real receipts, at least 8 of them Tunisian and at least 4 with Arabic text, each Android candidate
  is scored on the lines it returns: are the total, the date and the shop there, and right? The time taken is noted.
  It is tried on an Android phone. A reader is accepted with at least 14 totals right and under 5 seconds a receipt on
  a mid-range phone. Package WPK-006.

The photos stay in the ignored `samples/` folder. If no: the receipt-reader row of
[06-architecture.md](06-architecture.md) §12.

### VER-011 — A real Money Manager file is understood
- **Phase:** Foundations
- **Exit:** One real Excel export and one real backup are opened. Written down: the header names in the phone's
  language, how a transfer, a second currency, a sub-category and a deleted account appear, and which of the two files
  loses less. The ready-made preset is corrected to match. An invented file with the same layout is committed as the
  test. Package WPK-006.

If the layout cannot be recognised: the column mapper is the way in, and the preset is dropped.

### VER-012 — The floors for category words are right
- **Phase:** MVP-1
- **Exit:** On the user's imported history, the last 200 expenses are categorised from the ones before them. At the
  chosen floors at least 85 % of the categories applied are right. The share applied and the share only proposed are
  written down, and the floors are frozen. Package WPK-016.

If no: the floors go up until 85 % holds, and more is proposed instead of applied.

### VER-013 — The receipt rules hold on real receipts
- **Phase:** MVP-1
- **Exit:** The 20 receipts of the reader test go through the whole of `ENG-025`. No wrong total is shown as certain,
  meaning at 7000 or above, and the word lists and certainty figures are adjusted once, then frozen with the results.
  Package WPK-017.

If no: a total below 9500 is shown empty as well.

### VER-014 — The app holds on a real iPhone
- **Phase:** MVP-2
- **Exit:** On one iPhone, installed after step 1: the encrypted database opens from the interface and from the daily
  refresh, and migrates once with its rows intact; 48 of 70 wanted reminders are waiting, and over 7 days with the app
  closed each is seen within 15 minutes of its time; what a time-zone change and a restart do to them is written down;
  each iPhone reader is scored on the 20 receipts of `VER-010`, on the phone itself, and one is chosen by the same
  rule; a backup made on Android is restored, and one made on the iPhone is restored on Android. Also seen there: Face
  ID or Touch ID opens the lock, and the app's PIN works when it fails; the task switcher shows no amount; the refresh
  opens the database with the phone locked, and stops quietly after a restart until the first unlock; what a reinstall
  finds in the Keychain is written down; a device backup holds neither the database nor the key; a file comes in
  through the Files picker and goes out through the share sheet, and a photo comes in through the camera and the
  gallery; the main screens are used with VoiceOver and at the largest text size; the targets of `NFR-001` are
  measured. Package WPK-056.

If no: the part that fails is named in the iPhone settings page. For the database, its key and the reader, the row of
[06-architecture.md](06-architecture.md) §12 is taken. That table has no iPhone answer for the other parts: what
replaces them is put to the user.

### VER-015 — Google Drive answers on a real phone
- **Phase:** MVP-1
- **Exit:** On the user's phone, with their account: the page of Google is seen and gives access; the first backup is listed,
  with its date, its size and the name of the phone, and opens; one goes the next day with the app closed, or the app is
  told that it may not and sends it when it is opened; after the app was erased and installed again, the list still shows
  the former files; whether an app signed with another key sees them is written down. Package WPK-018.

If no: what needs the app open is done when it opens, and the page says so. If a new install does not see the files of the
former one, the page says to fetch the file in Google Drive and to open it as a file.

## 4. Risks

Ordered by what would hurt most. The research registers (06 §5 and 07 §9.4) hold the wider list.

| Risk | How it would show | What the plan does |
|---|---|---|
| The build never ends: the scope is wide and the pace is a side project's | Milestone A passes 1.3 times its likely hours | Stop and cut from the end of the milestone, never extend. A1 comes first because it is useful alone |
| An amount is stored wrong, silently: three decimals for the dinar, none for the yen, a rate divided twice | A balance differs from the bank by a factor of 10 or 1000 | One currency table, one parser, one money type, vectors that break when the division is removed or doubled, weekly comparison with the old app |
| The stack does not hold on a phone | `VER-001` fails | Proven before any feature, with a named fallback |
| Reminders do not fire on some phones | `VER-006` fails, or the "You may have missed" card fills up | Scheduled ahead, compared at each opening, never claimed as delivered |
| Native code costs more than planned: capture, and perhaps the iPhone reader | WPK-024 or WPK-056 passes its likely figure | Both can stop halfway: file import and quick add with a photo already work |
| Receipts read badly, Arabic above all | `VER-010` | Total first, empty rather than wrong, the photo kept |
| The rate service stops or its terms change | No new rate for 7 days | Stored rates, typed rates, two other sources behind the same interface |
| Problems on a real iPhone surface late, because none is used during step 1 (`DCN-029`) | The iPhone build is red for more than a week, or `VER-014` fails | Built every night, free for a public repository. Shared code keeps the native part small. What is unproven is listed in two tasks of one package, `VER-008` and `VER-014` in WPK-056 |
| Suggestions annoy instead of help | Several types muted in the first month | At most three a week, muted after three refusals, judged on shortfalls avoided (`DCN-011`) |
| Private data reaches the public repository | A real file in a change | An ignored folder, a check on the build server, invented test files only |
| French rules applied to Tunisian spending | A French reference on a dinar expense | Country on every payee and rule from the first version (`GRD-014`) |

## 5. What only the user can settle

| Question | Why it matters | State |
|---|---|---|
| Real files for `VER-010` and `VER-011` | WPK-006 cannot start without them | **Waiting.** One export, one backup and 20 receipt photos, kept in `samples/`, never committed |
| How a real iPhone is reached after step 1 | A free Apple account means a new install from a Mac every 7 days. A paid one is a yearly cost, against `DCN-021` as written | Asked when step 1 is done (`DCN-029`), together with the hours of the iPhone work in `WPK-056`, which are not estimated |
| Milestones B, C and D | Committed only up to milestone A until 2026-12-27 | **Ruled**: all of them, without waiting for weeks of use (`DCN-015`, `DCN-028`) |
| The threshold for zakat, and what counts | Schools and authorities differ, and the app fetches nothing | Typed by the user, once a year |

## 6. Defaults to ratify

The user accepted this table as it stands on 2026-12-22. A row added later is the author's pick until accepted.

Small choices made while writing, each stated in its item and listed here once. **Setting** means the user can change
it in the app, in Settings or on the item itself. **Fixed** means it is built in; changing it means changing this
spec. Arithmetic, legal facts and limits of the phones are not listed.

### Getting expenses in

| Choice | Value | Item | Change |
|---|---|---|---|
| Quick add opens on | The keypad, last used account and currency | CAP-001 | Fixed; the account is one tap away |
| Undo | 10 seconds | LED-002, ENG-018 | Fixed |
| Undo with a screen reader on (added 2026-12-23) | Until the next message | LED-002 | Fixed |
| A rate is asked for as it is said (added 2026-12-23) | One euro is so many dinars; read back the other way round | ENG-013 | Two taps turn it |
| Words for a rate made from two sources (added 2026-12-23) | "Taux indicatif, calculé à partir de deux autres" | ENG-002 | Fixed |
| Same payment, date window | From 1 day before to 3 days after, equal amount, among rows within 10 days | ENG-006 | Fixed |
| An estimate the bank's line may be (added 2026-12-26) | Same payee, and at most 10 % away: asked, never merged | ENG-006 | Fixed |
| Two rows are one transfer | Opposite amounts within 3 days | ENG-006 | Fixed |
| Files | UTF-8 then Windows-1252; semicolon, comma or tab; first sheet with a header; 10 lines shown; Excel amounts cleaned to 6 decimals | ENG-015 | Fixed. The column mapping is the user's |
| Imported category | Nature "essential", so it is never questioned until the user says so | CAP-012, ENG-027 | Setting, per category |
| Balance before an import | The day before the first row | ENG-027 | Fixed |
| Receipt photo | Kept, as a copy of at most 1600 pixels on its long side | CAP-007, DCN-026 | Keeping it is a setting; the size is fixed |
| Receipt total | Certainty 9500 when the lines, the payments or the taxes add up and nothing denies it, 7000 when it is the only one, 6000 when deduced or contradicted; empty below 6000 | ENG-025 | Fixed, checked by VER-013 |
| Receipt word lists | Total words, excluded words, payment words, per language | ENG-025 | Fixed, shipped as data |
| Receipt date, shop and item lines | Not older than 2 years; shop looked for in the first 6 lines, then in the others, else the first line with 3 letters; an item line has at least 2 letters | ENG-025 | Fixed |
| Capture queue | 200 records, oldest dropped and counted | 06 §6.1 | Fixed |
| Apps read | None until ticked | CAP-004 | Setting |
| Captured payments | Those within 10 minutes share one notification | NTF-006 | Fixed |

### Categories

| Choice | Value | Item | Change |
|---|---|---|---|
| Starting list and the nature of each | The table of [02-data-model.md](02-data-model.md) §12.1 | LED-003 | Setting, per category |
| Payee history | Last 12 months, at least 2 confirmed, 70 % in one category | ENG-005 | Fixed |
| Words | At least 3 letters, a stop list, seen twice, in at most 5 categories; applied at 60 % with 3 hits | ENG-026 | Fixed, checked by VER-012. Learned words can be forgotten |
| Starter list | Used only when the user's own words say nothing, reported at 5000 | ENG-026 | Fixed |
| "Always use this category?" | Asked at the second same correction, or at once after a block of two or more; once | RUL-002 | Fixed |
| Saving with the suggestion on the screen (ruled 2026-12-27) | Confirms it | RUL-004 | Fixed |
| A refund (ruled 2026-12-27) | The category of the last purchase at that payee is offered, never applied | RUL-004 | Fixed |
| Proposals shown | 3 | RUL-004 | Fixed |

### Currencies and rates

| Choice | Value | Item | Change |
|---|---|---|---|
| Rate source | `api.frankfurter.dev`; central bank of Tunisia for the dinar, European Central Bank for its currencies, blended for the rest | ENG-002, 06 §7 | Fixed; a rate can be typed |
| Fetch | Once a day; missing dates in one request that starts 10 days early | ENG-013 | Fixed |
| Age of a carried rate | No limit, but its date is always shown | ENG-002 | Fixed |
| Amounts converted for display | Off; each currency stays apart | CUR-004 | Setting |
| Planning rate | The period's average | BUD-005 | Setting |

### Bills and reminders

| Choice | Value | Item | Change |
|---|---|---|---|
| Occurrences created ahead | 90 days | ENG-008 | Fixed |
| Payment matches a bill | From 5 days before to 10 days after | ENG-008 | Fixed |
| Amount may differ by | 30 %, any amount for a variable bill | `SeriesTerms.amount_tolerance_bp`, ENG-008 | Fixed; "variable" is set per bill |
| Missed | After 5 days | ENG-008 | Fixed |
| Price change shown | From 2 % or one unit of its currency | ENG-008 | Fixed |
| Reminder time, quiet hours | 09:00; 22:00 to 08:00, after which held reminders arrive | ENG-012 | Setting |
| Snooze | 1 day | NTF-001 | Fixed |
| Bill paid by hand | Reminder on, 3 days before and on the day | ENG-012 | Setting, per bill |
| Automatic charge | No reminder; the day before if asked | ENG-012 | Setting, per bill |
| Trial, cancel-by date, planned cancellation | 3 and 1 days; 7 and 1 days; 3 days before | ENG-012 | Fixed; each kind can be switched off |
| Reminders prepared | 60 days ahead, 48 handed to the phone | ENG-012 | Fixed, checked by VER-006 |
| Amounts in notifications | Hidden | TRU-004 | Setting |
| Notifications | Bills, trials, cancel-by dates, planned cancellations, missed payments, shortfall and captured payments on; pace off | DCN-012 | Setting, one switch each |

### Foresight and budgets

| Choice | Value | Item | Change |
|---|---|---|---|
| Horizon | 45 days | ENG-010 | Fixed |
| No income planned | 30 days, and day 45 when something is to be paid after them | ENG-009 | Fixed |
| Incomes that end a window | The next one within 90 days, then those of 45 days, and day 45 | ENG-009 | Fixed |
| Buffer | 0 | ENG-009 | Setting, per pocket |
| "Careful" | An amount per day below half of a typical day's variable spending | ENG-009 | Fixed |
| Range drawn after | 4 full weeks and 20 purchases | ENG-010, ENG-016 | Fixed |
| Shortfall warning | First day below zero within 10 days, once | FOR-004 | Fixed; can be switched off |
| Typical week | Middle of the last 8 full weeks, those of an event left out and older ones read in their place, up to 26 weeks back; the range runs from the 2nd smallest to the 2nd largest, or from the smallest to the largest with 4 to 7 weeks | ENG-016 | Fixed |
| Typical category, typical payee | 3 full periods; 6 payments, and the last 50 at most | ENG-016 | Fixed |
| Unusual amount | 3.5 scaled deviations from the median, or 50 % when all others are alike; to be said, a quarter above it at least | ENG-016, INS-007 | Fixed |
| New budget | Monthly, from day 1, no carry-over | BUD-002, BUD-004 | Setting |
| Yearly limit (added 2026-12-27) | Calendar year; nothing carried; silent before 1 April; "runs out" from 30 days before the end | BUD-008, ENG-011 | Fixed |
| Result of a month (ruled 2026-12-27) | "About even" within 2 % of money in | ENG-029 | Fixed |
| Occasional expenses (ruled 2026-12-27) | Out of usual spending; in reports and budgets | LED-013 | Setting, three switches |
| Limits of an account (ruled 2026-12-30) | None; the button for a meal card fills in 25,00 EUR a day, no Sundays, no public holidays of France | LED-014, ENG-033 | On each account |
| Last day of use (ruled 2026-12-30) | None; told 30 and 7 days before and asked about the day after; the oldest amount is used first | LED-015, ENG-034, ENG-012 | A rule on the account, and on each amount received |
| A question about passed money put off (ruled 2026-12-30) | 7 days | LED-015, NTF-011 | Fixed |
| Amounts to check (ruled 2026-12-30) | Counted in the balance from its day on; a better usual amount after 3 checked ones, from 3 % away | OBL-009, ENG-035 | Switch on each bill or income |
| End of the year (added 2026-12-27) | After 3 full months; guaranteed income only | ENG-030 | Fixed |
| What came back (added 2026-12-27) | Lowers the spending of the day of the purchase; beyond it, money in | LED-011, DCN-032 | Fixed |
| Empty budget screen | Offers the three categories that cost the most | SCR-013 | Fixed |
| Pace | Last 3 periods; silent in the first quarter; "runs out" from 3 days before the end | ENG-011 | Fixed |

### Coach, questions and worth-it

| Choice | Value | Item | Change |
|---|---|---|---|
| New suggestions | At most 3 a week; one with a date within 7 days is not counted | ENG-018 | Fixed; each type has a switch |
| After "not now" | 90 days, or sooner when the impact moved by 20 % | ENG-018 | Fixed |
| Muted type | After 3 refusals in a row, for 90 days | ENG-018 | Fixed; the mute can be undone |
| Proof | First due date plus 10 days; counted and watched for 12 months; variable bills from their last 6 payments | ENG-019 | Fixed |
| Exchange-rate effect, double charge | From 3 %; each at most 2 days after the one before | INS-005, INS-008 | Fixed |
| How long what is odd is said (added 2026-12-30) | For the payments of the last 30 days, until the user calls it normal | INS-007, INS-008 | Fixed; each kind has a switch |
| Incomplete picture | Coverage under 80 %, more than 10 uncategorised, 30 days without a cash count | INS-011 | Fixed |
| Subscriptions together, week ahead | From 2; next 7 days | INS-009, INS-010 | Fixed |
| Suggestion lead times | Trial 3 days; cancel-by 14 days; unused after 2 months; money expected back after 30 days, snoozed for 14; yearly charge 2 to 6 months ahead from a tenth of monthly spending | SUG-001, SUG-002, SUG-004, SUG-007, SUG-008 | Fixed |
| History | Recorded more than 14 days after its date | GRD-016, DCN-027 | Fixed |
| Worth-it question | A week later, from 20 units of the purchase's currency, 5 a week, on the first day of the week | WTH-001 | Fixed; can be switched off |
| Subscription check | Once a month | WTH-002 | Fixed; can be switched off per subscription |

### Step 2

| Choice | Value | Item | Change |
|---|---|---|---|
| Detection history | 14 months, 3 payments, or 2 a year apart; run after each import and once a week | ENG-020 | Fixed, checked by VER-009 |
| Detection rhythms, in days | 6 to 8, 13 to 15, 28 to 32, 89 to 93, 360 to 370; a gap may stray by 4, or 2 for weekly | ENG-020 | Fixed, checked by VER-009 |
| Detection amounts | Fixed within 2 %, variable within 35 % | ENG-020 | Fixed, checked by VER-009 |
| Detection certainty | 6000, 7500, 9000 for 3, 4, 5 payments; 1500 less when variable; 5000 for two yearly ones; offered from 6000 | ENG-020, SUG-009 | Fixed |
| Proposed limit | Median of 6 periods, at least 3 with spending, rounded up to 5, or to 10 above 200 | ENG-021 | Setting: edited before accepting |
| Limit too low, too high | Passed 3 times in 4; under 70 % 3 times in 4 | ENG-021 | Fixed |
| Proposal repeated | After 3 periods | ENG-021 | Fixed |
| Question without a period | The current budget period; 3 choices when unsure; five largest | ENG-022, QRY-007 | Fixed |
| Price index | Paid in the last 35 days against 11 to 13 months earlier, 3 series; 6 months otherwise | ENG-023 | Fixed |
| Value by category, regretted payee | 8 ratings; 5 ratings in 90 days with 60 % regret | INS-014, SUG-013 | Fixed |

### Trust and appearance

| Choice | Value | Item | Change |
|---|---|---|---|
| App lock | Off; then after 1 minute; also at once, 5 or 15 minutes | TRU-001 | Setting |
| PIN | 4 to 12 digits, typed on the app's own keys | TRU-001 | Fixed |
| Wrong PIN | 5 tries, then 30 seconds, doubling to 15 minutes | TRU-001 | Fixed |
| Hide amounts | Off | TRU-004 | Setting |
| Screenshots before Android 13 | Always blocked, so that the task switcher shows nothing | TRU-004, 06 §6.4 | Fixed |
| Backup reminder (ruled 2026-12-27) | After a month, when something changed | TRU-002 | Setting |
| Backup to Google Drive (ruled 2026-12-29) | Off; then every day, when something changed | TRU-008 | Setting |
| Backups kept there (ruled 2026-12-29) | The ten latest of each install; the others go to its trash | TRU-008 | Fixed |
| Ledger check | Once a day | ENG-014 | Fixed |
| Backup passphrase (ruled 2026-12-27) | At least 12 characters, typed twice | 06 §9 | Fixed |
| Hijri dates (ruled 2026-12-27, and 2026-12-31 for the choice) | Both dates; the arithmetic calendar; a month moves by 2 days at most | SET-006, ENG-031 | Setting |
| Zakat, a fall below the threshold (ruled 2026-12-27) | The year starts again | ZAK-001, ENG-032 | Setting |
| Zakat, a day before the first threshold typed (added 2026-12-27) | Uses that first one, and says so | ENG-032 | Fixed |
| A card that must be used each month (added 2027-01-01) | Reminded of on the 20th and 5 days before the end | LED-018, NTF-013 | Setting, a switch of its own |
| The accounts to check (added 2027-01-01) | A card and a reminder, from the 3rd of the month | LED-022, NTF-014 | Setting, a switch for each |
| The day a lunar year is complete (added 2026-12-31) | A reminder that names neither zakat nor an amount | NTF-012 | Setting |
| Photos | In a backup, yes; in an export, no | TRU-002, TRU-003 | Setting, asked each time |
| Deleted rows | Purged after 90 days | 02 §12 | Fixed |
| Language, theme | The phone's | FND-008 | Language is a setting; the theme follows the phone |
| Week starts on | Monday | SET-002 | Setting |
| First run asks for | The next income and up to three bills; each step can be skipped | SET-001, SCR-021 | Fixed |
| Tabs | Home, Transactions, Plan, Insights, with the add button in the middle | SCR-001 | Fixed |
| Home | Nearest low point first, then three insights | SCR-002 | Fixed |
