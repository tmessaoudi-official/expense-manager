# Expense Manager — Specification

> **Status:** draft for implementation. Spec date: 2026-11-29.
> **Authority:** where this spec and a file in `docs/research/` disagree, **the spec wins**. The research files are
> the evidence the spec cites. `docs/report.html` is the dated research report of 2026-11-01 and is not kept in step
> with the spec.

This is the single source of truth for building the app. It is written so that one person, or one coding session,
can pick up a work package and build it without reading the research.

## Reading order

| File | What it holds | Read it when |
|---|---|---|
| [00-product.md](00-product.md) | Vision, principles, persona, scope per phase, non-goals, decisions | First |
| [01-requirements.md](01-requirements.md) | Every requirement with its acceptance criteria | Before building a feature |
| [02-data-model.md](02-data-model.md) | Every table, column, constraint and index | Before touching storage |
| [03-engines.md](03-engines.md) | The algorithms: money, FX, parsing, rules, recurrence, reminders, safe-to-spend, forecast, pace | Before building logic |
| [04-intelligence.md](04-intelligence.md) | Guardrails, insights, suggestions, questions, worth-it | Before building anything that advises or explains |
| [05-ux.md](05-ux.md) | Navigation, screens, notifications, widgets, tone | Before building UI |
| [06-architecture.md](06-architecture.md) | Stack and pinned versions, modules, security, testing | Before setting up or adding a dependency |
| [07-delivery.md](07-delivery.md) | Work packages, hours, verification tasks, risks, defaults to ratify | To plan the work |

## Conventions

### Items and identifiers

Everything that can be built, tested or referred to is an **item**: a level-3 heading with an identifier, followed
by field lines. Identifiers never change and are never reused.

```markdown
### LED-001 — Accounts with opening balances
- **Phase:** MVP-1
- **Depends:** FND-003
- **Data:** `Account`, `Account.opening_balance_minor`
- **Android:** …
- **iOS:** …
- **Acceptance:**
  1. Given …, when …, then …
- **Source:** research 04 §2.1
```

| Prefix | Meaning | File |
|---|---|---|
| `DCN` | Decision, with a status: Ruled, Default or Open | 00 |
| `FND` | Foundations requirement (project setup, money type, schema base) | 01 |
| `LED` | Ledger: accounts, transactions, categories, tags, splits, transfers | 01 |
| `CAP` | Capture: quick add, file import, import from another money manager, notifications, receipts, sharing | 01 |
| `CUR` | Currencies and exchange rates | 01 |
| `RUL` | Rules, categorisation and category suggestion | 01 |
| `BUD` | Budgets | 01 |
| `OBL` | Obligations: bills, subscriptions, trials, reminders | 01 |
| `FOR` | Foresight: safe-to-spend, horizon, pace | 01 |
| `COA` | Coach: suggestions and their proof | 01 |
| `ASK` | Ask and Decide | 01 |
| `WTH` | Worth-it | 01 |
| `TRU` | Trust: lock, encryption, backup, export, privacy | 01 |
| `SET` | Onboarding, settings, languages, accessibility | 01 |
| `ZAK` | Zakat | 01 |
| `NFR` | Non-functional requirement | 01 |
| `ENG` | Engine (an algorithm), including receipt reading, category words, migration and export | 03 |
| `GRD` | Guardrail every intelligence item must respect | 04 |
| `INS` | Insight | 04 |
| `SUG` | Suggestion | 04 |
| `QRY` | Question pattern | 04 |
| `SCR` | Screen | 05 |
| `NTF` | Notification | 05 |
| `WPK` | Work package | 07 |
| `VER` | Verification task for a fact not yet confirmed | 07 |

### Phases

| Phase | Meaning | Detail level in this spec |
|---|---|---|
| **Foundations** | Project setup and the parts that are expensive to change later | Build-ready |
| **MVP-1** | Step 1 of the first build: the daily driver with all four pillars working on what the user enters | Build-ready |
| **MVP-2** | Step 2: the parts that need about a month of the user's own data | Build-ready |
| **v1** | More file formats, widgets and native iPhone pieces | Feature level |
| **v2** | Sync, household, bank sync | Outline |
| **Later** | Recorded so it is not lost; not planned | One line |

An item may rely only on items of the same or an earlier phase, wherever it names them. The one exception is an
`Extended by` field, which may point forward.

### Platforms

