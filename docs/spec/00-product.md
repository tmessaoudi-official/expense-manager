# 00 — Product

## 1. What this is

A personal expense manager for a phone. It records what was spent, knows what is due, and answers the question
people actually have: **"what can I spend, and what happens if I do?"**

It is built for someone whose money lives in more than one country and currency (France and Tunisia first),
which most trackers treat as an afterthought.

Three things set it apart. Each is a design commitment, not a slogan:

1. **It looks ahead.** The home screen shows the next 45 days per currency, with the lowest point marked, instead
   of a chart of last month.
2. **It proves what it says.** Every figure opens the transactions behind it. A saving is called a saving only
   when the ledger shows it; otherwise it is called an observed change.
3. **It keeps the data on the phone.** Every number is computed on the device. Nothing is sent anywhere, in any
   planned phase, except a request for public exchange rates and, if the user asks for it, a sealed backup that goes to
   their own Google Drive (`DCN-034`). No feature depends on a paid service (`DCN-021`).

It is also built to be easy to move into. It imports the history of the money manager the user already has,
reads a shop receipt from a photo, and proposes a category for every new expense. All three run on the phone,
without a model and at no cost.

## 2. Who it is for

**Primary user: one person, two countries.** Salary and most bills in euros in France; family, cash and some
bills in dinars in Tunisia. Uses several bank apps, pays in cash often in Tunisia, converts money a few times a
year, and reads French, English and Arabic. Wants to stop being surprised by a low balance or a renewal.

**Not the target in the first build:** couples sharing a budget (v2), freelancers needing invoicing, investors
tracking a portfolio.

## 3. Principles

| # | Principle | What it means in practice |
|---|---|---|
| P1 | Foresight before hindsight | The first screen answers "what can I spend" and "what is coming". History is one tap away |
| P2 | Numbers by code | Every figure comes from the fact registry (`ENG-017`) and has a drill-down. No sentence contains a number that code did not compute |
| P3 | Local first, free to run | The app works fully offline. No planned feature uses a cloud model or a paid service (`DCN-021`) |
| P4 | One currency at a time | Money is counted per pocket. A combined figure is a labelled display value, never a balance |
| P5 | Honest about uncertainty | Estimates are labelled. Ranges are "typical ranges", never probabilities. Too little data means "still learning", never a guess |
| P6 | Organise, do not advise | The app states facts about the user's own money. It never names or ranks a provider or product and gives no tax, legal or investment advice |
| P7 | Quiet by default | A push notification is sent only when something is imminent and the user can act on it |
| P8 | Calm tone | No shame, no streaks, no red screens. A shortfall is information with a next step |
| P9 | The user's data is the user's | Full export, encrypted backup, and delete-everything from day one |

## 4. The four intelligence pillars

| Pillar | Question it answers | Step 1 | Step 2 | v1 |
|---|---|---|---|---|
| **Foresight** | What can I spend, and where is the tight spot? | Safe-to-spend per pocket, 45-day horizon with low point and typical range, shortfall warning, budget pace | — | Home-screen widgets |
| **Coach with proof** | What could I do, and did it work? | Suggestion framework, proof ledger, eight suggestion types that work on data the user entered | Detection of recurring charges, budget proposals, month in review, goals | — |
| **Ask and Decide** | Can I afford this? What did I spend on that? | "Can I afford it?" with its consequences | Fixed question patterns in French and English | — |
| **Worth-it** | Was it worth the money? | Rating prompt, subscription usage check, cost per use | Value by category, own price index | — |

Beside the four pillars, three capture features make the ledger fill itself. All three are in step 1:

| Feature | What it does | Item |
|---|---|---|
| **Read a receipt** | A photo of a shop receipt gives the shop, the date, the total and its currency, as one expense to confirm | `CAP-007`, `CAP-011` |
| **Suggest the category** | Every new expense gets a proposed category, including at a shop never seen before | `RUL-001`, `RUL-004` |
| **Learn from the past** | An imported history teaches the app the user's own categories on the first day | `CAP-012`, `CAP-013` |

What prior art exists, and what the evidence says works, is in research `08-intelligence.md`. Two findings shape
the design: budget feedback alone does not reduce spending, so success is measured on avoided shortfalls
(`DCN-011`); and only just-in-time, actionable alerts have shown a benefit, so everything else stays inside the
app (`DCN-012`).

