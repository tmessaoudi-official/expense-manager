# 08 — Intelligence design: prior art, failure evidence, methods

> Research date: 2026-11-29. Purpose: attack four planned pillars (Foresight, Coach with proof, Ask & Decide,
> Worth-it) plus the rule "numbers by code, words by model" before they enter the implementation spec.
> Inputs read: 04-product §2.5/§2.11/§2.12/§3, 01-market §6, 07-cross-border §8 and its grading/neutrality rules,
> 06-roadmap §0.

## Grading key

- `[Verified: <url>]` = that page was opened in this session. Where the page was opened through the fetch tool's
  summariser, the claim is what the summary stated; quotes are short.
- `[Inferred: <basis>]` = rests on a search-result summary (page not opened), on a secondary source, or on reasoning
  from verified facts.
- `[Unverified: prior knowledge]` = recalled, not checked in this session.
- `[Speculative]` = design judgment, no checkable fact behind it.
- Pages that failed to open are listed in "What this file did not verify". They carry no `[Verified]`.
- **Neutrality**: this file describes what finance APPS do. It names no exchange or transfer provider as a
  recommendation and gives no tax, legal or investment advice. Section F states design perimeter rules to be
  confirmed by a qualified professional before launch; it is not legal advice.
- Pillar numbering follows the brief: 1 Foresight, 2 Coach with proof, 3 Ask & Decide, 4 Worth-it.

---

## 0. Findings that should change the design

