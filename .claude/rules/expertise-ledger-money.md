---
paths:
  - "packages/engines/**"
  - "packages/store/lib/src/repositories/**"
  - "docs/spec/03-engines.md"
---

# Expertise: multi-currency ledger, exact money, exchange rates (EUR, TND)

Sources opened 2026-12-23 unless a rule says [Unverified].

## How an expert thinks here
- A booked amount is a fact. An estimate is an opinion that must follow its source until the fact replaces it.
- A rate is a pair, a direction, a day, a publisher and a kind. Lose one of the five and the figure means nothing.
- The day a table was printed and the day it is used for are two dates. Most rate bugs mix them.
- Two amounts give a rate. A rate never gives back a booked amount.
- Rounding happens once, at the end, in the exponent of the target. The dinar has three decimals, the euro two.
- Every derived figure must be computable again from the rows by hand. If a naive list disagrees, the list is right.
- Late data is normal: the service had no Tunisian table of 22 December at 16:00 UTC on the 23rd; the bank's own page did.

## Rules
1. Storage decimals come from ISO 4217 only: TND 3, EUR 2, JPY 0, CLF 4.
   [Source: https://www.six-group.com/dam/download/financial-information/data-center/iso-currrency/lists/list-one.xml]
2. Display decimals come from CLDR and may differ from ISO; never store with them.
   [Source: https://unicode.org/reports/tr35/tr35-numbers.html]
3. Never convert with a rounded inverse; divide by the rate that was published. EU law forbids inverse rates for the
   euro conversion rates and forbids rounding the rate itself. It binds the old national currencies only; it is the
   model for this app. [Source: https://lawplayer.com/eu/act/31997R1103, Art. 4, a copy of the EUR-Lex text]
4. That same law rounds an exact half up (Art. 5). This app rounds half to even (`ENG-002` rule 3): a choice, to be
   kept the same everywhere. [Source: same page, Art. 5]
5. The European Central Bank publishes against the euro only, about 16:00 CET, not on TARGET closing days, for
   information. A pair without the euro is a ratio of two of its rates.
   [Source: https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html]
6. The Tunisian central bank prints dinars for 1, 10, 100 or 1000 units (JPY 1000, DKK 100, MAD 10, DZD 10). Check the
   unit before the figure. [Source: https://www.bct.gov.tn/bct/siteprod/cours.jsp, table of 22/12/2026]
7. The bank prints two tables: interbank and manual (cash). A yardstick uses the interbank one and says so.
   [Source: same page; https://api.frankfurter.dev/v2/providers lists BCT.INTERBANK as the default, BCT.BUREAU not]
8. The rate service gives a bank's own digits only when the pair is asked in the direction the bank prints; the other
   direction is rounded to 5 figures (EUR>TND 3.3179, TND>EUR 0.3014).
   [Source: https://frankfurter.dev/methodology/ and https://api.frankfurter.dev/v2/rates, both asked]
9. A blended rate is the service's own calculation, not an official one, and may change up to a month later.
   [Source: https://frankfurter.dev/methodology/, "When a Blended Rate Can Change"]
10. A range answer leaves out the days without a table. The reader carries the last one forward and keeps its date.
    [Source: same page, "Weekends and Holidays"]
11. A yardstick is never younger than the operation it measures.
    [Source: docs/spec/03-engines.md, ENG-002 rule 4]
12. The cost of a card conversion is a percentage over the official rate, fees included. EU law asks payment services
    for that form, over the latest ECB rate. [Source: https://lawplayer.com/eu/act/32021R1230, Art. 4, a copy]
    This app shows the share without the fees and the total with them: the two must be labelled.
13. Sums stay whole numbers: SQLite `sum()` of integers is exact and fails on overflow; `total()` is a float.
    [Source: https://www.sqlite.org/lang_aggfunc.html]
14. A purchase is converted at the rate of its day until it is settled; the gap at settlement is a cost, not an error
    in the purchase. [Unverified: IAS 21 is not readable without an account]
15. Card networks convert on their processing day, not on the purchase day, and a refund gets its own rate: a refund
    abroad seldom gives back the exact amount. [Unverified: read in search results only, no network rulebook opened]

## Classic failures
- An estimate tied to a rate by its row number: the row is rewritten, the estimate is not.
- A Saturday row holding Friday's table, picked for Friday, then replaced by Monday's table.
- A typed rate that survives the official one, or a corrected typing error that corrects nothing.
- Two halves of a cross rate from two days. A cross rate shown under the name of a source that never gave it.
- 14,500 read as 14 500 in dinars. A missing rate read as 1. A cost of zero for a cost nobody knows.
- A transfer counted as spending; a fee counted twice or left behind when its transfer is deleted.
- Parts rescaled again and again until the shares drift, or parts that no longer add up.

## What counts as evidence
- A naive ledger, written apart, replayed with seeded random operations: same balance on every account and every day.
- A table of real rates by day, delivered late and out of order, and the figures checked after each delivery.
- The vectors of `ENG-001` to `ENG-003`, and a mutation of each rule that turns a named test red.

## Review lens
1. After each new table, does every open estimate equal original x rate of its day, computed by hand?
2. Can a stored rate change under an identifier someone holds? Who is told?
3. Is the yardstick's printed date on or before the day of the operation, today and after tomorrow's fetch?
4. Does the source shown name every bank the rate rests on, and nobody else?
5. Do balances, category sums, fees and conversions agree after edit, turn round, delete and undo?
6. What happens to a rate that is late by a day, by a week, by two months?