## 5. Scope by phase

| Phase | Outcome | In |
|---|---|---|
| **Foundations** | The stack is proven on Android, the iPhone build passes, and the expensive-to-change parts exist | Toolchain and builds for both platforms; stack proof; money type, currency table, amount parsing; encrypted database with migrations; app shell in French and English |
| **MVP-1** (step 1) | A daily driver with all four pillars working on what the user enters | Ledger; quick add; two-currency pockets, transfers and conversion cost; CSV and Excel import; import from another money manager, with a ready-made preset for Money Manager (Realbyte); receipt reading; Android notification capture; automatic categories with a suggestion for shops never seen; budgets with pace; bills, subscriptions and reminders; safe-to-spend, horizon, shortfall warning; the result of each month and a look at the end of the year; suggestions with proof; "Can I afford it?"; ratings; lock, backup, export; Hijri dates and zakat |
| **MVP-2** (step 2) | The parts that need a month of the user's own data | Detection of recurring charges; budget proposals; month in review; goals; question patterns; value by category; own price index |
| **v1** | More formats and native iPhone pieces | OFX, QIF and PDF statement import; rule editor; attachments of any kind and proof vault; envelope budgeting; widgets; iPhone Shortcuts capture; French frais réels |
| **v2** | More than one device and more than one person | Sync; household sharing and settle-up; bank sync through an aggregator; web companion |
| **Later** | Recorded, not planned | Store launch work, billing, investment tracking; free-form questions and model-written wording, only if a model that runs on the phone at no cost proves good enough |

### 5.1 What step 1 leaves out, against research 06 §2.2

Research 06 §2.4 defines the lean cut loosely. This table makes it exact.

| Research 06 MVP item | Step 1 | Reason |
|---|---|---|
| Accounts, transactions, transfers, categories, tags, splits | In | Core |
| One-tap quick add | In | Core |
| CSV, OFX, QIF import with profiles and duplicate guard | **CSV and Excel**; OFX and QIF in v1 | The pipeline is the same; Excel is what money managers export (`DCN-023`) |
| Rules engine with "rule from correction" | **Automatic chain and learned defaults only**; the rule editor is v1 | The lean cut says "no rules UI beyond auto-learned rules" |
| Category-limit budgets with alerts | In, with pace instead of 80 % and 100 % alerts | `DCN-012` |
| Recurring series, bills, subscriptions, reminders, trial alerts | In | Foresight needs them |
| Safe-to-spend | In, per pocket | Core |
| Receipt photo attach | **In**, for receipts only | Arrives with receipt reading (`DCN-022`, `DCN-026`) |
| Receipt reading (research 06 places it in v1) | **In**: total plus optional lines | Ruled 2026-11-29 (`DCN-022`) |
| Import from another money manager (not in research 06) | **In** | Ruled 2026-11-29 (`DCN-023`) |
| Multi-currency (research 07 §9.1 items M-1 to M-7) | In | Ruled 2026-11-01 |
| App lock, encryption, export, encrypted backup | In | Trust |
| Android home widget | **Out**, v1 | The lean cut excludes it |
| Basic charts and month view | Horizon chart and budget bars in step 1; month view in step 2 | Month in review needs history |
| Android notification capture | In | The lean cut includes it |
| iPhone build | **In** (not in the lean cut) | Ruled 2026-11-29 (`DCN-001`) |

## 6. Non-goals

- No investment, crypto or net-worth tracking. The one exception is the zakat page (`DCN-031`).
- No comparison, ranking or recommendation of banks, cards, exchange offices, transfer services, insurers or
  lenders, in any phase.
- No signal about when to convert currency.
- No tax return, no legal advice. Country-specific features only organise the user's own records.
- No advertising, no sale of data, no third-party analytics.
- No social features, leaderboards or streaks.
- No account on a server in the first build.
- No paid service and no cloud model in any planned phase.

## 7. Decisions

Status is one of **Ruled** (the user decided), **Default** (the author's pick, in force until the user changes
it) or **Open** (needs a ruling; the spec says what it assumes meanwhile).

