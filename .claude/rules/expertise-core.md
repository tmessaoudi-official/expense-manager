# Expertise of this project

Validation mode: a rule carries its source, `[Ruled: ...]`, or `[Unverified]`. An unverified one is a hint, never a reason
to refuse a change. The spec (`docs/spec/`) wins over these files. Written 2026-12-23; look at the sources again by June 2027.

Five domains. Each file loads with the code it is about, and ends with the questions of its review lens.

| Domain | File | Who does this for a living |
|---|---|---|
| Exact money, ledger, exchange rates | `expertise-ledger-money.md` | the author of a multi-currency ledger |
| Encrypted storage, network, privacy | `expertise-storage-security.md` | a mobile security engineer |
| The Flutter app: state, races, speed | `expertise-flutter-app.md` | a senior Flutter engineer |
| Screens, French and English, accessibility | `expertise-ux-l10n-a11y.md` | a designer of money apps who tests with a screen reader |
| Tests, checks, builds | `expertise-test-delivery.md` | a test and release engineer |

What the audit of 2026-12-23 taught (74 findings, all but one shown by something that ran):

- The author's green tests did not see the worst one: an estimate that never followed its rate. A naive ledger with
  random operations did (`packages/store/test/replay_test.dart`). Add each new kind of operation to it.
- A row rewritten in place under the same identifier is a change. Compare what it holds, never its identifier.
- What must stay true together is one write: a rate, and the estimates that rest on it.
- Look at the pictures of a changed screen, at text size 2.0 too: a cut line had passed every layout test.
- Run all of `tool/check code` before sending a commit, not the tests alone.

A milestone ends with a panel of three reviewers on a frozen commit. They share these lenses: money and storage; the app
and its races; screens, words and tests. Each starts from the questions at the end of its files, and breaks the code to
see tests go red.