Android is the first polished target. iPhone is a committed target: the shared app builds for iOS from
Foundations, is installed on a real iPhone after step 1 (`DCN-029`), and iOS-only native pieces arrive in v1.
Every requirement of a build phase therefore states its behaviour on both, in an `Android` and an `iOS` field.
"Same" is a valid value only when nothing differs.

### Currency basis

Every engine and every intelligence item states the money it computes in, in a `Basis` field:

| Basis | Meaning |
|---|---|
| `pocket` | Per currency pocket: the on-budget accounts of one currency. Never summed across currencies |
| `line currency` | The currency of the budget line |
| `charge currency` | The currency the merchant bills in |
| `account currency` | The currency of the account the money moved on |
| `reporting at planning rate` | Converted for display at a declared planning rate, labelled as such, never written back |
| `rate of the day` | One total of several currencies, each amount converted at the reference rate of its day, labelled as an estimate. Zakat only (`DCN-031`) |
| `none` | The item computes no money amount |

### Facts not yet confirmed

A fact the spec depends on but that nobody has confirmed is never written as if it were true and never left as a
vague placeholder. It carries a marker that points to a verification task in `07-delivery.md`, and that task has
an exit criterion and a phase.

```markdown
The capture service reads bank notifications [VERIFY: VER-002].
```

### Evidence grades

Facts taken from outside the project keep the grades used in the research: `[Verified: source]` (opened and read),
`[Inferred: basis]`, `[Unverified: reason]`, `[Speculative]` (design judgment). Requirements are decisions, not
facts, so they carry a `Source` field instead of a grade. Hours are always estimates.

### Defaults to ratify

Small product choices (a threshold, a tab order, a wording) are decided in place and listed once in
`07-delivery.md` under "Defaults to ratify". The user accepted that table on 2026-12-22. A row added later is the author's
pick, not a ruling, until accepted there.

## Glossary

| Term | Meaning |
|---|---|
| **Minor unit** | The smallest unit of a currency: cent for EUR (2 decimals), millime for TND (3 decimals). All amounts are stored as integers of minor units |
| **Pocket** | All on-budget accounts in one currency. A person living between France and Tunisia has a EUR pocket and a TND pocket |
| **Safe-to-spend (STS)** | What can be spent in a pocket until an income, the one before which it leaves least, without touching bills, goals or the buffer |
| **Horizon** | The day-by-day projected balance of a pocket for the next 45 days |
| **Low point** | The lowest projected balance on the horizon and its date |
| **Series** | A recurring bill, subscription, income or transfer |
| **Occurrence** | One expected instance of a series |
| **Obligation** | Anything with a date the user must not miss: a bill, a renewal, a trial ending |
| **Pace** | Spending speed against a budget, projected to the date the budget runs out |
| **Suggestion** | A proposed action with an estimated money impact, its evidence and a one-tap action |
| **Proof ledger** | The record of accepted suggestions and whether their saving was later verified in the data |
| **Fact** | A figure the app computed from the ledger, with an identifier and a drill-down |
| **Reference rate** | A published exchange rate used as a yardstick. Never "what you paid" |
| **Realised amount** | What actually moved on the account. Always wins over a computed amount |
| **Jurisdiction** | The country whose rules apply to an account or a purchase |
| **Rule pack** | The set of country-specific rules and dated parameters for one jurisdiction |
| **Reader** | The part that turns a receipt photo into lines of text, on the phone |
| **Migration** | Bringing in the history kept in another money manager, in one import |
| **Preset** | A ready-made column mapping for a known source of files, shipped as data |
| **History** | A transaction recorded more than 14 days after its own date. It counts in every figure and is never what a prompt or an insight is about |
| **Starter list** | A word list shipped with the app that sorts a new expense when the user's own history says nothing |

## Checking the spec

```bash
python3 tools/spec_lint.py
```

The checker fails when: an identifier is defined twice or referenced but not defined; a build-phase item lacks a
required field or an acceptance criterion; an item relies on a later phase; a `Data` field names a table or
column that `02-data-model.md` does not define; a guardrail names no build-time test; a verification marker
points nowhere; placeholder words are left in; a build-phase requirement, engine, intelligence item or guardrail
is in no work package; work-package hours do not add up to the phase budget table, or pass a ruled figure
without naming a decision; a link target is missing.

## Changing the spec

1. Change the item where it is defined. One fact lives in one place; other chapters refer to it by identifier.
2. Run the checker.
3. A change of scope, phase or a guardrail is a decision: add or update a `DCN` item in `00-product.md`.