### DCN-001 — Platform
- **Status:** Ruled
- **Ruling:** 2026-11-29. Flutter. Android is the first polished target and iPhone is a committed target: the app
  builds and runs on iPhone from Foundations, and every build-phase requirement states its iPhone behaviour.
  Narrowed by `DCN-029`: during step 1 the iPhone app is built, not installed.

### DCN-002 — Depth of this spec
- **Status:** Ruled
- **Ruling:** 2026-11-29. Foundations and the first build are specified to build-ready detail. v1 is at feature
  level, v2 is an outline.

### DCN-003 — Where intelligence runs
- **Status:** Ruled
- **Ruling:** 2026-11-29. Local first. Every number is computed on the device. The first form of this ruling
  allowed an opt-in cloud model for wording and query plans; `DCN-021` withdrew that option the same day.

### DCN-004 — All four pillars in the first build
- **Status:** Ruled
- **Ruling:** 2026-11-29. Foresight, Coach with proof, Ask and Decide, and Worth-it are all in the first build.

### DCN-005 — The first build in two steps
- **Status:** Ruled
- **Ruling:** 2026-11-29. Step 1 (MVP-1) is the daily driver, iPhone, Foresight, Coach core, "Can I afford it?"
  and Worth-it core, estimated then at 412 / 710 / 1217 hours. Step 2 (MVP-2), built after about a month of real
  data, is detection, budget proposals, month in review, goals, question patterns, value insights and the own
  price index, estimated at 94 / 170 / 285 hours. Nothing in step 1 may rely on step 2; the checker enforces it.
  Narrowed by `DCN-029`: in step 1 the iPhone app is built, and a real iPhone comes after it.

### DCN-006 — Numbers by code, words by template
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. Every figure shown is a fact from the registry (`ENG-017`). All wording comes
  from local templates in French and English. No model writes text in any planned phase (`DCN-021`).
  2026-12-31: the results of the engines are that registry; no list of keys is kept beside them.

### DCN-007 — Sync, household and bank sync wait for v2
- **Status:** Ruled
- **Ruling:** 2026-11-29, ratifying the assumption logged on 2026-11-01. The first build is single-user and
  single-device. The schema carries a household of one and sync columns from the start so v2 needs no rewrite.

### DCN-008 — What "Ask" does without a model
- **Status:** Ruled
- **Ruling:** 2026-11-29, narrowed by `DCN-021`. "Ask" is: a "Can I afford it?" calculator (step 1), then a
  fixed set of question patterns recognised on the device in French and English (step 2). A question that
  matches no pattern gets "I cannot answer that yet" and the list of patterns, never a guess.

### DCN-009 — Neutrality and the advice boundary
- **Status:** Ruled
- **Ruling:** 2026-11-29, as hard limits of the approved plan. The app never names or ranks an exchange or
  transfer provider or channel, gives no signal about when to convert, and gives no tax, legal or investment
  advice. It is positioned as an expense organiser.

### DCN-010 — Suggestions never touch financial products
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. No suggestion names, ranks or links to a financial, credit or insurance product
  or provider, and no suggestion says "you should". Suggestions concern the user's own spending, contracts and cash
  timing only. A disclaimer is not treated as a control (research 08 §F). To be confirmed by a qualified
  professional before any public release.

### DCN-011 — What success means
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. The intelligence features are judged on shortfalls avoided, renewals and price
  rises caught before they bite, and time to answer "can I spend this?". They are not judged on the user spending
  less: a 9,035-user randomised test found budget feedback did not change spending (research 08 §E).

### DCN-012 — When the phone may interrupt
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. A push notification is allowed only for something imminent that the user can act
  on: a bill to pay, a trial, cancel-by or planned cancellation date, an expected shortfall, a captured payment to
  confirm, a missed reminder. Budget pace, insights and suggestions stay inside the app; a pace push is an opt-in
  setting.

### DCN-013 — Capture on iPhone in the first build
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. Reading other apps' notifications is impossible on iPhone. In the first build an
  iPhone user captures by quick add, receipt photo and file import. Capture through the Shortcuts "Transaction"
  automation arrives in v1.

### DCN-014 — Step 1 trims
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. Step 1 has no home-screen widget, imports CSV and Excel but not OFX, QIF or PDF,
  has no rule editor (learned defaults only) and keeps no attachment other than a receipt photo, as listed in §5.1.
  All four return in v1.

