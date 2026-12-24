---
paths:
  - "app/lib/ui/**"
  - "app/lib/l10n/**"
  - "docs/spec/05-ux.md"
---

# Expertise: mobile money UX, French/English/Tunisian wording, localisation, accessibility

## How an expert thinks here
- The screen is the product's word. A figure that differs from what is stored is a money bug, not a wording bug.
- Every converted figure carries four facts: estimated or final, the rate, its source, its day.
- A rate has a direction. "3,35" is right one way and eleven times wrong the other way. The form must prevent it.
- People here think "one euro = so many dinars", whatever their home currency is.
- What the user corrects must correct everything built on it, or the screen must say what stays.
- The hard case is the normal case: small phone, text at 200 %, dark theme, no network, a screen reader.
- "Not known" is a state with a next step. It is never zero, and never a grey button that says nothing.

## Rules
1. TND has 3 decimals, EUR has 2. [Source: https://www.six-group.com/dam/download/financial-information/
   data-center/iso-currrency/lists/list-one.xml, opened 2026-12-23]
2. In fr-TN the dinar's symbol is "DT". Plain "fr" has no such symbol, so "TND" is right in France.
   [Source: https://raw.githubusercontent.com/unicode-org/cldr/main/common/main/fr_TN.xml, opened 2026-12-23]
3. French numbers: decimal comma, groups split by U+202F, and U+00A0 before "%" (pattern "#,##0 %").
   A plain space before "%" can break the line. Large rates need groups too.
   [Source: https://raw.githubusercontent.com/unicode-org/cldr/main/common/main/fr.xml, opened 2026-12-23]
4. Plurals follow CLDR: English "one" is 1 only; Arabic has six forms. Never build a plural by hand.
   [Source: https://raw.githubusercontent.com/unicode-org/cldr/main/common/supplemental/plurals.xml, opened
   2026-12-23]
5. Text resizes to 200 % without loss (SC 1.4.4). For an app: as far as the platform's own setting goes.
   [Source: https://www.w3.org/TR/wcag2ict-22/, opened 2026-12-23]
6. Android 14 and later goes to 200 % with its own curve that spares large text. An app-side cap on small text
   works against it. [Source: https://developer.android.com/about/versions/14/features, opened 2026-12-23]
7. The interface follows the platform's font size and contrast settings (EN 301 549 v3.2.1, clause 11.7).
   [Source: https://www.etsi.org/deliver/etsi_en/301500_301599/301549/03.02.01_60/en_301549v030201p.pdf,
   opened 2026-12-23]
8. Text contrast is 4.5 to 1, large text 3 to 1 (SC 1.4.3). Inactive controls are exempt. An instruction written on
   an inactive button is still the only instruction. [Source: https://www.w3.org/TR/WCAG22/, opened 2026-12-23]
9. A time limit can be switched off, adjusted or extended (SC 2.2.1). An undo of 10 seconds is a time limit.
   [Source: https://www.w3.org/TR/WCAG22/, opened 2026-12-23]
10. Flutter: a SnackBar with an action stays until answered. `persist: false` removes that, and also the older rule
    that kept it open under TalkBack. [Source: https://docs.flutter.dev/release/breaking-changes/
    snackbar-with-action-behavior-update, opened 2026-12-23]
11. A detected error is named in text, with the correction when it is known (SC 3.3.1, 3.3.3); financial data can be
    undone, checked or confirmed (SC 3.3.4). [Source: https://www.w3.org/TR/WCAG22/, opened 2026-12-23]
12. A message says what happened and how to fix it. [Source:
    https://design-system.service.gov.uk/components/error-message/, opened 2026-12-23]
13. Avoid disabled buttons: poor contrast, and they confuse. If one is used, its reason is readable beside it.
    [Source: https://design-system.service.gov.uk/components/button/, opened 2026-12-23]
14. Touch targets are at least 48 by 48 dp. [Source:
    https://developer.android.com/guide/topics/ui/accessibility/apps, opened 2026-12-23]
15. The European Accessibility Act names consumer banking services. An offline notebook is likely outside its scope;
    EN 301 549 stays the yardstick. [Unverified: EUR-Lex did not open]
16. French dates: "1er décembre", not "1 décembre". [Unverified: the style guides did not open]

## Classic failures
- An example of a rate ("3,35") shown under a question asked the other way round (1 TND in EUR).
- Two rates of one pair and day, one for each direction, that contradict each other.
- "Yesterday, the day before": two relative dates side by side read as two days ago.
- A disclosure of network use that is shorter than what the code asks for.
- A total explained by "savings and debts" when something else is missing from it.
- A gain shown as a positive number and its total as a negative one, with no word for the sign.

## What counts as evidence
- A widget test that types what a person types, then prints the screen and the stored row. Both must agree.
- A picture at 320 by 568, text at 2.0, dark theme, looked at by a person. Contrast measured on its pixels.
- A mutation of the words or of the guard that a named test catches.

## Review lens
- Can a usual slip (direction, digit, wrong day) store a wrong amount, and does its correction repair everything?
- Does the form show the amount that is stored, or one it has just computed again?
- For each disabled button and "not known": what does the person read, and what can they do next?
- Is each sentence true for a pocket with one account, a blocked one, no network, a rate of yesterday?
- Does it still work at 200 %, in dark, by ear, in French, in English, with DT and with TND?