1. **The cloud "query plan" path needs consent, a minimised schema, and a closed query DSL.** Apple 5.1.2(i) requires
   explicit permission before personal data is shared with third-party AI, and the user's question text is personal data.
   [Verified: https://developer.apple.com/app-store/review/guidelines/]
2. **On-device NL is not a portable fallback.** Apple's on-device model has a 4096-token window shared by input and output,
   and Apple Intelligence's language list on the page I opened has French but not Arabic. [Verified: https://developer.apple.com/tutorials/data/documentation/technotes/tn3193-managing-the-on-device-foundation-model-s-context-window.md ; https://support.apple.com/en-us/121115]
   The Dart wrapper for Android's Prompt API has no end-to-end inference yet. [Verified: https://pub.dev/packages/google_mlkit_genai_prompt]
3. **"Numbers by code, words by model" contradicts "data never leaves the phone" unless the sentence is composed locally.**
   A cloud model cannot phrase a sentence about figures it was never given. Resolve with templates first; an optional
   on-device model only rephrases; never send figures to the cloud for wording. [Speculative: design consequence of 1 and 2]
4. **Budget feedback does not reliably reduce spending, and pace information can accelerate it.** A 9,035-user randomised
   test found no spending change and a 1.3-1.4x overspend ratio. Success metrics for Foresight must be "avoided
   shortfall" and "fewer surprises", not "spends less". [Verified: https://finsights.guide/case-studies/GfCI1P8I/clarity-money-budgeting-experiment]
5. **Alert only on imminent, actionable events.** In 1M+ customer UK trials only just-in-time overdraft alerts clearly
   helped; low-balance and approaching-limit alerts were mixed or null. "Runs out on the 23rd" pace alerts are prior art
   (Empower "Pace") and have no positive evidence. [Verified: https://fca.org.uk/publications/occasional-papers/occasional-paper-no-40-time-act-field-experiment-overdraft-alerts ; Empower: Inferred, search summary]
6. **"Worth it" tagging is not novel**: at least five small apps (Mindspend, Worth, YSpent, WhySpend, JoySpend) plus Joy ship it. No
   independent evidence was found that rating purchases changes later spending. The only defensible edge is joining the rating
   to the ledger and recurrence engine. [Verified: YSpent and Mindspend pages; others Inferred]
7. **"Money bought back" is a verification problem, not a UI problem.** Existing trackers count savings from user-entered prices,
   unverified. Verifying from the ledger is feasible only for contract series that end; category "savings" is confounded by
   regression to the mean and one-off months. [Inferred: search summaries of Subtrax/Subix + reasoning in Pillar 2]
8. **Disclaimers do not take a suggestion out of "advice"**, and implicit suggestions count. This binds only for transactions
   in financial instruments, so the safe perimeter is: no suggestion ever names or ranks a financial, credit or insurance
   product or provider. [Verified: https://legal.pwc.de/content/services/regcore-client-alert/esma-expands-on-how-to-interpret-the-definition-of-investment-advice.pdf (secondary summary of ESMA 2023 briefing; primary not opened)]
9. **Forecast bands from small, lumpy personal data under-cover.** The one source found says conformal bands "under-cover most
   on the spikiest items". Ship empirical "typical range" bands only with enough history, labelled as ranges, never as probabilities.
   [Verified: https://arxiv.org/abs/2609.27867 (abstract only)]
10. **Package churn is real**: `flutter_gemma` is discontinued (moved to `flutter_edge_ai`); every bridge is third-party and young. Put
    all model access behind one internal interface. [Verified: pub.dev API, see C.2]

---

## 1. Pillar 1 — Foresight (45-day horizon, per-pocket safe-to-spend, pace alerts, bands)

| Claim we wanted to make | What the evidence says | Verdict | Grade |
|---|---|---|---|
| Forward cash view is a differentiator | Monarch has a "Cash Flow Projection" (Core) from recurring items and a Plus "Forecasting" that is a multi-year plan from a 12-month average. Bankin' shows a "solde prévisionnel" only for some banks (ING France, Crédit Mutuel named) and one comparator says month-end forecast sits in the paid tier | prior art | Monarch: [Inferred: Penny Hoarder snippet]; plan type [Verified: https://www.monarch.com/blog/forecasting]; Bankin': [Inferred: search summary of support.bankin.com; page returned HTTP 403 when opened] |
| Safe-to-spend / daily allowance is novel | Finzee "reste à vivre" (06 §0), Allowmint, SafeSpend, Safe To Spend, Weekly all ship a daily or period number; Buckwheat is an open-source daily-budget app. Simple's "Safe-to-Spend" is recalled only | prior art | 06 §0 [Verified: https://apps.apple.com/app/id6743862740 (fact-check, per 06)]; others [Inferred: App Store search summaries]; Simple [Unverified: prior knowledge; Wikipedia page does not mention it: https://en.wikipedia.org/wiki/Simple_(bank)] |
| A 45-day "horizon" with the low point marked | Not found as a headline screen in any app searched. Absence is search-based only | novel (weak) | [Unverified: absence not proven; search summaries] |
| Pace-based alerts ("runs out on the 23rd") beat 80%/100% | Empower's "Pace" feature alerts when a budget is being spent too fast; Monarch projects month-end from pace. No evidence they change outcomes; budget information can raise spending near period end | prior art, effect unknown | Empower/Monarch [Inferred: search summaries]; effect [Verified: https://finsights.guide/case-studies/GfCI1P8I/clarity-money-budgeting-experiment] |
| Budget feedback reduces spending | Clarity Money RCT: spend $675.97 vs $681.08 vs $673.25, p>0.4; engagement up. Ghosh & Huang report budget information can increase spending, especially late in the period | known to fail as a spending lever | [Verified: finsights URL above]; Ghosh & Huang [Inferred: search summary; page truncated when opened] |
| Net-worth framing can cut discretionary spend | One field test (3,138 users) found about 15% lower discretionary spend while shown, fading after removal | different mechanism; not our feature | [Verified: https://www.cambridge.org/core/journals/journal-of-financial-and-quantitative-analysis/article/personal-financial-information-presentation-and-consumer-spending/FB3B05430DC8FFCEC2707C4161E83086] |
| Confidence bands on a forecast | Monarch's long-term forecast "avoids statistical probabilities" and is aimed to be "directionally correct" with no ranges. No consumer app found shows bands on a short horizon | novel, unknown value | [Verified: https://www.monarch.com/blog/forecasting]; others [Unverified: absence] |
| Per-currency pocket safe-to-spend | No prior art found for EUR/TND pockets; Monarch/Copilot are US-centric | novel | [Speculative] |

### What would make Pillar 1 fail

- Wrong inputs, not wrong math: the horizon is only as good as the recurring series and income dates. A missed salary shifts the low point by weeks. [Speculative]
- Pace alerts fire on lumpy months (rent early, annual fees) and are ignored after two false alarms. FCA found low-balance alerts null or mixed. [Verified: FCA OP40 URL above]
- A calm number that is wrong destroys trust faster than no number: Bankin' says its own forecast is estimate-only, and PocketGuard reviewers cite a negative "In My Pocket" from miscalculation. [Inferred: bank-statement caveat and AJC review via search summaries]
- Spending-pace display accelerates spending at period end. [Inferred: Ghosh & Huang summary]
- Cold start: first 6-8 weeks have no variable-spend baseline (section B). The home screen must degrade to "committed outflows only".
- The Monarch/Core vs Plus split shows that forecasting is a paid-tier feature elsewhere; users may expect it free in a local app. [Inferred: 06 §0 plus Penny Hoarder snippet]
- Bands that are mis-calibrated look authoritative. Under-coverage on spiky series is documented (finding 9).

---

## 2. Pillar 2 — Coach with proof (typed suggestions, € impact, verification, self-tuning budgets, weekly cap)

| Claim we wanted to make | What the evidence says | Verdict | Grade |
|---|---|---|---|
| An AI money assistant that suggests and acts | Copilot's "Money Assistant" (daily briefing, suggestions, edits budgets/categories/recurrings on approval, "roast mode") rolling out on iPhone; Monarch has AI features with a disclaimer that answers can be wrong; Rocket Money's Rowan launched as a limited rollout | prior art | Copilot [Verified: https://9to5mac.com/2026/10/27/copilot-money-gets-even-better-with-new-ai-powered-money-assistant/ (sponsored post)]; Monarch disclaimer [Inferred: search summary; help page 403]; Rowan [Inferred: 06 §0] |
| Typed actions with a one-tap action | Copilot actions are in-chat edits; subscription tools offer cancel links. A typed, evidence-carrying action is a design, not a product | partly novel | [Speculative] |
| Estimated € impact on each suggestion | A US regulator action against an AI-cash-advance app (Cleo) alleged advertised benefits were almost never received; settlement $17M. Lesson: impact claims must match realised outcomes | known risk | [Inferred: FTC-related search summaries; FTC pages not opened] |
| Verified "money bought back" ledger | Subscription trackers (Subtrax "Money Kept", Subix, Subsfy, Subcut) show savings tallies that appear to be computed from user-entered prices, not bank records. No verified ledger found | novel (verification), prior art (tally) | [Inferred: App Store search summaries] |
| Self-tuning budgets from the user's own medians | Bankin' proposes a total budget from a 3-month average of spending and alerts visually on overrun | prior art | [Inferred: search summary of support.bankin.com] |
| Weekly cap on suggestions | No app found documenting a cap. Evidence on alert annoyance is mixed: FCA respondents did not find alerts annoying, and opt-outs still supported them | unknown | [Verified: FCA OP40 URL above]; absence [Unverified] |
| Gamified/"quiet" rewards sustain behaviour | Gamified savings (331 UK users) tentatively helped without being more enjoyable; a ~30,000-user aggregator field experiment found short-term engagement with no lasting financial improvement; removing rewards cut logins 20% in one bank | mixed | [Inferred: search summary of City and Mainz/UC Davis sources; not opened] |

### What would make Pillar 2 fail

- **Attribution.** A category falls after a high month: that is regression to the mean, not "bought back". Only these are verifiable from the ledger:
  (a) a recurring series that stops after a user action; (b) a price change on the same series (07 already has FX-neutral hike detection). Everything else must say
  "observed change", never "saved". [Speculative]
- **Sustainability.** A cancelled series can restart under a new merchant string. Verification needs a grace window and a restart check. [Speculative]
- **Double counting** across currencies and across pockets. [Speculative]
- **Estimate vs outcome gap** erodes trust; the ledger must show estimated and realised side by side, and realised wins. [Speculative]
- **Suggestion fatigue** from small-sample medians (section B): a self-tuned budget from 3 points moves wildly. Floor the sample before tuning.
- **Advice perimeter**: a suggestion naming a savings product, credit or insurer moves toward regulated activity (section F).
- **Evidence of effect is thin.** Nudge meta-analysis, after publication-bias correction, found no remaining evidence of effectiveness overall, with finance BF01 values of 41.23 and 30.95 (strong evidence against an average effect), while noting heterogeneity elsewhere. Plan for the coach to be worth it as organisation, not as behaviour change. [Verified: https://pmc.ncbi.nlm.nih.gov/articles/PMC9351501]
- The 04 §2.12 "money days bought back" metric is a framing, not evidence; the one positive framing study is net-worth-as-cash-flow, a different mechanism. [Verified: Cambridge JFQA URL above]

---

## 3. Pillar 3 — Ask & Decide ("Can I afford it?", NL over ledger via query plan)

| Claim we wanted to make | What the evidence says | Verdict | Grade |
|---|---|---|---|
| "Can I afford it?" is a feature gap | YNAB has a "can I afford it" page; several small apps (Can I Afford?, Can I Buy?, Budget Caddie, SafeToSpend) return approve/deny or a daily number. One reviewer called a yes/no tool too simple because it ignores larger goals | prior art (yes/no); consequences view is open | [Inferred: search summaries; ynab.com/can-i-afford-it not opened] |
| Showing consequences (safe-to-spend change, goal delay) | Not found in the apps searched; 04 §2.5 already has the what-if sandbox | partly novel | [Unverified: absence] |
| NL questions over the ledger | Copilot chat (spending, income, recurring); Monarch assistant; BudgetBakers Wallet exposes an MCP server to Claude/ChatGPT/Cursor; Copilot has a read-only MCP connector | prior art, mostly cloud-side | Copilot [Verified: 9to5mac URL above]; Wallet MCP and Copilot MCP [Inferred: search summaries; Wallet docs mention 20 tools vs 10 read-only on the integration page] |
| Cloud sees question + schema, never data | Standard "schema-only" design. Failure modes in section D | feasible, but see D | [Speculative] |
| It will answer correctly | Text-to-SQL accuracy on enterprise schemas: 21.3% on Spider 2.0 (best agent, o1-preview) vs 91.2% on Spider 1.0 and 73.0% on BIRD. dbt's small benchmark: raw 90.0% / 84.1% after modeling, 64.5% before; semantic layer 98.2% / 100% | accuracy depends on schema size; a closed DSL is better | [Verified: https://arxiv.org/abs/2411.07763 ; https://docs.getdbt.com/blog/semantic-layer-vs-text-to-sql-2026] |

### What would make Pillar 3 fail

- **Silent wrong answers.** The dbt benchmark states raw text-to-SQL can return "a plausible but wrong number", while a semantic layer reports it cannot answer. The ledger case is a small closed schema, so the gap should be smaller, but the failure shape is the same. [Verified: dbt URL above]
- **Consent and store review.** 5.1.2(i) requires disclosing third-party AI and explicit permission. A first-run consent screen is mandatory on iOS. [Verified: Apple guidelines URL above]
- **Currency semantics.** "How much did I spend in Tunisia last month?" needs rules on ENTITY_CURRENCY vs home-currency rendering and on estimated vs posted amounts. A DSL must expose these as explicit parameters or the model will pick silently. [Speculative]
- **"Can I afford it" is a forecast question** so it inherits Pillar 1's uncertainty. A single yes/no hides it; show the low point with the range. [Speculative]
- **Latency/cost**: a cloud call per question; offline use has no fallback except canned questions. [Speculative]
- **Arabic and mixed-language questions** (FR/AR/EN) must work for the cloud model and the DSL; on-device model coverage for Arabic is not established (section C). [Speculative]

---

## 4. Pillar 4 — Worth-it (7-day rating, value-aligned insights, cost per use, personal inflation)

| Claim we wanted to make | What the evidence says | Verdict | Grade |
|---|---|---|---|
| One-tap post-purchase "was it worth it?" | YSpent: "Was it worth it?" Yes/Kinda/No after each purchase, 24-hour follow-up, 48-hour wishlist, offline anonymous account, no ratings yet. Mindspend: worth it / okay / regret, manual entry, no categories. Worth, WhySpend, JoySpend and Joy (rate each bank transaction, advisor Elizabeth Dunn) also exist | prior art | YSpent, Mindspend [Verified: https://apps.apple.com/us/app/yspent/id6759136408 ; https://www.producthunt.com/products/mindspend]; others [Inferred: search summary] |
| It changes later spending | No independent evaluation found | unknown | [Unverified: absence of evidence from one search] |
| Value-aligned insights (own rating vs spend) | Research basis: experiential purchases make people happier than material (Van Boven & Gilovich), with nuance that material purchases can give more frequent momentary happiness; prosocial spending correlates with happiness | supports a hypothesis, not a spend-reduction effect | [Inferred: search summary of the papers; originals not opened] |
| Cost per use for subscriptions | "Subs.Killer" tracks usage count and cost per use; "Subscription Tracker - Value" computes cost per hour from weekly usage; no Screen Time integration found, so usage is self-entered | prior art | [Inferred: App Store search summary] |
| Personal inflation rate | INSEE's simulator builds a personalised price index from the user's spending shares across 13 consumption categories, local-only; Statistics Canada has an equivalent | prior art (public tool); on-ledger automatic version is open | [Inferred: INSEE search summary; page 2418131 not opened] |
| 7-day delay is the right timing | Competitors use 24 hours (YSpent) or immediate (Mindspend). No evidence for 7 days | unknown | [Verified: YSpent, Mindspend pages above] |

### What would make Pillar 4 fail

- **Ratings are a chore** and engagement decays in every condition. The Clarity Money test saw falling engagement in all arms. [Verified: finsights URL above]
- **Rationalisation bias**: the Scientific American/Qapital piece suggests people infer a purchase was good because it was expensive, so ratings may measure justification, not value. [Inferred: search summary]
- **Small samples**: personal inflation and category-level "worth" need many purchases per category; a few ratings will be noise. [Speculative]
- **Cost per use needs a usage signal the app does not have**; self-entry decays. [Speculative]
- **Notification burden**: one more prompt per purchase conflicts with a weekly cap in Pillar 2. Batch to one weekly review. [Speculative]
- **Personal inflation across two currencies** needs a defined basket mapping, and TND has no equivalent of INSEE's index to compare to (07 §5 says budgets per currency or converted). [Speculative]

---

## B. Methods that work on-device with small personal samples

**B.1 Recurring-series detection.**
- Actual Budget's "Find schedules" suggests schedules from transactions, relies on identical payee names, and matches within ±2 days and ±7.5% amount for "is approximately". The docs do not describe the detection algorithm. [Verified: https://actualbudget.org/docs/schedules]
- Patent literature describes gap-based rules: mean and standard deviation of date gaps between same-merchant transactions, with alignment and amount-comparison. [Inferred: search summary of USPTO documents]
- Proposed local design: group by normalised payee and currency; take date gaps; require at least 3 occurrences; accept the cadence when the median gap is within a known period (7, 14, 30, 90, 365 days) and the MAD of gaps is small; treat amount as fixed if the relative MAD is under a tolerance, else "variable". [Speculative]
- Guard: subscriptions repeat identical amounts, so the amount MAD is 0 and a z-score divides by zero. Use a relative-tolerance fallback for the amount check. [Speculative: follows from the formula]
- Payee string drift (merchant renames, FX suffixes) needs normalisation first; this is the dominant error source in recurring detection in practice. [Speculative]

**B.2 Anomaly detection.**
- Iglewicz-Hoaglin modified z-score: M = 0.6745 x (x - median) / MAD, flag |M| > 3.5. [Verified: https://www.itl.nist.gov/div898/handbook/eda/section3/eda35h.htm]
- With under about 6 same-merchant observations the median and MAD are unstable; use "unusual vs your history" wording only after a floor and prefer rules (duplicate charge within 48 h, amount differs from the series' last amount by more than X%). [Speculative]
- Per-currency, per-exponent thresholds (TND has 3 decimals, 07 §3.c) so rounding noise is not flagged.

**B.3 Variable-spend forecast with intervals.**
- Bootstrap intervals need only uncorrelated residuals with constant variance and are asymmetric by construction; intervals widen with horizon. [Verified: https://otexts.com/fpp3/prediction-intervals.html]
- Proposed design: model each category's daily or weekly spend as an empirical distribution from the user's trailing 3-6 months, resample (bootstrap) to simulate paths, report the 10th-90th percentile as a "typical range". Do not call it a confidence or probability. [Speculative]
- Many categories are intermittent (days with zero spend). Croston's method is positively biased; the Syntetos-Boylan Approximation corrects it and Teunter-Sani show SBA can over-correct when few periods are zero. Keep a weekly aggregate to reduce intermittency before reaching for Croston. [Inferred: search summary of Syntetos-Boylan/Teunter-Sani]
- Conformal bands on small, lumpy series under-cover; no minimum-sample rule found. [Verified: https://arxiv.org/abs/2609.27867 (abstract); numbers not in the abstract]

**B.4 Burn-rate projection ("runs out on the 23rd").**
- Linear pace (spent so far / elapsed days x days in month) is wrong for months with an early rent and a late salary. Use the category's historical cumulative-within-month profile where at least 3 months exist, linear otherwise, and say which. [Speculative]
- Fire only when the projected crossing is within the next N days and the user can act (see finding 5). [Verified evidence basis: FCA OP40 URL above]

**B.5 Cold start and minimum samples.** No authoritative minimum for personal finance was found. FPP3 warns that a reliable forecast is not possible from a small training set and gives no figure. [Verified: otexts URL above]
- Proposed floors, to be tuned on the owner's own data: recurring detection 3 occurrences; variable-spend baseline 8 weeks or 3 months; anomaly per merchant 6 occurrences; self-tuned budget 3 complete months. Below the floor show "learning" and use manual values. [Speculative]
- Borrowing strength across categories (empirical-Bayes shrinkage) is a documented cold-start idea for intermittent series. [Inferred: arXiv 2511.12749 search summary]

**B.6 Open-source references not opened.** Firefly III recurring transactions and Cashew were not read this session; their approach to recurrence is unverified here. [Unverified: not opened]

---

## C. On-device AI in late 2026 for Flutter on Android and iOS

**C.1 Platform capabilities.**

| Item | What it says | Grade |
|---|---|---|
| ML Kit GenAI Prompt API | Direct access to Gemini Nano via `GenerativeModel`; text or text+image; typed structured output; "offered in beta, not subject to any SLA or deprecation policy". Page gives no token limits, languages, or device list | [Verified: https://developers.google.com/ml-kit/genai/prompt/android] |
| Devices | "Direct model access and agentic workflows" run on Gemini Nano 2, 3 and 4 devices "including many Pixel, Galaxy, OPPO, vivo, and Xiaomi models"; image description, summarisation, proofreading, rewriting have a shorter list; availability varies by RAM, OS version and AICore update | [Verified: https://developers.google.com/ml-kit/genai] |
| Foreground only | "GenAI API inference is permitted only when the app is the top foreground application"; background use, including from a foreground service, returns `BACKGROUND_USE_BLOCKED`; per-app inference quota returns `BUSY`; a longer-duration battery quota exists; no numeric limits | [Verified: https://developers.google.com/ml-kit/genai] |
| Hybrid fallback | Gemini Nano has token limits and device constraints; Firebase AI Logic Hybrid can fall back to cloud models | [Verified: https://developer.android.com/ai/gemini-nano] |
| iOS | ML Kit GenAI page is Android only | [Verified: https://developers.google.com/ml-kit/genai] |
| Apple Foundation Models | Needs Apple Intelligence devices (iPhone 15 Pro/15 Pro Max, iPhone 16 or later, iPhone Air listed); "4096 tokens per language model session", input and output both count; overflow throws `exceededContextWindowSize`; the framework now also offers Private Cloud Compute for larger context | [Verified: https://support.apple.com/en-us/121115 ; tn3193 URL in section 0 ; https://developer.apple.com/documentation/foundationmodels.md] |
| Apple languages | Page lists French among supported languages; Arabic not in the list as extracted; `supportsLocale()` exists and guardrails apply only to supported locales | [Verified: https://support.apple.com/en-us/121115 ; https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models.md] |
| Apple guided generation and tools | `@Generable` structured output and `Tool` calling; Apple advises 3-5 tools max | [Verified: tn3193 URL] |
| ML Kit speech recognition | Alpha. "Basic" mode needs API 31+; "Advanced" needs Pixel 10/11 or Gemini Nano on listed chipsets; fr-FR supported, ar-SA marked beta (Advanced only); not supported on unlocked-bootloader devices | [Verified: https://developers.google.com/ml-kit/genai/speech-recognition/android] |

**C.2 Flutter packages** (queried `https://pub.dev/api/packages/<name>` this session).

| Package | Latest | Published | Discontinued | Notes | Grade |
|---|---|---|---|---|---|
| `flutter_gemma` | 1.11.4 | 2026-10-05 | **true** | "Moved to flutter_edge_ai" | [Verified: https://pub.dev/api/packages/flutter_gemma] |
| `flutter_edge_ai` | 2.8.0 | 2026-11-28 | no | Android, iOS, Web, desktop; engines LiteRT-LM, MediaPipe (maintenance-only), ONNX, llama.cpp; Android `minSdk 30`, `arm64-v8a` only for LiteRT; iOS GPU only with `.litertlm`; no model size or RAM figures on the page; structured JSON output cannot be combined with tools or thinking | [Verified: https://pub.dev/api/packages/flutter_edge_ai ; https://pub.dev/packages/flutter_edge_ai] |
| `google_mlkit_genai_prompt` | 0.4.2 | 2026-11-10 | no | Android only, alpha; `runInference()` and streaming return not-implemented in this version; not maintained by Google | [Verified: https://pub.dev/api/packages/google_mlkit_genai_prompt ; https://pub.dev/packages/google_mlkit_genai_prompt] |
| `flutter_local_ai` | 0.4.0 | 2026-11-09 | no | Apple FM on iOS/macOS 26+; Android via ML Kit GenAI; **Android has no structured output or tool calls** | [Verified: https://pub.dev/api/packages/flutter_local_ai ; https://pub.dev/packages/flutter_local_ai] |
| `apple_foundation_models` | 0.5.2 | 2026-11-07 | no | iOS/macOS 26; structured output, streaming, tools; page says ~3B model, 4096 context, weak at arithmetic and factual recall | [Verified: https://pub.dev/api/packages/apple_foundation_models ; https://pub.dev/packages/apple_foundation_models] |
| `foundation_models_framework` | 0.2.1 | 2025-11-24 | no | stale (over a year) | [Verified: pub.dev API] |
| `flutter_foundation_models` | 0.3.0 | 2026-02-06 | no | not updated for 9 months | [Verified: pub.dev API] |
| `firebase_ai` | 5.2.0 | 2026-11-16 | no | Firebase AI Logic SDK (cloud/hybrid) | [Verified: pub.dev API] |
| `llama_cpp_dart` | 0.2.2 | 2026-01-02 | no | llama.cpp bindings | [Verified: pub.dev API] |
| `fllama` / `llama_sdk` / `aub_ai` / `whisper_flutter_new` / `mediapipe_genai` / `onnxruntime` | 0.0.1 (2024-11) / 0.0.5 (2025-05) / 1.0.3 (2023-12) / 1.0.1 (2024-06) / 0.0.1 (2024-05) / 1.4.1 (2024-03) | all stale | no | treat as abandoned | [Verified: pub.dev API] |
| `google_generative_ai` | 0.4.7 | 2025-04-17 | no | stale; Google's own cloud SDK direction is `firebase_ai` | [Verified: pub.dev API; direction Inferred] |
| `speech_to_text` | 7.5.0 | 2026-09-14 | no | page does not say recognition is on-device; INTERNET permission note says it "may use remote services"; Apple's service described as network-based; ~1-minute cap on iOS, short pause timeout on Android; "not intended for continuous" use | [Verified: pub.dev API ; https://pub.dev/packages/speech_to_text] |
| `sherpa_onnx` | 2.0.3 | 2026-11-22 | no | on-device speech recognition (Kaldi family) | [Verified: pub.dev API] |
| `cactus` | 1.3.0 | 2025-12-19 | no | "Build AI apps with Cactus" | [Verified: pub.dev API] |

`mlkit_genai_prompt` and `flutter_mediapipe_genai` are not pub.dev package names (the API returned a non-JSON body). [Verified: curl against pub.dev API]

**C.3 Practical limits.**
- Coverage is the binding constraint: Apple Intelligence hardware on iOS, AICore-compatible hardware on Android, with model availability varying by RAM and OS. Never gate a pillar on it. [Verified: sources in C.1]
- Foreground-only inference on Android rules out background "weekly coach" generation by Gemini Nano; run it when the app is open or do not use a model for the digest. [Verified: ML Kit overview URL]
- On-device model quality on arithmetic and recall is low (Apple wrapper page). That supports "numbers by code" as a necessity, not a style. [Verified: apple_foundation_models page]
- Bundled small models (llama.cpp, LiteRT-LM) add a multi-hundred-MB to GB download and RAM pressure; the flutter_edge_ai page gives no sizes, so figures are unverified. [Unverified: sizes not in the opened page]
- Dart-side wrappers are community-maintained with `0.x` versions; the Prompt wrapper does not run inference yet. [Verified: pub.dev pages]
- Speech: prefer a package whose offline mode is documented; `speech_to_text` itself does not promise on-device. Apple advises against sending sensitive speech such as financial data. [Verified: https://pub.dev/packages/speech_to_text]

**C.4 Design consequence.** One `LocalLanguageModel` interface with capabilities (`structuredOutput`, `languages`, `contextTokens`), implemented by none, Apple FM, Gemini Nano, or a bundled model. Templates and the DSL parser must work with capability = none. [Speculative]

---

## D. Text-to-query with the model seeing schema but not data

**D.1 Known designs.**
- Text-to-SQL on a raw schema; semantic layer / metric DSL on top. dbt's benchmark (vendor-authored, 11 questions, one dataset) had the semantic layer fail loudly when out of scope, with raw SQL failing silently. [Verified: https://docs.getdbt.com/blog/semantic-layer-vs-text-to-sql-2026]
- Enterprise-schema text-to-SQL accuracy is far lower than on academic sets. [Verified: https://arxiv.org/abs/2411.07763]
- OWASP: output should be validated by deterministic code; least privilege; human approval for high-risk actions; it is "unclear if there are fool-proof methods of prevention". [Verified: https://genai.owasp.org/llmrisk/llm01-prompt-injection/]

**D.2 Failure modes specific to this app.**

| Failure | Mechanism | Grade |
|---|---|---|
| Confident wrong query | Model picks wrong column/period/currency; user sees a number with no sign it is wrong | [Verified: dbt URL above] |
| Prompt injection via data | In the stated design the model never sees rows, so merchant names and notes cannot reach it on the query path. They can reach it if any later step feeds results back for wording | [Inferred: from the design; Speculative on future steps] |
| Prompt injection via the question | A shared price/text/URL ("share a price") can carry instructions; this is the share-sheet input of Pillar 3 | [Speculative] |
| Schema leakage | User-defined category names, account names, goal names and pocket labels are in the schema the cloud sees; these can be personal ("Mum's treatment fund") | [Speculative] |
| Prompt-to-SQL attacks | P2SQL study: LangChain apps "highly susceptible", 7 LLMs tested; the paper proposes four defences (not described on the abstract page) | [Verified: https://arxiv.org/abs/2308.01990 (abstract only)] |
| "Lethal trifecta" | Private data + untrusted content + exfiltration channel. The app has the first, the share-sheet and imported text are the second; the third is the cloud call itself | [Verified: https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/] |
| Resource abuse | Plan with unbounded date range or group-by returns huge results; only a UI cost for local data, but battery on weak phones | [Speculative] |

**D.3 Mitigations that follow.**
1. **Closed DSL, not SQL.** The model returns JSON conforming to a fixed schema: metric (sum, count, median, share), filters (category id, account id, period, currency, tag), group-by, compare-to. The device validates and executes it with parameterised queries; no free text reaches the database. [Speculative; supported by D.1]
2. **Schema minimisation.** Send fixed vocabulary only: metric and field names, enumerations. Category and account names are replaced by opaque ids in the prompt and resolved on the device; if the model needs to map "groceries" to an id, do it locally with a synonym table first. [Speculative]
3. **Echo the interpreted query** in plain words and editable chips before showing the number ("Sum of Groceries, last month, EUR pocket"). Show "I could not answer that" for out-of-scope. [Speculative; mirrors dbt's loud-failure finding]
4. **Never return model text derived from data.** The sentence is a template filled by code. [Speculative; ties to finding 3]
5. **Treat the share-sheet payload as untrusted**: extract only a number and currency by deterministic parsing and drop the rest before any model call. [Speculative]
6. **Offline fallback**: canned questions with no model. [Speculative]
7. **Test corpus**: adversarial merchant names and notes in the ledger plus injection-bearing questions, run in CI against the DSL validator. [Speculative]
8. **Apple 5.1.2(i)**: explicit permission screen naming the third-party AI. [Verified: Apple guidelines URL above]

---

## E. Behavioural evidence

| Topic | Evidence | Grade |
|---|---|---|
| Budgeting feedback and spend | Clarity Money (Android, opt-in tile, 13 weeks): no spending effect, engagement up, overspend 1.3-1.4x intended, engagement fell in every arm; caveats: opt-in sample, single app (since discontinued) | [Verified: https://finsights.guide/case-studies/GfCI1P8I/clarity-money-budgeting-experiment] |
| Budget information backfiring | Ghosh & Huang: budget information can raise spending near period end; uncertainty about the remaining budget attenuated it; splitting a big budget increased total spend | [Inferred: search summary; behavioraleconomics.com page opened but truncated] |
| Alerts | FCA OP40, >1M customers, Nov 2017-Apr 2018: arranged-overdraft just-in-time alert saved about £0.28-0.45 per month per average customer; low-balance and approaching-limit alerts mixed or null; respondents did not find alerts annoying | [Verified: https://fca.org.uk/publications/occasional-papers/occasional-paper-no-40-time-act-field-experiment-overdraft-alerts] |
| Text alerts at scale | Automatic enrolment in text alerts reduced overdraft and unpaid-item charges by 4-19% (Grubb et al., J. Finance 2024) | [Inferred: search summary] |
| Notification fatigue | No direct measurement found in finance; the FCA survey is the only related evidence, and it is self-report | [Inferred: search summary; gap] |
| Nudges in general | After a publication-bias correction, the original meta-analysis shows no remaining evidence of nudge effectiveness overall, with strong evidence against effects for "information" interventions (BF01 33.84 and 10.57) and finance (41.23 and 30.95); Mertens et al. reply that adjusted effects could be d = 0.08 to 0.31 | [Verified: https://pmc.ncbi.nlm.nih.gov/articles/PMC9351501 (Maier et al.); Mertens reply Inferred: search summary] |
| Gamification | UK 331-person test: tentative saving benefit, not more enjoyable; ~30,000-user aggregator field experiment: short-term engagement, no sustained savings change; a bank's reward module off for 50 days: logins -20%, on-time loan repayments -31% | [Inferred: search summaries; sources not opened] |
| Post-purchase reflection | No independent evaluation of any rating app found; app makers claim effects (Mindspend's maker says about a third of his own spending was regretted) | [Verified: Mindspend page above ; independent evidence: Unverified, absence] |
| Value-aligned spending | Experiential vs material purchases and prosocial spending associated with happiness; nuance that material purchases give more frequent momentary happiness | [Inferred: search summary of Van Boven & Gilovich, Dunn et al.] |
| Wording as a lever | Net-worth-as-monthly-cash-flow index with a spend comparison cut discretionary spend by about 15% while displayed, returning to baseline after removal; essentials unchanged | [Verified: Cambridge JFQA URL above] |

**Reading for design.** Information alone is the weakest category; just-in-time, concrete, action-linked prompts are the only ones with
a measured benefit; effects fade when the display is removed; all measured effects are small. Treat every intelligence feature as
organisation and risk-avoidance first, with behaviour change as an unproven upside. [Speculative: synthesis of the rows above]

---

## F. Advice boundary (EU/France and stores)

**F.1 MiFID II / investment advice.**
- Core test: advice = a personal recommendation to a client about transactions in financial instruments. ESMA's July 2023 supervisory briefing distinguishes a recommendation (an "implicit or explicit suggestion") from information ("statements of fact or figures... without making any comment, value judgement, or suggestion"). [Verified: https://legal.pwc.de/content/services/regcore-client-alert/esma-expands-on-how-to-interpret-the-definition-of-investment-advice.pdf (PwC summary; ESMA primary not opened)]
- All five tests must be met; investor perception matters ("a reasonable observer"); disclaimers saying "no advice given" do not change classification; websites, apps and social media can give personal recommendations; interactive client-facing automated systems can be advisory activity. [Verified: PwC URL above]
- France: conseil en investissement is defined at art. D. 321-1, 5° CMF and a recommendation is personalised if addressed to a person as an investor and presented as suitable or based on that person's circumstances; a recommendation issued exclusively through distribution channels or to the public is not personalised (art. 314-43 RG AMF). [Inferred: search summary of AMF/CMF sources; Légifrance page failed, AMF PDF unreadable]
- Consequence: a suggestion about household spending (cancel a gym, trim restaurants) is not a transaction in a financial instrument. A suggestion to move money into a named savings, investment or crypto product could be. [Speculative: reasoning from the definition; confirm with counsel]

**F.2 Credit and insurance.**
- Directive (EU) 2023/2225 applies from 20 November 2026 (transposition by 20 November 2025). Its definitions of credit intermediary and advisory services were not opened. [Inferred: search summary; EUR-Lex page returned empty/202]
- Insurance distribution "advice" (IDD) is a personalised recommendation. Not opened. [Unverified: prior knowledge]
- Consequence: no suggestion that names, ranks, or links to a lender, insurer, or broker, and no "you could refinance" prompt. The "affordability" feature must stay a calculation on the user's own data, not a credit eligibility opinion. [Speculative]
- French intermediary status (IOBSP/ORIAS registration) is recalled, not checked. [Unverified: prior knowledge]

**F.3 Store rules.**
- Apple 5.1.1(ix): apps in "highly regulated fields (such as banking and financial services...)" should be submitted by a legal entity, not an individual developer; 3.2.1(viii): apps "used for financial trading, investing, or money management should be submitted by the financial institution performing such services and must have necessary licensing and permissions in the locations where you make them available". Loan rules are in 3.2.2(ix). [Verified: https://developer.apple.com/app-store/review/guidelines/]
- 06 §0 already records that Apple's own FinanceKit page calls budgeting a "financial management tool", raising risk for an individual account. A suggestion engine pushes the app further toward "money management". [Verified: 06 §0 row, citing https://developer.apple.com/financekit]
- Apple 5.1.2(i): explicit permission and disclosure for sharing personal data with third parties "including with third-party AI". [Verified: Apple guidelines URL above]
- Google Play: every app must complete the Financial features declaration; categories include "Financial advice", "Stock trading and portfolio management", "Credit monitoring and reporting" and "Insurance", plus "My app doesn't provide any financial features". The page does not define "Financial advice" and does not list budgeting. [Verified: https://support.google.com/googleplay/android-developer/answer/13849271]
- Consequence: the suggestion engine belongs in "information and organisation" wording. Whether a spending-suggestion engine requires ticking "Financial advice" is not answerable from the page; ask Play Console support or pick the conservative declaration before the first review. [Speculative]

**F.4 Rules for the engine (design perimeter; to be confirmed by a qualified professional).** [Speculative]
1. Suggestions concern the user's own spending, contracts and cash timing only.
2. A typed action may never contain a product, provider, or instrument identifier.
3. Wording states facts and the user's own numbers, not "you should".
4. Language and assets avoid "suitable for you" / "recommended for your situation" on financial products.
5. A kill-switch per suggestion type and a per-region allowlist.
6. A neutral reference-note surface for external facts (07's "check before relying on it" convention), not recommendations.
7. The disclaimer is not a control; ESMA says it does not change classification (F.1).

---

## What this file did not verify

- Monarch help pages ("AI in Monarch", feature pages) returned HTTP 403; Monarch AI claims are search-snippet based.
- Légifrance (CMF D.321-1, RG AMF 314-43) returned 404; the AMF PDF was unreadable (compressed streams). EUR-Lex (Delegated Regulation 2017/565, Directive 2016/97, Directive 2023/2225) returned empty/202 bodies. The ESMA Q&A page opened was a rejected question with no answer. Primary MiFID/IDD/CCD2 text was **not** read; only a PwC summary of ESMA's briefing was.
- PNAS letters returned 403 (the PMC copy of Maier et al. was read). Cambridge JFQA abstract only; its last ~90k characters not read.
- Ghosh & Huang page: opened but truncated; the findings rest on a search summary.
- Bankin' support page: fetch returned HTTP 403; content rests on search summaries.
- Docs.lunchmoney.app failed to resolve; Lunch Money, Origin, Plum, Snoop, Emma, Linxo, Revolut/Monzo insights were not opened. Their "no short-horizon bands/low-point" status is an absence from search results.
- Firefly III and Cashew source/docs were not read; the Actual Budget detection algorithm itself (source code) was not read, only its docs.
- Apple Intelligence regional/EU availability beyond the language list; Gemini Nano language coverage (including Arabic); device counts; real RAM and app-size figures for bundled models; Prompt API token limits.
- Whether Play's "Financial advice" category applies to a spending-suggestion engine.
- No code was run: no accuracy or latency of any method here was measured on real ledger data.
- Pub.dev data reflects the API on 2026-11-29; versions move.

## Sources

### Opened in this session
- https://pub.dev/api/packages/<name> (flutter_gemma, flutter_edge_ai, google_mlkit_genai_prompt, flutter_local_ai, apple_foundation_models, foundation_models_framework, flutter_foundation_models, firebase_ai, llama_cpp_dart, fllama, llama_sdk, aub_ai, speech_to_text, sherpa_onnx, whisper_flutter_new, google_generative_ai, mediapipe_genai, onnxruntime, cactus, google_mlkit_genai_summarization)
- https://pub.dev/packages/flutter_edge_ai ; /google_mlkit_genai_prompt ; /apple_foundation_models ; /flutter_local_ai ; /speech_to_text
- https://developers.google.com/ml-kit/genai ; /ml-kit/genai/prompt/android ; /ml-kit/genai/speech-recognition/android
- https://developer.android.com/ai/gemini-nano
- https://developer.apple.com/documentation/foundationmodels.md ; the TN3193 `.md` page ; the "supporting-languages-and-locales" `.md` page
- https://support.apple.com/en-us/121115
- https://developer.apple.com/app-store/review/guidelines/ (first 100,000 of 114,384 characters)
- https://support.google.com/googleplay/android-developer/answer/13849271
- https://9to5mac.com/2026/10/27/copilot-money-gets-even-better-with-new-ai-powered-money-assistant/
- https://www.monarch.com/blog/forecasting
- https://www.ynab.com/features
- https://actualbudget.org/docs/schedules
- https://en.wikipedia.org/wiki/Simple_(bank)
- https://apps.apple.com/us/app/yspent/id6759136408 ; https://www.producthunt.com/products/mindspend
- https://finsights.guide/case-studies/GfCI1P8I/clarity-money-budgeting-experiment
- https://www.cambridge.org/core/journals/journal-of-financial-and-quantitative-analysis/article/personal-financial-information-presentation-and-consumer-spending/FB3B05430DC8FFCEC2707C4161E83086
- https://fca.org.uk/publications/occasional-papers/occasional-paper-no-40-time-act-field-experiment-overdraft-alerts
- https://pmc.ncbi.nlm.nih.gov/articles/PMC9351501
- https://arxiv.org/abs/2308.01990 ; https://arxiv.org/abs/2411.07763 ; https://arxiv.org/abs/2609.27867
- https://otexts.com/fpp3/prediction-intervals.html ; https://www.itl.nist.gov/div898/handbook/eda/section3/eda35h.htm
- https://genai.owasp.org/llmrisk/llm01-prompt-injection/ ; https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/
- https://docs.getdbt.com/blog/semantic-layer-vs-text-to-sql-2026
- https://legal.pwc.de/content/services/regcore-client-alert/esma-expands-on-how-to-interpret-the-definition-of-investment-advice.pdf (read via local text extraction)
- https://www.esma.europa.eu/node/228758 (rejected question, no answer)
- Repo files: docs/research/04-product.md, 01-market.md, 06-roadmap.md, 07-cross-border.md

### Search summaries only
- Monarch AI/forecast reviews (thepennyhoarder.com, checkthat.ai, fool.com); Monarch help center AI page (403 on open)
- Copilot Intelligence / Money Assistant feature board; Copilot MCP
- Simple shutdown (TechCrunch, NerdWallet and others); PocketGuard reviews (AJC, Ramsey, Penny Hoarder); Cleo/FTC (sheppard.com, jdsupra.com, FTC complaint PDF); Rocket Money/Rowan reviews (Trustpilot, BBB, 19pine.ai)
- Safe To Spend, SafeSpend, Allowmint, Weekly, Buckwheat (F-Droid, AlternativeTo) store/listing pages
- Bankin' support pages (opérations à venir, budget); Emma, Plum, Snoop (Trustpilot, Which?, nimblefins)
- BudgetBakers Wallet MCP (budgetbakers.com, mcp.wallet.budgetbakers.com/docs); Can I Afford? / Can I Buy? / Budget Caddie / YNAB "can I afford it"
- Worth, WhySpend, JoySpend, Joy, Qapital/Scientific American piece; subscription cost-per-use apps (Subs.Killer, Subscription Tracker - Value, Subtrax, Subix, Subsfy, Subcut)
- INSEE personalised price index simulator (insee.fr 2418131); Statistics Canada personal inflation calculator
- Patent literature on recurring detection (USPTO); SISSA thesis; Croston/SBA literature (Syntetos-Boylan, Teunter-Sani); arXiv 2511.12749; PLOS ONE cold-start paper
- Grubb et al. (J. Finance 2024) text-alert study; FCA OP10; Ghosh & Huang; gamification studies (City, Mainz, UC Davis); Van Boven & Gilovich; Dunn et al.
- Maier et al. rejoinder and Mertens reply (PNAS); dbt-related summaries (Atlan, HackerNoon, Omni)
- AMF/CMF sources on conseil en investissement and RG AMF 314-43; CCD2 (regulationtomorrow.com, PwC Germany, others); FCA PERG; ESMA suitability guidance