### DCN-015 — Hours of Foundations plus step 1
- **Status:** Ruled
- **Ruling:** Three figures exist and they do not agree. (1) `DCN-005` first put step 1 at 412 / 710 / 1217 hours.
  (2) On 2026-11-29 the user accepted about 562 / 958 / 1641 for Foundations plus step 1, after receipts, category
  suggestion and the money-manager import were added (`DCN-022`, `DCN-023`); that figure was a rebuilt total of 465
  / 792 / 1351 plus the new work. (3) The work packages of [07-delivery.md](07-delivery.md), each taken from the
  research's own item hours, add up to 662 / 1125 / 1916 hours. The gap between (2) and (3) is in the earlier scope,
  not in the new work: the breakdown behind 792 was lost with the session that produced it, and the itemised
  packages count onboarding, settings, the non-functional tests and the guardrail tests separately. The scope is
  unchanged by this decision. On 2026-12-22 the user committed to Foundations and milestone A only, about 582 likely
  hours plus about 90 of reserve. Milestones B and C are ruled on with the app in hand. On 2026-12-27, with the
  app in hand, the user committed to B and C, and to the six additions of `DCN-030`: 688 / 1171 / 1994 hours in all.
  Every figure is an estimate with no measured baseline.

### DCN-016 — Backup before sync exists
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. Research 06 decision D3, option (c): an encrypted backup file, protected by a
  passphrase the user chooses, saved wherever the user picks. No server. `DCN-034` adds a place the app sends it to by
  itself.

### DCN-017 — Licence and legal form
- **Status:** Ruled
- **Ruling:** 2026-12-22. No licence for now. The repository is public and carries no licence file, which means all
  rights are reserved. A licence is chosen before anyone else uses or contributes to the code (research 06 decision
  D5; the research leans to FSL-1.1-ALv2). It does not block the build. Because it is public, no real export,
  receipt or statement is ever committed to it.

### DCN-018 — Bank sync provider
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22: no bank sync before v2. The provider is still open: research 06 decision D4 leans
  to a personal aggregator account for the user's own use first. The `source` column and the duplicate guard are
  already shaped for it.

### DCN-019 — Languages
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. The interface is in French and English. Changed 2027-01-01: Arabic is not
  planned any more, since nobody who uses the app needs it and each new page would have to be translated a third time.
  What would make it cheap to add stays: amounts typed in Arabic-Indic digits, the dinar's Arabic symbol, the Arabic names
  of the categories, and the test of every screen from right to left. The Hijri months alone can be written in Arabic
  (`SET-006`).

### DCN-020 — Distribution during the first build
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. The first build is installed directly on the user's own Android phone (sideload or
  internal testing). An iPhone comes after step 1 (`DCN-029`). No public store listing before the launch work, which
  is outside this spec's build phases.

### DCN-021 — Nothing in the app costs money to run
- **Status:** Ruled
- **Ruling:** 2026-11-29. No feature of any planned phase may depend on a paid service, a per-use fee or a cloud
  model. The four pillars stay, because they are computed on the phone. The three items that needed a paid
  cloud model (`COA-007`, `ASK-003`, `QRY-009`) leave the planned phases. They may return only through a model
  that runs on the phone itself at no cost, and only as an addition: nothing may require it. `GRD-015` is the
  build-time check.

### DCN-022 — Receipts are read in step 1, total first
- **Status:** Ruled
- **Ruling:** 2026-11-29. A photo of a shop receipt gives the shop, the date, the total, its currency, the VAT
  lines and the Tunisian stamp duty, as one expense with a proposed category, for the user to confirm. The
  printed lines the reader could make out are listed, and the user may move some of them to another category.
  The app never splits a receipt by itself: it proposes, the user confirms (`CAP-007`, `CAP-011`).

### DCN-023 — Moving in from another money manager
- **Status:** Ruled
- **Ruling:** 2026-11-29. Step 1 imports a file in which each row names its own account, category and
  currency, through a column mapper that works for any such file, with a ready-made preset for Money Manager
  (Realbyte), the app the user has today. The preset is provisional until the user's own export has been
  examined [VERIFY: VER-011]. Export is the mirror: everything goes out as CSV, Excel and JSON, and comes back
  without loss (`CAP-012`, `CAP-013`, `TRU-003`).

