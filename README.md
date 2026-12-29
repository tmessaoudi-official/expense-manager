# Expense Manager

An expense manager, bill and subscription reminder, and spending tracker. It is built as a personal daily driver first and designed so it can grow into a product.

**Status:** the foundations are built: money, currencies, the encrypted database and the empty app in French and
English. It cannot record an expense yet.

**Start here:** [`docs/spec/README.md`](docs/spec/README.md). Where another file disagrees with the specification, the specification wins.

| Path | What |
|---|---|
| `docs/spec/` | **The specification**: product, requirements, data model, engines, intelligence, screens, architecture, delivery |
| `app/` | The Flutter app: screens, translations, what talks to the phone |
| `packages/engines/` | The calculations, in plain Dart: amounts, currencies, rates. No phone, no clock, no database |
| `packages/store/` | The encrypted database: tables, migrations, opening |
| `tool/`, `test/` | The two commands below, the checks they run, and a deliberate break for each check |
| `tools/spec_lint.py`, `tools/test_spec_lint.py` | The checker that keeps the chapters consistent, and its self-test. Both need only Python 3.9+ |
| `docs/report.html` | The concept report of 2026-11-01: feasibility, tech stack, effort, roadmap. Dated, not kept in step |
| `docs/research/` | The research behind the specification, by area (market, bank sync, tech, product, compliance, roadmap, France ⇄ Tunisia multi-currency in `07*`); `00-factcheck.md` holds every fact-check verdict |
| `docs/plans/expense-manager.plan.md` | Decisions Log and plan status |

## Build and test

You need git, curl, unzip and Python 3.9 or newer. For the Android package, also Java 21 or newer and the Android SDK
(`ANDROID_HOME`).

```bash
tool/setup
```

installs the exact Flutter version that the project pins, in `~/.cache/expense-manager`.

```bash
tool/check
```

runs everything the build server runs. `tool/check code` leaves the Android package out.

The build server starts the package on Android 7, 16 and 17 at every change, and builds for iPhone. It has no
signing key, so its package has another identity, `.nokey`, and never replaces a real one. The owner of the app makes that
key once, on their own machine, with `tool/make_signing_key`.

No licence is granted for now: all rights reserved. Commits on `master` are GPG-signed.
