# Design: every feature speaks at five moments

Written 2026-12-29 after the user's test of the budgets. **State: approved by the user on 2026-12-29 at 11:35**, with one
change: both warnings (see "When one writes"). Step 1b is built; step 2 is not.

## Intent

The user, 2026-12-29: "it works now, but it lacks real insight to give to the user". Going over a budget says nothing when the
expense is written, nothing adds up what was exceeded, and a new install starts empty. The user wants this treated as classes of
features that everything in the app benefits from, not as separate additions.

## The rule

A feature is finished when it answers five moments, or says in the spec why one does not apply:

1. **When one writes**: what this entry changes, before and after saving.
2. **At a glance**: what is worth knowing on the first page, without searching.
3. **Over time**: the total of a period, the periods side by side.
4. **As advice**: a fact, what it means, one action (chapter 04).
5. **Survives**: in the backup, and back after a new install.

The table of what each feature answers goes in `07-delivery.md`; the checker refuses a feature with an empty cell.

## Order (ruled 2026-12-29)

1. a. The backup file (built, in review). b. Data kept on uninstall.
2. Budgets: the five moments, as the model for the others.
3. The insights: over budget and unusual first, then what is coming (bills first), then where to save.
4. Automatic backups to Google Drive, encrypted on the phone.

## 1b. Data kept on uninstall

- Android 10 and later can ask, at the uninstall, whether to keep the data (`hasFragileUserData`). Not ticked, everything is
  erased: that is the way to remove it.
- Proven on an emulator of Android 17 on 2026-12-29: the key of the ledger survives such an uninstall, even with a restart
  before the new install. No second copy of the key is needed.
- If the key is lost all the same, the recovery page that exists appears, and restores a backup.
- It does not replace a backup: a lost phone, another signature or some makes of phone lose the data all the same.

## 2. Budgets

- **When one writes.** Under the amount of an expense, one line for the limit it counts in: "Il restera 24,00 €" or, in the
  colour of a warning with an icon, "18,00 € au-dessus de la limite de décembre". After saving, a strong message when
  the expense crosses the limit, with a way to the budget. While the limit is already passed, the usual message "saved" also says by
  how much: each expense tells it, and no message is added.
- **At a glance.** A card on the first page while a limit is passed or runs out early. Nothing when all is well.
- **Over time.** On the budget page, the total over the limits for the period, one figure per currency, and what is left elsewhere
  beside it, never taken off. The last six periods, each with its total and its lines.
- **As advice.** `INS-003` in Conseils, with step 3.
- **Survives.** Limits are in the backup already. A test holds it.
- **Never:** a refusal to save, a sound, a notification nobody asked for, a sum of two currencies.
- Only expenses dated in a period that is still running warn when one writes (`GRD-016`: history is not news).

### What changes in the rules

`GRD-013` asks for a calm tone and forbids an alarm. Proposed: the warning is visible (colour, icon, words), and stays a fact with a
figure: never blame, never a word such as "dépassement grave". `ENG-011` rule 9 (a change is shown once) is built here instead of
with the insights.

## Approaches looked at

| | For | Against |
|---|---|---|
| One shared part, "what this entry changes", that budgets use first (chosen) | bills, balances and unusual amounts plug into it later | a little more work now |
| A warning written for budgets only | the shortest | done again for each feature, which is what the user does not want |
| Everything through the insights | one place | nothing at the moment one writes; waits for step 3 |

## Left to the builder

The exact words in both languages, the place of the line on a small screen at the largest text, the number of queries while typing.