### DCN-024 — Receipt readers that send nothing
- **Status:** Ruled
- **Ruling:** 2026-11-29. Text is read from a receipt by a reader that runs on the phone and contacts nobody:
  Tesseract on Android, and on iPhone either Tesseract or the reader built into the system, whichever does better
  on the user's own receipts. The Android reader is tested before receipts are built [VERIFY: VER-010], the iPhone
  one after step 1 [VERIFY: VER-014]. Google ML Kit is excluded: its terms state that it sends
  "metrics about the performance and utilization of the APIs" and device identifiers to Google, with no switch
  to turn that off, and it has no Arabic script. [Verified: https://developers.google.com/ml-kit/terms and
  https://developers.google.com/ml-kit/android-data-disclosure, opened 2026-11-29]

### DCN-025 — A category is proposed without a model
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. The category of a new expense comes from a fixed chain (`ENG-005`): the user's
  rules, the payee's usual category, the payee's history, then the words of the label or of the receipt counted
  against the user's own confirmed expenses (`ENG-026`), then a starter word list shipped with the app. A category
  is applied only above a floor of evidence; below it the app offers choices and applies nothing.

### DCN-026 — The receipt photo is kept
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. A reduced copy of the receipt photo is kept with its expense, encrypted on the
  phone and included in the backup. A setting turns this off, and then the photo is deleted as soon as the expense
  is saved.

### DCN-027 — History is not news
- **Status:** Ruled
- **Ruling:** Accepted 2026-12-22. A transaction recorded more than 14 days after its own date is history, whatever
  brought it in: an import, a migration or a late manual entry. History counts everywhere a transaction counts:
  balances, budgets, matching, duplicate detection, typical values and category learning. It is never the subject of
  a prompt, an insight, a suggestion or a notification (`GRD-016`). Without this rule, importing three years of
  expenses would raise three years of questions.

### DCN-028 — Build order inside step 1
- **Status:** Ruled
- **Ruling:** 2026-11-29. Step 1 is built in three milestones, so that the app is usable before it is
  complete: A, the capture and import core (ledger, quick add, both currencies, file and money-manager import,
  category suggestion, receipts, lock, backup and export); B, budgets, bills and foresight; C, coach, "Can I
  afford it?" and worth-it. The milestones are in [07-delivery.md](07-delivery.md). On 2026-12-27 the user ruled that
  the next milestone starts without waiting for weeks of real use, that each milestone ends with a version to test, that
  what they remark comes first, and that a fourth one follows: D, Hijri dates and zakat.

### DCN-029 — iPhone during step 1
- **Status:** Ruled
- **Ruling:** 2026-12-22. Android only for now. No install on an iPhone and no paid Apple account until step 1 is
  done; only the automatic iPhone build is kept passing. This narrows `DCN-001`: until then the iPhone app is built
  and not run by anyone. Its automatic tests may run in Apple's simulator where that is free, but nothing waits for
  them. What a real iPhone must show is gathered in two tasks of one package after step 1
  [VERIFY: VER-008] [VERIFY: VER-014]. The accepted
  cost: a problem on iPhone may surface late.

### DCN-030 — Six additions to step 1
- **Status:** Ruled
- **Ruling:** 2026-12-27. Step 1 also has: the result of each month (`FOR-006`), a mark for occasional expenses
  (`LED-013`), what the year may end with and what may be left at the end of the month (`FOR-007`), a yearly limit
  beside the one of the period (`BUD-008`), Hijri dates (`SET-006`) and zakat on money (`ZAK-001`). The first four come
  with the budgets and the look ahead, the last two after the coach. The app says how much came in and how much went out;
  it does not say which income paid for what.

### DCN-031 — Zakat: one total, on one page
- **Status:** Ruled
- **Ruling:** 2026-12-27. The zakat page adds up what the user owns, in one currency, at the rate of each day, labelled
  as an estimate. It is the one exception to "no net-worth tracking" and to "one currency per figure" (`GRD-005`), and
  the total is shown nowhere else. The user picks the accounts, types what the app cannot see, and types two thresholds:
  France in euros and Tunisia in dinars; they choose which one applies. Falling below the threshold starts the year
  again; a setting counts only the start and the end instead. The app calculates; it gives no religious ruling.

### DCN-032 — What came back lowers what was spent
- **Status:** Default
- **Ruling:** 2026-12-27. The user ruled that a purchase can have several repayments. The author's pick for the figures:
  a purchase counts for what it cost less what came back, on the day of the purchase, and never for less than zero. What
  came back beyond it counts as money in, on its own day. `LED-011` has the cases.

### DCN-033 — Every feature speaks at five moments
- **Status:** Ruled
- **Ruling:** 2026-12-29. A feature is finished when it answers five moments, or says why one does not apply: when one
  writes, at a glance, over time, as advice, and after a new install. The table is in 07 §1.4. A budget is the first to
  follow it. Its warnings are seen: a colour, an icon and a figure, both under the amount while one types and after the
  save. They stay facts: never blame, never a refusal to save, a sound or a notification nobody asked for.

### DCN-034 — A sealed backup may go to the user's Google Drive
- **Status:** Ruled
- **Ruling:** 2026-12-29. The user may connect a Google account and choose how often a backup goes to their Google Drive by
  itself: every day at first, every week, every month or never. It is sealed on the phone before it leaves it, under a key
  made from a passphrase; the phone keeps the key and never the passphrase, so that nobody else can open it, Google
  included. The app sees there only the files it made. The ten latest of each install are kept; older ones go to the trash
  of Drive, never the last one. Nothing is sent before the user has asked for it, nor when nothing changed. This is the
  one exception to "nothing leaves the phone" (`TRU-005`, `GRD-011`) beside the exchange rates, and it costs nothing
  (`DCN-021`). The connection to the account is made by Google's own services on the phone, which `DCN-024` kept out of
  the reading of receipts: they learn that this app was connected, and nothing of the ledger. An iPhone has no such
  service, and does not show the feature yet.

### DCN-035 — An account can have limits of its own
- **Status:** Ruled
- **Ruling:** 2026-12-30. Any account can say how much it pays in a day and on which days it pays nothing: a meal card pays
  25,00 EUR a day, and neither on Sundays nor on public holidays. Each limit is optional and is the user's to change: the
  law on meal cards changes, so nothing of it is fixed in the app. Beyond a limit the account either stops the entry or
  lets another account pay the rest, which makes one purchase paid by two accounts. A stop is the one refusal to save
  there is beside `DCN-033`, and "it was really paid" passes it: the ledger tells what happened, it does not command the
  card. The money of such an account is left out of what can be spent, because it cannot pay everything, and is shown on
  a line of its own. The public holidays are worked out on the phone (`DCN-024`).

### DCN-036 — Money that cannot be used everywhere, or for ever
- **Status:** Ruled
- **Ruling:** 2026-12-30. An Amazon balance, the money of a works council, a gift card and a meal card are one thing: an
  account whose money only works in some places. That is one setting of any account and no type of its own. It is left out
  of what can be spent and shown on a line of its own, and what is bought with it counts in the budgets and in the month.
  Each amount received can have one last day of use: the oldest is used first, and the user is told a month and a week
  before, never once that money is used.

### DCN-037 — Amounts that are to be checked
- **Status:** Ruled
- **Ruling:** 2026-12-30. A salary or an electricity bill comes on a known day with an amount that nobody knows before. From
  that day the usual amount counts in the balance of its account by itself, marked "to check", and the app asks the user for
  the real one. The phone sees no bank: it asks on the day that was expected, never when the money lands. A switch on each
  bill or income, on by default, turns the counting off; then the app only asks. "Not arrived" takes the amount out and asks
  again the next day. An amount that is not checked is never shown as sure: the balance says how many there are, and what
  can be spent counts the least that an income can be and the most that a bill can be. It becomes an entry when the user
  answers: until then no report and no budget holds it, and an entry that settles the same date takes its place by itself,
  so that nothing is counted twice. After three real amounts the app proposes a better usual one, and the user decides.

### DCN-038 — Money with a last day is asked about, never removed
- **Status:** Ruled
- **Ruling:** 2026-12-30. All that arrives on a meal card in a year can be used until the end of February of the next one,
  and then it is lost or moved to that next year. So the account has one rule, set once: a day of the year of the arrival or
  of a later one, or a time after it. It fills in the last day of the starting balance, of each income, one that comes back
  included, and of each transfer; the day of a single amount can still be changed. When a day has passed, the app always
  asks what became of the money: kept, with a new day that the rule fills in, removed, a part of each, or asked again in a
  week. It asks again at the next day, without an end, and says then that this money was kept once already. Until the user
  answers, the money stays in the balance and is said to have passed. The app never removes any by itself.

### DCN-039 — For whom an expense was paid
- **Status:** Ruled
- **Ruling:** 2026-12-31. An expense can say for whom it was paid: a child, a friend. One name, optional, and only that:
  what a person owes belongs to the money lent and borrowed, with the same names. Expenses only: money that comes in has
  none. A purchase is divided once, in one page: each part has its amount, its category and, if wanted, its name, so two
  parts may have the same category. The app offers the names used at that shop and never fills one in by itself. Its totals
  say "noted for", because an expense without a name was not looked at, and they say how much has none.

### DCN-040 — A card that must be used, a mark to come back to an entry, and which card now
- **Status:** Ruled
- **Ruling:** 2026-12-31. Three tools, before the history of a former app is brought in. An account can say that it is free
  only if its card pays at least once in the month, or pays or withdraws: the app reminds the user while nothing is noted.
  An entry can be marked, to come back to it, and the marked ones have their list. In the form of an expense the app can
  say which of the user's own accounts to pay with, and why. It never speaks of an account the user does not have, and
  never chooses alone.

### DCN-041 — Money lent and borrowed
- **Status:** Ruled
- **Ruling:** 2026-12-31. Money lent is not spent, and money borrowed is not earned. One page has one line for each person and
  currency: what was given, what came back, what is owed. What is owed can be settled, be owed still, or be said to have been a
  gift, which is then an expense. The names are those of "For whom". A loan and its return cancel each other when that
  is certain, and every entry stays, so that the user can check later. What is owed is never part of what the user has.

### DCN-042 — Events, and a stay that is noticed
- **Status:** Ruled
- **Ruling:** 2026-12-31. A trip, a wedding, a move: an event has a name, its dates and, if wanted, a planned amount. A new expense of these dates is
  proposed for it and can be left out; a planned bill never falls in it by itself. It says one total, what was paid in each currency,
  what is left and how much that is for each day. When the user pays in another currency for some days, the app
  notices it and offers the event.

### DCN-043 — Moving in with the backup of Money Manager
- **Status:** Ruled
- **Ruling:** 2026-12-31. The history comes from the backup of the former app, not from its export, once the tools it needs exist. Until that day the former app is the truth and what
  is in this one is a test: the entries go out, after a backup and a yes, and what was added to one that is there too (receipt, for whom) goes to its row. Accounts, limits, budgets,
  repeating entries and names stay. The old categories are regrouped to about forty: the app proposes, the user confirms on one page, and the old name stays readable on each
  entry. A correction of a balance is no purchase: it has its own line. Everything that was lent starts as settled. Then both apps are used for two weeks, with an end of month
  inside: this one is used alone once the balances were equal for 14 days.

### DCN-044 — The accounts checked once a month, and the prices of a bill
- **Status:** Ruled
- **Ruling:** 2026-12-31, and 2027-01-01 for the order. Once a month the app lists the accounts and the user says for each one whether the bank says the same. What nobody can explain is "not explained", on
  its own line, never an expense. The page of a bill says what it cost through time. Both only read or confirm what is there: the app adjusts nothing by itself. They come before the prices of
  what is on the tickets.

### DCN-045 — Two ways in from the other app, and its mistakes put right first
- **Status:** Ruled
- **Ruling:** 2027-01-01, after the user tried the import. The first page offers a clean start, where each account begins with its true balance of today as one sum, with who still owes or is owed and no old entry;
  or the whole history, put right first, with the day from which the app learns, or nothing at all. One can be undone and the other taken later with the same file. In every list one can rename, make several one and
  remove several, before anything is written. What is removed goes into the starting sum of its account: the balance of today stays true, a former one may differ. Every old entry in one category was set aside: it
  would keep thousands of rows that say nothing.

### DCN-046 — A receipt that is read wrong is put right once
- **Status:** Ruled
- **Ruling:** 2027-01-01. The name of a shop comes from several clues, and stays empty when they do not settle it. What is clearly misread in the name
  of an article is repaired. The user puts a name or a price right with a touch, and the app remembers it for that shop. What was weighed or
  counted is shown. A receipt can be shared by hand to have it checked.
