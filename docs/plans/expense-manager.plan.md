# expense-manager Plan

## Decisions Log
- [2026-11-01 22:25] AGREED: Scope: Large research-only deliverable, no app code in this pass.
- [2026-11-01 22:25] AGREED: Audience: personal daily driver first, architected to become a commercial product later.
- [2026-11-01 22:25] AGREED: Bank sync: research both manual/smart capture and PSD2 aggregators; decide later.
- [2026-11-01 22:25] AGREED: Deliverable: rich HTML artifact (docs/report.html, published privately) plus a standalone repo with GPG-signed commits (personal key 0C537690706EB7F5).
- [2026-11-01 22:25] AGREED: Remote: PUBLIC GitHub repo tmessaoudi-official/expense-manager so GitHub Actions CI stays free.
- [2026-11-01 22:25] AGREED: Certification tier: advisor() only for this task's gates.
- [2026-11-01 22:51] AGREED (ratified 2026-11-29 15:20): Sync and household features placed in v2 (roadmap) rather than v1 (product research) because they are the largest cost and depend on the sync decision D3. Alternatives: v1 as in 04-product.md.
- [2026-11-01 23:10] AGREED: Primary use is France + Tunisia (EUR and TND), possibly more countries/currencies later; multi-currency is core, not optional. Extend research and report with a France-Tunisia cross-border section.
- [2026-11-29 15:20] AGREED: Spec depth: Foundations + daily-driver MVP build-ready (requirement IDs, acceptance criteria, schema, screens); v1 at feature level; v2+ as outline. Sync and household stay in v2 - this ratifies the 2026-11-01 22:51 ASSUMED entry.
- [2026-11-29 15:20] AGREED: Platform: Flutter, Android first; iPhone must be supported too (iOS is a committed target, not optional - parity in v1, every MVP requirement states its iOS behaviour).
- [2026-11-29 15:20] AGREED: AI posture: local-first; every number computed on device; cloud model is opt-in and only writes wording or query plans from a redacted fact sheet or the question.
- [2026-11-29 15:20] AGREED: Intelligence in the first build: all four pillars - Foresight, Coach with proof, Ask & Decide, Worth-it (user chose all four over the recommended two).
- [2026-11-29 15:25] AGREED: Cloud-dependent intelligence (free-form questions, AI-written wording) waits for v1; the MVP ships the on-device half of all four pillars. Approved with the Pass 2 plan.
- [2026-11-29 15:25] AGREED: Working method for Pass 2: small product defaults (thresholds, tab order, wording) are picked by Claude and listed in 07-delivery under 'Defaults to ratify'; scope-changing choices stop for a ruling. Research agent runs on sonnet; 3C tier advisor only.
- [2026-11-29 15:44] AGREED: MVP scope: two steps, both build-ready in the spec. Step 1 (MVP-1) = daily-driver base + iPhone + Foresight + Coach core (framework, proof ledger, first detectors) + 'Can I afford it?' + Worth-it core; estimate 412/710/1217 h. Step 2 (MVP-2), built after about a month of real data = recurring auto-detection, budget proposals, month in review, goals, fixed question patterns, value insights, personal inflation; estimate 94/170/285 h. Hours are Speculative.
- [2026-11-29 16:03] AGREED (ratified ASSUMED, 2026-12-22): Spec chapters written so far: docs/spec README, 00-product, 01-requirements, 02-data-model, 03-engines, 04-intelligence (191 items, 38 tables). Author picks are the DCN items marked Default in 00-product (DCN-006, 010-014, 016, 018-020) — because each follows a recorded ruling or the research; alternatives are listed in each item. OPEN for the user: DCN-015 (step 1 rebuilt bottom-up is 465/792/1351 h against the ruled 412/710/1217) and DCN-017 (licence). STILL TO WRITE: 05-ux, 06-architecture, 07-delivery (WPK, VER-001..009, phase budget table), README phase table (MVP-1/MVP-2), checker self-test with one mutation per rule, repoint of root README and research banners, 6C. Checker is red until 05-07 exist.
- [2026-11-29 20:49] AGREED: Intelligence must cost nothing to run: the four pillars stay as specified (on-device, no fees); every item that needs a paid cloud model (COA-007, ASK-003, QRY-009) is removed from the planned phases. Receipts, category suggestion and money-manager import join step 1 (MVP-1).
- [2026-11-29 20:49] AGREED: Import from an existing money manager: a generic column mapper plus a ready-made preset for Money Manager (Realbyte), the app the user uses today.
- [2026-11-29 20:49] AGREED: Receipt reading depth: total + optional lines - shop, date, total, currency, VAT and timbre fiscal give one expense with a suggested category; recognised lines are listed and can be moved to another category by hand.
- [2026-11-29 20:49] AGREED: Certification tier for this run (3C and 6C): advisor only.
- [2026-11-29 21:00] AGREED: Receipt reader: private readers only - Tesseract on Android; on iPhone Tesseract or Apple's built-in reader, whichever a 20-receipt test favours. Google ML Kit is excluded because it sends usage metrics and identifiers to Google with no off switch (ML Kit terms, opened 2026-11-29).
- [2026-11-29 21:00] AGREED: Go for Pass 2b. Foundations + step 1 accepted at about 562/958/1641 hours (Speculative), superseding the 710 of 15:44 and closing DCN-015; built in three milestones: A capture and import core (ledger, quick add, Money Manager import, receipts, categories, export, backup), B budgets, bills and foresight, C coach, ask and worth-it.
- [2026-11-29 21:00] AGREED: Money Manager (Realbyte) preset is provisional: written as seeded data matched by header name, and checked later against the owner's real export and .mmbak backup as a verification task. No sample file is committed (public repository).
- [2026-11-29 21:00] AGREED (ratified ASSUMED, 2026-12-22): Receipt photo is kept by default as a compressed copy attached to the expense, with a setting to switch it off - because the review screen and later proof need it and the Attachment table already exists; listed under Defaults to ratify. Alternatives: discard after reading; ask each time.
- [2026-11-29 21:00] AGREED (ratified ASSUMED, 2026-12-22): Paid-cloud items COA-007, ASK-003, QRY-009 move to phase Later and may return only through a model that runs on the phone at no cost - because the ruling is 'free', not 'no model'. Alternatives: delete the items outright.
- [2026-11-30 12:29] AGREED: Commit the WIP spec (00 to 05, checker, research 08) to master and push it so a cloud session can resume (0cf9c8d); one labelled WIP commit, not a wip/ branch.
- [2026-11-30 12:29] AGREED: Add a project CLAUDE.md (resume pointer, project rules, cloud-session paragraph per the kit's machine-notes Git section) via /cloud-ready --apply for CR1/CR7 (ad742cb).
- [2026-11-30 12:35] AGREED: Cloud sessions commit and push their own claude/... branch after each verified step without being asked (work unpushed at session end never lands); on the PC, commits stay on request.
- [2026-11-30 12:42] AGREED: Project push batch is 1 (.claude/push-batch, 72a087b): the repo has no CI, so the push-batch guard lets every push through, on the PC and in the cloud; revisit if CI is added.
- [2026-12-21 23:08] ASSUMED (review): Certification of this cloud run follows the recorded Pass 2b ruling (advisor only); a review workflow is used to find defects, not to certify - because the ruling of 2026-11-29 20:49 covers this work. Alternatives: three-lens panel.
- [2026-12-21 23:18] AGREED (ratified ASSUMED, 2026-12-22): One rate host, api.frankfurter.dev; FxRate.published_value and published_unit become nullable and are filled only by an adapter that reads the source's own table - because the live response carries only a normalised rate, and dividing the bank page's EUR and JPY figures by their unit gives exactly the same numbers; advisor agreed 2026-12-21. Alternatives: scrape www.bct.gov.tn as well; keep the columns mandatory and reconstruct them.
- [2026-12-21 23:18] AGREED (ratified ASSUMED, 2026-12-22): Notification capture uses a small Kotlin service of the app instead of notification_listener_service - because that package reads every app's notifications, keeps nothing while the app is closed and cannot filter before Dart (read in its source); advisor agreed 2026-12-21. Alternatives: use or fork the package.
- [2026-12-21 23:18] AGREED (ratified ASSUMED, 2026-12-22): The receipt reader sits behind an interface returning text lines; Tesseract is the Android candidate and Apple's reader the iPhone candidate, chosen by VER-010 - because tesseract_ocr ignores its page options on Android and its iPhone packaging looks broken; advisor agreed 2026-12-21. Alternatives: rely on tesseract_ocr on both; own channel on both now.
- [2026-12-21 23:18] AGREED (ratified ASSUMED, 2026-12-22): A passed reminder whose item is still open is listed in 'You may have missed' unless it is still in the tray or was opened - because the system cannot tell a dismissed reminder from one that never fired; advisor agreed 2026-12-21. Alternatives: call it missed only when proven, which no API allows.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): Receiving a shared file or image on iPhone moves to v1 (CAP-014); Android keeps it in step 1 - because it needs a native share extension (read in the package's source), which the spec places in v1; advisor agreed 2026-12-21. Alternatives: build the extension in step 1 and add its hours.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): Screenshots are always blocked on Android 7 to 12 - because one system flag there both hides the task-switcher picture (TRU-001) and blocks screenshots; advisor agreed 2026-12-21. Alternatives: allow both on those versions and weaken TRU-001.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): Reminders are a switch per bill, off by default for automatic charges; the amount tolerance of 30 % is fixed, not a setting - because ENG-012 already said 'only when asked' and no screen offered the tolerance; advisor agreed 2026-12-21. Alternatives: remind for every bill; add the tolerance to the bill form.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): Shipped capture templates and import presets change only with an app version - because DCN-021 and TRU-005 allow no request except rates; advisor agreed 2026-12-21. Alternatives: a template file the user imports by hand.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): Category groups start as essential, except Leisure as discretionary - because the column is required and only discretionary categories are questioned; advisor agreed 2026-12-21. Alternatives: nature empty on groups; all groups essential.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): Milestone A ends after four weekly matches with the old app, then 14 days with it closed - because the earlier exit and the weekly comparison excluded each other; advisor agreed 2026-12-21. Alternatives: count the weekly comparison as allowed during the 14 days.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): On Android a second short background job runs on demand after a captured message or a time-zone change (NFR-006 amended) - because NTF-006 could not fire with the app closed otherwise; advisor agreed 2026-12-21. Alternatives: a neutral native notice; wait for the daily task.
- [2026-12-21 23:35] AGREED (ratified ASSUMED, 2026-12-22): Receipt photos are sealed under a key derived from the database key; the app keeps its own PIN as a slow hash - because DCN-026 and TRU-001 require both and 06 named no method; advisor agreed 2026-12-21. Alternatives: a separate key for photos.
- [2026-12-22 00:02] AGREED: DCN-015: commit to Foundations and milestone A only, about 582 likely hours plus about 90 of reserve; milestones B and C are ruled on with the app in hand.
- [2026-12-22 00:02] AGREED: iPhone: Android only for now. No install on an iPhone until step 1 is done; only the automatic iPhone build is kept passing. No paid Apple account. Known cost, accepted: iPhone problems may surface late.
- [2026-12-22 00:02] AGREED: (ratified ASSUMED) Receiving a shared file or image on iPhone waits until v1 (CAP-014).
- [2026-12-22 00:02] AGREED: (ratified ASSUMED) Screenshots of the app are always blocked on Android 7 to 12.
- [2026-12-22 00:06] AGREED: (ratified ASSUMED) Reminders are a switch per bill: on for bills paid by hand, off for automatic charges.
- [2026-12-22 00:06] AGREED: (ratified ASSUMED, DCN-026) The receipt photo is kept by default as a reduced encrypted copy; a setting turns it off.
- [2026-12-22 00:06] AGREED: DCN-017: no licence file for now, all rights reserved; to be chosen before anyone else uses or contributes to the code.
- [2026-12-22 00:06] AGREED: (ratified ASSUMED) Technical choices accepted together: one rate host (Frankfurter); own Kotlin capture service; receipt reader behind an interface, chosen by VER-010; photo key derived from the database key and an app PIN kept as a slow hash; second short background job on Android; shipped templates and presets change only with an app version.
- [2026-12-22 00:08] AGREED: Step 1 limits accepted: DCN-014, DCN-016, DCN-018, DCN-019 and DCN-020 (direct install, no store).
- [2026-12-22 00:08] AGREED: Coach rules accepted: DCN-006, DCN-010, DCN-011, DCN-012 and DCN-027; and (ratified ASSUMED) paid-cloud items COA-007, ASK-003, QRY-009 stay in phase Later until a free model can run on the phone.
- [2026-12-22 00:08] AGREED: (ratified ASSUMED) Milestone A ends after four matching weekly checks in a row with the old app, then 14 days with only the new one.
- [2026-12-22 00:08] AGREED: All starting values of docs/spec/07-delivery.md section 6 accepted, the nature of the seeded categories, the fixed 30 % tolerance and app lock off included.
- [2026-12-22 00:21] AGREED: DCN-025 accepted: a category is filled in only above a floor of evidence; below it the app offers choices and applies nothing.
- [2026-12-22 00:21] AGREED: (ratified ASSUMED) The card 'You may have missed' lists an open item whose reminder passed, until it is settled or the card is closed (OBL-003).
- [2026-12-22 00:21] AGREED: DCN-013 accepted: on iPhone, automatic capture through Shortcuts waits until v1.
- [2026-12-22 00:36] ASSUMED (review): The Material widgets come from material_ui 1.14.0 — because Flutter 3.50.3 marks its built-in copy as deprecated and names this package (read in its source). Alternatives: the deprecated copy.
- [2026-12-22 00:36] ASSUMED (review): Application id io.github.tmessaoudiofficial.expense_manager, the one Flutter's own command derives from the repository owner — because a build needs one and it can change freely until the first install that holds real data. The user confirms it before the signing key is used. Alternatives: a domain the user owns.
- [2026-12-22 00:36] ASSUMED (review): Without the user's signing key a release build gets another application id (.nokey), and a debug build gets .debug — because a real app signed with a throwaway key could never be updated, and removing it would erase the database. Alternatives: refuse to build.
- [2026-12-22 00:41] ASSUMED (review): tesseract_ocr stays out of the app until WPK-006 has measured it — because it stops the iPhone build (two components it needs were never published) and Flutter cannot list a package for one platform only; advisor() agrees. Alternatives: components placed by hand in the package's folder on every machine.
- [2026-12-22 00:52] ASSUMED (review): ENG-004 reads no amount whenever two numbers could be meant, and treats dates, times, percentages and quantities as not amounts (rules 11 to 14) — because the spec was silent and a refused text costs one retype while a wrong amount is saved. Alternatives: take the last or the largest number.
- [2026-12-22 01:00] ASSUMED (review): ENG-004 returns no confidence figure and PendingCapture.confidence_bp is removed — because no rule produces it and nothing reads it; the ambiguity flag does that job. Alternatives: invent a scale.
- [2026-12-22 01:00] ASSUMED (review): ENG-004: a word shared by several currencies (dinar, dollar sign, cents) follows the account or the template, else Tunisian dinar, US dollar, euro; an ISO code that is also a word (ALL, TOP, PEN) counts only when the account holds it — because the two countries and the account are the only evidence at hand. Alternatives: always ask.
- [2026-12-22 01:00] ASSUMED (review): ENG-004: a minor part shorter than the currency's decimals counts minor units and is marked ambiguous (15 DT 50 = 15,050), and .50 = 0,50 — because the ambiguous mark makes the app echo it in words before saving. Alternatives: pad (15,500), refuse.
- [2026-12-22 01:00] ASSUMED (review): ENG-002: the two halves of a derived rate are of the same day — because mixing days invents a rate that never existed. Alternatives: the latest of each.
- [2026-12-22 01:00] ASSUMED (review): The Android build runs on Java 21 — because Android lint calls List.removeLast, which Java 17 does not have (first release build, 2026-12-22). Alternatives: switch lint off.
- [2026-12-22 01:14] ASSUMED (review): The background task never migrates the database; after an app update it waits for the first opening — because two openers migrating at once is a risk with no gain: 48 reminders are already with the system. Alternatives: migrate in the background under an exclusive lock.
- [2026-12-22 01:14] ASSUMED (review): Database version 1 may change in place until the first install on the user's phone — because no real data exists before that. Alternatives: a new version for every change from today.
- [2026-12-22 01:15] ASSUMED (review): The start of the release is tested on Android 7.0 and Android 16 emulators — because one proves the minimum and the other a current phone. Alternatives: Android 7.0 only.
- [2026-12-22 01:15] ASSUMED (review): A database file named ledger.* without its database means a half-finished restore and goes to recovery, never to a new key — because a wrong first run would hide the user's data. Alternatives: only the restore marker counts.
- [2026-12-22 01:25] ASSUMED (review): The amount reader is certain only when it understood everything beside the number; the rest is echoed in words or gives no amount (ENG-004 rules rewritten) — because the review found 21 texts read silently 100 or 1000 times wrong. Alternatives: guess the likeliest reading.
- [2026-12-22 01:25] ASSUMED (review): dirham, franc, livre and riyal without an account in one of them give no amount — because no reading is the usual one, and 100 francs means 100 millimes to some people in Tunisia. Alternatives: MAD, CHF, GBP, SAR.
- [2026-12-22 01:25] ASSUMED (review): A shared currency word follows the capture template, then the account, never the country — because ENG-004 rule 2 already said so and the code did otherwise. Alternatives: let the country decide.
- [2026-12-22 01:25] ASSUMED (review): Thousands and millions in words (3 mille dinars, 15 k€) are not read in version 1 — because a wrong multiplier is a 1000-times error and typing 3000 is short. Alternatives: support them.
- [2026-12-22 01:32] ASSUMED (review): What the app shows is read back exactly in an account of the same currency only (ENG-004 rule 14) — because a dollar sign must follow the account that holds dollars. Alternatives: always print US$ and CA$.
- [2026-12-22 01:32] ASSUMED (review): EUR, TND, USD, GBP and CHF are read without an echo in any account; every other code is echoed — because short codes are also words on receipts. Alternatives: all codes certain.
- [2026-12-22 01:41] ASSUMED (review): The language choice is a Setting of the phone, not Member.locale — because no member exists before the first run (FND-008). Alternatives: create a member at first start.
- [2026-12-22 01:41] ASSUMED (review): A phone set to Arabic shows the app in French until Arabic is there, any other language shows English — because French is the likelier second language in Tunisia. Alternatives: English for all.
- [2026-12-22 01:41] ASSUMED (review): The look: a blue taken from the doors of Sidi Bou Said, a saffron add button, a chalk or ink background, no dynamic colours — because the spec fixes contrast only and one file (app/lib/ui/theme.dart) changes it. Alternatives: the phone's own colours.
- [2026-12-22 01:41] ASSUMED (review): Until quick add exists, every empty-state button opens the add sheet, which says recording is not available yet — because no dead end is allowed and this build is not for daily use. Alternatives: hide the buttons.
- [2026-12-22 01:41] ASSUMED (review): The recovery screen offers try again and start over; restoring a backup joins it with TRU-002 — because backups are not built yet. Alternatives: wait.
- [2026-12-22 01:50] ASSUMED (review): A database without tables is opened as new only while the file first_run is beside it; otherwise it goes to the recovery screen — because an emptied file was silently replaced by an empty ledger (review, 2026-12-22). Alternatives: treat every empty file as a first run.
- [2026-12-22 01:50] ASSUMED (review): Errors of the database keep SQLite's code and drop its text — because the text repeats names, amounts and the key itself. Alternatives: keep the text in debug builds.
- [2026-12-22 02:03] ASSUMED (review): ENG-004 rule 1: beside the amount only a plain word or nothing is understood; another currency, a leftover minor unit, a joiner, a multiplier, a calculation mark, a fraction, an unknown sign or a spelled currency before its number make it ambiguous — because a second review found 14 kinds of texts read wrongly as certain. Alternatives: list each bad case.
- [2026-12-22 02:03] ASSUMED (review): ENG-004 rule 5: '15 DT 500' is certain only when the text holds nothing else; 'taxi 15 DT 500' is echoed — because 'Table 4 DT 450' has the same shape. Alternatives: certain after any words.
- [2026-12-22 02:03] ASSUMED (review): ENG-004 rules 6, 9 and 12: '1 demi 4 €' keeps its price; a number that starts with a zero has no thousands; a year or minutes never carry decimals or a currency; the first letter of a name is not a unit — because everyday texts gave no amount or half of one. Alternatives: refuse them.
- [2026-12-22 02:03] ASSUMED (review): The signs ₺ ₽ ₴ ₹ ₩ ₪ zł and Kč name their currency — because an unknown sign was read as the account's currency. Alternatives: refuse them.
- [2026-12-22 03:21] ASSUMED (review): One page does both the add sheet and the quick add of 05: amount on a keypad first, details behind 'Plus' — because two screens for the same act would have to be kept alike. Alternatives: a small sheet plus a full form.
- [2026-12-22 03:21] ASSUMED (review): The owner is created with the first account; its currency becomes the home currency — because the first run (WPK-019) is not built and no ledger can exist without an owner. Alternatives: a form for the owner first.
- [2026-12-22 03:21] ASSUMED (review): An account in a country other than France or Tunisia is stored under the code ZZ — because Account.country is required and the form offers three choices. Alternatives: a list of every country.
- [2026-12-22 03:21] ASSUMED (review): A new entry is always 'pending' until a statement or a reconciliation confirms it — because nothing else in step 1 proves it. Alternatives: cleared at once for cash.
- [2026-12-22 03:21] ASSUMED (review): A refund is typed as an income in an expense category; it lowers what was spent there — because 02 has no refund type. Alternatives: a fourth choice beside expense, income and transfer.
- [2026-12-22 03:21] ASSUMED (review): Words of the interface: 'Chez qui ?' for the payee, 'Commerces et personnes' for their list, natures 'Fixe', 'Nécessaire', 'Au choix', a transfer is a 'Virement' — because 05 leaves the wording to the build. Alternatives: Bénéficiaire, Tiers, Discrétionnaire.
- [2026-12-22 03:21] ASSUMED (review): The category offered for a known payee is its usual one, else the one of its last entry — because WPK-016 (suggestions) comes later. Alternatives: offer nothing until then.
- [2026-12-22 03:21] ASSUMED (review): Each starting category has its own picture and shares the colour of its group — because a list of coffees, bread and restaurants under one picture reads slowly. Alternatives: one picture per group.
- [2026-12-22 03:21] ASSUMED (review): Home shows one card for each currency and never adds them up — because WPK-011 (rates) is not built and a total without a rate would be false. Alternatives: hide the other currencies.
- [2026-12-22 04:08] ASSUMED (review): A form with changes asks before it closes (Quitter sans enregistrer ?); a new entry never asks, because it keeps a draft - because two readers found typed text lost by the back key, and it is the usual behaviour of both systems. Alternatives: close and offer to reopen, a draft for every form.
- [2026-12-22 04:08] ASSUMED (review): The Plan tab has no button until bills exist (WPK-021); its sentence says what will appear there - because the button promised a bill and recorded an expense of today. Alternatives: a button Add an expense, hide the tab.
- [2026-12-22 04:08] ASSUMED (review): An expense that becomes an income keeps its category; an income that becomes an expense drops it - because a refund goes to the category of the purchase (LED-002). Alternatives: drop it in both directions.
- [2026-12-22 04:08] ASSUMED (review): A phone held sideways shows the form beside the keypad - because the form was hidden there. Alternatives: lock the phone upright.
- [2026-12-22 04:08] ASSUMED (review): A purchase abroad signs its original amount like the entry, is one part and 0 in the account until a rate is known; a rate typed by the user only fills a gap; a yardstick made of two rates is stored as a derived row - because no rule of ENG-002 or ENG-003 would hold otherwise. Alternatives: unsigned amount, a typed rate that wins over the published one.
- [2026-12-22 05:58] ASSUMED (review): A new entry starts in the currency of the last one, abroad included - because CAP-001 says the account and currency default to the last used. Alternatives: always the currency of the account.
- [2026-12-22 05:58] ASSUMED (review): Typing the amount of the bank statement on a purchase abroad makes it final (realised, said by the user) - because CUR-003 lets the bank amount replace the estimate and there is no import yet. Alternatives: wait for the import.
- [2026-12-22 05:58] ASSUMED (review): The switch that shows all accounts in one currency is off, on the accounts screen only, and stays as it was left; the rates, their age and what is left out stand beside the total - because CUR-001 asks for off by default and for the label. Alternatives: a total on the home screen.
- [2026-12-22 05:58] ASSUMED (review): A rate can be typed on a transfer to fill the amount that arrives, never on a purchase - because what a purchase cost is read on the statement. Alternatives: a rate on both.
- [2026-12-22 05:58] ASSUMED (review): Rates are asked when the app comes to the front and when a currency comes into use, not while it is closed; a new table is looked for after 16:00 UTC - because both banks have published by then in winter and in summer, and it needs no background task yet. Alternatives: a daily task.
- [2026-12-23 16:43] ASSUMED (review): Certification schedule: advisor() at every 3C and 6C gate, plus one three-lens reviewer panel at each milestone end on a frozen commit — because the user asked on 2026-12-23 to check the expertise domains and the lenses/panels; advisor() agrees. Alternatives: advisor only (the ruling of 2026-11-29, for that run).
- [2026-12-23 18:32] ASSUMED (review): An undo stays until the next message when a screen reader is on, and ten seconds otherwise - because WCAG 2.2.1 counts ten seconds as a time limit, and advisor() agrees. Alternatives: ten seconds for everyone.
- [2026-12-23 18:32] ASSUMED (review): A rate is asked for in the direction people say it (one euro is so many dinars), read back the other way round, and never for a currency in itself - because the audit typed 3,35 the wrong way and 100 dinars became 335 euros. Alternatives: a warning only.
- [2026-12-23 18:32] ASSUMED (review): A rate made of the figures of two sources is called "Taux indicatif, calculé à partir de deux autres" - because no bank gave it (ENG-002 rule 5 keeps "indicative" for a blend; ours says it of any mix, which is the careful side). Alternatives: naming both banks, which needs a column.
- [2026-12-23 18:32] ASSUMED (review): Rates that cannot be read count as none: the purchase can be saved and waits for a rate - because a grey button without a word was the other choice. Alternatives: a message and no save.
- [2026-12-23 18:32] ASSUMED (review): No rate is asked for before 3 January 2005, the first Tunisian table - because each start asked again for years that do not exist. Alternatives: none kept.
- [2026-12-23 18:32] ASSUMED (review): The back key waits while an entry is being saved, and a fee typed in another currency goes away when the currency does - because what the form shows is what is saved. Alternatives: a message.
- [2026-12-23 18:32] ASSUMED (review): The five expertise files are .claude/rules/expertise-*.md and their questions are the lenses of each review - because the user asked for the expertise domains and lenses to be checked on 2026-12-23; reviewers run on opus (table of the certify skill). Alternatives: the default lenses.
- [2026-12-23 19:17] ASSUMED (review): Each part of a divided purchase in another currency keeps what was typed, in a column of its own (original_amount_minor), and its amount is worked out from it at each new rate - because 60 and 40 dinars came back as 59,986 and 40,014; advisor() agrees. It rests on "version 1 may change in place until the first install". Alternatives: working the parts back from the rounded amounts.
- [2026-12-23 19:17] ASSUMED (review): The daily task runs once a day at a time the system picks, first a day after the first start, and a run that fails is not repeated before the next start or the next day - because ENG-013 rule 2 refuses a loop and the app has just done the work itself. Alternatives: a fixed hour after the tables come out.
- [2026-12-23 21:18] ASSUMED (review): a fee in another currency whose rate is not known yet is kept at zero beside its transfer and named, not refused - because the ledger's rule for a purchase without a rate is the same (LED-006). Alternatives: refuse to save it; ask for the amount in the account.
- [2026-12-23 21:18] ASSUMED (review): when a central bank's table is corrected, every day that carried it is corrected in the same write - because ENG-013 rule 9 says every estimate follows its rate. Alternatives: leave carried days out when reading.
- [2026-12-23 21:18] ASSUMED (review): a blended rate is asked for again over 31 days, a bank's over 7 - because the service says a blend may change for a month. Alternatives: 7 days for both; from the oldest open estimate.
- [2026-12-23 21:18] ASSUMED (review): the daily task stops waiting after 20 seconds in all - because an iPhone gives 30 (06 paragraph 8). Alternatives: a limit for each question only.
- [2026-12-23 21:18] ASSUMED (review): the list of conversions opened from a form does not open entries - because an entry opened over itself lost what was corrected. Alternatives: close the first form; refuse only the same entry.
- [2026-12-23 21:18] ASSUMED (review): the hint of a wrong rate gives no example - because an example is right in one direction only. Alternatives: an example for each direction.
- [2026-12-23 21:18] ASSUMED (review): the panel's reviewers ran on opus - source: the certify skill's default. Alternatives: the session's model.
- [2026-12-23 21:24] ASSUMED (review): a search reads a column that holds the folded text of the entry - because the same search over 50,000 rows took 47 ms with it and 440 to 680 ms without (measured 2026-12-23). Alternatives: fold at each search; a full-text index.
- [2026-12-23 21:24] ASSUMED (review): the total of a search is the signed sum of what it found, one for each currency, shown only while something is looked for, with how many are estimated or left out - because LED-009 asks for a total and CUR-001 forbids a silent one. Alternatives: spent and received apart.
- [2026-12-23 21:24] ASSUMED (review): several words must all be there, in any order - because it is what a phone's search does. Alternatives: the words as a phrase.
- [2026-12-23 21:24] ASSUMED (review): an amount is looked for in whole units, in the currency of the account or of the purchase - because the user remembers either (LED-009). Alternatives: the account's only.
- [2026-12-23 21:24] ASSUMED (review): the states are called 'pas encore sur un relevé', 'confirmée', 'rapprochée' - because the spec's words are for code. Alternatives: a term chosen by the user.
- [2026-12-23 22:42] AGREED: The first install on the user's Android phone is the trial version of the build server (.nokey, invented data); the signing key comes later.
- [2026-12-23 22:42] AGREED: A purchase older than its account corrects the opening balance by itself, so the balance the user typed stays true on its day (Needs input, "Solde actuel").
- [2026-12-23 22:42] AGREED: The form of a typed rate proposes the day of the oldest purchase that waits; a rate still never serves a day before its own (Needs input).
- [2026-12-23 22:42] AGREED: While the newest table is older than the last working day, the app asks again at each start, at most every three hours (TD-14).
- [2026-12-23 22:57] AGREED: Android 17: the user asked for it ("I need android 17 !"). The app was compiled against it already; it now targets it too (API 37), and the build server starts it on Android 7, 16 and 17 (image 37.2, the newest).
- [2026-12-23 23:10] ASSUMED (review): On a statement, the user unticks what it does not show; those stay open for the next one — because LED-010 acceptance 1 forbids any adjustment the user did not ask for. Alternatives: only show the difference.
- [2026-12-23 23:10] ASSUMED (review): A purchase abroad on a statement that agrees becomes realised: no rate moves it any more — because CUR-003 calls the bank's figure a fact. Alternatives: keep it estimated.
- [2026-12-23 23:10] ASSUMED (review): A purchase that waits for a rate is never confirmed by a statement — because its amount is not known (test: never confirmed at zero). Alternatives: confirm it at zero.
- [2026-12-23 23:10] ASSUMED (review): An account whose confirmed entries no longer come to its statement keeps the statement and says so — because what the bank said is a fact; also in Needs input. Alternatives: forget the statement.
- [2026-12-23 23:10] ASSUMED (review): Changing or deleting a confirmed entry asks when it is saved or deleted, not when it is opened — because LED-010 acceptance 3 is about edits. Alternatives: ask at opening.
- [2026-12-23 23:10] ASSUMED (review): An opening balance nobody gave is not corrected by older purchases, and one found from a statement is dated before the first entry — because the ruling of 22:42 protects a balance that was typed, and none was. Alternatives: treat zero as typed.
- [2026-12-23 23:10] ASSUMED (review): What is older than the opening day is not on the list of a statement, and no statement can close before that day — because the opening balance holds it already (ENG-001 rule 1). Alternatives: list it, ticking it would change nothing.
- [2026-12-23 23:10] ASSUMED (review): The build server tries both images of Android 17 (37.0 and 37.2) — because the first run did not answer in 60 s and said nothing. Alternatives: only the newest.
- [2026-12-23 23:23] AGREED: Stop building: the user asked for the version they can test, with everything implemented, and no more work until they have tested it.
- [2026-12-25 17:50] AGREED: The user asked to continue without a stop until the usage limits ("Report, then non-stop"): this lifts the ruling of 2026-12-23 23:23. Remarks from the trial version still come first.
- [2026-12-25 17:50] AGREED: For this run, each finished step is committed (signed, by pathspec) and pushed to master once tool/check code passes.
- [2026-12-25 17:50] AGREED: Certification schedule: advisor() at every 3C and 6C gate, plus one panel of three reviewers on a frozen commit at the end of the milestone.
- [2026-12-25 19:18] ASSUMED (review): Counting cash comes with version 2 of the database and a real migration step; version 1 never changes again — because the trial version may already be on the user's phone (ruling of 2026-12-22 01:14 ends at the first install), and a migration is right in both cases. Alternatives: change version 1 in place, which would lose a ledger made by the trial.
- [2026-12-25 19:18] ASSUMED (review): A count of cash is of today, writes one row and at most one transaction, and confirms no other line (ENG-007 rule 5) — because the rule names only these two effects and rows marked as confirmed are hard to take back; advisor() agreed. Alternatives: mark everything before the count as confirmed, as a statement does.
- [2026-12-25 19:18] ASSUMED (review): A purchase without a rate does not stop a count: the page says that it is not in the balance — because the user can still count, and nothing is hidden; advisor() agreed. Alternatives: refuse the count until the rate is known. Consequence: the balance moves once the rate comes in.
- [2026-12-25 20:35] ASSUMED (review): The currency of an account is fixed once a statement or a count agreed with it, not only once it has a transaction (LED-001 acceptance 1 now says so) — because both figures are kept without their currency and would be read in the new one; a test showed it. Alternatives: keep the currency beside each figure, which needs new columns.
- [2026-12-25 20:35] ASSUMED (review): The account form says "le compte a déjà servi" where it said that it already has transactions — because a statement or a count alone can be the reason now. Alternatives: one sentence for each reason.
- [2026-12-25 20:35] ASSUMED (review): When the balance moved while a statement or a count was open, the page says "Le solde vient de changer" and asks to look at the difference again — because the old message blamed the phone. Alternatives: keep one message for every refusal.
- [2026-12-25 20:36] ASSUMED (review): A purchase is repaid while its link leads to a transaction that is still there, came in, and is no leg of a transfer; equal amounts only decide what is proposed (LED-011) — because a rate that moves an estimate by a cent must not undo what the user said; advisor() asked for it. Alternatives: repaid only while both amounts are equal.
- [2026-12-25 20:37] ASSUMED (review): What is still expected back is a filter of the transactions page, with its totals by currency — because it needs no new page and home stays as 05 describes it; advisor() offered it. Alternatives: a tile on home that opens a page of its own.
- [2026-12-25 20:37] ASSUMED (review): A purchase recorded more than 14 days after its date is never proposed for a repayment, and can be linked by hand — because GRD-016 forbids proposals about history. Alternatives: propose it since the user marked it.
- [2026-12-25 20:44] ASSUMED (review): On Android 17 the build server takes no picture, and only a crash of the app itself fails the run — because the emulator there stops whatever reads the screen, on both images, and the log of 97f445d shows it. Alternatives: no Android 17 on the server until the emulator is repaired; the user asked for it.
- [2026-12-25 21:53] ASSUMED (review): The box that offers a repayment stands under the amount, and nothing is linked before the save (LED-011) — because on a small phone everything lower is out of view, and a form saves what it shows. Alternatives: a question after the save; a link made at the first tap.
- [2026-12-25 22:31] ASSUMED (review): The eleven sentences about money that comes back (LED-011), such as "On doit me rembourser", "En attente de remboursement", "Rembourse : …", "13,50 € de moins que l’achat" — because the spec names the function and not its words, and wording is the user's. Alternatives: any other words, in app_fr.arb and app_en.arb.
- [2026-12-25 22:31] ASSUMED (review): Ticking on an income the purchase it repays takes it off the purchase it repaid before, without asking (LED-011) — because an income repays one purchase, and the tick is the user's own last word. Alternatives: refuse, or ask first.
- [2026-12-25 23:58] ASSUMED (review): The filter "En attente de remboursement" stands under "État", beside the states of a statement (LED-011) — because it is also a state of the entry, and one chip does not carry a title of its own. Alternatives: a title "Remboursement".
- [2026-12-26 00:04] ASSUMED (review): An import keeps, in a table of its own (import_merge: import, transaction, each value before and after), what it changed in entries that were there (WPK-014) — because ENG-015 rule 5 restores them and the data model has no place for it; advisor agreed on 2026-12-26. Alternatives: a JSON column on the transaction; a hidden copy of the row.
- [2026-12-26 00:10] ASSUMED (review): Android 17 stays red on the build server and its script is not changed a third time (run 51860966889) — because one attempt was the limit set on 2026-12-25 with advisor, and a red start that is explained misleads less than one that is made green by leaving steps out. Alternatives: in Needs input.
- [2026-12-26 00:32] ASSUMED (review): CSV is cut into rows by the engine (splitRows) and not by the csv package pinned in 06 §2 — because csv 8.1.0 closes a quoted field only at a quote followed by a delimiter, so one stray quote puts the rows behind it in one field without a word, which ENG-015 rule 7 forbids; the test "are never lost behind a quote that nothing closes" decides. csv stays pinned for the export. Alternatives: the package, with a repair of the text before it.
- [2026-12-26 00:32] ASSUMED (review): A column where no amount is below zero asks which way the money went, and a debit written the other way round from the others is listed as unreadable (ENG-015 rules 2 and 3) — because reading it either way without asking could turn an expense into income; the rule "asked, never guessed" already holds for dates and decimals. Alternatives: take positive amounts as income.
- [2026-12-26 01:15] ASSUMED (review): The duplicate guard is stricter than ENG-006 said where a line could be lost without a word — a reference counts only when it is alone and the amount is the same; an entry already shown by a file is no candidate for another line, but is asked about when the bank changed its text on the same day; an estimate of the same payee within 10 % is asked about when the file does not say what was charged; labels overlap when all the words of the shorter are in the other — because CAP-003 rule 3 says that it asks when it cannot decide and never drops a line. Alternatives: the literal rules, which would merge the same coffee of two days, or two shops of one street.
- [2026-12-26 01:26] ASSUMED (review): The guard (ENG-006): a reference counts within 10 days and is asked about when the amount is another or an earlier file showed the entry; an amount that is only close is asked about for the same shop alone; a purchase that waits for a rate is always asked about - because CAP-003 rule 3 asks and never drops, a standing order has one reference for all its months, and what a waiting purchase takes is still in Needs input; advisor() asked for the first two on 2026-12-26. Alternatives: a new entry without a word; a question for every line near an open purchase.
- [2026-12-26 02:15] ASSUMED (review): The guard (ENG-006): a line that goes the other way than an entry is never that entry, even with its reference; a purchase that waits for a rate is asked about when the file says the same charge, whatever its name - because a refund is a payment of its own, and what was charged abroad is the same to the cent; advisor() asked for both on 2026-12-26. Alternatives: a question for each refund; a second entry without a word.
- [2026-12-26 03:02] ASSUMED (review): Undo of an import (ENG-015 rule 5) is built as planned in Needs input: amount, rate and parts go back together, each other value alone and only if nobody changed it; an entry the user deleted is never asked about; an entry brought back after the undo is known again — because advisor() agreed to the plan of slice 3 and it is reversible. Alternatives: refuse the undo once something was edited; put everything back.
- [2026-12-26 03:02] ASSUMED (review): A new table import_merge (02-data-model) keeps what an import changed in a transaction, with previous_id to the import before it — because ENG-015 rule 5 cannot be kept without it, and a phone's clock may go back. Alternatives: a copy of the whole row in transaction; order by identifier.
- [2026-12-26 03:02] ASSUMED (review): watchLink of a deleted purchase names no repayment any more — because the other side already treated deleted as gone, found by the replay on histories 13 and 25. Alternatives: leave the difference and teach it to the replay.
- [2026-12-26 04:16] ASSUMED (review): Two rows become one transfer only when a transfer can hold all they have: no fee, no other currency, not expected back, no repayment (ENG-006 rule 8) — because advisor() agreed to the smallest safe rule and it is reversible. Alternatives: join any two and drop what a transfer cannot hold; carry the fees over.
- [2026-12-26 04:16] ASSUMED (review): The rows that were joined are remembered in import_merge, and undoing either file parts them before it deletes — because the undo would otherwise delete the user's own payment or the other file's line. Alternatives: a new table; refuse the undo while they are joined.
- [2026-12-26 04:57] ASSUMED (review): Coverage (ENG-007 rule 1) counts a line that an earlier file brought as present, leaves out a line that could not be read, and is cut rather than rounded, in a new nullable column import_batch.coverage_bp — because rule 1 says "matched a transaction already present", and 100 % must mean that nothing was missing. Alternatives: count only what was typed or captured; work it out again from the entries.
- [2026-12-26 05:22] ASSUMED (review): A rule of the user (ENG-005 rule 3) compares the size of an amount, whichever way the money went, in its own currency only; it sees the transaction as it came; the first rule that sets tags wins them — because 2000 is 20 euros and 2 dinars, and -500 is not "under 20". Alternatives: amounts without a currency, signed; tags added up.
- [2026-12-26 05:22] ASSUMED (review): The words of a category are cut from the text of the bank, or from the name of the payee when there is none; the stop list is its own list in category_words.dart, with AUX, AVEC, CHEZ, CHEQUE, POUR and SUR beside the words the guard leaves out — because a change of the guard's list would change what an import knows. Alternatives: both texts; one shared list.
- [2026-12-26 05:28] ASSUMED (review): The words of a category (ENG-026) are counted when asked, inside the database's isolate, and the table CategoryWord is not made — because a table must follow a dozen kinds of write and be rebuilt after an upgrade or a new stop list, while counting took 0.5 s the first time and 0.09 s after on 20,000 purchases (this PC, encrypted file). A phone more than ten times slower would change it. Alternatives: the table of the spec; counting in the app's own isolate (up to 0.8 s of frozen screen).
- [2026-12-26 06:03] ASSUMED (review): An archived category (ENG-005, ENG-026) is neither applied nor offered but keeps its share, and a fee teaches no word — because taking the archived one out first would make a weak second choice look sure, and a fee's category was put there by the app. Alternatives: leave the archived one out before the shares; let fees teach.
- [2026-12-26 06:17] ASSUMED (review): An import guesses an expense category for money out and an income category for money in, never the other way, whoever the payee is (ENG-005 rule 7) — because the form does so since 2026-12-22 and one payee must not be treated in two ways. The difference of a cash count teaches nothing, like a fee. Alternatives: no rule about the direction; refunds take the category of the purchase (in "Needs input").
- [2026-12-26 06:45] ASSUMED (review): The word of the user on what the app found (WPK-016 3b, tables version 5): what was proposed stays beside the category after a correction, and a proposal merged after a correction is still "not kept"; a part that moves keeps what is known of it, found by its category; when a part becomes several others the proposal is forgotten, not counted as wrong; an undo gives back only the parts that still say what it said — because RUL-004 rule 6 is a measurement that a merge or a division must not change, advisor() agreed to the plan. Alternatives: count nothing; keep a journal of proposals.
- [2026-12-26 06:45] ASSUMED (review): "Always this category for this payee?" is asked from the number of parts the user put there by hand, not from a counter of corrections, and correcting what a statement confirmed asks first while confirming never does — because the number follows edits, merges and undos by itself, and a change of category is a change of the entry as in the form (LED-010); advisor() agreed. Alternatives: a stored counter; no question about a statement, as no amount changes.
- [2026-12-26 07:30] ASSUMED (review): The starter list (ENG-026 rule 6) is a list in the code, without the table StarterWord; its three packs are read together, and a word names one category only — because nothing queries it in SQL and a table would have to be replaced at each version, the spec names no way to choose a pack and one user has accounts in both countries; advisor() agreed on 2026-12-26. A brand that is also a common word, a town or a name is left out. Alternatives: the table of the spec; the pack of the account's country only.
- [2026-12-26 08:21] ASSUMED (review): Saving an entry with a category that the app proposed does not confirm it; a tap on the chip does, and then it counts like Confirm in the list (it teaches, it counts as kept, it does not trigger "always?") — because ENG-026 rule 2 lets only confirmed parts teach, so the list of the app would otherwise teach itself as the history of the user; advisor() agreed on 2026-12-26. Alternatives: Save counts as a yes (in Needs input).
- [2026-12-26 08:21] ASSUMED (review): What a payee had before still fills the form first, even after one use (CAP-001 acceptance 3); the words are asked only when that says nothing — because the new answer needs two confirmed uses (ENG-005 rule 5) and would take away what works today; advisor() agreed on 2026-12-26. Alternatives: only the engine.
- [2026-12-26 09:02] ASSUMED (review): "Why this category?" is one line under the category, always in sight, in the place of holding a chip (05-ux 1.2) — because a long press has nothing that shows it exists and is hard to find with a screen reader; advisor() agreed with the line on 2026-12-26. Alternatives: hold a chip.
- [2026-12-26 09:15] ASSUMED (review): When one block holds guesses of several reasons, it says that of the newest only; an entry says its own — because SCR-008 asks for one line; advisor() agreed on 2026-12-26. Alternatives: list each reason.
- [2026-12-26 10:06] ASSUMED (review): "Always?" is asked before the message with the undo, and one undo takes back the yes and the gesture it followed (the correction, or the new entry) — because each reversible action has ten seconds of undo (05-ux 1) and the question would use them up; advisor() proposed it on 2026-12-26. Alternatives: undo the yes only.
- [2026-12-26 10:06] ASSUMED (review): A block corrected in one tap counts as as many choices as it has parts, so "always?" can come at the first tap — because timesChosen counts parts and a block is no weaker evidence than two taps; advisor() agreed on 2026-12-26. Alternatives: count taps (in Needs input).
- [2026-12-26 10:27] ASSUMED (review): Closing the "always?" question without an answer is not a no: it may be asked again at the next choice by hand (now RUL-002 acceptance 2) — because only a tap on "Non" says no, and a refusal is remembered for good; advisor() agreed on 2026-12-26. Alternatives: count a closed question as a no.
- [2026-12-26 11:06] ASSUMED (review): A broken row hides nothing else: a leg that lost the other is shown and saved as an entry, and an amount in another currency than its account counts for nothing and marks the balance incomplete — because a test showed one such row made every transaction or every balance unreadable, and then nobody can mend it. Alternatives: refuse to show the ledger at all until it is mended.
- [2026-12-26 11:06] ASSUMED (review): The ledger check looks at invariants 1, 2, 3, 6 and 7 (ENG-014 rule 2 reworded) — because 4 and 5 are about the past, which rows at rest do not hold; advisor() asked for it on 2026-12-26. Alternatives: keep a history of currencies and amounts only to check them.
- [2026-12-26 11:31] ASSUMED (review): A purchase divided before its day changed to one without a rate keeps its parts, each at 0 (02 §1.3 invariant 6 reworded: it said a single split) — because the parts hold the shares the user typed, joining them would destroy these, and advisor() agreed on 2026-12-26. Alternatives: join the parts into one while it waits; refuse to move such a purchase to a day without a rate.
- [2026-12-26 12:30] ASSUMED (review): A backup carries the language, the combined total, the last account and the last currency; an entry half typed and the result of the look at the ledger stay on the phone — because the first are choices, the others hold for this phone or another ledger only; advisor() agreed on 2026-12-26. Alternatives: carry every setting; carry none.
- [2026-12-26 12:30] ASSUMED (review): The passphrase of a backup becomes bytes as it was typed, and the header names that rule (utf-8-as-typed) — because Dart has no normaliser built in, and a named rule can change without breaking old files; advisor() agreed on 2026-12-26. Alternatives: add a package that makes two ways to type one accent the same.
- [2026-12-26 12:30] AGREED: Stop building: finish what is in progress, commit and push everything, the bank file reader and its three invented Excel files included, download the APK to this PC, then stop. The three files were searched on 2026-12-26 after this answer: no name, path or address in them.
- [2026-12-27 01:03] AGREED: Scope: all six additions go in (monthly result, occasional mark, year-end projection, yearly budget with an end-of-month figure, Hijri dates, zakat al-mal). The money ones come with the budgets and the look ahead, then Hijri dates and zakat. None of the sixteen later ideas comes now.
- [2026-12-27 01:03] AGREED: Net worth: the zakat page is the one exception to "no net-worth tracking"; the user picks the accounts and types what the app cannot see; the total is shown nowhere else.
- [2026-12-27 01:03] AGREED: Milestones: build on without waiting for the weeks of real use (changes the exits of DCN-028); a test APK at the end of each milestone; the user's remarks come first.
- [2026-12-27 01:03] AGREED: Order: the notebook first, then bills and budgets, the look ahead, the coach. What needs the user's files is skipped until they are here.
- [2026-12-27 01:03] AGREED: Signing key: a script prepared here and run by the user, who alone chooses and types the password. The application id io.github.tmessaoudiofficial.expense_manager is kept. A simple icon is drawn and shown in the next test APK.
- [2026-12-27 01:03] AGREED: Files: the user gives the Money Manager export and backup, a real bank file and 20 receipts later, one by one, and says when. Do not ask before.
- [2026-12-27 01:03] AGREED: Android 17 on the build server: the check stops before the crash of the emulator and says what it did not check.
- [2026-12-27 01:03] AGREED: Starter words: a page with the whole list for the user to correct; the words stay as they are until then.
- [2026-12-27 01:03] AGREED: Downloads allowed without asking: the APK this repository builds on GitHub, and free packages the app needs, pinned and listed in the spec. Each one is reported. Anything else is asked.
- [2026-12-27 01:03] AGREED: Zakat: dropping below the threshold restarts the year, with a setting for the rule "start and end only". Two thresholds are kept, France in EUR and Tunisia in TND, typed by the user, who chooses which applies. EUR and TND make one total at the rate of the day, labelled as an estimate.
- [2026-12-27 01:03] AGREED: Hijri dates: calculated, with a correction by month; shown small beside the normal date; can be turned off.
- [2026-12-27 01:03] AGREED: Occasional expenses: three behaviours, each a switch in the settings (out of usual spending; a switch in the reports; out of budgets). Starts with: out of usual spending, always in balances and real savings, a switch in reports and budgets.
- [2026-12-27 01:03] AGREED: Monthly result: money in, money out and the difference, with "about even" within 2 % of the income of the month. No shares and no assignment by income.
- [2026-12-27 01:03] AGREED: Yearly budget: a separate yearly limit for each category, beside the monthly one.
- [2026-12-27 01:03] AGREED: Categories: saving an entry with the suggestion on the screen confirms it. A name saved before the answer is looked up once more at Save and waits in "to confirm". Only what the user chose or confirmed teaches. "Always?" is asked at once after a block of two or more entries; an untouched suggestion is not counted as a choice for it.
- [2026-12-27 01:03] AGREED: Refund: the category of the original purchase is offered, in the form and in a file. "Forget the learned words" means learn from today on. The line that says why a category was chosen stays in sight. Own rules: a simple version from an entry ("More options"), with the table; the editor stays in v1.
- [2026-12-27 01:03] AGREED: Import: a column D/C is supported. Undoing an import keeps what the user edited. A transfer made of two lines can be made two payments again by hand. Two rows already in the ledger can be proposed as one transfer; a no is remembered.
- [2026-12-27 01:03] AGREED: Import: the bank's amount settles a purchase that waits for a rate when the original amount is the same; the app asks when two fit. What was charged abroad is proposed in the preview and written only when ticked. Coverage counts only what the user typed. The limits (10 days, 10 %) and the wording of ENG-006 and ENG-015 stay, to be checked on a real file.
- [2026-12-27 01:03] AGREED: Cash count: an entry dated before a count asks, and offers to lower the gap. A purchase can have several repayments. A repayment in another currency is compared at the rate of the day, as an estimate. The total of a search counts both and says what was paid back.
- [2026-12-27 01:03] AGREED: Statement: what the bank said stays, and the app says that the account no longer agrees. Data health advises: the entry first, then a backup, with what would be lost; no log of the data.
- [2026-12-27 01:03] AGREED: Backup: at least 12 characters, typed twice; a space at the end is shown and the user chooses; a reminder every month when something changed, which can be changed or turned off.
- [2026-12-27 01:03] AGREED: Run: a new product question gets the recommended option, is logged ASSUMED (review) and listed at each milestone. Destructive, public, paid or hard-to-undo steps still ask.
- [2026-12-27 01:03] AGREED: The ASSUMED (review) entries of earlier sessions and the reworded rules are NOT ratified: they are kept for later, when the user has time. Do not ask before.
- [2026-12-27 01:03] AGREED: Cloud: write and test .claude/cloud-setup.sh, and give the user the steps for a GitHub rule that protects master without stopping pushes from this PC. iPhone on a real device: decided after the first version.
- [2026-12-27 10:37] ASSUMED (review): What was paid back lowers the spending of the day of the purchase, each part by its share, never below zero; what comes back beyond it is money in on its own day (LED-011, DCN-032) — because past months then show what the purchase really cost. Alternatives: count it on the day it came back; leave both out of every figure as before.
- [2026-12-27 10:37] ASSUMED (review): Taking off 'I expect this back' ends the wait and keeps the links (LED-011) — because a mutuelle that pays less than the whole must be able to end the wait. Alternatives: a separate 'closed' state.
- [2026-12-27 10:37] ASSUMED (review): A repayment names the purchase it repays (repays_transaction_id on the incoming entry), replacing the link on the purchase — because one purchase can then have several and one repayment still has one purchase. Alternatives: a table of links.
- [2026-12-27 10:37] ASSUMED (review): Coverage leaves out of both sums the lines that an earlier file brought (ENG-007 rule 1) — because they say nothing of what was typed, and overlapping files would lower the share. Alternatives: count them as missing.
- [2026-12-27 10:37] ASSUMED (review): The yearly limit is of the calendar year, carries nothing, is silent before 1 April, and warns from 30 days before the end (BUD-008, ENG-011 rule 11) — because a year mirrors the quarter-of-the-period rule. Alternatives: a year from the start day of the budget.
- [2026-12-27 10:37] ASSUMED (review): The result of a month counts every account of the currency and leaves transfers out; the month that runs gets no verdict (ENG-029) — because money put aside is not spent. Alternatives: only the accounts on budget.
- [2026-12-27 10:37] ASSUMED (review): The figure at the end of the year waits for 3 complete months and counts guaranteed income only; the end of the month is the balance the 45-day view expects on its last day (ENG-030) — because the user was told so on 2026-12-26. Alternatives: count all planned income.
- [2026-12-27 10:37] ASSUMED (review): Hijri dates use the arithmetic civil calendar, with a month moved by 2 days at most and its neighbours moved as little as needed (ENG-031) — because it needs no table, and two implementations agree. Alternatives: the Umm al-Qura table of Saudi Arabia, a day apart in June 2026.
- [2026-12-27 10:37] ASSUMED (review): Zakat: a day without a rate neither starts nor breaks the year; a day before the first threshold typed uses the first one; a negative balance lowers the total (ENG-032) — because a missing rate is not a fall below. Alternatives: carry the total of the day before.
- [2026-12-27 10:37] ASSUMED (review): Hours of the additions: 10/18/30 (month, year, occasional), 4/8/14 (Hijri), 12/20/34 (zakat); step 1 with Foundations is 688/1171/1994 — because they were sized beside the packages they look like. Alternatives: none measured.
- [2026-12-27 10:37] ASSUMED (review): Working files of this run are kept in var/claude/run-1227 of the project, not in the scratch folder of the session — because the bypass of the user covers this folder only. Alternatives: ask for a wider bypass.
- [2026-12-27 11:10] ASSUMED (review): Money can be linked to a purchase that is not marked « expected back »: a shop that refunds. It is then paid back in part or whole like any other. Basis: LED-011 acceptance 4 (taking the mark off keeps the links). Alternative: refuse the link until the purchase is marked.
- [2026-12-27 11:10] ASSUMED (review): A purchase that itself waits for a rate stays expected back, and no sum is shown. Basis: nobody knows what it cost (DCN on unknown amounts: never zero). Alternative: hide it from what is owed.
- [2026-12-27 11:10] ASSUMED (review): Words of the repayment lines: Remboursé en partie, Il manque, à votre charge, Il manquera, déjà remboursés, environ, sans taux connu ne compte pas encore. Basis: LED-011 acceptance 3 and 6. To ratify with the screens.
- [2026-12-27 12:05] ASSUMED (review): Wording of what came back: "Déjà reçu" when the cost of the purchase is not known, "compte pour" with the amount an income counts for, and "ce revenu ne compte pas encore, faute de taux" - because LED-011 asks to say what is missing and what is not known. Alternatives: one neutral line for all cases.
- [2026-12-27 12:05] ASSUMED (review): Version 6 of the tables also takes the columns of the rulings of 27 December: is_occasional, is_zakat_counted and the sign convention direction_column - because no phone has version 6 yet, so one step does for all. Alternatives: a version for each feature.
- [2026-12-27 14:48] ASSUMED (review): The question of a cash count compares with what was counted: nothing is asked when the account comes to it without a yes, when the entry left the counted days, or when a yes would put a later count off - because ENG-007 rule 5 says the balance stays the one that was counted, and two reviews showed a truthful yes making it wrong. Alternatives: ask at every entry dated before a count. (Replaced by the ruling of 15:37: a change never asks.)
- [2026-12-27 15:37] AGREED: The question of a cash count is asked for new entries only: a changed entry never asks (LED-010 acceptance 5, ENG-007 rule 5).
- [2026-12-28 17:58] AGREED: Cloud readiness is fixed on the PC, then proven by one short cloud session that runs the full checks, before feature work starts there.
- [2026-12-28 17:59] AGREED: GitHub protects master with signed commits only, no forced push, no deletion, and squash and rebase merges off; set up by Claude with the user's account. Known gap: what GitHub signs itself through its API. Alternatives: a key kept on the PC; no rule.
- [2026-12-28 17:59] AGREED: After the cloud proof, the month's result (ENG-029) and then budgets (WPK-020) come first, ahead of the rest of the notebook; this changes the order of 2026-12-27 because the user finds the app too basic. Only test data goes in the app until backup and restore exist.
- [2026-12-28 20:09] AGREED: The month's result (ENG-029, FOR-006) starts on the PC now, before the cloud proof session; this changes the order of 17:59 the same day.
- [2026-12-28 22:50] ASSUMED (review): The switch "without occasional expenses" stands under the figures of the month, because the list of the year arrives after them and nothing may jump; basis: the 6C reviewer of 2026-12-28 agreed. Alternatives: above the figures.
- [2026-12-28 22:50] ASSUMED (review): On the page of a month the difference opens nothing and its two halves do (FOR-006 acceptance 3 says so now), and a page opened from a figure says the figure, not the sum of the entries, which a repayment makes larger; basis: the same reviewer agreed, and asked that the user be told. Alternatives: a page with both lists.
- [2026-12-28 22:50] ASSUMED (review): The months are listed by blocks of twelve counted back from the running one, a month with only transfers or repayments has its own sentence, and Home shows no line for a currency without a figure this month; basis: the same reviewer agreed. Alternatives: twelve months ending at the chosen one; a zero.
- [2026-12-28 23:22] AGREED: A test APK is built and handed over in the chat each time a feature is finished, not only at the end of a milestone (the user, 2026-12-28).
- [2026-12-29 00:56] AGREED: The last two faults of the month result are fixed by one rule (an operation without a rate is said in the month of its purchase and in each month where money came back for it), then one last review, the sixth; what it finds is listed for the user, with no further round.
- [2026-12-29 00:56] AGREED: Order of work from the night of 2026-12-29: the month result on master, then budgets (WPK-020), then backup and restore (WPK-018). Product choices wait in "Needs input".
- [2026-12-29 00:56] AGREED: Test APKs are sent in the chat as a zip of the arm64 build (11 MB); the bare APK of 23 MB did not reach the user. Nothing is published on GitHub for this.
- [2026-12-29 01:14] AGREED: The month result went to master as reviewed (c5cdb51). Known fault, listed as the user chose: when a purchase and its repayment both wait for a rate, the count of amounts without a rate says one instead of two; repaired on the budgets branch.
- [2026-12-29 03:48] ASSUMED (review): Budgets: the app keeps one budget, made with the first limit, with lines in any currency; no screen asks for a name - because the 3C reviewer of 2026-12-29 agreed (P1). Alternatives: several budgets with names.
- [2026-12-29 03:48] ASSUMED (review): Budgets: an empty limit_minor means no limit from that period on, and the periods before keep theirs (02 section 7 changed) - because the same reviewer agreed (P2). Alternatives: delete the line with its past.
- [2026-12-29 03:48] ASSUMED (review): Budgets: what is carried changes from the next period on, a limit is exceeded when what is left with the carried part is below zero, a daily rate below zero counts as zero, and a limit is above zero - because the same reviewer agreed (P4, P5, P8, P13), and BUD-004 acceptance 2 says the first. Alternatives: exceeded as soon as the bare limit is.
- [2026-12-29 03:48] ASSUMED (review): Budgets: a line counts what left the accounts in its currency; a choice in the form counts the purchases priced in it instead, whatever the account - because the same reviewer agreed (P11). Alternatives: one of the two only.
- [2026-12-29 03:48] ASSUMED (review): Budgets: the state of a limit is shown as long as it holds, and the message shown once per change waits for the insights (WPK-030, seam in 07) - because the same reviewer agreed (P12). Alternatives: a message kept apart now.
- [2026-12-29 05:52] ASSUMED (review): budgets, planning rate: a third column `planning_rate_base` beside the rate and its quote, so that a declared rate serves its two currencies only — because both 6C reviewers of 2026-12-29 agree. Alternatives: the rate without its base, which could be used for another currency.
- [2026-12-29 05:52] ASSUMED (review): budgets, combined view: one line per category, no grand total, no pace and no state; it replaces the lines by currency while its switch is on, and the switch is not remembered — because both 6C reviewers agree, and BUD-003 acceptance 2 wants no state that follows a rate. Alternatives: a total, a remembered switch.
- [2026-12-29 05:52] ASSUMED (review): budgets, start of a new amount: the running period or one of the next two; what is over cannot be changed — because both 6C reviewers agree, and BUD-001 acceptance 1 says so. Alternatives: any later period.
- [2026-12-29 10:14] ASSUMED (review): backup, storage: a restore is one transaction of the open ledger instead of a swap of files, and the replaced one is kept beside it until the next start - because five rounds of 3C review ended with no redesign needed, and tests that kill the process at each statement find one whole ledger every time. Alternatives: swapping the files (06 section 9 rule 3 before).
- [2026-12-29 10:14] ASSUMED (review): backup, where: "I have a backup" on the empty Home, the backup page in Settings, the page of data health, and the recovery screen, which tries the backup out before the typed word that erases - because TRU-002, ENG-014 and 06 section 5.2 ask for each, and the same reviewers agreed (D3, D4). Alternatives: the Settings only.
- [2026-12-29 10:14] ASSUMED (review): backup, reminder: after 1 week, 1 month (first), 3 months or never, on the backup page and at the top of Settings; what the app writes by itself (a fetched rate, a settled estimate) is no change - because TRU-002 acceptance 5 and SCR-023 say so and the reviewer agreed (D5, D6, P4). Alternatives: any delay in days.
- [2026-12-29 10:14] ASSUMED (review): backup, name of the file: expense-manager-<day>-<time>.backup, the same in French and English - because two backups of one day must not take each other's place, and the reviewer agreed (D7, P6). Alternatives: a name in the language of the phone.
- [2026-12-29 10:14] ASSUMED (review): backup, saving in two steps: the file is made, its size is shown, then the phone asks where - because TRU-002 acceptance 7 wants the size before the saving. Alternatives: the size said once it is saved.
- [2026-12-29 10:45] AGREED: way of working, five moments: every feature answers them all, or says why one does not apply: what it says when one writes, at a glance, over time, as advice, and how it survives (backup, restore, new install). It becomes a rule of the spec with the budgets step.
- [2026-12-29 10:45] AGREED: automatic backups go to Google Drive, encrypted on the phone before they leave: the user connects a Google account, chooses the frequency, and a new install offers the latest. This narrows the rule that nothing leaves the phone but the exchange-rate request (DCN-021, DCN-024): a backup sealed by the user's passphrase may leave too, once the user has connected. Several versions are kept, not the latest only. The user creates the free Google project. The spec changes with that step.
- [2026-12-29 10:45] AGREED: order: (1) the backup file, then data kept on uninstall; (2) budgets: a warning when one writes, the total over budget by currency, past periods; (3) the insights (Conseils); (4) automatic backups. Each step ends with an APK; a short design is approved by the user first, then each checked step is committed and pushed.
- [2026-12-29 10:45] AGREED: insights wanted: all four families. Going over and what is unusual come first, then what is coming (bills first), then where to save.
- [2026-12-29 10:45] AGREED: the user uninstalled each test version before the next one, which erased the data; an APK opened over the old one keeps it. Data kept on uninstall is wanted all the same, with a way to erase it.
- [2026-12-29 11:35] AGREED: budgets, warning: both. A line under the amount while one writes; a strong message when an expense crosses the limit; and each later expense in a budget already passed says by how much inside the message "saved" that is shown anyway, so no message is added.
- [2026-12-29 11:35] AGREED: design of docs/plans/five-moments-design.md approved: step 2 (budgets at the five moments) is built after the backup. GRD-013 changes: a visible warning is allowed (colour, icon, figure), blame is not.
- [2026-12-29 11:36] AGREED: data kept on uninstall: tested first on an emulator of the PC, then the APK is sent as a zip in the chat for the user's own phone.
- [2026-12-29 13:31] AGREED: stop on the PC and continue in a cloud session: the backup is finished properly first (check, review, push, APK), then budgets and backup are merged into master; the backup only when its check is green and its review has nothing serious open.
- [2026-12-29 14:38] AGREED: app lock wanted by the user (2026-12-29 14:35): a PIN or password and the fingerprint of the phone where it has one, by choice, off until switched on. It is TRU-001, TRU-004 and SCR-024, planned as slice 4 of WPK-018; its place in the order is asked at the start of the next session.
- [2026-12-29 14:58] AGREED: order after the test of the backup APK (2026-12-29 15:0x): budgets that warn, then Google Drive, then the app lock, then the insights. Replaces the order of 10:45 for steps 3 and 4.
- [2026-12-29 14:59] AGREED: Google Drive: the app lists the backups there with date and size and deletes the ones chosen, each after a question; older ones also go beyond the number to keep; it refuses to delete the last one.
- [2026-12-29 14:59] AGREED: Google Drive: the backups sit in a folder the user can see, named after the app; the app sees its own files only; encrypted all the same.
- [2026-12-29 14:59] AGREED: app lock: the fingerprint first where the phone has it, otherwise a PIN of digits, as TRU-001 says; off until switched on.
- [2026-12-29 20:41] AGREED: keep going through the whole order of 2026-12-29 14:58 without a stop, with a test APK as a zip in the chat after each finished step; questions are asked while the user is awake, and none once the user says they sleep.
- [2026-12-29 20:41] AGREED: cloud test APKs are signed with the debug key of the PC, given by the user for this, so that they open over the test app on the phone; the key is never committed.
- [2026-12-29 20:41] AGREED: backup reminder: also for a ledger that was never saved, once it is a month old. No line on Home and no button to undo a restore.
- [2026-12-29 20:41] AGREED: budgets, another kind of period once limits exist (BUD-002 acceptance 2): the app proposes amounts in proportion and the user confirms or corrects each; past periods stay as they were.
- [2026-12-29 20:41] AGREED: budgets, two categories with a limit that become one (LED-003 acceptance 2): the question of the merge asks for the limit, with the sum offered first, then the one of the category that stays, then another amount.
- [2026-12-29 20:41] AGREED: Google Drive, design: connect on the backup page; every day (first choice), week, month or never; sealed on the phone, then sent to a visible folder named after the app; the key made from the passphrase is kept in secure storage, never the passphrase; nothing is sent when nothing changed; an empty new install sends and deletes nothing before the choice between restoring and starting fresh; the list shows date, size and phone; never the last one deleted; 10 are kept, older ones go to the trash of Drive once the new one is checked; when the phone refuses to connect with the app closed, the backup runs at the next opening.
- [2026-12-29 20:41] AGREED: app lock, a forgotten PIN: the fingerprint or the passphrase of the last backup lets the user set a new one; with neither, erase the app and restore a backup. The app says so when the lock is switched on.
- [2026-12-29 20:41] AGREED: insights, design: one fact, what it means, one action; order: over budget, unusual amount, possible double charge, then bills due this week and price changes, then subscriptions; Conseils lists all, Home shows the newest three; each can be hidden or its kind switched off; no notification; while there is not enough data the app says it is learning.
- [2026-12-29 21:53] ASSUMED (review): when two categories merge, the periods that are over add the two limits up, and a category merged into its own group leaves the limit of the group alone — because BUD-010 acceptance 4 shows a past period with the limits that held then, and the spending of both is in it. Alternatives: keep one limit in the past too, which would show periods as over that never were.
- [2026-12-29 22:26] ASSUMED (review): budget periods, a change once limits exist: it begins on the last of the new first days that the running period reaches (else the first after), the period it cuts keeps its whole limit, amounts are proposed in whole units, and the change can be taken back until it begins - because the user ruled 'propose, I confirm' (2026-12-29 20:3x) and past periods stay as they were. Alternatives: begin only after the running period ends (a gap between a month and a week); share the limit of the period that is cut.
- [2026-12-29 22:26] ASSUMED (review): budget periods, taking a planned change back: limits of before go on as they were; one that began with the change or was set since is told in proportion, so 60 can come back as 61, and it is shown to correct - because only the new amount is stored. Alternatives: keep the former amount in a column of its own.
- [2026-12-29 22:26] ASSUMED (review): backup, reminder without any backup: it counts from the first thing written, with the same delay, in the same two places - because the user ruled 'remind if never backed up' (2026-12-29 20:3x). Alternatives: remind at once after the first entries.
- [2026-12-29 22:34] ASSUMED (review): budget periods, taking a planned change back: replaces the bullet of 22:26. The limits are again what they were before it, with what was planned for later; only a line that began or changed since is told in proportion, and shown - because the rows that a change replaced are still in the ledger, and a review found that an amount planned for later was lost without a word.
- [2026-12-29 22:45] ASSUMED (review): budget periods, how a change is taken back: the change itself keeps what each limit said before it and after it (column budget_cycle.limits, store version 8, not released yet) - because the review showed four cases where reading it from the dates of the rows brings back a wrong amount.
- [2026-12-29 23:23] ASSUMED (review): Google Drive, what stays off: a ledger that was put back or begun again sends nothing until the user chooses how often, and the app says so - because no backup may leave for a ledger nobody asked it for (TRU-008 acceptance 1). Alternatives: go on as before the restore.
- [2026-12-29 23:23] ASSUMED (review): Google Drive, what goes away: only the backups of this very install beyond the ten latest, to the trash of Drive and never erased; the last one cannot be deleted from the app - because the user ruled 'keep 10' and 'never the last one' (2026-12-29). Alternatives: count the backups of all phones together.
- [2026-12-29 23:23] ASSUMED (review): Google Drive, a plugin of the repository (packages/drive_access) and one native library of Google (play-services-auth) ask for the token - because the daily task runs where only plugins are known, and the package google_sign_in asks for more than the one right. Alternatives: google_sign_in; the page of Google in a browser, which needs an address that opens the app.
- [2026-12-30 00:35] ASSUMED (review): a PIN has 4 to 12 digits, on the app's own keys — because a 4-digit PIN with 5 tries then growing waits is what phones accept, and a longer one stays possible. Alternatives: exactly 4 or 6 digits.
- [2026-12-30 00:35] ASSUMED (review): the lock may wait 0, 1, 5 or 15 minutes — because 1 minute is ruled as the start value and the others cover a file dialog and a slow purchase. Alternatives: 1 minute only.
- [2026-12-30 00:35] ASSUMED (review): the PIN's hash and the count of failures are kept in the ledger, not in secure storage — because the ledger is sealed, its writes are on the disk when they return, and erasing leaves nothing. Alternatives: secure storage, as 06 said.
- [2026-12-30 00:35] ASSUMED (review): with the lock on, a new passphrase, a restore, a longer delay, another PIN and switching the lock off ask for the finger or the PIN first — because the passphrase of the last backup replaces a forgotten PIN (ruled), so whoever could set one could get in. Alternatives: no question.
- [2026-12-30 00:35] ASSUMED (review): one count of failures for PIN and passphrase; a finger opens during a wait and clears it — because two counts double the tries. Alternatives: a count each.
- [2026-12-30 01:37] ASSUMED (review): INS-007 (unusual amount) is said only for more than usual, by a quarter at least, for the payments of the last 30 days — because MAD alone flags cents when a price is very regular, and less than usual asks nothing of the user. Basis: INS-007 text, GRD-006; reversible. Alternatives: both directions, or no floor
- [2026-12-30 01:37] ASSUMED (review): INS-008 (paid twice) looks at every state, groups 2 or more, ignores a habit (same amount on two other days of the two weeks before) and says it was typed or charged twice — because most entries are typed by hand and the app cannot know which. Basis: GRD-013, DCN-033; reversible. Alternatives: cleared rows only, as the first text said
- [2026-12-30 01:37] ASSUMED (review): A limit insight can be hidden and comes back when its state changes; home shows the payments only, as the limits have their card there (BUD-010). Basis: no double on one page; reversible. Alternatives: limits not on the insights page
- [2026-12-30 01:37] ASSUMED (review): The usual amount is said while an expense is typed, in a neutral colour and without a question at the save. Basis: DCN-033 first moment, GRD-013; reversible. Alternatives: a message after the save
- [2026-12-30 01:53] ASSUMED (review): A payee's typical value uses at most its last 50 earlier payments - because in a ledger of 50,000 entries reading a payee's whole life on each save took too long, and old prices say little of today's. Alternatives: no limit; the last 12 months.
- [2026-12-30 01:53] ASSUMED (review): The switch of the limits in the insights also hides their card on the first page - because one switch named after them must act on all that is said. Alternatives: a switch of its own for the card.
- [2026-12-30 02:18] ASSUMED (review): Bills (WPK-021): only what the user said is stored (series, series_terms by date, occurrence decisions, series_refusal); matches, states, price change and rate effect are worked out at each read - because a stored state goes stale at midnight, on an edit, a deletion, an import and an undo; a fresh reviewer agreed with the choice. Alternatives: rows written 90 days ahead as the spec says, with hooks in each writer; the same with copies of the terms. Leaves out for later: paused, saving as a kind, reminders and snooze (WPK-022), guaranteed income (WPK-023), detection (WPK-050).
- [2026-12-30 03:39] ASSUMED (review): Plan tab lists what is upcoming inline, below the budgets and the monthly result - because the tab is called Plan and a list one touch away hides what is late. Alternatives: a line that opens a page
- [2026-12-30 03:39] ASSUMED (review): Bills: saying Paid writes the entry today when the date is today or ahead, on the due day when it pays itself, and asks for the day when it is late and paid by hand; a varying amount or another currency opens the form - because only then is every figure known. Alternatives: always the form, always today
- [2026-12-30 03:39] ASSUMED (review): Bills: after a change, the open dates before the new next date are dropped when the schedule changed and kept when only the price, the account or the payee did; a switch shows them - because a new schedule replaces the old one. Alternatives: always keep, always ask
- [2026-12-30 03:39] ASSUMED (review): Bills: the cancel link is copied, not opened - because opening one needs one more package that reaches other apps. Alternatives: url_launcher
- [2026-12-30 03:39] ASSUMED (review): INS-010 is one line in the card of each pocket and opens the dates behind it; its window is today and the six days after, not the calendar week - because the spec says the next 7 days. Transfers and income are left out. Alternatives: a card of its own, the calendar week of the Plan tab
- [2026-12-30 03:39] ASSUMED (review): INS-009 counts a week 52 times in a year and gives the month as a twelfth of the year; subscriptions are ordered within a currency only (GRD-005). Alternatives: 365.25/7 weeks
- [2026-12-30 04:37] ASSUMED (review): A budget from payday to payday follows the income the user chooses, by its due dates (not the day it was paid); past periods do not move; a limit keeps its amount when the income changes how often it comes, and the form says so - because BUD-002 needs one income and the 'guaranteed' mark only comes with WPK-023. Alternatives: wait for WPK-023; follow the day the money came in.
- [2026-12-30 04:37] ASSUMED (review): The first steps (SET-001) are one card of the first page, not a page-by-page welcome: next income, up to three bills, hidden for good on request - because each step can be skipped and the ledger already starts from the first page. Alternatives: a welcome in several pages.
- [2026-12-30 05:31] ASSUMED (review): When an income that begins the budget's periods changes, an open date that is over is kept as skipped, not removed, so no period that is over moves; the period that runs keeps its first day. Not when the income was written down the same day (a typing mistake). Basis: BUD-002 and ENG-011 rule 15 (periods of before do not move), review round 4. Alternatives: a flag on the old terms; the budget keeping its own list of days.
- [2026-12-30 05:31] ASSUMED (review): 'Masquer' on the first-steps card has an undo (05 section 1: a reversible action offers undo). Alternative: none, hidden at once.
- [2026-12-30 06:03] ASSUMED (review): A change of the periods that is still to come moves with the payday it waits for, and its limits with it: it begins where it would if it were chosen that day. Basis: ENG-011 rule 14 (the period that is cut keeps its limit), last review. Replaces the entry of the same night that made it wait only when less than half a period was left. Alternative: leave the day as chosen, with a week at the limit of a month.
- [2026-12-30 06:36] ASSUMED (review): "forget what was learned" counts from the moment it is pressed, not from the day after, and also covers the memory of payees and "always?"; the usual category that the user gave a payee stays — because the user can add an entry in the same minute and expects it to teach. Alternatives: from the next day; erase the usual categories too.
- [2026-12-30 06:36] ASSUMED (review): the category of a refund is offered as the first chip, never put in by itself — because the ruling says offered, and money that comes in from a shop is not always a refund. Alternatives: put it in with an undo.
- [2026-12-30 06:36] ASSUMED (review): the search tells one line of what was paid back for the purchases found, never above what they cost, and leaves the total as it is — because LED-009 asks both to be visible and nothing to be counted twice. Alternatives: take it off the total.
- [2026-12-30 07:48] ASSUMED (review): Two entries made one transfer in the ledger can be made two again by hand, and that counts as a no: the pair is not proposed again (ENG-006 rule 8 asks to make them two again and says nothing of the next proposal) — because nothing the user wrote may be lost or asked twice; basis: ENG-006 rule 8 and LED-005. Alternatives: ask each time
- [2026-12-30 07:48] ASSUMED (review): The notes of two entries made one transfer are joined, one under the other, and the tags put together; each entry gets its own back when they are parted, unless the user changed them since — because nothing the user wrote may be lost or asked twice; basis: ENG-006 rule 8 and LED-005. Alternatives: ask each time
- [2026-12-30 07:48] ASSUMED (review): An entry that answers a date of a series is never proposed as a side of a transfer: the series would lose its payment — because nothing the user wrote may be lost or asked twice; basis: ENG-006 rule 8 and LED-005. Alternatives: ask each time
- [2026-12-30 08:07] ASSUMED (review): Hidden amounts (TRU-004): one tap on the eye of a page, or on an amount that stands alone, shows every amount until the eye is tapped again or the app is left; what is hidden keeps its currency, and an amount typed now stays readable — because the acceptance says 'until tapped' and names no scope, figures inside sentences cannot be tapped one by one, and it is a state in memory only; a fresh reviewer agreed. The first tap on a hidden figure shows it instead of opening its rows. Alternatives: only the tapped figure for a few seconds.
- [2026-12-30 08:30] ASSUMED (review): review of step 2, choices made while mending: two entries are not proposed as a transfer when the account and payee of one belong to a live series; a line of a file kept as an entry of its own beside the row it was proposed with counts as a no; the undo of a transfer that was changed since is refused; a column of direction with one text only needs a header that says so; joining or parting entries a statement confirmed asks first; a second tap on 'forget what was learned' within a minute changes nothing — because each loses or hides something the user wrote otherwise. Alternatives: propose and let the series lose its payment; ask again after the import; undo over the change; guess the direction
- [2026-12-30 08:49] AGREED: Review: one reviewer per feature, two when it touches security, deletion or publishing, and a panel of three once at the end of the milestone on a frozen commit
- [2026-12-30 08:49] AGREED: The last fixes of the budgets, the app lock and the bills, made after their fifth review, are accepted: the panel at the end of the milestone reads them again
- [2026-12-30 08:49] AGREED: The app lock stays as built: 4 to 12 digits, at once or after 1, 5 or 15 minutes, a finger or the PIN before a passphrase, a restore, a longer delay, another PIN or lock off, a correct finger ends the wait
- [2026-12-30 08:49] AGREED: After privacy (hidden amounts, delete everything, export) come the import screens, then the detection of recurring charges
- [2026-12-30 08:52] AGREED: Money Manager: the user sends the Excel export and the .mmbak backup now, in the chat (replaces the « later, do not ask » of 2026-12-27 for these two files). They go in samples/, never committed; only the layout and counts are reported
- [2026-12-30 09:26] ASSUMED (review): "Oublier" on what the app learned: a second tap within 2 seconds is the same tap (was one minute) — because a review showed that a real second wish, some seconds later, was dropped without a word. Alternatives: a minute; no guard.
- [2026-12-30 09:37] AGREED: The history of Money Manager comes after the import of bank files, from a fresh backup; its repeating entries are proposed and the user picks. Nothing of the ledger is decided from its format: the app's own model is thought out first, and the import translates into it.
- [2026-12-30 09:37] AGREED: After privacy (hidden amounts, delete everything, export): reminders and alerts. Bank files wait until the user has a file from a bank, receipt photos until there are receipts.
- [2026-12-30 10:10] ASSUMED (review): with hidden amounts on, amounts typed in a search filter stay readable - because the user is typing them and could not check them otherwise. Alternatives: hide them too
- [2026-12-30 10:10] ASSUMED (review): the eye of an entry stands beside its amount, not in the top bar - because at the largest text the title could not be read. Alternatives: top bar
- [2026-12-30 10:10] ASSUMED (review): an answer on the list to confirm pauses the next one for 600 ms - because a late second tap answered another entry. Alternatives: an undo only
- [2026-12-30 10:10] ASSUMED (review): undoing an import asks when either side of a transfer it made is on a statement - because parting by hand does (LED-010). Alternatives: ask only when the deleted side is
- [2026-12-30 11:14] ASSUMED (review): While amounts are hidden, the first key pressed on an amount that was kept begins a new amount, and the key that erases empties it — because adding to the old one showed all of it at one touch (found by the fourth review, which proposed this). Alternatives: keep adding digits and show the whole amount; ask first.
- [2026-12-30 11:14] ASSUMED (review): While amounts are hidden, an income still proposes the purchases that miss exactly the same amount — because a proposal is of no use otherwise; whoever types the amount learns that a purchase is the same. Alternatives: propose nothing while hidden; propose every purchase that waits.
- [2026-12-30 11:16] ASSUMED (review): Export: opening balances are written only when neither a period nor categories are chosen, and keep their sign for a debt — because vector 8 forbids them with a filter on days, and an unsigned debt would come back as money. Alternatives: always write them; a column of its own.
- [2026-12-30 11:16] ASSUMED (review): Export: a transfer is in the file of either account, and left out when categories are chosen; a category lets through only its own parts — because a transfer has no category and a whole split entry would give sums that are not of the category. Alternatives: whole entries; transfers always.
- [2026-12-30 11:16] ASSUMED (review): Export: the page always says that the file is not encrypted and asks for the PIN or the finger when there is a lock — because the file has no lock of its own (the spec said once). Alternatives: say it the first time only; no question.
- [2026-12-30 11:16] ASSUMED (review): Export: JSON is the whole ledger without deleted rows and without the settings of this phone, and has no filter — because rules 8 and 9 of ENG-028 say so. Alternatives: deleted rows with their date; a filter.
- [2026-12-30 11:18] ASSUMED (review): While amounts are hidden, the first key on an unfinished entry that came back replaces its amount too, and the former one is lost (the fifth review of hidden amounts found it; the loop is at its limit of five rounds) — because what the page shows is what is kept, and the eye shows the amount first at one touch. TO ASK THE USER. Alternatives: keep the former amount until the new one is confirmed; show the amount of an unfinished entry.
- [2026-12-30 11:35] ASSUMED (review): Export: a column transfer_date for the day a transfer arrived, and a transfer is in the file of the account it reached on that day — because TRU-003 acceptance 2 wants the same transfers back, and the day of arrival is a part of one. Alternatives: leave the day out; write a second row.
- [2026-12-30 12:01] ASSUMED (review): « Plus tard » sur un rappel remet la date à un autre jour, à l'heure des rappels, et non à un instant. — because the user chooses one hour for all reminders, and an instant drifts with the time zone. Alternatives: an instant 24 h later.
- [2026-12-30 12:01] ASSUMED (review): A reminder still to come that is no longer wanted is deleted, not kept as cancelled. — because nothing reads such a row. Alternatives: a state cancelled.
- [2026-12-30 12:57] ASSUMED (review): reminders, permission: asked once, when the first thing that announces itself is saved, after a question of the app that says why; never at the first start - because a phone asks its own question only so often. Alternatives: at the first start, only on the page of the reminders
- [2026-12-30 12:57] ASSUMED (review): reminders, choices of a bill: same day, 1, 3, 7 or 14 days before, and again on the day; on when paid by hand, off for an automatic charge, which is announced the day before - because ENG-012 fixes the rest. Alternatives: a free number of days
- [2026-12-30 12:57] ASSUMED (review): reminders, 'You may have missed': one line for a payment, 'Seen' closes it without undo - because all of it stays in the list of what is due. Alternatives: undo
- [2026-12-30 12:57] ASSUMED (review): reminders, page: 'absent' is not listed before the date is behind, and the next ones are grouped by their moment, ten first - because a payment that is ahead cannot be absent yet. Alternatives: list all that the phone holds
- [2026-12-30 12:57] ASSUMED (review): reminders, clock: above 1.3 times the text size the hour is typed instead of picked on the clock - because its figures lie over each other there, seen on a picture. Alternatives: a clock of our own
- [2026-12-30 12:57] ASSUMED (review): reminders, columns about_on and step on scheduled_notification: what a reminder is about and which of its turns it is - because the key of a row must say both without reading its text. Alternatives: parse the identifier
- [2026-12-30 12:57] ASSUMED (review): reminders, buttons of a notification all open the app - because the encrypted ledger cannot be written safely by a second engine while the app is closed. Alternatives: a background write
- [2026-12-30 12:57] ASSUMED (review): export: it stops and says so when the app was left before its end - because a half file must never look whole. Alternatives: go on in the background
- [2026-12-30 13:10] ASSUMED (review): budget pace alert: off as shipped, a switch among the kinds; at the first reminder time after the pace is seen; dropped when the pace is right again or the limit is passed before; not among 'You may have missed' - because BUD-003 wants it by choice only, NTF-007 once per line and period, and the first page already lists the limits that will not last. Alternatives: at once, also at night; a line in the missed card
- [2026-12-30 13:10] ASSUMED (review): reminders.off keeps the kinds the user switched from how they ship, not the kinds that are off - because a kind that comes in a later version must be as it ships for everybody. Alternatives: a second setting
- [2026-12-30 13:27] ASSUMED (review): reminders: one that left no trace is among 'You may have missed', as ratified on 2026-12-22 (the code had counted it as shown when the phone was allowed to); a reminder that says an amount is taken back once amounts are hidden, also one in sight; every saved bill, subscription, transfer or income asks for the phone's permission, for its absence is announced of each - basis: the ratified rule, ENG-012 rule 7, OBL-003 acceptance 3. Alternatives: count it as shown when the phone was allowed to, to be asked to the user
- [2026-12-30 13:32] ASSUMED (review): what can be spent (ENG-009): an income of today not yet received makes a window of one day; a late one is listed and never counted; every open date before today is owed, not only those 6 days late; an income over 90 days away counts as none; a price in another currency takes the last amount paid at the same price, else a rate, else it is told apart; a planned transfer from money put aside is in the horizon and not in what can be spent - because each keeps the figure on the careful side, and nothing that is owed falls between two rules. Alternatives: wait for a late income, count only what is 'missed'
- [2026-12-30 14:02] ASSUMED (review): WPK-023: no HorizonCache table - what is ahead is worked out from the ledger at each reading (50 000 entries: under 0.6 s in a test), so no figure can be older than the ledger; the spec no longer has it. Entries dated after today count: money out is taken off, money in is income one counts on. An income is counted on unless the user says otherwise, those already recorded too - to confirm with the user. Alternatives: a cache table; off by default.
- [2026-12-30 14:30] ASSUMED (review): The build server's run of 569a85c failed on one test of 4179, 'the first start creates the ledger, and the next one opens it': the second opening, made while the first was still closing, ended in an error the log does not name. Not seen again in 5908 + 1292 openings of the file during a closing, nor in 767 runs of that test here. Nothing is changed in the app: the test now prints the error — because a cause that is not known is not repaired by a guess. The first screen then offers to try again, and nothing is lost. Alternatives: a longer wait, or a second try, without knowing what for
- [2026-12-30 14:32] AGREED: A reminder that was swiped away without a touch on its buttons stays listed as maybe missed (ENG-012 rule 7, OBL-003 acceptance 3 kept as they are)
- [2026-12-30 14:32] AGREED: An income is counted on from the start (switch 'Je compte dessus' on), those already recorded included; the user switches off the uncertain ones
- [2026-12-30 14:59] ASSUMED (review): The chart of the first page opens a page; a day is touched on the large chart there, not on the small one — because 45 days in 340 points are 7 points each, too small for a finger beside a scroll. The sentence that explains the range is always shown instead of on a touch. Alternatives: a touch on the small chart; an explanation behind a touch.
- [2026-12-30 15:09] ASSUMED (review): The shortfall warning (NTF-005) comes when a day below zero is within 10 days, not when the lowest day is: the spec said both. One warning covers the 10 days around its day until that day has passed. It gives no amount. Its page adds up to the missing amount line by line, usual spending included, and lists what can help; money that stays in Tunisia is never offered for a conversion. On by default. Basis: FOR-004 and NTF-005 agree against one rule of ENG-012; a warning tied to the lowest day would stay silent for an account that is empty in 3 days. Alternatives: the lowest day; an amount in the reminder; off by default.
- [2026-12-30 15:30] ASSUMED (review): WPK-023, after its first review: what another currency can give when money will be missing is at most what stays above its reserve in all the 45 days, because the page must not offer what makes a second shortage. Alternatives: only until its next income (as first built), or leave the line out.
- [2026-12-30 15:30] ASSUMED (review): The check that keeps floating point out of the app lets a line pass that ends with 'only drawn:' - a chart package takes no other numbers; a calculation on the bare number of an amount is refused on such a line all the same (tested); one on what a function gave back is not seen. Alternatives: no chart package, or a painter of our own with the same conversion.
- [2026-12-30 15:54] ASSUMED (review): A shortfall warning keeps to quiet hours always: moved to the next morning, it is not said when its day has passed by then, since the first page says it — because ENG-012 rule 4 sends every reminder to their end. Alternatives: let a warning about today ring in quiet hours
- [2026-12-30 15:54] ASSUMED (review): The line of another currency on the shortage page says what makes its amount less than the 45 days show: the money that stays in Tunisia, or the reserve — because a figure must agree with the page it opens. Alternatives: no line for a pocket with money that stays
- [2026-12-30 16:10] ASSUMED (review): A warning still due today comes at once when the reminder time is moved to a quiet hour whose turn of this morning is gone, instead of waiting for tomorrow - because ENG-012 rule 4 says late, never forgotten, and tomorrow could be after the day it speaks of. Alternatives: tomorrow at the end of the quiet hours.
- [2026-12-30 16:10] ASSUMED (review): What another currency can give is worked out on the page of what can be spent until its next income when that income is what makes it less, and on the 45 days otherwise - because a figure must open what it is made of. Alternatives: always the 45 days, with a sentence.
- [2026-12-30 16:15] ASSUMED (review): A pace or shortfall warning that is late in the evening, during the quiet hours, comes the next day at the reminder time chosen, not at the end of the quiet hours - because the end of those hours is also the hour of a warning that is not late, and the two could not be told apart: the last review showed one that ignored the hour just chosen (tests in reminder_test.dart). Alternatives: keep a mark on the row, one more column in the ledger file.
- [2026-12-30 16:29] ASSUMED (review): The end of the month and of the year stand on the page of the month, under the figures of each currency and for the month that runs only; each opens its calculation, and an income or a bill that is not counted is one line for each series with its total - because SCR-025 puts them there and a weekly date would fill the page 52 times. Alternatives: a page of their own on the Plan tab; every date listed.
- [2026-12-30 17:02] ASSUMED (review): WPK-033: the page 'Can I afford it?' stands behind one line on the insights, on what can be spent and on the 45 days; it shows each figure beside what it would be without the purchase, never a yes or a no; 'Plan this purchase' opens the form of a one-off filled in rather than saving at once, because the form asks who is paid and lets the account be changed. Without a rate there is no answer. Alternatives: save the one-off at once with a made-up name; a tile on the first page.
- [2026-12-30 17:46] AGREED: Each account can say whom it belongs to: a name typed by the user, none for their own. It is a label shown wherever the account is named ("BNP · Wife"); no total, budget or figure changes with it. Built before the suggestions, in the same APK as "Can I afford it?".
- [2026-12-30 18:41] ASSUMED (review): WPK-032: a price that went up and two payments alike are suggestions only, no longer facts below them - because SUG-003 and SUG-006 say the same with an action, and SCR-016 puts suggestions first. What was put away as a fact stays away. The switch of each kind is shared with its fact. Alternatives: both cards; a switch of its own for each.
- [2026-12-30 18:41] ASSUMED (review): WPK-032: a payment called a mistake is marked 'expected back', the mark that exists, and its proof is the money that comes back from the same payee - because ENG-019 rule 6 asks for nothing else and no second state is to be kept in step. Alternatives: a mark of its own; deleting the second payment.
- [2026-12-30 18:41] ASSUMED (review): WPK-032: the proofs are worked out from the ledger each time and nothing of them is stored; the total adds only what still holds, so what was counted before a charge came back is said on its row and leaves the total - because a derived figure must be computable again from the rows. Observed changes (ENG-019 rule 7) wait for INS-005 and the reviews. Alternatives: a table of proofs.
- [2026-12-30 18:41] ASSUMED (review): WPK-032: a suggestion touched on the first page opens the feed, and only a suggestion seen in the feed counts as shown for the weekly limit - because its actions are there, and a glance at the first page answers nothing. Alternatives: the actions on the first page too.
- [2026-12-30 18:49] AGREED: Limits of an account, for any account and all optional: a maximum per day over all its purchases of that day; days when it does not work (weekdays, and the public holidays of a country, France first, calculated on the phone); beyond them, either stop or take the rest from an account the user chose. The rest makes one purchase of two parts, 25 on the meal card and 7 on the bank: one line in the list and in the budget, each balance exact, edited and deleted together.
- [2026-12-30 18:49] AGREED: A purchase that an account refuses is not saved and the reason is said; a second button, 'It was really paid', saves it anyway. What comes from a bank file is never refused.
- [2026-12-30 18:49] AGREED: The money of a meal card is left out of what can be spent and of the warnings, and shown on a line of its own with what is left of the day. Its purchases still count in the budgets and in the month.
- [2026-12-30 18:49] AGREED: Order: the APK of the suggestions first, then the limits of an account with their own APK, then WPK-034.
- [2026-12-30 20:13] AGREED: Money that only works in some places (Amazon balance, Club Employeur, gift cards, meal card): one setting on any account, not a special type. Such an account is out of what can be spent and has its own line; its purchases count in budgets and the month; changing it into a gift card is a transfer; a gift card bought for less than its value gives the difference as a gain; the rest of a purchase can come from another account.
- [2026-12-30 20:13] AGREED: That money can expire: one OPTIONAL date per amount received (not one per account); the oldest date is used first; reminders before the date, none once the amount is used.
- [2026-12-30 20:13] AGREED: Order: limits of an account, then money that only works in some places, then amounts to check; one APK after each; then the plan goes on (WPK-034).
- [2026-12-30 20:14] AGREED: Amounts that change (salary, electricity): a switch on each such bill or income, 'write it by itself, to be checked', ON by default. On the day the usual amount enters the account marked 'to check' with a notification; the real amount corrects it; 'not arrived' takes it out and asks again the next day; the balance says how many amounts are to be checked; an optional lowest and highest amount, the lowest income and highest bill count for what can be spent; after 3 real amounts the app proposes a better usual amount.
- [2026-12-30 20:22] ASSUMED (review): a purchase paid by two accounts stays one row of the first account with its whole amount; a linked transfer from the other account carries what it covers — because balances, budgets, months and exports then stay exact with one rule each. Basis: the ruling of 18:49 asks for ONE purchase with each balance exact, and the naive ledger agrees with it. Alternatives: two rows, each with a part of the categories (the design before).
- [2026-12-30 20:22] ASSUMED (review): the share of a limited account is also cut to its known balance when another account takes the rest — because a meal card with 12 EUR left cannot pay 25; the form says why and the user can change it. Alternatives: only the maximum of the day.
- [2026-12-30 20:22] ASSUMED (review): a purchase in another currency beyond a limit is stopped, with 'It was really paid' as the way out, even when the rest should come from another account — because the split of an estimate would move with the rate. Alternatives: split the estimate.
- [2026-12-30 20:22] ASSUMED (review): turning limits on switches the account out of what can be spent, whatever its type, with the switch right beneath — ruling 3 of 18:49 for the meal card, applied to any limited account. Alternatives: only for accounts of the type prepaid.
- [2026-12-30 20:22] ASSUMED (review): when the first account pays nothing that day, the purchase is saved as an ordinary one of the other account, with no link — because nothing was paid by the first. Alternatives: a purchase of 0 on the card.
- [2026-12-30 21:36] ASSUMED (review): last days, money used first: an opening balance can have a last day too, and the user is told 30 and 7 days before. Basis: ruling 2026-12-30 20:13 (one optional date per amount received, a month and a week). Alternatives: only on incomes and transfers
- [2026-12-30 21:36] ASSUMED (review): gift card worth more than its price: the gain is a separate income in 'other income', asked for only when the receiving account has a place, and saved and undone with the transfer; less arriving than sent is refused, with a hint to add a fee. Basis: ruling 20:13 (the 2 euros are added as a gain), LED-005. Alternatives: a transfer with two amounts in one currency
- [2026-12-30 21:36] ASSUMED (review): money past its last day stays in the balance, said apart, until one prefilled entry takes it off; that entry counts as an expense, names the day, is not judged by the limits, and is never proposed as one side of a transfer. Basis: shops extend dates, and the app never removes money by itself. Alternatives: taken off without asking
- [2026-12-30 21:36] ASSUMED (review): a purchase above the balance of an account whose money works in some places is stopped or shared: nobody lends there. The place is a label, no purchase is judged by the name of its shop, and it is not repeated on the line when it is the account's own name. Basis: ruling 20:13, reuse of the limits; pictures. Alternatives: a check of the payee
- [2026-12-30 22:14] ASSUMED (review): Amounts to check (DCN-037): the usual amount counts in the balance from its day on, marked to check, and becomes an entry only when the user answers; no entry is written before — because two design reviewers showed that a stored estimate can be counted twice, orphaned or deleted by an undo, an import, a count or a deleted series, while what the user sees in the ruled example stays the same. Alternatives: an entry written by the app with a mark (as first worded).
- [2026-12-30 22:14] ASSUMED (review): One careful amount (the least an income can be, the most a bill can be) in place of a lowest and a highest — because the other bound is used by no figure once an estimate is no entry. Alternatives: two fields.
- [2026-12-30 22:18] ASSUMED (review): An entry that may be the awaited amount (same payee with an odd amount, or an income of anybody with a likely amount) stops the estimate and is asked about first — because the money would count twice until then. Alternatives: count both until the user looks.
- [2026-12-30 23:05] AGREED: On the Accounts page, the total of a currency leaves out the money that is set apart (an account with limits or places); a line of its own below says how much of it there is. Goes with the APK of the amounts to check
- [2026-12-30 23:05] AGREED: Money past its last day of use stays in the balance until the user takes it off with one entry already filled in, and that entry counts as an expense of the month (as built)
- [2026-12-30 23:17] ASSUMED (review): An amount to check is asked about in the balance only: no entry, no month and no budget hold it before the answer; not counted after a count, a statement or an opening balance of that day; nothing is asked of a closed account
- [2026-12-30 23:17] ASSUMED (review): The exact amount is the first answer, before 'it is right'; the first key typed replaces the usual amount that is filled in; an amount put off to tomorrow leaves the first page until then
- [2026-12-30 23:17] ASSUMED (review): A better usual amount is proposed from 3 answers on, when it is 3 percent away, with a switch of its own among the insights
- [2026-12-30 23:17] ASSUMED (review): The ledger is told since when amounts are asked for by the start of the app, not by the change of the tables: a change of the tables knows no day
- [2026-12-30 23:41] ASSUMED (review): a bill to check may also be an entry of its own category whatever the payee, when the amount is in the usual range - because a bill typed by hand with no payee was counted twice (6C round 1). Alternatives: only the same payee; any outgoing entry of the account
- [2026-12-30 23:41] ASSUMED (review): a bill that is asked about today is left out of 'to pay in the next 7 days' - because the same bill stood twice on the first page. Alternatives: keep it in both
- [2026-12-30 23:41] ASSUMED (review): when the kind of reminder 'to check' is switched off, the day is announced as for any other date - because switching a question off must not silence the bill. Alternatives: silence
- [2026-12-30 23:41] ASSUMED (review): 'It is right' and 'paid' on a cash account first ask whether a count held it already, as a typed entry does (LED-010) - because the money was written twice. Alternatives: never ask
- [2026-12-30 23:51] AGREED: Expiry rule of an account: "What arrives here works until", set once on the account (a day of the same or a later year, 'end of February of the next year' included, or so many days, months or years after arrival). It fills in the date of the starting balance, recurring and single incomes and transfers; a single amount can still be changed; amounts already there without a date are dated only after a question. (user, 2026-12-30 23:5x: 'Okay for option 1')
- [2026-12-30 23:51] AGREED: When a dated amount has expired the app always asks: kept (new date from the rule, can be changed), removed (one entry), only a part kept, or ask me in a week. No limit on how often it is kept; it says when that money was already kept once. 30 and 7 days before, it says to use it or to check whether it moves. Until answered it stays in the balance, marked. (user: 'Yes, exactly that')
- [2026-12-31 00:05] ASSUMED (review): The rule of last days is one of the limits of an account and is enough by itself to set it apart, but it never bounds a purchase by the balance - because a place does the same (reviewer of the design agreed). Alternatives: a setting of any account; a bound as for a place
- [2026-12-31 00:05] ASSUMED (review): In a form the last day follows the rule of the account until the user touches it; a saved one follows only while it is what the rule gave and has not passed - because what was typed wins (reviewer agreed). Alternatives: fill in once
- [2026-12-31 00:05] ASSUMED (review): What the user keeps after a last day is a decision of its own, never a new date written on what arrived - because a purchase typed late, an undo and a second keep then all come out right (reviewer agreed). Alternatives: change the date of the entries
- [2026-12-31 00:05] ASSUMED (review): When a rule is set or changed, the app asks once to date what is left without a date, and what is left with a date of the old rule that has not passed; a rule taken away leaves every date as it is - because an answer that names a passed date must keep its meaning (the reviewer refused the wider form). Alternatives: date everything again; future arrivals only
- [2026-12-31 00:05] ASSUMED (review): Removed writes one expense at once, with an undo, on the day after the last day, or later when a statement or a count already confirmed that day - because the bank books the loss then, and its file will match it. Alternatives: on the day of the answer; a form to fill in as before
- [2026-12-31 00:05] ASSUMED (review): When a purchase typed late shows that too much was taken off, the page of the account says how much and offers to correct it - because the entry was written by the app (finding of the reviewer). Alternatives: say nothing
- [2026-12-31 00:05] ASSUMED (review): It asks in the card of the amounts to check and on the page of the account, with a reminder the day after; one switch holds the reminders before and after - because it is one subject (reviewer agreed). Alternatives: a card and a switch of its own
- [2026-12-31 01:37] ASSUMED (review): The purchases and subscriptions the weekly review asks about are worked out from the ledger at each read; only answers are stored, and passing is stored as an answer that says nothing — because an app that was closed for a week must not owe questions. Alternatives: rows written ahead with prompt dates.
- [2026-12-31 01:37] ASSUMED (review): A large purchase that settles a date of a series is not asked about, only the use of that subscription is — because the user decided it once, not that week (ENG-036 rule 2). Alternatives: ask about both.
- [2026-12-31 01:37] ASSUMED (review): A subscription without a category is taken for a choice, and asked about; one in a fixed or essential category never is (GRD-008) — because the user called it a subscription and not a bill. Alternatives: ask only of a discretionary category.
- [2026-12-31 01:37] ASSUMED (review): The last day to cancel is also announced after one month of never, and then takes the place of the proposal about two months without use — because the spec named a low rating and the two cards would say the same. Alternatives: both cards.
- [2026-12-31 01:37] ASSUMED (review): On the card of an unused subscription the main button is I plan to cancel, It is cancelled comes before it — because nobody has cancelled yet when it appears. Alternatives: the order of the trial card.
- [2026-12-31 01:51] ASSUMED (review): WTH-002: a subscription whose first date is less than one period after the day it was typed is taken for one that runs already, since that day at the latest (a yearly one that renews in June is asked about from the month after it was typed); one whose first date is further away has not begun, nor has a trial — because a yearly subscription would otherwise wait up to a year before its first question, and a wrong question can be passed. Alternatives: only from the first date on; ask the user when it began
- [2026-12-31 01:51] ASSUMED (review): SUG-002/SUG-004: with the weekly review off, an old answer of never leads to nothing; when the last-day kind is off or paused, the not-used card takes its place — because a switch must stop everything it feeds (GRD-010). Alternatives: keep the last-day card
- [2026-12-31 01:59] ASSUMED (review): A subscription that was over and began again is asked about from its new first date on, when the gap is longer than one of its periods; a date that only moved leaves no gap - because the second review showed months nobody could use it in (ENG-036 rule 5). Alternatives: its first date ever (asks about months it was over).
- [2026-12-31 01:59] ASSUMED (review): For 90 days after the user answered the last day to cancel of a subscription, the card that says it is not used stays away too - because it would ask the same in other words (SUG-004 says so). Alternatives: ask again once the date is over.
- [2026-12-31 01:59] ASSUMED (review): Suggestions of a kind that is switched off or paused wait as they are instead of expiring - because one put off to a day was lost when the pause was undone (ENG-018 rule 7). Alternatives: expire them.
- [2026-12-31 01:59] ASSUMED (review): INS-006 is one card for the last 30 days, a sum per currency with every fee, unknown costs counted apart; INS-005 and INS-006 share one switch - because a PICK reviewer agreed with both, with corrections that were taken. Alternatives: one card per conversion, a switch each.
- [2026-12-31 01:59] ASSUMED (review): INS-011 comes in two parts now (entries without a category, cash not counted) and stays open for the coverage of bank files, which waits for WPK-014 - because a PICK reviewer agreed. Alternatives: wait for all three.
- [2026-12-31 02:36] ASSUMED (review): A fee estimated from the reference rate is no known cost: the conversion that has one is counted among those whose cost is not known yet (INS-006, ENG-003) - because comparing an estimate made with the reference to the reference says nothing. Found by the reviewer of 6644ceb. Alternatives: add it as if it were sure.
- [2026-12-31 02:36] ASSUMED (review): The texts that said 'better than the reference' and 'overspent' now say a difference and a limit, and days and counts are filled in by the engines - because the guards of GRD-001, GRD-003 and GRD-013 refuse the old ones. Alternatives: exempt them.
- [2026-12-31 02:36] ASSUMED (review): WPK-034 and the three new insight cards are sent in one APK - because one review and one check read them together. Alternatives: two APKs.
- [2026-12-31 02:36] ASSUMED (review): After 'entries without a category' is put away, it comes back at ten more than were counted then, even if all were sorted in between - because this is what INS-011 says; the reviewer proposes to forget it once the count falls under 11, told to the user. Alternatives: that proposal.
- [2026-12-31 02:55] ASSUMED (review): WPK-035: one page in the settings lists the months from the one before to twelve after, and any other on demand; a month moved to where the calculation puts it is no longer moved; a start that would make a month shorter than 29 days or longer than 30 is shown and cannot be taken - because ENG-031 rule 2 allows no other. Alternatives: a date picker, which lets an impossible day be chosen.
- [2026-12-31 02:55] ASSUMED (review): WPK-035: no month name is a judgement: the French and English names are those of the public locale data, and the date is worked out from the civil day, not from sunset - because ENG-031 rule 4 says so and the page says that an authority may say another day. Alternatives: names as said in Tunisia (one line each in the texts).
- [2026-12-31 04:06] ASSUMED (review): The reminder of the end of a lunar year names neither zakat nor an amount, whatever was chosen for the others (NTF-012) — because a locked phone shows it to anyone; one reviewer agreed. Alternatives: name zakat; no reminder.
- [2026-12-31 04:06] ASSUMED (review): Zakat: on the due day itself a total below the threshold means nothing is due, under both rules; a due day without a rate still ends its year, and only its sum waits (ENG-032 rule 5) — because the record needs the total of that day. Alternatives: carry the total of the day before.
- [2026-12-31 04:06] ASSUMED (review): Zakat: a year can be kept from the day after its due day (ENG-032 rule 9) — because the total of a day can change until it is over and a record never changes. Alternatives: keep it on the day itself.
- [2026-12-31 04:06] ASSUMED (review): Zakat: 'already settled' is a start typed on the due day, without a record, and hides the years before it (ENG-032 rule 7) — because the app cannot know what was paid before it was used. Alternatives: a record without an amount.
- [2026-12-31 04:06] ASSUMED (review): Zakat: a day before an account is known can start a year when the others are enough and no debt is missing, and breaks none (ENG-032 rule 8) — because an unknown balance is not a fall. Alternatives: look at nothing before every account is known.
- [2026-12-31 04:06] ASSUMED (review): Zakat at a glance: the line of its page among the settings says the day, never a sum; nothing on the first page — because DCN-031 keeps the total on one page. Alternatives: a card on the first page; nothing at all.
- [2026-12-31 04:06] ASSUMED (review): Zakat: both calendars are always shown on its page, even when Hijri dates are switched off — because the year is counted in that calendar. Alternatives: follow the switch.
- [2026-12-31 04:42] ASSUMED (review): The simulated household keeps its own books, and the app is compared with them every day; one year on every change, fifty new ones each night on the default branch only - because docs/spec/06 10.2 asks for both, and fifty on every change would add 10 minutes to each. Alternatives: fifty on every change.
- [2026-12-31 04:42] ASSUMED (review): The speed test asks the computer for a portion of the time that NFR-001 gives a phone, and takes the shortest of five runs - because a phone cannot be measured here and a loaded build server must not fail for its load. Alternatives: no test before a real phone; the median.
- [2026-12-31 04:45] ASSUMED (review): The panel of milestones B, C and D reads commit 2f1cce3, and its reviewers run on opus - source: the default of the certify skill. The simulated household has no reviewer of its own before: the panel reads it. Alternatives: one gate reviewer first.
- [2026-12-31 04:57] ASSUMED (review): what can be spent (ENG-009): the days end at each counted-on income of the next 45 days, and once more on day 45, and the end that leaves least gives the figure - because the milestone review showed that an income of 20 euros in two days made the rent money look free, and a PICK reviewer agreed with this repair and asked for the last end and the least of a varying salary. Alternatives: leave the rule; count only an income above a size that somebody has to choose.
- [2026-12-31 05:47] ASSUMED (review): What can be spent (ENG-009): the amount a day is the most that can go every day until the end of any of its windows, so that no later bill falls short - because 500 euros with 100 to come in two days read as 250 a day and left 10 for four weeks. PICK reviewer agreed, and asked that the page lists what the longer days rest on, that the first page and the purchase to try say until when. The amount a day gets lower than before when the days after the next income are tighter; the total does not change. Alternatives: divide by the days until the next income as before.
- [2026-12-31 05:47] ASSUMED (review): A transfer between two own accounts that has yet to leave and arrives on a later day is missed by the 45 days between the two, and changes nothing of what can be spent - because it comes back. Alternatives: take it off until it arrives.
- [2026-12-31 05:47] ASSUMED (review): A series that has ended but still owes a date keeps asking for the rate of its currency - because that date still counts. Alternatives: ask for none.
- [2026-12-31 06:17] ASSUMED (review): With no income within 90 days, what can be spent also looks at day 45 when something is to be paid between day 30 and day 45 (ENG-009 rule 1, vector 10) — because a panel reviewer proposed it and showed that a rent due in 31 days was not seen, while the page of the 45 days showed it. Alternatives: 31 days; always 46 days.
- [2026-12-31 06:17] ASSUMED (review): A form opened before its transaction was changed elsewhere (a reminder's button, a bank file) is refused when it is saved, and says so — because saving it would undo the newer change without a word (panel round 2). Alternatives: merge the two; overwrite, as before.
- [2026-12-31 06:17] ASSUMED (review): What a reminder's button did, or could not do, is said in a dialog when a form or a sheet covers the page — because a message under it was never seen (panel round 2). Alternatives: a message once the form is closed.
- [2026-12-31 06:17] ASSUMED (review): Archiving an account or a category, and stopping zakat, ask first when something typed on the page cannot be kept — because the page closes and the text was lost (panel round 2); every other form already asks. Alternatives: none passes that rule.
- [2026-12-31 06:45] ASSUMED (review): Older forms: a form of a series, an account or a zakat line that was changed elsewhere since it was opened is refused with a sentence, as an entry already was; nothing typed is lost, the form stays open. Because saving it would silently undo the newer change (panel round 3, app). Alternatives: merge field by field; let the last one win. Left out: the forms of a limit and of a category, which cannot be left open behind a reminder
- [2026-12-31 06:45] ASSUMED (review): What a reminder's button did, or could not do, is said over an open form or sheet, in a dialog with the same actions. Because a message under it was never seen (panel round 3, app). Alternatives: close the form; say it when the form closes
- [2026-12-31 06:45] ASSUMED (review): When what can be spent is short, no amount a day and no amount left today is shown, on the page and in Can I afford it: 0,00 a day beside a missing amount said the same thing twice, the second time as if it were an allowance (panel round 3, screens). When something was spent today, a line beside the amount a day says how much it takes in. Alternatives: show 0,00
- [2026-12-31 06:45] ASSUMED (review): A purchase that only takes some of the reserve says that less than the reserve may be left, not that money may be missing: missing is kept for a balance below zero (panel round 3, screens). Alternatives: one sentence for both
- [2026-12-31 06:45] ASSUMED (review): NFR targets that no test can close here (a real phone: cold start, the add button, scrolling, airplane mode, a phone that never runs the background task) are listed as open in 07 WPK-040, which stays not done. Because a figure of this computer proves nothing about them. Alternatives: count them as done on the computer's figures
- [2026-12-31 07:57] ASSUMED (review): The reserve is there to be used: when it covers what is missing, the first page says how much of it is taken, without the word missing and without red; once it is used up, what is said to be missing no longer includes it (round 4, screens 1; basis: OBL reserve ruling, wording rule of 05 SCR-002). Alternatives: keep one red sentence for both.
- [2026-12-31 07:57] ASSUMED (review): When a payment has no rate, only what is counted is said to be covered, with the number of payments beside it (round 4, screens 2; basis: ENG-009 rule 3, the screen says so). Alternatives: hide the sentence.
- [2026-12-31 07:57] ASSUMED (review): The zakat page says how many amounts to check its total leaves out, and only those of the days of a year for that year (round 4, money 2; basis: ENG-035 rule 4). Alternatives: count the estimates in the total.
- [2026-12-31 07:57] ASSUMED (review): Archiving an account and dating what is there are one action with one undo, offered once the form is closed (round 4, app). Alternatives: two messages, of which the second hides the undo of the first.
- [2026-12-31 08:30] ASSUMED (review): When nothing is due in the next seven days but a payment of before today is still open, the first page says so and how many, in place of nothing to pay; the figure of the seven days still leaves them out — because the amount to spend above already takes them off, and INS-010 counts from today. Alternatives: add them to the figure; leave the sentence.
- [2026-12-31 08:30] ASSUMED (review): A balance typed from a statement is taken above zero while the first balance of the account was never given (below zero for a loan), and its sign no longer moves when lines are ticked — because a missing first balance made the purchases alone look like a debt. Alternatives: ask the sign each time.
- [2026-12-31 09:19] ASSUMED (review): First day of the week: one setting, kept with the owner; it moves the weeks of the days ahead, of the usual week and of the suggestions. A weekly budget keeps its own day and only a new one starts on it — because moving the periods of a budget would rewrite its past ones. Alternatives: move the budgets too; no setting.
- [2026-12-31 09:19] ASSUMED (review): Settings are grouped under nine titles in the order of 05-ux SCR-022 — because the page had grown to one list of fourteen lines. Alternatives: leave the list; pages in pages.
- [2026-12-31 09:19] ASSUMED (review): Insights with nothing to show says how far the learning is (weeks of 4, purchases of 20), for the currency known best — because SET-003 asks a learning state to say what is missing. Alternatives: one line for each currency.
- [2026-12-31 09:21] ASSUMED (review): Step 2 (month in review, goals) is not started ahead of the user — because DCN-005 rules that it comes after about a month of real data and the order agreed on 2026-12-30 08:49 puts the import screens, then the detection of recurring charges, first; a fresh reviewer said ASK. Alternatives: month in review now, as a page of its own or as a part of the month page.
- [2026-12-31 09:43] ASSUMED (review): The text of a calendar stops growing at 1.3 — because its seven columns have no room for more: at 2.0 each day showed its first figure only, and a wrong day could be picked. The pencil on it types the date instead. Alternatives: open on the typed date with large text; a list of days.
- [2026-12-31 11:07] AGREED: Fact registry: the results of the engines count as the list of facts of DCN-006; ENG-017 is reworded and WPK-030 is built. Alternatives: a list of keys on top.
- [2026-12-31 11:07] AGREED: A bill registered after weeks of ordinary entries: the calculation stays, and the page of the new bill says that the days ahead may look short for some weeks. Alternatives: take the past payments out of the usual week; say nothing.
- [2026-12-31 11:07] AGREED: A purchase within the limits but above what is left on an account set to 'Stop me': it is saved, and a line says so while it is typed ('more than the 10 EUR left on it in the app'). Alternatives: stop with 'It was really paid'; save without a word.
- [2026-12-31 11:07] AGREED: A payment that looks like an open bill: the bill counts as to be paid until the user says it is the one, as today. Alternatives: count it as paid at once.
- [2026-12-31 11:08] AGREED: 'Entries without a category', put away: once 10 or fewer are left the app forgets that it was put away, so the card comes back at 11; while nothing is sorted it still waits for 10 more. Replaces the ASSUMED entry of 2026-12-31 02:36. Alternatives: keep it silent until ten more; never again.
- [2026-12-31 11:08] AGREED: The changes these answers ask for are built after the user has landed the branch, first thing in the next session. Alternatives: build them now.
- [2026-12-31 13:25] AGREED: A receipt that prints two ways to pay proposes the split between two accounts, filled in as 'Take the rest from'; the accounts are chosen the first time and remembered; nothing is saved before the user confirms (CAP-007).
- [2026-12-31 13:25] AGREED: A receipt shared as a PDF is read too, after photos: its own text when it holds one, else as a photo (CAP-007).
- [2026-12-31 14:25] AGREED: Calendar of the month: a List / Calendar switch in Operations; past days show what was spent and received, coming days what is planned, in another style; a day opens its entries below; the list stays.
- [2026-12-31 14:25] AGREED: What can be gathered: one page, by a date or for an amount, always a range, up to 12 months, with a 'what if I spend less' line; it can be kept as a goal.
- [2026-12-31 14:25] AGREED: New ideas to build: Seasons (Ramadan, Aid, back to school, summer, by the Hijri year where it applies), Prices of products read on tickets, Warranty and return dates on a ticket.
- [2026-12-31 14:25] AGREED: Order: ticket photos, then the calendar, then what can be gathered, then PDF tickets and the new ideas; an APK after each.
- [2026-12-31 14:35] AGREED: Envelope for any event (trip, wedding, move): a name, dates, an amount if wanted; new expenses in its dates are proposed and can be left out, planned bills never fall in it; one total in two currencies and a daily pace. After the calendar.
- [2026-12-31 14:35] AGREED: More ideas to build: lent and borrowed (no expense, no income), which card now (own accounts only), paid in 3 or 4 times, sent to family, why this month differs, yearly costs put aside. Not chosen now: the home-screen widget, the list of tickets against bank lines.
- [2026-12-31 14:35] AGREED: Pictures of every page of the final app, without exception, with invented figures, for the user to look at and comment on while the work goes on.
- [2026-12-31 15:42] ASSUMED (review): The reader of receipts on Android is Tesseract4Android 4.9.0, taken from JitPack for that one group, pinned by its checksum, through a small channel of our own — because 06-architecture §6.2 already names that library and that channel, and it is published nowhere else. Alternatives: tesseract_ocr 0.6.0 (takes the same library from the same place), the reader of Google (sends usage figures).
- [2026-12-31 15:42] ASSUMED (review): The page that asks where the paper is shows only when the paper was not found in the photo, or when the user asks to cut it again — because CAP-007 allows two taps after the photo. The pictures of the final app show it each time. Alternatives: always show it.
- [2026-12-31 16:50] ASSUMED (review): The first app with receipts goes out before the photos are in the backup; the pages of the backup and of the export say so as soon as a photo is kept — because what was read is in the backup, and the user waits for receipts first. Alternatives: hold the app until the backup carries photos.
- [2026-12-31 17:12] ASSUMED (review): A receipt whose date was not found proposes today and says so until the user picks a day — because CAP-007 acceptance 2 asks for two taps and acceptance 3 forbids a silent guess. Alternatives: an empty day that must be filled
- [2026-12-31 17:12] ASSUMED (review): When both card payments of one receipt are in the ledger, the user is asked and both stay as they are — because completing one would count the purchase twice (CAP-007 acceptance 6). Alternatives: joining the two in one split purchase
- [2026-12-31 17:12] ASSUMED (review): A receipt photo that was kept with an entry stays when the receipt is moved to another entry, whatever the setting — because the user had kept it and nothing asked to delete it. Alternatives: follow the setting of that moment
- [2026-12-31 18:09] AGREED: For whom an expense was paid: one optional name per expense, that only says who it was for (what a person owes stays with Lent and borrowed, with the same names). Stored on each part. Expenses only. Built right after the receipts APK, before the calendar. Alternatives: a switch 'they pay me back' now; tags; several names in equal shares; income too.
- [2026-12-31 18:10] AGREED: One 'Répartir' for categories and people: each part has its amount, its category and an optional name, so two parts may have the same category; from the first version. Without a division, one name for the whole expense. Alternatives: two separate divisions; one name first, dividing later.
- [2026-12-31 20:04] AGREED: Receipts (WPK-017, first part): the app of a12ccc9 is sent (tables version 22, now frozen), and one more review follows, a sixth one, at the user's word: they test it while it is reviewed.
- [2026-12-31 20:26] AGREED: PDF receipts and the layouts of four more shops (Auchan, Leclerc, Intermarché, Leroy Merlin) come right after "For whom", before the calendar.
- [2026-12-31 20:26] AGREED: A discount follows the article it is printed for, when that is certain; otherwise it stays in the main category and the page says so. This changes CAP-011 acceptance 2.
- [2026-12-31 20:26] AGREED: Of a PDF receipt the app keeps the real PDF, sealed on the phone, with a size limit; the setting to keep receipt photos covers it; photos and PDFs join the backup together. A PDF with a password, Word files and e-mails are not taken: a screenshot is.
- [2026-12-31 20:52] ASSUMED (review): A receipt PDF is read with PDFium (packages pdfium_flutter 0.4.4 and pdfium_dart 0.4.5, MIT; PDFium BSD), on every phone - because CAP-007 acceptance 12 asks for the text of the file itself, Android gives it only from version 15 and the app starts at 7; measured on three real shop PDFs: every shop, day, total, article, discount and tax right, against damaged names and a lost shop when the page is drawn and read. The files are pinned by SHA-256. Cost: 3.4 MB more to download. Alternatives: Android's own page drawing plus the receipt reader (nothing added, names damaged); the version published 2 days ago (too young)
- [2026-12-31 21:33] AGREED: Money Manager: the history is imported once every tool it needs exists (Lent and borrowed first), before « What can be gathered », Seasons and Prices. From the .mmbak backup, a fresh one sent on that day. Replaces « after the bank files » of 2026-12-30
- [2026-12-31 21:33] AGREED: Money Manager: the 220 categories are regrouped to about 40, proposed by the app and confirmed on one page before anything is written; the old name stays readable on each entry
- [2026-12-31 21:33] AGREED: Money Manager: a « Différence » entry is a correction the user wrote when the app and the bank did not agree, cause unknown: not a purchase
- [2026-12-31 21:33] AGREED: Money Manager: a category that bears the name of a person is money given to that person, not something bought
- [2026-12-31 21:41] AGREED: Money Manager, order: PDF receipts, calendar, Lent and borrowed, events, the import, then What can be gathered, Seasons, Prices
- [2026-12-31 21:41] AGREED: Money Manager: money given to a named person is spending, not a transfer; what they bought is not known
- [2026-12-31 21:41] AGREED: Money Manager, loans: one page with one line per person (given, came back) and « settled », « still owed », « it was a gift »; everything starts as settled, gifts for a birth as gifts, the largest first. What was lent and given back cancels out only when it is certain, and both entries stay readable and can be separated again
- [2026-12-31 21:41] AGREED: Money Manager stays the source of truth until the import: the user types in both, and what is in this app until then is a test. A fresh backup is given on the day of the import
- [2026-12-31 21:46] AGREED: New tools chosen from the habits seen in Money Manager: a « to check » mark with its list; an account that is free only if its card pays at least once in the month, with a reminder; a monthly check of the accounts; a stay abroad that is noticed and offers an event; the price history of a bill, filled from notes; the costs of the car from pump tickets
- [2026-12-31 21:46] AGREED: Money Manager: money given to a named person goes to a category of its own, with « for whom »; what the user paid and described goes to the right category
- [2026-12-31 21:47] AGREED: Order after PDF receipts: calendar; one payment a month + « to check »; Lent and borrowed; events + a stay that is noticed; the import of Money Manager; monthly check + price history of a bill; What can be gathered; Seasons + Prices; then the rest (which card now is built with one payment a month), the costs of the car last. The list before the import is closed: a new idea goes after it unless the user says otherwise. Each reminder has its own switch
- [2026-12-31 21:47] AGREED: Day of the import: Money Manager wins. The test entries of this app are removed, after a backup and a yes of the user on that day; accounts, limits, budgets, repeating entries and names stay; a receipt and « for whom » go to the matching entry
- [2026-12-31 21:47] AGREED: The switch to this app alone: two weeks with both after the import, with an end of month inside; the balances of the accounts must be equal in both apps for 14 days, else the cause is found and the two weeks start again
- [2026-12-31 21:57] AGREED: Dates: three choices in the settings (both at first, normal only, Hijri only). With Hijri only the titles of days in lists are Hijri, and a bill to pay, the day picked in an entry and exports keep the normal date too
- [2026-12-31 21:57] AGREED: When both dates are shown, today and yesterday are written with the word and both dates: « Aujourd'hui, jeudi 31 décembre · 21 rajab 1448 »; before, the normal date was missing on these two days
- [2026-12-31 21:57] ASSUMED (review): A file that another app shares is received by a small channel of our own (SharedFile.kt), and receive_sharing_intent leaves the app - because its source copies the file under the name given by the other app, which can overwrite files of this app, reads on the main thread, has no size limit and takes file paths. Alternatives: keep it and clean the name afterwards (too late: it is written before our code runs); share later
- [2027-01-01 00:22] AGREED: Hijri dates in Arabic letters: a setting, Latin letters first; the digits stay 1 2 3 (user, 1 January)
- [2027-01-01 00:22] AGREED: The app in Arabic is not needed: French and English only, taken out of the plan, can come back (user, 1 January)
- [2027-01-01 00:22] AGREED: No sixth review of the PDF receipts, the shops, sharing and the dates: the user tests with their own receipts and sends many more from 2 January on, each filed and answered: supported or not
- [2027-01-01 02:03] ASSUMED (review): WPK-057: only a payment the user said was by card, one the text of the bank tells, or one with the same answer as before ends the reminder; the app asks about the others on the page of the account - because LED-018 says an unknown payment never ends it by itself. Alternatives: count each expense of the account as a card payment, which would stay silent for a direct debit and cost the fee.
- [2027-01-01 02:03] ASSUMED (review): WPK-057: the switch Paid by card starts on, off for bank fees and for a bill taken automatically, and is not shown where the text of the bank tells it - because the user types mostly card purchases in such an account and always sees it before saving. Alternatives: start off, which asks a tap for each purchase.
- [2027-01-01 02:03] ASSUMED (review): WPK-057: reminders on the 20th and five days before the end of the month, no figure in the setting, the cost only when amounts may be shown - because the 20th was proposed to the user on 2026-12-31 and a bank can count a payment some days later. Alternatives: a day chosen for each account.
- [2027-01-01 02:03] ASSUMED (review): WPK-057: Which card orders by money that will be lost, then a card to use this month, then limited cards, then the order of the user, and is offered only when the first one has a reason - because a list without a reason says nothing. Alternatives: always show it.
- [2027-01-01 02:03] ASSUMED (review): WPK-057: To review is a mark on an entry with a page of its own, opened from the list and the calendar; saving only the mark or the answer about the card asks nothing about a statement - because neither changes an amount. Alternatives: a filter only.
- [2027-01-01 04:20] ASSUMED (review): WPK-058: a loan is one entry of an account with the built-in transfer category and a person, and a mark of its own - because a transfer is already left out of every sum of expenses and income, so nothing new has to learn to skip it. Alternatives: a kind of entry of its own; an account for each person.
- [2027-01-01 04:20] ASSUMED (review): WPK-058: what cancels what is worked out each time, never stored, and only when one single loan has exactly that amount - because the user asked to group them only when 100 % clear and to keep a trail. Alternatives: store the pairs; match the nearest amount.
- [2027-01-01 04:20] ASSUMED (review): WPK-058: a gift is a whole loan of which nothing came back; what is left of one that came back in part is settled, not spent - because a part has no entry of its own to become an expense. Alternatives: divide the entry.
- [2027-01-01 04:20] ASSUMED (review): WPK-058: an entry that is repaid, pays a bill, is shared by two accounts, has a fee, paid a zakat or comes from a count cannot become a loan, and the form says why - because each of these has another meaning that a loan would lose. Alternatives: drop the link without a word.
- [2027-01-01 04:20] ASSUMED (review): WPK-058: the line of the loans is among the accounts, apart from every total - because what is owed is not money the user has (ruling of 31 December: no expense, no income). Alternatives: count it in the wealth; only on the home page.
- [2027-01-01 04:20] ASSUMED (review): WPK-058: a loan is not offered while a receipt is read or a bill is paid, and the first loan does not start the history of the months - because neither is a purchase or a habit. Alternatives: offer it everywhere.
- [2027-01-01 04:20] ASSUMED (review): WPK-058: in French a loan that came back says Vous a rendu, never Revenu - because Revenu is the word for income in the same app. Alternatives: Rembourse.
- [2027-01-01 04:20] ASSUMED (review): WPK-057: the fourth review found five small faults (P3): the two that could write or read something wrong are fixed with the loans (an answer about a card kept on another account; two bank texts about the fee of a card), three are accepted - because none can lose or miscount money. Alternatives: a fifth review.
- [2027-01-01 06:27] ASSUMED (review): WPK-059: an event has a last day, which can be moved - because its daily pace and its proposals need one. Alternatives: an event without an end.
- [2027-01-01 06:27] ASSUMED (review): WPK-059: each event has a switch for being proposed (on at first) and one for staying out of what is usual (on at first) - because a wedding or a move at home would be proposed for each loaf of bread, and because a trip is no habit (LED-013). Alternatives: one rule for all kinds.
- [2027-01-01 06:27] ASSUMED (review): WPK-059: what is planned for an event is shown with what is left of it, and not taken off what can be spent - because the ruling asks for a total and a pace only, and a reserve changes a figure the user trusts. Alternatives: set it aside from the day it is planned.
- [2027-01-01 06:27] ASSUMED (review): WPK-059: a usual week is made of the weeks before a long trip when those of the trip say nothing - because the reviewer of the design recommended it (a month away would empty the estimate). Alternatives: weeks at zero; no estimate until a month after the return.
- [2027-01-01 06:27] ASSUMED (review): WPK-059: a stay is told from five expenses on three days in one other currency, once half a year of twenty expenses says which one is usual; those of a bill are no stay - because less would be said after one purchase on a foreign site. Alternatives: the country of the phone, which the app does not read.
- [2027-01-01 06:27] ASSUMED (review): WPK-059: a deleted event leaves its expenses where they are, and two events are never joined - because nothing an event says may change an account. Alternatives: ask what to do with them.
- [2027-01-01 08:27] ASSUMED (review): WPK-059: the save button names the event that is proposed, and its second line grows with the text size up to 1.3 only - because the chip can be out of sight when the button is touched (reviewer), and a larger line hides the amount that is typed. Alternatives: scroll the form to the chip.
- [2027-01-01 08:46] ASSUMED (review): ENG-016 rule 3: a week is one of an event when more than half of what was bought in it, in every currency and from every account, was at the event - because a trip paid in dinars left the euro weeks at zero, and after six weeks no estimate was left (reviewer, shown by a test). A bill and a fee are no purchase there. Alternatives: judge each currency alone (the fault); look at the dates of the event only (a wedding of one day would take the whole week).
- [2027-01-01 11:46] ASSUMED (review): import, what a correction is: a balance corrected in the other app is an entry of its own built-in category, made when it is first needed; the month shows their net sum on one line; a double taken out and the gap of an unequal transfer are corrections too; a correction keeps no payee, person or event, and can be neither copied nor repeated — because the ruling says 'not explained, not spending' and every balance must stay equal. Alternatives: count them as spending; leave them out and let balances differ.
- [2027-01-01 11:46] ASSUMED (review): import, what goes out: every entry typed here as a test goes out, with starts of loans, cash counts and amounts kept on an account; what the user added to one that is also in the file goes to its row (receipt, payee, person, parts, tags, note, event, paid date) — because of the ruling 'Money Manager wins'. Ratings, zakat, covers, fees and repayments of such an entry are only listed. A backup newer than the last change is needed first. Alternatives: keep both and ask entry by entry.
- [2027-01-01 11:46] ASSUMED (review): import, proposals: texts of three words or fewer under a person or no category are sorted by the lists of names; gifts received go to other income and gifts made to gifts; accounts are joined by same name and currency; an account is cash, savings or card when its name says so; repeating entries from the day of the import on; habits from May 2023; an imported event proposes nothing — because each is shown on a page before anything is written. Alternatives: ask each one.
- [2027-01-01 11:46] ASSUMED (review): import, the answers are kept on the phone after the import, so an undo does not cost them; the reasons of what stayed out are listed before the import, only their number after — because whoever undoes to change one answer would have to give all again. Alternatives: erase them after the import, as the first design said.
- [2027-01-01 11:46] ASSUMED (review): import, undo: it takes back cash counts, kept amounts and settled loans made since and says so; it waits for a statement that brought a taken-out line again; the undo of a statement older than the import is refused while the import is there; only entries the file does not hold can be brought back one by one — because the ledger must be what it was. Alternatives: refuse the undo as soon as anything was added.
- [2027-01-01 11:46] ASSUMED (review): import, scope: the backup has a rule of its own (ENG-043); the tables of other apps (ENG-027) come later; the other app's short text is the title of an entry that has no payee; the first steps of Home offer the import until one is there — because a backup holds transfers, repeats and identifiers that a table does not. Alternatives: read the Excel export.
- [2027-01-01 12:27] AGREED: The import of Money Manager gets one more round (the sixth), two reviewers on the fixes of round five only, before its app is sent
- [2027-01-01 12:58] AGREED: Prices, names: the app proposes a full name for a product that a ticket cuts short, and the user can always correct it; what they corrected is remembered for that shop. The readings of 1 January hold for now and are tuned with each new ticket
- [2027-01-01 12:58] AGREED: Prices, sizes: a size that the ticket does not print is asked once for each product and shop, then remembered and easy to change; where the ticket gives a unit price the app works out what it can and proposes it, never silently
- [2027-01-01 12:58] AGREED: Prices, same product: grouped by kind, the brand, shop, date and price per kilo written beside each; facts only, never an advice to buy
- [2027-01-01 12:58] AGREED: Prices, discounts: the price paid counts, the normal price is written beside it
- [2027-01-01 13:36] AGREED: Prices, message: after a ticket is validated, one short summary in the app says as facts what was paid and a lower recent price with its shop and its date; its own switch; no notification. An exception to GRD-008 that the user asked for
- [2027-01-01 13:36] AGREED: Prices, savings: one line a month, same kind and size, prices under 3 months old, worded as a difference with the lowest recent price, never as money lost or saved; it opens the list behind it; nothing when there is too little
- [2027-01-01 13:36] AGREED: Prices, no ticket: tickets first; then an optional part of the expense form, closed by default, to give a product, a quantity and a price
- [2027-01-01 13:36] AGREED: Order changed: monthly check of the accounts and prices of a bill, then Prices, then What can I gather, then Seasons. An app after each
- [2027-01-01 14:07] AGREED: Prices, matching: a ticket line with the same text at the same shop (and brand) adds its price by itself; a new text or a new shop is proposed once, confirmed by the user, then remembered. A price that jumps a lot is asked.
- [2027-01-01 14:07] AGREED: Prices, catalogue: a list of every product bought through the app, no shopping list. Each line: the last price paid and where, and the lowest known and where; one only when they are the same; no more, to stay readable. Lowest known = the lowest among the last price of each shop, so an urgent dear purchase or an old price misleads nobody. A touch shows every brand, shop, date, price and discount.
- [2027-01-01 14:07] AGREED: Prices, catalogue: normal prices are compared, a discount is shown beside on the page of the product. Expenses still count what was paid.
- [2027-01-01 14:07] AGREED: Monthly check: the card of the first page shows from the 3rd; the reminder exists and is off until the user switches it on.
- [2027-01-01 14:07] ASSUMED (review): Monthly check: an account is checked by its last statement or count, or a known opening balance; no new table, a setting for the month put off and one for the switch of the card; prices found before a bill was followed are said to be found; an estimate is no price. Basis: the independent review of the design, 2027-01-01.
- [2027-01-01 15:17] AGREED: Money Manager import, two doors: its first page offers « clean start » (each account begins with its true balance of today as one sum, and who still owes or is owed; no old entry comes in) and « my history » (everything, corrected first, and the day from which the app learns, or nothing at all). One can be undone and the other taken later with the same file. Not wanted: every old entry in one category (user, 1 January)
- [2027-01-01 15:17] AGREED: Money Manager import, removing: whatever the user removes before the import (an account, a category, a person, a group of entries) goes into the starting sum of its account, so that the balance of today stays true; a past balance may differ (user, 1 January)
- [2027-01-01 15:17] AGREED: Money Manager import, corrections: rename, merge several and remove several in every list, in two steps: accounts, categories and loans first, then everything else; the proposed groups stay the starting point (user, 1 January)
- [2027-01-01 15:17] AGREED: Order changed: the app of the monthly check, then these changes of the import, then Prices from tickets, then What can I gather, Seasons and the rest (user, 1 January)
- [2027-01-01 17:48] ASSUMED (review): A photo of a ticket is read once, after its lines of print are made level and the picture is sharpened; no second reading — because on 63 pictures (7 real tickets, each in 9 ways) one reading gives the right total on 63 (59 today) and the right day on 47 (21 today) with no wrong one, while a second reading costs 3 to 5 seconds more and brought wrong totals back. Alternatives: level only; two or three readings compared; nothing
- [2027-01-01 18:23] AGREED: Monthly check, rare case left after five reviews (an amount typed just after midnight, then the phone goes back a day and the cash is counted again on that earlier day: it may say checked while the app's figure is wrong until the next count): leave it, write it in the known limits (question of 1 January 2027, 18:2x).
- [2027-01-01 19:01] AGREED: Shop of a ticket: several clues are compared (head, company line, website, card slip, a built-in list of big shops), and a name the user corrects is remembered by company or phone number; unsure = empty, never nonsense. — user, after the real test of 1 January
- [2027-01-01 19:01] AGREED: Names of articles: clear misreadings are repaired, a line can be touched to correct its name or price, the name is remembered for that shop, the text as printed stays stored
- [2027-01-01 19:01] AGREED: A button « Partager pour vérifier » on the page of a ticket: one file with the photo and the text that was read, shown first, sent by the user only. Weight, litres and count are shown with their unit price
- [2027-01-01 19:01] AGREED: Ticked lines AND the parts of Répartir: category, occasional, for whom; the user leans to the event too and asked to be asked again (not answered yet: event, one button, order of the next apps)
- [2027-01-01 19:05] AGREED: Ticked lines of a ticket and parts of Répartir: category, occasional, for whom AND event, behind one button « Modifier ces N lignes »; the value of the whole expense is the start value, a line changes only what differs. Order: App 1 ticket fixes, App 2 import in two doors, App 3 the four choices per line, then the price lists
- [2027-01-01 19:07] AGREED: Kinds of events: a ready list (Voyage, Fête, Naissance, Déménagement, Travaux, Ramadan et Aïd, Rentrée, Santé, Autre), plus the user's own; add, rename, hide, with icon and colour; total by kind and by year. In App 3, with the same change of the database
- [2027-01-01 20:23] AGREED: The cloud session stops here: everything committed and green, an app and the private files handed over, and the work goes on on the PC (user, 1 January evening)
- [2027-01-01 20:23] ASSUMED (review): ticket, shop: a list of big shops ships in the app; the number of a shop is its SIRET or a phone number, not the nine figures of the company, for two shops of one company are two; only a name the user said is remembered, never a proposal — because of the ruling 'clues + memory, never nonsense'. Alternatives: remember each name that was saved.
- [2027-01-01 20:23] ASSUMED (review): ticket, lines: a correction is written at once, before the expense is saved, and leaves the total alone; the price of a line that a saved expense holds in another category is not changed there; a count under its article belongs to it only when it makes its amount — because a correction must outlive the form and the ledger must not move by itself. Alternatives: keep it in the form until it is saved.
- [2027-01-01 20:23] ASSUMED (review): ticket, sharing: the file holds the photo kept (reduced) and the text that was read; of a PDF only its pages as pictures go, for the file itself may hold more than what is seen — because what goes must be what was shown. Alternatives: the PDF as the shop gave it.
- [2027-01-01 20:23] ASSUMED (review): import in two doors, grey cases (one reviewer agreed at the design): what was typed here later than the last row of the file stays; counts and 'not explained' lines go; closed accounts stay out of a clean start and can be taken in; accounts are joined in one currency only; what was owed before is one sum per currency; 'learn nothing' holds everywhere, so the usual week stays empty until four weeks and twenty purchases are there — because the balance of today must be true whatever is picked. Alternatives: ask each one.
- [2027-01-01 21:48] AGREED: Before landing, finish in the cloud: the import by two doors, the T-SHIRT fault in the names of tickets (one more review), and the photo of a ticket covered while amounts are hidden, with a touch to show it. One app at the end.
- [2027-01-01 22:10] ASSUMED (review): The cover of a ticket's photo while amounts are hidden: on the page of a saved ticket, the whole photo and the page to share, a PDF too; a touch shows all the amounts, as the eye does. The photo of the ticket that is being read stays readable — because what was read of it does (compared with the paper), and the ruling of 21:48 says one touch shows it. Alternatives: cover it there too; show the photo alone without the amounts.
- [2027-01-01 22:46] ASSUMED (review): In an import of the whole history, what was noted here as owed before the app, up to the last day of the file, goes, and each sum is shown before the yes — because Money Manager wins was ruled, and keeping it beside the repayments that go would bring a false debt back. Alternatives: keep it and let the user correct it.
- [2027-01-01 22:46] ASSUMED (review): Two accounts of the file that are each an account here already are not made one in the import; the page says how to do it (make one of them a new account first) — because the money of the second would stay beside the sum of both. Alternatives: close the second here by itself, which takes money the user may still want to see.
- [2027-01-01 23:26] ASSUMED (review): A person of an imported file is known by what in the file says it is them (a category of loans, a row, a category or a text that was for somebody), never by the name; who is here already keeps the name they have here, and the import page refuses to rename them or to make two of them one: that is done in the app - because by name alone two people who changed names were mixed up. Alternatives: by name (fault found by the second review), rename in both places
- [2027-01-01 23:26] ASSUMED (review): The clean start shows the list of gifts too, ticked as in the history - because a loan whose text holds a word of a gift was left out of what is owed without a word. Alternative: count every such row as a loan in a clean start
- [2027-01-01 23:26] ASSUMED (review): Typed balances and sums owed in all are asked again once an import was written; undoing an import takes back only what was said since it - because both were true at another moment. Alternative: keep them (fault found by the second review)
- [2027-01-01 23:53] ASSUMED (review): Import, when two people were made one in the app and only one of them still owed: the other's sum stays settled, until the user says of both what is owed — because ENG-043 rule 9 settles everybody the user did not mark. Alternatives: count both (a debt that was over comes back); ask again.
- [2027-01-01 23:53] ASSUMED (review): Import, 'these are several people' is always offered where the file has several names: who is here stays the one of that name, the others are made new — because a wrong 'same person' could not be taken back after an undo. Alternatives: only for who is not here yet (as before).
- [2027-01-01 23:53] ASSUMED (review): Import, clean start: a loan category removed in 'my history' is asked about there all the same, and the gifts of closed accounts are listed — because a clean start has no page that would show what is left out (ENG-043 rule 20). Alternatives: keep the removal and add a list.
- [2027-01-02 00:11] ASSUMED (review): Import, where only a part of what somebody owes is settled (two made one in the app), the page says 'Une partie est déjà réglée' and a touch on 'Encore dû' counts all of it — because the sum shown would otherwise not agree with what was lent. Alternatives: show the settled sum too.

## Formal Plan
1. Standalone repo: `git init -b master`, local identity, signing with personal key `0C537690706EB7F5`, `.gitignore`, README.
2. Research workflow: 5 parallel researchers → adversarial fact-check → roadmap and effort (`docs/research/*.md`).
3. This plan file and its Decisions Log.
4. HTML report `docs/report.html`, also published as a private claude.ai artifact.
5. Signed initial commit; public GitHub repo; push.
6. 6C certification (advisor), present the report, stop.

### Pass 2 — implementation-ready spec (approved 2026-11-29)

Goal: one modular spec in `docs/spec/` for a Flutter mobile app (Android first, iPhone supported). Foundations + MVP at
build-ready detail with the four intelligence pillars; v1 at feature level; v2+ as outline. No app code, no commits.

1. Evidence refresh: re-pin the SDK and every package against the current Flutter stable (pub.dev API); one adversarial
   research agent (sonnet) writes `docs/research/08-intelligence.md`; read `00-factcheck` in full, `07a` §6-7, `07b` §5 and
   §7-8, `05` §1-5, `02` §4-5 before the chapter that consolidates each.
2. `tools/spec_lint.py` first, seen failing. Checks: unique requirement IDs; phase, Android and iOS behaviour, acceptance
   criteria; `depends:` (an MVP requirement may not depend on a later phase); cross-references and table names resolve;
   `VERIFY` markers tied to a Foundations task with an exit criterion; no "TBD" in MVP scope; every intelligence item
   states its currency basis, minimum data and cold-start state.
3. `docs/spec/README.md` + `00-product.md`, then a SCOPE STOP: the MVP dependency closure of the four pillars with O/L/P
   hours and the new MVP total, ruled by the user before `01-requirements`.
4. Chapters in dependency order: `02-data-model` → `01-requirements` → `03-engines` → `04-intelligence` → second pass on
   `02-data-model` → `05-ux` → `06-architecture` → `07-delivery`.
5. Sabotage check on the checker (break one reference, see red, restore).
6. Repoint: `README.md` (the spec rules; `report.html` is the dated research report), banners in research `04`, `06`,
   `07`, this status block.
7. 6C certification and verification guide.

Hard limits the spec must carry as checked rules: no naming or ranking of providers or channels and no FX timing
signals; no tax or legal advice; French rule packs apply to FR-scoped spending only; "expense organiser" positioning;
every figure drills down to its transactions; numbers by code, words by model.

Rollback (nothing committed): `git checkout -- . && git clean -fd docs/spec tools docs/research/08-intelligence.md`.

### Pass 2b — amendment after the cut-off (rulings of 2026-11-29 20:49)

Resumed in a new session. The first session stopped on a usage limit with `05-ux`, `06-architecture` and
`07-delivery` unwritten; the checker's 188 findings were grouped on resume and are only TRACE (155), REF to the
undefined `VER` prefix (16), LINK to the three missing files (14) and FILES (3).

What the rulings change, in the order it is written:

1. `00-product`: `DCN-021` no paid service and no cloud model in any planned phase; `DCN-022` receipts in step 1
   (total plus optional lines); `DCN-023` migration import with a Money Manager (Realbyte) preset; `DCN-024` category
   suggestion without a model; amend `DCN-003`, `006`, `008`, `013`, `014`, `015`, P3, the pillar table, §5 and §5.1.
2. `01-requirements`: `CAP-007` rewritten for MVP-1; new `CAP-011` receipt lines, `CAP-012` import from another
   money manager, `CAP-013` Realbyte preset, `RUL-004` suggestion for an unknown payee; `CAP-002` and `TRU-003` gain
   Excel; `COA-007` and `ASK-003` move to Later.
3. `02-data-model`: `Receipt`, `ReceiptLine`, `CategoryWord`, `StarterWord`, `ImportAlias`; `Attachment` to MVP-1 for
   receipt photos; new enum values for `Transaction.source` and `TransactionSplit.category_source`;
   `ImportBatch.account_id` nullable for a migration; `Category.nature` default for imported categories.
4. `03-engines`: `ENG-005` gains the word and starter steps; `ENG-015` reads Excel; new `ENG-025` receipt reading,
   `ENG-026` category words, `ENG-027` migration import, `ENG-028` export and round trip. One cross-cutting rule:
   migrated history feeds baselines and learning only and never fires a live trigger.
5. `04-intelligence`: `GRD-015` becomes a real test (no cloud-AI dependency, no host outside the allow-list);
   `QRY-009` to Later.
6. Then the original steps: `05-ux`, `06-architecture`, `07-delivery`, checker to green, checker self-test,
   repoint, 6C.

Facts the amendment rests on and their grade:
- Realbyte export layout: one third-party page only, Realbyte's help returns HTTP 403. Treated as unverified; the
  preset is seeded data matched by header name, behind a verification task whose exit is "the owner's own file
  imports".
- ML Kit Text Recognition sends usage metrics and identifiers to Google with no off switch, and has no Arabic
  script (ML Kit terms and data-disclosure pages, opened 2026-11-29). The reader choice is therefore a ruling.
- `excel` and `spreadsheet_decoder` were last published in 2024; `.xlsx` is read with `archive` and `xml`.

Safety copy of the uncommitted work as it stood at resume: scratchpad `pre-resume-snapshot.tgz` (session
52ccc120), lost at the reboot of 2026-11-30 and replaced by the snapshot named in the Handoff section. The
repository is public: a real export or receipt sample must never be committed.

## Status
Repo: https://github.com/tmessaoudi-official/expense-manager (public, signed commits verified by GitHub)
Report published (private): https://claude.ai/artifact/Fbjg72qHCG87LW7pExhGe2

<!-- progress-block v1 -->
| # | Step | Size | State | Evidence | Files |
|---|------|------|-------|----------|-------|
| 1 | Repo + signing setup | S | done | 8541d98 | .gitignore, README.md |
| 2 | Research workflow | L | done | 8541d98 | docs/research/** |
| 3 | Plan file | S | done | 8541d98 | docs/plans/** |
| 4 | HTML report + artifact | M | done | 8541d98 | docs/report.html |
| 5 | Signed commit + public remote | S | done | 8541d98 | - |
| 6 | 6C certification + present | S | done | 5c222f6 | docs/report.html |
| 7 | France-Tunisia multi-currency research + report section | M | done | 64c683c | docs/research/07*, docs/report.html |
| 8 | Evidence refresh: versions, 08-intelligence, unread research | M | done | b1fccab | docs/research/08-intelligence.md |
| 9 | Spec checker, red first | S | done | dbdb7e5 | tools/** |
| 10 | Spec README + 00-product + MVP scope ruling | M | done | b1fccab | docs/spec/** |
| 11 | Spec chapters 01 to 07 | L | done | 25fdbef | docs/spec/** |
| 12 | Sabotage check + repoint old files | S | done | a8be30f | README.md, docs/research/** |
| 13 | 6C certification + verification guide | S | done | ce501c1 | - |
| 14 | Pass 2b: amend 00 to 04 for the 2026-11-29 20:49 rulings (no paid AI, receipts, migration import) | M | done | 25fdbef | docs/spec/** |
| 15 | WPK-001 Toolchain and builds | M | doing | 8de6a7d | tool/**, .github/** |
| 16 | WPK-002 Stack proof on emulators | M | doing | 3c2cf86 | docs/spec/07-delivery.md |
| 17 | WPK-003 Money, currencies, amount reader | L | doing | c034cf2 | packages/engines/** |
| 18 | WPK-004 Encrypted database | L | doing | 7e8903b | packages/store/** |
| 19 | WPK-005 App shell, French and English | L | doing | 03e7c10 | app/** |
| 20 | WPK-010 Ledger | L | doing | a18067f | packages/store/**, app/lib/ui/** |
| 21 | WPK-012 Quick add | M | doing | a18067f | app/lib/ledger/**, app/lib/ui/entry/** |
| 22 | WPK-011 Currencies | L | doing | be9112f | packages/engines/lib/src/fx/**, app/lib/rates/**, app/lib/ui/rates/** |
| 23 | WPK-013 Search, reconciling, cash, money expected back | L | doing | a6cf477 | packages/store/**, app/lib/ui/accounts/** |
| 24 | WPK-014 File import and the duplicate guard | L | doing | f119dda | packages/engines/lib/src/imports/**, packages/store/** |
| 25 | WPK-016 Categorisation, category words, starter list | L | doing | a6b30a0 | packages/engines/lib/src/categories/**, app/lib/ui/entry/** |
| 26 | WPK-018 Trust core and export | L | doing | affbee2 | packages/engines/lib/src/ledger/ledger_check.dart, app/lib/** |
| 27 | WPK-025 The result of each month, occasional expenses | L | done | 4cd1d03 | packages/engines/lib/src/ledger/month_result.dart, packages/store/lib/src/repositories/month_repository.dart, app/lib/ui/month/** |
| 28 | WPK-020 Budgets | L | doing | 592f207 | packages/engines/lib/src/ledger/budget_line.dart, packages/store/lib/src/repositories/budget_repository.dart, app/lib/ui/budget/** |
| 29 | WPK-022 Reminders | L | doing | 881fc2e | packages/engines/lib/src/reminders/**, packages/store/lib/src/repositories/reminder_repository.dart, app/lib/reminders/**, app/lib/ui/reminders/** |
| 30 | WPK-023 Foresight | L | doing | ad0bd6d | packages/engines/lib/src/foresight/**, packages/store/lib/src/repositories/foresight_repository.dart, app/lib/ledger/foresight.dart, app/lib/ui/foresight/** |
| 47 | WPK-033 Can I afford it? | M | done | f950d62 | packages/engines/lib/src/foresight/pocket_ahead.dart, app/lib/ui/foresight/afford_screen.dart |
| 48 | Whom an account belongs to (a label) | S | done | aa1f44d | packages/store/lib/src/tables/**, app/lib/ui/accounts/** |
| 49 | WPK-032 Suggestions and proof | L | done | 205355b | packages/engines/lib/src/coach/**, packages/store/lib/src/repositories/suggestion_repository.dart, app/lib/ledger/suggestions.dart, app/lib/ui/insights/** |
| 50 | WPK-026 Limits of an account | L | done | befb2ed | packages/engines/lib/src/ledger/account_limits.dart, packages/store/lib/src/repositories/covering.dart, app/lib/ledger/shares.dart, app/lib/ui/accounts/** |
| 51 | WPK-027 Money that works in some places, or until a date | L | done | 5e39ea4 | packages/engines/lib/src/ledger/last_days.dart, app/lib/ui/accounts/last_day.dart, app/lib/ui/entry/** |
| 52 | WPK-028 Amounts that are to be checked | L | done | 990c05d | packages/store/**, app/lib/ui/series/** |
| 53 | WPK-027 The rule of last days | L | done | 4502e1b | packages/engines/lib/src/ledger/expiry_rule.dart, packages/store/lib/src/repositories/expiry_repository.dart, app/lib/ui/accounts/** |
| 54 | WPK-034 Worth-it | L | done | bb7a036 | packages/engines/lib/src/coach/worth.dart, packages/store/lib/src/repositories/rating_repository.dart, app/lib/ledger/worth.dart, app/lib/ui/insights/review_screen.dart |
| 55 | WPK-035 Hijri dates | M | done | bb7a036 | packages/engines/lib/src/time/hijri.dart, app/lib/ledger/hijri.dart, app/lib/ui/hijri.dart, app/lib/ui/hijri_screen.dart |
| 56 | WPK-036 Zakat on money | L | done | 008cf8c | packages/engines/lib/src/zakat/**, packages/store/lib/src/repositories/zakat_repository.dart, app/lib/ledger/zakat.dart, app/lib/ui/zakat/** |
| 57 | WPK-040 The simulated household, speed, a killed import | M | done | d2a8429 | app/test/household/**, packages/store/test/import_killed_test.dart, .github/workflows/household.yml |
| 58 | WPK-019 Settings by section, first day of the week, what is still being learned | M | done | 5962330 | app/lib/ui/settings_screen.dart, app/lib/ui/calendar.dart, app/lib/ui/insights/insights_view.dart, app/lib/ledger/series.dart |
| 59 | FOR-008 The calendar of the month, Hijri months in Arabic letters | M | done | 4cd1d03 | app/lib/ui/entry/calendar_view.dart, packages/store/lib/src/repositories/month_repository.dart |
| 60 | WPK-057 A card to use each month, which card now, the mark to review | L | done | adb6f6a | packages/engines/lib/src/ledger/card_use.dart, packages/engines/lib/src/ledger/which_card.dart, packages/store/lib/src/repositories/card_use_repository.dart, app/lib/ui/accounts/card_use.dart, app/lib/ui/entry/which_card.dart, app/lib/ui/entry/to_review_screen.dart |
| 61 | WPK-058 Money lent and borrowed | L | done | edd7d1f | packages/engines/lib/src/ledger/loans.dart, packages/store/lib/src/repositories/loan_repository.dart, app/lib/ui/loans/, app/lib/ledger/loans.dart, app/lib/ui/entry/entry_screen.dart |
| 62 | WPK-059 Events, and a stay that is noticed | L | done | 48bc0fd | packages/engines/lib/src/ledger/event_cost.dart, packages/engines/lib/src/insights/stay.dart, packages/store/lib/src/repositories/event_repository.dart, app/lib/ui/events/, app/lib/ledger/events.dart |
| 63 | WPK-015 Import of the backup of Money Manager (first part) | L | done | 9a4bf36 | packages/engines/lib/src/moving/**, packages/store/lib/src/moving/**, packages/store/lib/src/repositories/moving_repository.dart, app/lib/moving/**, app/lib/ui/moving/** |
| 64 | WPK-060 The accounts checked once a month, the prices of a bill | L | done | 4bded9c | packages/engines/lib/src/receipts/**, packages/store/lib/src/repositories/**, app/lib/ui/accounts/** |
| 65 | WPK-017 Tickets, App 1: shop by several clues, names repaired, a line put right, weights shown, a ticket shared to be checked (DCN-046) | L | done | 214de3b | packages/engines/lib/src/receipts/**, packages/store/lib/src/repositories/receipt_repository.dart, app/lib/receipts/**, app/lib/ui/receipts/** |
| 66 | App 2: the import of Money Manager by two doors (DCN-045) | L | done | dfa723a | packages/engines/lib/src/moving/**, packages/store/lib/src/moving/**, app/lib/moving/**, app/lib/ui/moving/** |
| 67 | App 3: category, occasional, for whom and event of ticked lines and of parts, behind one button; kinds of events (tables 29) | L | todo | - | app/lib/ui/entry/**, app/lib/ui/events/**, packages/store/lib/src/repositories/event_repository.dart |
| 68 | Price lists: the last price paid and the lowest known, from tickets | L | todo | - | packages/engines/lib/src/receipts/** |
| 69 | What can be gathered by a date or for an amount | M | todo | - | packages/engines/lib/src/ahead/** |
| 70 | Seasons, warranty and returns, Why this month, yearly costs put aside | L | todo | - | packages/engines/lib/src/insights/** |
| 71 | WPK-017, its rest: photos in backup and export, what moved lines teach, the purge after 90 days | M | todo | - | packages/store/lib/src/** |
| 72 | WPK-014: the screens of a bank file | L | blocked | - | app/lib/ui/import/** |
| 73 | WPK-024 Notification capture | L | todo | - | app/android/** |
| 74 | What a car costs | M | todo | - | app/lib/ui/insights/** |
<!-- /progress-block -->

Brought up to date 2027-01-02. The rows marked "doing" (15 to 30) are built, all but row 24, whose screens are row 72. They stay "doing" because
07 §2 calls a package done only when the user has used it on a real phone, and because of what "Needs input" lists. So the
share of rows marked "done" is lower than the 73 % by likely hours. The whole list, done, in progress and to do, is in the Handoff.

### Blocked
- Row 72 waits for a real file of a bank (CSV or Excel).

### Needs input
Only the user can do these. None of them stops the next package.

- **New on 2027-01-01.** (1) RULED 21:48: with the amounts hidden the photo of a ticket is covered, and one touch shows it (`2a8d1fb`).
  (2) The choices of 30 December to 1 January marked `ASSUMED (review)` are to be
  accepted or refused. (3) Real tickets of Tunisia, and a file of a bank. (4) On a real phone: see "certified or not" in the Handoff.
  (5) RULED 21:48: repaired with one more review (`214de3b`, `cbfc935`). (6) A clean start has no page for the categories: loans kept in the
  other app under a category whose name does not say so ("loan", "prêt", "dette") cannot be declared there. "My history" can. Add it to
  the clean start, or leave it?

- RULED 2026-12-31 11:07: yes, the results of the engines are the list of facts (`ENG-017`, reworded). (The "fact registry")
- RULED 2026-12-31 11:07: a bill noted late: the figure stays, its page says so (`OBL-001` acceptance 4); a purchase above what is left on an
  account set to "Stop me" is saved and said (`LED-014` acceptance 8); an open bill counts until the user says which payment it is. (Three
  questions on "what can be spent")
- RULED 2026-12-31: forgotten once 10 or fewer are left (`INS-011`). ("Entries without a category", put away)
- **Budgets, for information** (2026-12-29): merged at the user's word. No reviewer has read the last two repairs (a limit that begins
  again; a later choice that was not said); each has a test seen red first. `BUD-004` acceptance 2 was reworded on the way: a choice
  of "what is left carries over" counts from the period after the one it is said of.
- RULED 2026-12-29 20:41: a ledger that was never saved gets the reminder too, after a month of use. No line on Home and no button
  to go back to the ledger of before a restore. The automatic backup can also be daily. (Backup: three questions)
- RULED 2026-12-29 20:41: the app proposes amounts in proportion and the user confirms each; past periods stay as they were.
  (Budgets: another kind of period once limits exist)
- RULED 2026-12-29 20:41: the merge asks for the amount, the sum of the two first, then the one of the category that stays, then
  another. (Budgets: two categories with a limit that become one)

- **Android signing key.** Nobody else should make it. Without it a release carries another identity (`.nokey`) and
  must not hold real data. The two places where it is kept are the user's choice (06 §11.4). RULED 2026-12-27: a script is
  prepared here and the user runs it.
- RULED 2026-12-27: kept as it is. (The application id)
- **A first install on the user's Android phone**: closes rows 15 to 22, and `VER-001` once a reminder has fired there. The emulators of the build
  server prove less than a real phone does.
- **Files from the user's phone**, kept in `samples/`, never committed: a Money Manager `.xlsx` export and
  `.mmbak` backup (`VER-011`), and 20 real receipts, at least 8 Tunisian and 4 with Arabic text (`VER-010`).
  `WPK-006` waits for them.
- **The `ASSUMED (review)` entries of 2026-12-22** in the Decisions Log: rewrite each to `AGREED` or `REJECTED`.
- **`.claude/push-batch`** is still 1; the repository now has a build server.
- RULED 2026-12-27: a simple one is drawn and shown in the next test APK. (The picture of the app)

On iPhone the folder of the ledger is marked "not in backups" at each start since 2026-12-31 (06 §5.2, `AppDelegate.swift`): built, never
seen on an iPhone. Nothing is installed on one before step 1 ends (`DCN-029`).

- **Reusable expertise.** The five expertise files belong to this project. "Exact money and exchange rates", "privacy of a
  phone app" and "money screens in French" could become `domain-*` packs for other projects: say yes and they are written.
- **The words changed on 2026-12-23**, in 07-delivery "Defaults to ratify".
- RULED 2026-12-27: an entry dated before a count asks, and offers to lower the gap (`LED-010` acceptance 5). (What a count of cash confirms)
- **After a yes to that question**, these cases are left as they are until you say (found by the reviews of 2026-12-27): an entry corrected
  or deleted later does not raise the gap again, and a wrong one deleted does not lower it; a cash purchase whose rate comes or changes
  later moves the balance without a question; a withdrawal that an import adds, or an entry brought back, dated before a count, does not ask.
- RULED 2026-12-27: that question is asked for new entries only. One limit stays: an entry that the count held, deleted and typed
  again, looks like a forgotten one when its amount is another or the account is off for another reason (cash that moved later that
  day, an earlier no). An honest yes then puts the balance off, until the next count.
- RULED 2026-12-27: several repayments (`LED-011`). (Money that comes back in part)
- RULED 2026-12-27: 12 characters, typed twice; a space at the end is shown and the user chooses (`TRU-002`). (The passphrase of a backup)
- **`ENG-015` rules 2 and 3, new wording to ratify** (2026-12-26): a file that does not settle the order of its dates, its
  decimal mark or which way the money went is asked about; a debit written the other way round from the others is unreadable.
- RULED 2026-12-27: supported (`ENG-015` rule 2). (A bank file with a column "Sens" (D or C))
- RULED 2026-12-27: the check stops before the crash and says what it did not check. (Android 17 on the build server)
- **A real export of a bank**, CSV or Excel, kept in `samples/` and never committed: the reading of files is built on invented
  ones, and each bank has its own habits.
- **An import undone after one of its entries was edited** (built 2026-12-26, `ENG-015` rule 5 and 6, new wording to ratify). The
  undo puts back what the import wrote and nobody changed since; what the user typed afterwards stays. The amount, its rate and
  its parts go back together, and parts divided again since keep their shares. A purchase that waited for a rate and was divided
  since keeps the bank's amount, for without a rate there is nothing to divide. What a statement confirmed is asked about first and
  keeps its amount, unless the user deleted the entry: then nothing is asked. An entry that a later import completed too stays as
  the later one wrote it. The other way is to refuse the undo, or to put everything back.
- **Two rows that became one transfer** (built 2026-12-26, `ENG-006` rule 8 and `ENG-015` rule 5, new wording to ratify). A transfer has
  no category and no payee: those of the two rows are put aside, and come back when one of the files is undone. The note and the
  tags of the row that was there stay on the transfer, and on both rows once they part. A row with a fee, an amount in another currency, an amount expected back or a
  repayment is not proposed: it would lose something; nor is what a count of the cash found missing. RULED 2026-12-27: the user can part
  such a transfer by hand, and two rows already in the ledger are proposed too. The wording stays to ratify.
- RULED 2026-12-27: only what the user typed counts (`ENG-007` rule 1). (What "already known" means in the coverage of an account)
- RULED 2026-12-27: only what the user chose or confirmed. (What teaches the app a category)
- RULED 2026-12-27: it means learn from today on (`RUL-004` acceptance 8). ("Forget the learned words")
- RULED 2026-12-27: the category of the purchase is offered (`RUL-004` acceptance 9). (A refund that a file brings has no category)
- **The words the app starts with** (`RUL-004`). 130 words, such as `PHARMACIE`, `STEG` or `SNCF`, in
  `packages/engines/lib/src/categories/starter_words.dart`. They were written from general knowledge, not from a source, so read them
  once: each must mean one thing only on a bank line. Take out what is wrong, add the shops you use in France and in Tunisia.
- RULED 2026-12-27: saving with the suggestion on the screen confirms it. (Must an entry you type yourself wait to be confirmed?)
- RULED 2026-12-27: the app looks once more at Save; the entry waits in "to confirm". (A name typed and saved at once)
- RULED 2026-12-27: the line stays always in sight. ("Why this category?")
- **When the ledger does not hold together** (`TRU-007`). The page names what is wrong and opens the entry; it says that the app corrects
  nothing by itself. RULED 2026-12-27: it advises the entry first, then a backup. And `ENG-014` said a breach is
  "logged": the app has no log, and the system's log may hold nothing of the ledger. Today the day and the number are kept in the settings.
  To ratify, as the spec says it now: `02` §1.3 (6), a divided purchase that waits for a rate keeps its parts at 0; `ENG-014` rule 2
  (what rows can show), rule 3 (nothing logged) and rule 5 (a broken row hides nothing else).
- RULED 2026-12-27: asked at once after a block; an untouched suggestion is no choice. ("Always this category for this payee?")
- RULED 2026-12-27: offered as a chip marked "refund" (`RUL-004` acceptance 9). (A guess for money that comes in)
- RULED 2026-12-27: a simple version from an entry, with the table (`RUL-002` acceptance 4). (`rule`, the table of the user's own rules)
- RULED 2026-12-27: the bank's amount settles it when the original amount is the same (`ENG-006` rule 4). (A bank line for a purchase that still waits for a rate)
- **`ENG-006` rules 1 to 4, new wording to ratify** (2026-12-26), and the row "An estimate the bank's line may be" in
  07-delivery "Defaults to ratify" (10 %): a reference counts within 10 days, and is asked about when the amount is another;
  an entry a file has shown is no candidate for another line; labels overlap when all the words of the shorter are in the other;
  money that goes the other way is another payment, even with the same reference; a purchase that waits for a rate is asked about
  when the file says the same charge, whatever its name.
- RULED 2026-12-27: proposed on the preview, written when ticked (`CUR-003` acceptance 5). (What was charged abroad, read in the bank's text)
- RULED 2026-12-27: compared at the rate of the day, as an estimate (`LED-011` acceptance 6). (A repayment in another currency)
- RULED 2026-12-27: both count, and a line says what was paid back (`LED-009` acceptance 3). (The total of a search)
- RULED 2026-12-27: the statement stays (`ENG-007` rule 7). (When something a statement confirmed is changed afterwards)

### Needs research
- Commercial aggregator quotes; Play stance on notification-listener access; Drift+PowerSync+SQLite3MC triple (Phase 0 spike).
- Money Manager (Realbyte) export: column layout, how transfers and currencies are written, and the header names
  when the phone is in French. One third-party page only; Realbyte's help returns HTTP 403.
- Whether Apple's built-in text reader reads Arabic (its documentation gave no language list), and how accurate
  Tesseract is on real receipts. The first is `VER-014`, after
  step 1 (`DCN-029`); the second is `VER-010`.
- Why the rate service has no row for 17 December 2026 for the Tunisian central bank (`VER-005`).
### Fragile
- Usage limits cut both spec sessions on 2026-11-29. Figures computed in a session (hours, pins) must be written
  into this file as soon as they exist: the breakdown behind the 792 figure was lost that way.
- The session banner can say autonomous while the ask-human gate is armed (seen 2026-11-29). The gate also re-arms
  on every new user message. Treat the project as spec mode.
- The repository is public. A real export, receipt or statement must never be committed.
### Known issues
- The scratchpad of session 52ccc120 was cleared by the reboot of 2026-11-30 09:32. Its patch scripts and
  `pre-resume-snapshot.tgz` are gone; the patches had all been applied. The snapshot named in the Handoff
  section replaces it.
- Monthly check (`WPK-060`), left as it is at the user's word, 2027-01-01: an amount typed just after midnight, then the phone goes back a
  day and the cash is counted again on that earlier day: the account may say it is checked while one purchase is missing.
- Tickets (`WPK-017`), known: 2 names of a shop in 140 photos cut at random are wrong, 4 are empty; a shop called `NATURALIS` is read as
  Naturalia; signs of a column of codes may stay before a name; a count that fits neither line beside it is kept with the next one and not
  shown; on a saved expense a discount can be made larger than its article; of two lines that print the same, one may lose its name after the
  account changed currency and came back; a new photo does not ask first when only a name was put right and no line is left in that currency.
- Names of tickets (`withoutCodes`, `receipt_names.dart`): the two faults left open by the fifth round ("T-SHIRT XL" lost, "#3250" kept) are
  repaired in `214de3b` and `cbfc935`, 2027-01-01.
- Import by two doors, known: an entry typed here after the file was read but dated inside its period goes in a whole history (`ENG-043` rule 22);
  the last page lists it before the yes. With "learn nothing" the usual week stays empty until 4 weeks and 20 purchases. Two people made one
  on the page or in the app can be made two again; where the one who is here was given the name of the other since, who is here is that other.
- The form offers the 50 newest incomes to link to a purchase, not all of them: `LED-011` acceptance 1 says any. An older one
  is linked from the income itself, or needs a search in that list (to do with the import screens).
- Fixed 2026-11-30 in `0cf9c8d`: `__pycache__/` and `samples/` are in `.gitignore`.
- `docs/research/` keeps the figures of its own date. Where it differs from `docs/spec/`, the spec wins; its banners
  say so.
- The project expertise index is stale (it says "stack: generic" and predates the spec) and a project
  `CLAUDE.md` now exists (`ad742cb`: resume pointer and cloud paragraph). Run `/discover-expertise` now
  that the spec is committed; it may extend that file.

### Audit of 2026-12-23 (74 findings by five experts on `4a2af23`)

The user asked to check that everything is right and follows good practice. Each expert first wrote a standard with its
sources (now `.claude/rules/expertise-*.md`), then tried to break the code. All but one finding was shown by a run.

| Finding | What was wrong | Closed by |
|---|---|---|
| LM-1 to LM-4, LM-12, LM-13, FA-1, FA-3, FA-5, SS-2, UX-1, UX-2, TD-1 | an estimate stayed on an old, mistyped or later rate; a typed rate outlived the official one | `c2b6482`, `089faff` |
| FA-2, FA-4, FA-6, FA-7, FA-9, FA-13, LM-14 | the entry form saved a fee nobody saw, lost a bank amount, dropped changes | `920358c` |
| LM-5, LM-6, SS-1, SS-3, SS-4, FA-10, FA-11, FA-14, TD-12 | when rates are asked, how long, how much, and how fast they are kept | `089faff`, `c484c9b` |
| LM-7, LM-8 | a fee changed on its own was overwritten by its transfer | `b3c0f27` |
| LM-10, UX-3, UX-4, UX-6 to UX-10, UX-14 to UX-16 | words that were not true: direction of a rate, cost, source, place of the money | `cf44c2c`, `fdb4ec9` |
| LM-11, FA-8, FA-12, UX-5, UX-11, UX-12, UX-17 | text size, contrast, undo, silent limits | `41d4e02` |
| LM-9 | the parts of a purchase abroad come back as amounts nobody typed | the commit "each part of a purchase abroad keeps what was typed" |
| SS-5 to SS-9, LM-15, UX-13, FA-16 to FA-18, TD-2 to TD-11, TD-13, TD-15 | tests and checks that let a break through | `7573b30` to `2fe311c`; 206 of 214 deliberate breaks are caught, the other 8 change nothing anyone can see |
| FA-15 | the list of entries reads its rows again at each page (481 ms at 5,000 rows) | open: with the search of `WPK-013` |
| TD-10, Android libraries | no fingerprint (`gradle/verification-metadata.xml`): needs a machine with the Android SDK | open |
| TD-14 | the day the Tunisian table comes out | `ENG-013` rule 2, ruling of 2026-12-23 22:42 |

Closing them showed two more. An estimate stopped following a rate corrected after thirty days, though the spec says
"however late" (`17be01a`). And finding the rates of one day took half a second once seven years of them were stored
(`17be01a`: 2 ms).

Two mistakes of this session: `cf44c2c` to `41d4e02` were red on the build server, because the text check was not run
before them (closed by `fdb4ec9`); and the message of `41d4e02` names `NFR-004` for what is accessibility, `SET-004`.
The findings of the expertise tool: `tracked-dump-file` is `packages/store/test/ledgers/v1.sql`, invented rows;
`ci-no-tests` is wrong, the workflow runs `tool/check`.

### Panel of 2026-12-23 (25 findings on `37dc0aa`, all confirmed by a second reader)

Three reviewers, one for each lens of `.claude/rules/expertise-core.md`, then one who tried to refute each finding and
could refute none. All are fixed, each with a test that was red before and a deliberate break that turns it red again.

| Lens | Found | Fixed in |
|---|---|---|
| Money and storage | 7: a table that is corrected left its Saturday wrong; fees in another currency kept the rate of the old day, were lost while they waited for a rate, or stayed when their transfer was deleted; a blended rate corrected after a week was not asked for again | `6fe08d4` |
| The app and its races | 5: an undo that deleted a corrected entry; an exchange opened over itself; an entry offered twice after a stop; the daily task without a time limit, and restarted at each opening of an iPhone | `32bf79e` |
| Screens, words, tests | 13: a rate cut at large text; the page of contacts not saying that it asks while the app is closed; a button no screen reader could press; checks that let a tracker, another download address or an empty test through | `32bf79e`, `1ddd35c` |

One break is caught by nothing, on purpose: writing the amount of a fee that nobody typed is undone at once by the
settling that follows. Not proven: the 30 seconds and the kept task on a real iPhone (`VER-008`); how often the service
corrects a blended rate.

### Panel of 2026-12-23, second round (15 findings on the search and the first repairs, all confirmed)

The two worst came from the repairs of the first round: an iPhone never got its daily task, because the test's stand-in
answered a question the real package refuses; and correcting an entry took away the undo of another one. Fixed in
`3e94c29`, `bd70615`, `3a2fbd3`. Of 29 deliberate breaks 23 are caught.

### Panel of 2026-12-23, third round (11 findings on the repairs of the second)

Again the worst came from a repair: once a new transfer was turned round, its old undo deleted it. Fixed in `3ac4ee9`:
S3-1, S3-2, S3-3, S3-6 and the three on the undo and the draft (confirmed by a second reader). The review was stopped
there, at the user's request to get a version to test; its second reader had not read the S3 findings. Still open:

- S3-4, closed 2026-12-25: `tool/check_platforms.dart` holds the whole list of files beside the sources of the app, the settings
  of Gradle, and what `settings.gradle.kts` brings in. One file more is refused.
- S3-5, closed 2026-12-25: `tool/check_one_currency.dart` follows patterns in `if`, `switch` and loops, and `Money.new`.
- S3-7, closed 2026-12-25: a line measures bold letters when the phone draws them, and the notch. Each screen is also checked with
  a notch and with bold letters. No screen of today showed the fault at the sizes checked; the line alone did.
- S3-8, closed 2026-12-25: the lines of the wrapper's file end where Java ends them.

The round before the certificate of this step is still to run, on the statement page and the three rules of 22:42.

### Handoff — resume here (brought up to date 2027-01-01, and in the night, at the end of the cloud session)

**Where it stopped: 2027-01-02, in the night, at the user's word.** The work goes on on the PC. All that is finished is on the branch
`claude/zealous-euler-tfx4hk`; the newest code is `dfa723a`, and its app was sent in the night (expense-manager-2027-01-02-import). **Version 28 of the tables is in that app and
is frozen: the next table or column makes version 29.** By likely hours, 999 of the 1,376 of step 1 are in packages that are wholly built
(73 %): 32 packages of 39. Partly: `WPK-006`, `014`, `015` (the tables of other apps are left), `017`, `040`, `041`. Not begun: `024`.

**Do these first on the PC:**

1. Land the branch (`land.sh`). Unzip `expense-manager-private-files-2027-01-02.zip` at the root of the project: it fills `samples/`
   (ignored by git) with the tickets and the files of Money Manager that the user gave, and `samples/cloud-scripts/`, the scripts of the cloud. Never commit them.
2. Run `tool/check code` once on the PC, and the deliberate breaks that the cloud was refused (`reports/cloud-2026-12-31/sab21.py` of the memory).
3. App 2, the import by two doors, is finished and in the branch (row 66). In the memory folder, delete `import-two-doors.patch` (emptied) and
   `import-two-doors-design.md`: a file deleted in the cloud is not deleted on the PC.
4. Ask the user about "Needs input" (6), then begin App 3 (row 67). Nothing is half done.

**Done, in progress, to do (2027-01-02).**

| State | What |
|---|---|
| Done since 29 December, each in an app that was sent | budgets that warn; backups to Google Drive; lock; insights; bills, subscriptions, income; hidden amounts, erase, export; reminders; what can be spent and 45 days ahead; occasional switch; "Can I afford it?"; suggestions; worth-it; owner, limits, places and last days of an account; amounts to check; Hijri dates, in Arabic letters too; zakat; calendar; for whom; tickets by photo, PDF or share (those of nine shops were tried); a card to use each month; loans; events; monthly check; prices of a bill |
| Done in the last app (`dfa723a`) | the import of Money Manager by two doors, its lists put right before; names of tickets ("T-SHIRT XL"); the photo of a ticket covered while amounts are hidden |
| In progress | `WPK-014`: the engine and the store read a bank file, its screens wait for a real one (row 72). `WPK-017`: photos and PDFs in the backup and the export, what moved lines teach, the purge after 90 days (row 71). `WPK-006`: 20 tickets to measure, and those of Tunisia. `WPK-015`: the tables (CSV, Excel) of other apps, `ENG-027`. `WPK-040`: speed, battery and crash on a real phone. `WPK-041`: what real use brings up, time set aside |
| One check left | a fifth and last short review of the last repairs of the import (`dfa723a`) |
| To do, step 1 | rows 67 to 71 and 74, in the order below; `WPK-024`, notifications (row 73); an iPhone that runs it |
| To do, step 2 | the month in review, the goals: after a month of real data (`DCN-005`) |

**Then, one app each, in the order the user agreed:** App 3 (row 67, tables 29), the price lists (68), what can be gathered (69), seasons and
the rest (70), what is left of receipts (71), what a car costs (74). The bank file (72) as soon as there is a real one. The month in review
and the goals wait for a month of real data (`DCN-005`). What was ruled for each is in the Decisions Log of 31 December and 1 January.

**A trap for the bank file:** a line of it that explains a difference noted by the monthly check must ask, and not count twice
(`explainedBy`, `import_repository.dart`).

**Next free numbers** (look again at write time): `DCN-047`, `ENG-046`, `FOR-009`, `LED-023`, `OBL-011`, `VER-016`,
`WPK-061`, `SCR-039`, `CAP-015`, `NTF-015`, `INS-018`, `SUG-015`; of `ENG-025`, rule 19 and vector 44; of `ENG-043`, rule 23 and vector 27.

**Certified or not.** Every package that the table calls done passed its own tests, the whole check, and at least one fresh reviewer; the
milestones B, C and D had their panel of three. App 1 had five rounds, and one more for its last fault.
App 2 (the import by two doors) had four rounds of two reviewers, of at most five: about ten findings, then 5, 8 and 4, all repaired.
Nobody but tests has read the last repairs (`dfa723a`, two people made two again, and two sentences): one short round is left,
worth doing on the PC before the milestone. **Nobody but tests has read**
the last repairs of: the first import (sixth review), the panel (fifth round), the PDFs and shops (fifth round). **Never seen on a real phone:**
reminders after a restart, the finger, the blocked screenshot, a screen reader, the speed, the page that shares a ticket; nothing at all on an iPhone.
No ticket of Tunisia was ever read. Google Drive works for the user alone, as a test user.

**How many lines there are:** `python3 tools/count_lines.py`.

### Handoff of 2026-12-22 to 2026-12-31 (history, but for what the one above does not say)

**Where it stopped: 2026-12-31, 11:00, at the user's word, clean.** Nothing is half done. The code was then that of `c66c990`, green on the build
server (all nine jobs). The newest app the user has is `5962330` (settings by section, first day of the week,
calendars), the same app code. By likely hours, 877 of the 1,254 of step 1 are in packages that are wholly built (70 %; 32 % on 2026-12-27): 27 packages of 34. Partly:
`WPK-006`, `014`, `040`, `041`. Not begun: `015`, `017`, `024`. The user then answered the five questions of "Needs input".
The landing stopped at 11:36 on the simulated years: a year whose groceries never run out had no reminder of it, and the test asked for
one of every year. Repaired (the test alone). At 12:00 the user asked to go on, so what they answered is **built, 2026-12-31**:

- `OBL-001` acceptance 4: a line on the page of a bill whose payee is already in the usual week.
- `LED-014` acceptance 8: a line in the form of an entry, on an account set to "Stop me", when the amount is above what it holds.
- `INS-011`: at a look with 10 or fewer entries without a category, forget that the card was put away. No table changed.
- `ENG-017`: a named test for each of its three vectors, and its line in `tool/built_engines.txt`; `WPK-030` is built.

Then one app for the user, of `14fc8a1`. **Receipts (`WPK-017`) are begun: the engine alone, `ENG-025`, built the same day** from two real
purchases, each on paper and from the app of the shop: `samples/receipts/` of the session, never in git. What they taught is in the rules:
a total is certain only when what was bought, or what was paid under it, adds up to it; one purchase may be paid by two cards. The same
purchase has another number and another second on each copy: two receipts are never told apart, or judged the same, by the exact time.
A file that a shop gives (PDF) holds its text: it needs no photo and no reader. On paper, Tesseract read every item and the total once the
photo was straightened and slightly blurred, 900 pixels wide, with its more exact French file (4 MB). The user asked for
receipts first (14:20), so they are built before `VER-010` is complete (6 receipts of the 20, none of Tunisia yet; the six totals were read
right). Built the same day: the tables (version 22, not in any app sent yet), the sealed photos, the search for the paper in the photo, and
the search for the payment that a receipt goes with. Then the reader on Android and the pages: a camera button on the page that adds an
expense, a photo or a picture of the phone, the paper found and made straight, what was read filled in and to be confirmed, two ways to
pay, lines moved to another category, a payment that is there already, the receipt of an old expense, a switch that keeps no photo. The
reader itself has only run on a computer: the user's phone is its first real one. **Second part of `WPK-017`, still to do** (07 §1.2 names
each): photos and PDFs in the backup and in the export, what is learnt from moved lines, the purge after
90 days. **Built on 2026-12-31 in the evening, for the next app:** four more shops, a discount that follows its article, a receipt that is a
PDF (its own text is read, no photo needed), a picture or a PDF shared by another app, and the dates of `SET-006` (both, usual or Hijri).
Its app is sent, 2027-01-01 at 00:06. Its five rounds of review are done; the repairs of the fifth, all about which article a discount
follows, were read by nobody else: 20,000 receipts that a program made show none that is read worse than before.
**For whom an expense was paid (`WPK-029`, `DCN-039`) is built, 2026-12-31**, asked for that evening: a name on a part
of an expense, one page that divides by category and by name, the list filtered by a name, what each month noted for each, and a name changed,
joined or removed. Tables version 23; its app is sent. Then the order agreed on 2026-12-31 at 21:47 (Decisions Log): the calendar of the
month (`FOR-008`, built in the first hour of 2027), one payment a month with « to check », Lent and borrowed, events, and the import of Money Manager. A bank file is still to come: it begins point 3 below.

**Where to start, as it was on 2026-12-31.** The work is on the branch `claude/zealous-euler-tfx4hk`; `master` is still where
it was on 2026-12-29. The user has used the app with real money since 2026-12-30: **the ledger they hold must open in every later version,
and an APK must be signed with the key they have.** A version of the tables that was in an app sent to them never changes any more: the newest
is 23, in the app of `4cd1d03` (the calendar), sent on 2027-01-01 at 02:04; version 24 (`WPK-057`) is frozen with the first app that holds it. Nothing is left that needs
neither the user, nor a file of theirs, nor their phone: `WPK-019` was the last one (three rounds of review, the third clean). The packages of
step 2, the month in review and the goals, wait for a month of real data (`DCN-005`).
**Since then:** version 24 (`WPK-057`) went to the user on 2027-01-01 at 04:15 and is frozen too; version 25 (the loans, `WPK-058`) went to the user the same day at 06:42 and is frozen; version 26 (the events, `WPK-059`) went to the user the same day at 09:38 and is frozen; version 27 (the import of Money Manager, `WPK-015`) went to the user the same day at 12:54 and is frozen. The sixth review found that an undo could delete a purchase the user had named as having taken off what was past; that and the rest were repaired in `22ceb98`, each test seen red first, and no review read the repairs. Next: the monthly check of the accounts and the prices of a bill, designed and not written. Left, in this order:

1. DONE 2026-12-31: the panel of milestones B, C and D (three reviewers on a frozen commit, five rounds at most), and the last APK of it, sent.
   The five rounds are done: 11 findings in the third, 13 in the fourth and 9 in the fifth, none of which lost, doubled or hid money; all
   repaired. Nobody but their own tests, each seen red first, has read the repairs of the fifth: the cap is five.
2. The five questions of 2026-12-31 are answered (above). The other points of "Needs input" when the user is there; the `ASSUMED (review)` entries of 30 and 31 December are theirs to ratify.
3. The import screens (`WPK-014` slice 4) with the first real file of a bank; then the history of Money Manager; receipts once there are some. A bank's
   line then takes the place of an amount that was estimated, and must not be counted beside it. Seen on the way: in the histories made at random, seed 123, a line in
   dollars is judged "new" while a payment with the same text waits for its rate.
4. On the PC: land the branch with `land.sh`; run the deliberate breaks of the store and engine code written since 2026-12-30, which the session was
   refused (those of the pairs are ready in the project's memory folder: `reports/cloud-2026-12-31/sab21.py`; each new rule has its test, seen red first where it repaired a fault; the breaks after the fact were not made); `household.yml`, the
   simulated years of each night, starts by itself once it is on `master`.
5. On the user's phone, never seen: reminders after a restart, the finger, the blocked screenshot, a screen reader, the speed.

**To tell the user when they come back; none of it stops the work.** All of it is built and is an ASSUMED choice, or a limit, to accept or refuse:

- *What can be spent* is the figure of the day that leaves least within 45 days, so a big bill far ahead can make it short today, and an income
  counts at its least. Without any planned income two rents can fall in the 45 days: the salary must be planned. The amount a day lasts
  through every period to come, so it is lower and steadier than before; none is said when money is short. What only takes from the
  reserve says so. The first page can show two missing amounts, by design: that of the account and that of the days ahead.
- *Amounts to check*: the reminder to check comes even when the bill's own reminder is off; an estimate nobody answers stays counted; it is in the balance,
  not in the entries, the month, the budgets or the zakat.
- *Zakat*: a year found after a day the app does not know says that it may be older; a threshold typed while the country has none makes the country
  apply; the last proof of milestone D is a sum the user works out by hand and compares.
- *Hidden amounts*: the first key on an unfinished entry that came back replaces its amount. A backup made before can switch the hiding off.
- *Other*: two owners who differ by a capital letter are two; a phone late by more than two hours loses a reminder; another first day of the week can
  send a usual week back to "learning"; an archived account whose rule of last days changes keeps its old days; the export has a column more, the day a transfer arrived.

**How it got here (written 2026-12-29, on the PC).** On `master`: the result of the month, budgets and
pace (`WPK-020`), backup and restore by hand (`WPK-018` slice 3), and the question of Android at the uninstall, whether to
keep the data. The user tested the budgets and said: "it works now, but it lacks real insight". The rulings of 2026-12-29
(the last at 14:58) give the order below. The user is there to answer: ask with `AskUserQuestion`, one short design for each step.

1. **DONE 2026-12-29 in the cloud session.** Both lines are in `/tmp/ccs-setup.log` ("Flutter is ready after 48 s", "cloud-setup:
   expense-manager done"). `tool/check code` on the untouched tree: all green but three tests that take a right away with `chmod`, which
   root does not feel; `tool/check` now gives that power up first, and they pass. The message after a restore is corrected. What it was:
   **the proof of the cloud, once, before the first change.** The user selects the kit as the second repository of the
   environment, and pastes the kit's current `cloud/setup-stub.sh` as its setup script with one comment line more, such as the date: an
   environment is built again only when that text changes, or after about two days. Quote from `/tmp/ccs-setup.log` the line
   "expense-manager: Flutter is ready after ... s" and the line "cloud-setup: expense-manager done"; without them run `tool/setup` by
   hand and say so: the log tells why. Then `tool/check code`, whole, in the background: about half an hour on the PC.
   Then one small fault left by the last review (P3): after a restore that worked, if the ledger does not open again, the page says "your data
   was not changed" though it was replaced (`app/lib/ui/start_screen.dart`: it knows `BackupDidNotComeBack` only, not `BackupCameBack`).
2. **DONE 2026-12-29 in the cloud session** (`44a4771`, on the branch; full check green, app sent to the user). Five rounds of review reached
   the cap; the last finding is fixed and shown by tests, and was not looked at again. What it was:
   **budgets that warn** (approved: `five-moments-design.md`, § 2). In this order, each step test-first:
   a. The spec: the rule of the five moments with its table in 07 and a check in `tools/spec_lint.py`; `GRD-013` allows a visible
      warning (colour, icon, figure), never blame; `ENG-011` rule 9 is built here and leaves the seams of 07.
   b. The engine: what one entry does to each line. Nothing is to be calculated twice: `LineState.counted` already holds
      the identifier and the amount of each entry, and `remaining` is after it, so before = remaining + its amount, and a limit is crossed
      when before is not below zero and after is. While one types, the same through `spendingOf` on the entry of the form.
   c. The entry form (`app/lib/ui/entry/entry_screen.dart`): the line under the amount; then, after `_save`, a strong message when the limit is
      crossed, with a way to the budget, and in a budget already passed the amount over inside the usual message "saved".
   d. Home: a card while a limit is passed. The budget page: the total over the limits by currency, never added, with what is left
      elsewhere beside it; the last six periods with their total and their lines.
   e. A test that the limits come back with a backup.
   Only an expense dated in a period that still runs warns (`GRD-016`). Look at the pictures at text size 2.0.
3. **BUILT 2026-12-29 in the cloud session**: `DCN-034`, `TRU-008`, 06 §7 and §9 rule 8, `docs/privacy.md`. The user made the Google project,
   with the key of the PC that signs the test app, and added themselves as a test user; it is not published yet (Google asked for the
   address of a privacy page: that is `docs/privacy.md`, once on `master`). `VER-015` lists what a real phone must show. What it was:
   **backups to Google Drive**, encrypted on the phone (rulings of 2026-12-29, 10:45 and 14:58). The user tested the backup page and expected it
   there: connect an account, back up and restore straight from it, choose how often, see the list with dates and sizes, delete the
   ones chosen (a question each time, never the last one), a folder the user can see. A new install offers the latest. A short design first; it
   changes `DCN-021`, `DCN-024`, `DCN-016` and `GRD-011`. Use the narrow right on the app's own files.
   What needs the user, to be prepared while step 2 is built: the free Google project, which knows an app by its name and the
   key that signs it. So the real signing key comes first (`tool/make_signing_key`, run by the user in their own terminal on the PC: ask whether it is done), or the project is to be registered twice; and a build of the cloud, signed
   otherwise, cannot connect: only an APK of the PC proves it. Publish the project: in testing, Google ends each connection after seven days.
4. **BUILT 2026-12-30 in the cloud session**: 06 §5.2 "The app's own PIN". Never seen on a real phone: the prompt for the finger, the picture in
   the task switcher, the gesture for "back". The switch that hides the amounts (`TRU-004`): built 2026-12-30, never seen on a real phone,
   where the blocked screenshot is to be tried. What it was:
   **the app lock**, by choice: the fingerprint first where the phone has it, otherwise a PIN of digits (ruled). `TRU-001`, `TRU-004`,
   `SCR-024`, slice 4 of `WPK-018`. To say in its design: a PIN that is forgotten (06 has the start of an answer), and that
   Android can keep the data at an uninstall, so a new install must ask for the lock too. The fingerprint needs a real phone: the cloud has a stand-in only.
5. **The insights** (`WPK-030`): **BUILT 2026-12-30 in the cloud session**: over budget, an unusual amount, a possible double charge. APK sent. Never seen on a real phone.
   **The bills** (`WPK-021`): BUILT 2026-12-30 in the cloud session: the dates of each bill, subscription, income and transfer, the Plan tab by
   week, the form, `INS-004`, `INS-009`, `INS-010`, a budget from payday to payday (`BUD-002`), and the card of the first steps (`SET-001`).
   Never seen on a real phone. Left to other packages, in 07 §1.2: the guaranteed income (`WPK-023`), what the import
   report says (`WPK-015`), recurring charges that the app finds by itself (`WPK-050`). Where to save (`WPK-031`) comes after.
   **The reminders** (`WPK-022`): BUILT 2026-12-30 in the cloud session: what the phone holds, worked out from the ledger each time; "paid",
   "later" and the others from a reminder; their page; what may have been missed, on the first page; the limits that will not last, for who
   asks. Never seen on a real phone, which alone tells whether a maker's battery saver lets them ring (`VER-006`). Left: the expected
   shortfall (`NTF-005`), with `ENG-010`. An iPhone is not tried at all (`VER-014`).
6. **What the user asked for on 2026-12-30, while starting to use the app**, in this order, one app sent after each: the limits of an account
   (BUILT, tables of version 16), money that only works in some places or until a date (`DCN-036`, tables of version 17), then amounts that change
   each time, written by themselves and marked "to check" (rulings of 20:14; no item in the spec yet). Then `WPK-034`.
7. Then the list of 2026-12-27 below, from its step 3 (step 2 is done since 2026-12-30), and what waits in "Needs input".

**What only the PC can do.** An APK that opens over the one the user has: the cloud's build is signed otherwise and installs beside it, so
hand its package over (the page of a green run) to look at, and keep the user's real data in the other. The emulator with the ledger kept at the
uninstall: measured on 2026-12-29 on Android 17 with `pm uninstall -k`, a restart and a new install, the key and the ledger came back. The
dialog itself was never seen, and some makes of phone leave it out: the user's phone will tell.

**Not proven about the backup.** Any real phone: its file dialogs, a full disk, the time it takes. That the old ledger is closed before
the new one opens: no test sees it. Killed in the second between the erasing and the filling, on the recovery page only, the app
starts empty without a word; the user's file is unchanged. Known message in the tests: "This database has already been closed", harmless.

**Not proven by the simulated household.** It works out on paper what can be spent, the amount a day, the 45 days, the balances, the card,
the month, what a limit says is spent and what it carries over. It takes from the app itself the usual week, and does not compare: the low and the high of the days ahead, the estimate of the year, the zakat. Those rest on the vectors of the spec alone.

**Not proven about erasing.** The background task checks that the ledger is there, then opens it: erased between the two, it leaves an empty
file, and the next start says "damaged" where it should start anew; nothing of the user is in it. On an iPhone the temporary folder is
`Library/Caches`: whether the phone lets the app empty all of it is to be tried on a real one, or erasing would never end.

**State of 2026-12-27, day.** The user tested the APK of `77df8cf` ("fluid, but very basic") and answered every open
question: the 24 AGREED entries of 2026-12-27 in the Decisions Log. A long run started at 10:26 and the user ended it about 13:00:
"wrap up and stop". Step 1 is done; of step 2, several repayments are done on `master`.

Progress on 2026-12-27, by the likely hours of 07: about 32 % of the first complete version (376 of 1,171 hours), about 28 % with
step 2 (of 1,322). The same share as the day before: the six additions made the whole larger. The built share of each package is
an estimate.

The question of a cash count (`LED-010` acceptance 5), a purchase that waits for a rate settled by the bank's line (`ENG-006`
vector 6) and coverage of typed lines only (`ENG-007` vectors 4 and 5) were reviewed and brought to `master` on 2026-12-27, at the
user's word. The branch `wip/count-and-coverage` holds an older state of them and is of no use any more.

`tool/built_engines.txt` now says which vectors "wait" for their code: the spec was ahead of the code, the check was red, and the
build server then ran no test at all. Take a number off when its test is written; the check refuses one that is tested.

In order:

1. DONE 2026-12-27. Strike the answered points of "Needs input". Write the six additions and the changed rules into the spec (01, 02, 03, 05, 07), with
   new items, hours and packages; `python3 tools/spec_lint.py` at 0 findings.
2. Apply the answers to what is built. DONE: several repayments, version 6 of the tables, the count of cash, coverage, a
   waiting purchase settled by the bank. DONE 2026-12-28: the Android 17 check. DONE 2026-12-30 in the cloud session: two rows of the
   ledger proposed as one transfer, with a no that is remembered (version 10 of the tables), and such a transfer made two entries by hand;
   saving confirms a suggestion; the look at Save; "forget" learns from today; the category offered to a refund; what was paid back in the
   search total; a column D or C, in the engine and the kept profile: its page comes with the import screens. The deliberate breaks of the
   new store code of the pairs were not run (the session was refused it): run them on the PC before the milestone.
3. The rest of `WPK-018`: hidden amounts and delete everything DONE 2026-12-30 (reviewed in five and four rounds, all fixed but these: an upload to
   Google Drive that has begun is not cut by erasing, written in 06 §5.2, and the first point of "Not proven about erasing" below); an unfinished entry whose amount a key replaces while hidden, to ask the user); export (`TRU-003`, `ENG-028`) built
   2026-12-30, without the photos (none are kept yet) and without its way back in, which comes with the import of `CAP-012`: vectors 2 to 5 wait for it. Then, as ruled on 2026-12-30: reminders and
   alerts (`WPK-022`) and what is ahead (`WPK-023`: what can be spent, the 45 days, the warning), both built that day; the end of the month and
   of the year with the third switch of occasional expenses (`WPK-025`, built that day); "Can I afford it?" (`WPK-033`) and the owner of an account, a label (both built that day); the suggestions with their results (`WPK-032`, built that day but `SUG-004`, which waits for the ratings of `WPK-034`); then `WPK-034`, the rest of `WPK-031`, Hijri dates and zakat (`WPK-035`, `WPK-036`), all built on 2026-12-31; `WPK-030`: the results the engines give, each of its own type, count as the registry it describes (the user's yes of 2026-12-31); the import screens (`WPK-014` slice 4) once the user has a file from a bank; then the history of Money Manager; receipts
   once there are some. Then the panels of milestones B, C and D: three reviewers on a commit where all of it stands.

**Seen on 2026-12-31, for the import screens** (`WPK-014` slice 4): a line of which the file gives the amount in another currency is
created without it, so such a purchase has no conversion cost. `CUR-003` keeps it for a purchase typed by hand; decide with the first real bank file.

**What the files of Money Manager look like** (`VER-011`, read on 2026-12-30 from the user's own two files, which stay in `samples/`; layout only).
Ruled: nothing of the ledger is decided from this format. The app's own model comes first and the import translates into it.

- *Excel*: one sheet, headers in the language of the app: `Date | Compte | Catégorie | Sous-catégories | Note | EUR | Revenu/dépense | Étiqueter |
  Description | Montant | Monnaie | Compte`. Not the layout of the web page behind `CAP-013` acceptance 1. The column named after the main
  currency holds the amount in it; the second `Compte` is a number, the amount in the currency of the account. `Montant` is text, the two others are
  numbers with the noise of floating point. Dates are numbers of Excel, with an hour or without. Rows are not sorted. A transfer (`Sorties`) is one
  row, and `Catégorie` then holds the account that receives. Rows of zero and rows that are exactly the same exist.
- *Backup* (`.mmbak`): a plain SQLite file. `INOUTCOME.DO_TYPE`: 0 income, 1 expense, 3 and 4 the two sides of a transfer, tied by `txUidTrans`,
  7 and 8 a corrected balance, which the Excel leaves out. Three amounts: `ZMONEY` (main currency), `IN_ZMONEY` (typed), `AMOUNT_ACCOUNT` (account).
- *What decides between them*: a transfer between two currencies has one amount in the Excel and both in the backup. From the Excel alone some accounts end with
  a wrong balance, and `ENG-027` rule 8 asks for each of those rows. So the backup is the better source; `CAP-013` acceptance 5 leaves it out of
  the first build: to be asked when the import is built.

- *Two backups, a day apart* (2026-12-31): the same tables; every `uid` is kept and no older row changed, so an entry is recognised by its `uid`
  (`CAP-012` acceptance 7). An edited repeating entry is a new row and the former one goes. A row can be dated after the day of the backup: it is planned, not recorded.
- *Rows that count*: `IS_DEL` is empty on the oldest rows and 0 on the others; both are alive. The Excel has one row for each transfer and none for 7 and 8:
  with that, both files hold the same number. Accounts that were closed end at exactly zero, so balances can be rebuilt from the rows alone.

For the user when reached: the script for the signing key, the page of starter words. The GitHub rule on `master` is in place since
2026-12-28 (ruleset 30723944; what it cannot refuse is in `CLAUDE.md`). Their files are asked for one by one, only once they say so. The ASSUMED entries of earlier sessions stay to review.

**What exists.** The packages of 06 §4. `packages/engines`: money, the currency table generated from CLDR,
display (`FND-005`), the amount reader (`ENG-004`), conversion (`ENG-002`), balances (`ENG-001`), what an entry is and
why it is refused, the starting categories. `packages/store`: 22 of the 47 tables, opening with its start-up states,
migrations and their harness, and one repository for each thing the user keeps: accounts, entries, categories, payees,
tags, settings, the owner, the rates, the counts of cash. `app`: home with one card for each currency, the list of entries, one page to add, change,
repeat, delete and divide an entry, accounts, categories, payees, the language, the start-up and recovery screens;
transfers between two currencies, purchases in another one, the rates, what conversions cost, and the list of what the
app contacts. `tool/check code` runs everything a Linux machine can: 2,888 tests on 2026-12-27.

**What `WPK-011` still lacks.** The bank's line replacing an estimate (`CUR-003` acceptance 2, with `WPK-014`), and the
typed rate of "Needs input". Done since: the check that refuses sums of two currencies (`CUR-001` acceptance 3), the
country of a purchase (`CUR-006`), and the daily fetch while the app is closed, seen to run on the emulators of Android 7
and 16 and built for iPhone. Two rounds of review tried to break it: the audit and the panel above. Not measured: the
daily task in ten seconds (`ENG-013`, `NFR-006` acceptance 1). The message of `41d4e02` names `NFR-004` for `SET-004`.

**What the build server proves at every change.** Formats, lint, the project's own checks, every test; a release for
Android that starts on Android 7.0, 16 and 17 emulators, whose database is unreadable without its key; on 7.0 and 16 it opens again
after a restart, runs its daily task with the app closed, and leads to the recovery screen when the key is lost. The build for iPhone
runs when its own files change and each night on `master`, if GitHub has a Mac free: in the nights of 27 and 28 December it had none.

**What nobody has proven.** Anything on a real phone: the stack proof holds on emulators only (`VER-001`). A migration
on a phone: version 1, the trial's, is brought to version 2 in the tests, from an encrypted file, and nowhere else yet
(`FND-003` acceptance 2). Anything on
an iPhone.

**How the amount reader was checked.** Three rounds of texts written to break it. Its 414 examples are in
`packages/engines/test/fixtures/amounts.txt`; the last 150 were recorded from its own answers after reading them one
by one, so they guard against change and prove nothing by themselves.

**Left on purpose for WPK-014 (import).** All of it is in the store since 2026-12-26: two rows that become one transfer and keep
the text and the status of their bank (`LED-005` acceptances 2 and 3), a name given to every transaction with the same bank text
(`LED-007` acceptance 1, `payees.claim`), the bank's amount in place of an estimate (`CUR-003` acceptance 2). What is left is to
offer them on a screen (slice 4).

**Working in the tests of the app.** The clock of a widget test stands still and the ledger waits for real time: use
`letLedgerWork` and `readLedger` of `app/test/phone.dart`. An unexplained hang means one is missing, or follows a test
that failed: `layout_test.dart` stopped for good after its failures on 22 December, and ran through once they were
fixed. Run it in parts: `--total-shards 3 --shard-index 0`. Pictures of every screen: `cd app && env PICTURES=<folder> flutter test test/ui/pictures.dart`.

**After a table changes.** A version that somebody has never changes (1 is the trial of 2026-12-23): raise `schemaVersion` and
`newestVersion`, write the step in `database.dart` with its statements in full, then `dart run tool/check_store.dart --write`,
and copy the newest file of `packages/store/test/ledgers/` for the new version with rows for what is new. The tests name the
table or column that is missing. Version 2 (cash counts) is in nobody's hands yet.

**With the user (since 2026-12-23).** They have the trial version (`.nokey`, invented data) for their Android 17 phone.
Their remarks come first when they give some. The stop on building was lifted on 2026-12-25.

**The start on Android 17 is checked in part, by the emulator's fault.** On the build server its graphics driver stops whatever reads the
screen, on `!hasReadColorBufferDma`, whatever the image (`default` and `google_apis_ps16k` were tried); this PC does not show it
with the same emulator, 37.3.10. Three readers were met one after the other: `screencap` (no picture is taken from 37 on),
Android's compositor (told not to look since `275ca0e`, and it no longer dies), and now `system_server` itself, which keeps a
picture of each app one leaves (`TaskSnapshotPersister`, run 51860966889, on 37.0 and 37.2). Seen before it stops: the app
installs, starts twice, and its database is encrypted. Not seen on Android 17: the daily task with the app closed, and the
start without a key. Android 24 and 36 pass whole. Closing the app to start it again can set it off too (run
52351319139, on 37.2). Since 2026-12-28 the check ends after the first start and warns of what it did not see (ruled 2026-12-27); `test/start_on_emulator_test.dart` plays the script against a phone that pretends.

**Next steps, in order.** `WPK-013` in slices: search (`LED-009`), reconciling and counting cash (`LED-010`), and money
expected back (`LED-011`) are built; coverage (`CAP-006`) waits for the figures of the file import, `WPK-014`, which is next.
Acceptance 2 of `LED-011` is held by the result of a month (`ENG-029`, since 2026-12-28); the app shows no spending by category yet. The
first screen that does must read what came back the same way (`paidBack` in `repayment_repository.dart`). Then the rest of milestone A in the order of 07 §2, one tested slice per commit, and a panel at each
milestone end; the first one also reads the statement page and the three rules of 2026-12-23 22:42. On that page, look
whether the difference is in view above the button at text size 2.0: on the page of a count it was not.

**`WPK-014`, the file import: the plan (2026-12-26).** Four slices, each tested, broken on purpose, checked whole and committed.

1. *Reading* (`ENG-015`) — **built 2026-12-26.** `packages/engines/lib/src/imports/`: encoding, delimiter, rows, header, order of the
   dates, decimal mark, the lines, and the unreadable ones with their number and reason. `app/lib/imports/statement_file.dart`:
   opens the file by its content, and `.xlsx` through `archive` and `xml` (written and tested, not committed: see "Needs input"). What the file does not settle is left open for the
   user (`OpenQuestion`): the columns, the order of the dates, the decimal mark, which way the money went. No screen uses it yet.
   For slice 4: 10,000 rows of Excel take about 1 s on the PC, so it runs in an isolate; a file behind a password comes out as
   "old Excel", so the sentence must fit both; the sheet is the first whose guess has all its columns (rule 8).
2. *The guard* (`ENG-006`) — **built 2026-12-26** in `packages/engines/lib/src/imports/duplicate_guard.dart` and `bank_label.dart`, with
   `payee_finder.dart` beside them (`ENG-005` rule 2):
   each line is new, known, completes an entry, or is asked about; the other side of a transfer and money from a machine are
   proposed on a new line. The words of a text also give what was charged abroad. `ENG-006` enters
   `tool/built_engines.txt` with the store: its vectors 1 and 3 end in what a merge writes. For slice 3: the store hands
   over what the user deleted, marked, and leaves out what an undone import created; a merge writes the hash of the line.
   One side of a transfer, a fee and the adjustment of a count are handed over like any entry of the account, the first two
   marked as not alone. `StatementLine.original` serves the guard only and is never written on a new line (see "Needs input").
3. *The store* — **built 2026-12-26** in `packages/store/lib/src/repositories/import_repository.dart` and
   `import_profile_repository.dart`: three tables, version 3, one write for each import and one for its undo. The guard runs again
   inside the write, so what the user was shown and what is written are the same (`LedgerMoved` otherwise). Two imports that
   completed the same entry are linked by `previous_id`, not by the clock. The replay plays imports and undos on fees, transfers,
   confirmed entries and entries of an earlier file. 10,000 lines, half of them completing an entry: 2.4 s to write, 0.9 s to undo
   on the PC, in a database in memory and not encrypted: a phone is slower, by how much is not known. `ENG-006` is in `tool/built_engines.txt`; `ENG-015` waits for its Excel reader (see "Needs input").
   To know for the next slice: undoing an import also removes lines that a later file only recognised, so the history page warns
   about it.
   3b — **built 2026-12-26**: two rows become one transfer (`JoinTransfer`, `LED-005` 3). Each keeps its row and its bank's text;
   undoing either file makes them two payments again before anything is deleted. The replay joins, edits, turns round, confirms,
   deletes and undoes them, and lets the other bank's line come later. Only a new line of a file joins a row that is there: two rows
   that are both in the ledger already are not proposed (see "Needs input"). "Always call it so" needs its screen only.
   Slice 4 rests on the Excel reader that waits for a human (see "Needs input"), so it cannot be committed yet. What does not rest on
   it goes first. How complete each account is (`CAP-006`, `ENG-007` rules 1 and 2) — **built 2026-12-26** in the store, version 4:
   `imports.watchLatest()` gives the last import of each account with its `coverage`. The accounts page shows it with slice 4;
   until a file can be brought in, "not measured yet" would name something nobody can do. Then `WPK-016`.
4. *The screens* (`SCR-011`): pick a file, map its columns, preview, history and undo; "looks like a duplicate" on a typed entry.

**`WPK-016`, the categories: the plan (2026-12-26).** Five slices, each tested, broken on purpose, checked whole and committed.

1. *The words* (`ENG-026`) — **built 2026-12-26** in `packages/engines/lib/src/categories/category_words.dart`: which words count, what
   they point to, the floor, and the list of the app as a given.
2. *The order of the answers* (`ENG-005`) — **built 2026-12-26** beside it: the rules of the user (`rules.dart`), the usual category of the
   payee, what was confirmed, the words (`categorising.dart`). The tests of the vectors take their names, and both engines enter
   `tool/built_engines.txt`, once the store applies them.
3. *The store*, in parts. **An import gives its lines a category: built 2026-12-26** (`categoriser.dart`), without a new table.
   **The user's word on what the app found: built 2026-12-26** (`guess_repository.dart`), with version 5 of the tables: what waits by
   payee, confirm, correct, "always?" with the past entries, each with its undo, and how many proposals were kept. A category
   remembers what it was shipped as and what it was merged into. `rule` waits for a decision ("Needs input"). For the
   screens: a changed note keeps who chose the category and does not count as an agreement (read in `_sourceOf` and
   `_writeSplits`, 2026-12-26). What is missing: an entry opened again does not say that its category is a guess, nor lets the user
   accept it there. **The words have no table of their own**: they are counted when they are asked for,
   in the isolate of the database, by an SQL function that cuts a label. Measured on 2026-12-26 on this PC, 20,000 purchases in an
   encrypted file, one word in 80 % of the labels: 0.5 s the first time, 0.09 s after. A phone was not measured; if it is far slower,
   the table of the spec is the way back. What each label was cut into is kept in memory until the app closes. The replay counts the words by itself. Rows to hold in the tests: a divided purchase, an
   income that teaches a word, a label that a file replaces, a joined pair whose parts are hidden and come back, and what must teach
   nothing: a fee, the difference of a cash count. The time of a large import is measured again.
4. *The starter list* — **built 2026-12-26** in `packages/engines/lib/src/categories/starter_words.dart`, a list in the code and no
   table. It is read when the user's own words say nothing, finds its category under any name and through merges, and carries
   the "auto" mark. The words are the user's to read before they ship ("Needs input").
5. *The screens*, in three parts. *The form* — **built 2026-12-26**: the name of a payee that says nothing yet is asked about 250 ms
   after the last letter, and the answer is a chip marked "suggested". One question took 67 to 624 ms on this PC with 20,000 entries
   and 1,500 payees, most often about 75, with a full check running beside it each time; a phone was not measured. A guess does not
   follow an entry that turns from an expense into an income, and what is shown stays until the next answer.
   *"To confirm"* (`SCR-008`) — **built 2026-12-26**: one block for each payee or text of the bank, with its reason; one tap confirms
   it, another category corrects it, both with undo; a banner over the transactions, "(auto)" in the list, and one line that says why
   under the category of an entry. The captured payments of that page come with `WPK-024`. An imported entry does not show
   the text of the bank yet (`SCR-007`): that comes with the import screens. *"Always?"* — **built 2026-12-26**: asked after the second
   choice by hand, in "to confirm" and after an entry is saved; the settings say how many of the last proposals were kept. `ENG-005`
   and `ENG-026` are on the list of built engines: every vector runs. Not built: the rules of the user in the ledger (the table waits
   for an answer in "Needs input"), the "More options" of rule 9 that opens a rule, and the lines of receipts (`WPK-017`).
   The line in the settings follows an undo that is tapped there (mended after `e261679`).

**`WPK-018`, the trust core: the plan (2026-12-26).** Six slices, each tested, broken on purpose, checked whole and committed.

1. *Data health* (`ENG-014`, `TRU-007`). A pure function in `packages/engines` reads plain rows and gives the breaches, each with its
   invariant and entries; the store hands it the rows. Once a day (at the first opening and in the daily task) and on demand. The
   settings keep the day and the number found; a line at the top of the settings, and a page that opens each entry. It repairs nothing.
   **Built 2026-12-26.** By invariant: 1, 2, 3, 6 and 7 are checked; 4 shows only as a breach of 2; 5 leaves no trace in the rows and
   rests on tests. SQLite first picks the rows that could be wrong: on this PC, 20,000 entries take 40 ms (640 ms when every row was
   read), 200 ms with 1,500 transfers; no phone was measured. Found on the way and mended: a transfer that lost a leg made the whole
   list of transactions unreadable; an account that held two currencies made every balance fail, or lost its own total without a word.
   One of 40 random histories failed on the first version of the check, and the check was
   wrong: a purchase divided before its day changed to one without a rate waits with all its parts (`02` §1.3, 6, reworded). Known limits:
   such a purchase cannot be saved in its form until the rate is there ("parts need a rate"), not even its note; and the page looks again
   each time while the line in the settings keeps the look of the day, so the page can show something that the line tells tomorrow only.
   Slice 2 looks at the ledger before each backup: keep that result too.
2. *The backup file* (06 §9), without a screen: rows as lines per table, zip, sealed blocks, Argon2id off the main thread; read back
   into a new database. A test holds the list of the tables inside and outside; known answers; blocks moved, repeated, cut.
   **Built 2026-12-26, no screen uses it yet.** `store.backup.read` looks at the ledger, keeps that result and refuses on a breach of 1, 2
   or 3; `store.backup.fill` fills a new database or writes nothing, and gives what does not hold together. `app/lib/backup/` seals and
   opens, and opens again what it wrote before giving it. Two files are kept beside the tests and never made again: one by the app, one by
   `tools/backup_file.py` on libsodium, which also opens those of the app. They freeze version 5 of the tables: the next version needs
   a step in `BackupRepository.fill`. The random histories leave their ledger and go on in the restored one. On this PC, 20,000 entries:
   about a second to read, half a second to seal, one to two to fill; the key takes a third of a second. No phone was measured: do it in slice 3.
3. *Restore*: the swap with its marker, killed at each step; the recovery screen offers it; `SCR-023` without the export; the reminder.
4. *Lock and privacy* (`TRU-001`, `TRU-004`, `SCR-024`): PIN as a slow hash, waits, fingerprint, delay, covered task switcher, hidden amounts.
5. *Export* (`ENG-028`, `TRU-003`): CSV, Excel, JSON, filters. Reading it back (vectors 2 to 5) needs `CAP-012` of `WPK-015`.
6. *Delete everything* (`TRU-006`): built 2026-12-30, in the settings and on the lock (`app/lib/ui/erase_everything.dart`); `test/erased_places_test.dart`
   lists the places where the app keeps data. And the two guards of the network (`GRD-011`, `GRD-015`).

Receipt photos do not exist yet: the file has a place for them, and what concerns them comes with `WPK-017`.

`cleanLabel` and `placeWords` are not to be changed for this: the mark of each line that was imported rests on the first.

Excel files for the tests are written by LibreOffice, not by hand: a file made by the author of the reader shares its errors.

### Handoff of 2026-12-21 (history: its steps are done)

The spec is complete: `docs/spec/` 00 to 07, 296 items, checker at 0 findings. There is still no app code.

**What this session did**

- Wrote `06-architecture.md` and `07-delivery.md`, and corrected 00 to 05 where writing them exposed a gap.
- Gave the checker a self-test (`tools/test_spec_lint.py`): one deliberate break per rule, 33 tests. It exposed two
  rules the checker lacked: an item in two packages, and a package in another phase than its items.
- Four independent readers then reviewed the whole spec against itself and against the source of the pinned packages:
  47 findings, some of them the same defect seen twice, corrected in `25fdbef` and `ce501c1`. A final independent check then asked for three more corrections, made in
  `ce501c1`, and for two missing grades, added right after it.
- On 2026-12-22 the user answered every open choice. All 29 `DCN` items are ruled. The one that changed the plan is
  `DCN-029`: nothing is installed on an iPhone during step 1, and what needs a real one waits in `WPK-056`, whose
  hours do not cover it yet.

**What was run, and what was not**

- Run on Linux: the pinned packages install together; the encrypted database opens with its key and refuses a wrong
  one; the exact Flutter and Dart pin refuses any other version; the rate service answers for the dinar and the yen.
- Never run: any Android or iPhone build, anything on a phone or a Mac. The 14 `VER` tasks of 07 §3 list what that
  leaves unproven. `VER-001` comes first because everything stands on it.

**Next steps, in order**

1. `WPK-001` and `WPK-002` (07 §2): the toolchain and the stack proof, on a real Android phone. `WPK-002` ends with a
   written "go" or "no". Its code is thrown away.
2. `WPK-006` as soon as the user's files are in `samples/`.

07 was first produced by a script from the tables below; from now on it is edited by hand. Those tables are history.
Where they differ from 07, 07 wins.

### Pass 2b — state when the session stopped (2026-11-29, usage limit)

- Done, uncommitted: `docs/spec/00` to `04` and `README.md` amended for the rulings; `docs/spec/05-ux.md` written
  and clean under the checker.
- Checker: 207 findings, exit 1 — TRACE 165, REF 26 (the `VER` prefix is undefined), LINK 14, FILES 2. All of
  them wait on `06-architecture.md` and `07-delivery.md`, which do not exist yet.
- Left: write 06 (pinned versions, fallback, minimum OS versions) and 07 (work packages, `VER-001` to `VER-012`,
  budget table naming `DCN-015`, milestones A/B/C, defaults to ratify); replace the placeholder `HOURS_F_MVP1`
  in `DCN-015` (bottom-up total: 662 / 1125 / 1916 hours, against about 958 accepted); checker to green and its
  self-test; repoint the root `README.md` and research banners; add `samples/` to `.gitignore`; final check.
- Rollback copy of the pre-session state: scratchpad `pre-resume-snapshot.tgz`. It was cleared by the reboot of
  2026-11-30; see the Handoff section for the snapshot that replaces it.

### Handoff of 2026-11-30, session 1381fb0c (history: every step in it is done)

This session changed no spec file. It reconciled the cut-off session 52ccc120 against the files and its
transcript, and wrote into this plan the working data that existed only in that transcript. Nothing here was
reviewed by a second reader: re-measure a figure before leaning on it.

**The brief, in the user's words.** 2026-11-29: the best, complete, clean and clear expense manager, with real
insight, intelligence and suggestions, as a mobile app, with "real imagination and innovation". 2026-11-30:
pick up "with the same energy/imagination/innovation/expertise everywhere". In practice:

- Write as the best practitioner of each field the chapter touches: personal-finance product design, Flutter on
  Android and iPhone, ledger and multi-currency accounting, on-device text reading, behavioural evidence, privacy.
- Every chapter sets one unconventional idea beside the conventional one. The spec already does it, and 06 and 07
  must keep that level: a first screen that looks 45 days ahead; a proof ledger that calls a saving a saving only
  when the ledger shows it; the migration used as the training set for category suggestions; "history is not
  news" (`DCN-027`, `GRD-016`); every promise turned into a named guard test (`guard_…`).
- Free to run and private are rulings, not preferences (`DCN-021`, `DCN-024`): no paid service, no cloud model,
  nothing leaves the phone except the exchange-rate request.
- Plain words, short items, every figure with its grade. Hours are always estimates.

**State, re-measured 2026-11-30**

- `master` at `0cf9c8d` (pushed 2026-11-30): this plan, `docs/spec/` (README, 00 to 05), `tools/spec_lint.py`,
  `docs/research/08-intelligence.md` are committed as WIP. The working tree was clean after the push.
- Spec: 244 items, 44 tables. `05-ux.md` holds 29 screens and 7 notifications and is clean under the checker.
- All 22 items of the Pass 2b amendment are on disk: `DCN-021` to `DCN-028`; `CAP-007`, `CAP-011` to `CAP-013`,
  `RUL-004`; `COA-007`, `ASK-003`, `QRY-009` in phase Later; `ENG-025` to `ENG-028`; `GRD-015`, `GRD-016`.
- `python3 tools/spec_lint.py`: 207 findings, exit 1. TRACE 165 (no work package exists), REF 26 (all are the
  undefined `VER` prefix), LINK 14 (5 to `06-architecture.md`, 9 to `07-delivery.md`), FILES 2. Every one waits
  on the two missing chapters.
- One placeholder: `HOURS_F_MVP1` at `docs/spec/00-product.md:205`, inside `DCN-015`.
- Every `AGREED` entry from 15:25 onward was traced to an answer in the transcripts. The four entries stamped
  15:20 match the session's own note "Recording the four rulings" but their answer text was not re-read.

**Next steps, in order**

1. Read `docs/spec/README.md`, `00-product.md` and `tools/spec_lint.py` (365 lines) in full before writing.
2. Write `docs/spec/06-architecture.md`: the pinned stack below, re-read against pub.dev first; module layout;
   the encrypted database; the reader adapter for receipts; the fallback for each risky package; minimum Android
   and iOS versions (`VER-007`); the allow-list of hosts that `guard_no_paid_service` tests.
3. Write `docs/spec/07-delivery.md`: the work packages below (`WPK`: Phase, Requirements, Hours as `O / L / P`),
   the twelve verification tasks (`VER`: a build Phase and an Exit), the budget table, milestones A, B, C with
   checkpoint A1, risks, and "Defaults to ratify". Checker rules to satisfy: every build-phase item of 01, 03, 04
   and every `GRD` appears in one work package; each budget row gives two triples (ruled, planned), the planned
   one equal to the sum of its packages, and names a `DCN` when planned exceeds ruled.
4. Replace `HOURS_F_MVP1` with the final total (expected 662 / 1125 / 1916 hours).
5. Checker to zero findings. Then its self-test: one deliberate break per rule, each seen to fail, then restored.
6. Repoint the root `README.md` and the banners of research 04, 06 and 07 to the spec (none does today). The
   `.gitignore` part (`samples/`, `__pycache__/`) was done in `0cf9c8d`.
7. Final independent check, the four-row evidence table and the verification guide. Update the status rows.
8. Bring the items under "Needs input" to the user. On the PC, commit only when the user asks; a cloud session commits and pushes its branch after each verified step.

**Work packages for 07** (hours optimistic / likely / pessimistic; all Speculative; sums verified by script
2026-11-30)

| Package | Content | O | L | P |
|---|---|---|---|---|
| WPK-001 | Toolchain, CI, iPhone build | 18 | 32 | 54 |
| WPK-002 | Stack proof and ramp-up | 44 | 72 | 118 |
| WPK-003 | Money type, currency table, amount parsing | 16 | 26 | 44 |
| WPK-004 | Encrypted database | 16 | 24 | 40 |
| WPK-005 | App shell, French and English | 12 | 20 | 32 |
| WPK-006 | Reader comparison and Realbyte files check | 6 | 10 | 18 |
| | **Foundations** | **112** | **184** | **306** |
| WPK-010 | Ledger | 40 | 60 | 90 |
| WPK-011 | Currencies | 22 | 36 | 60 |
| WPK-012 | Quick add | 12 | 20 | 32 |
| WPK-013 | Search, reconciliation, cash, expected-back, coverage | 12 | 22 | 36 |
| WPK-014 | File import, CSV and Excel | 22 | 34 | 56 |
| WPK-015 | Migration import and Realbyte preset | 20 | 34 | 58 |
| WPK-016 | Categorisation, words, starter list | 24 | 40 | 66 |
| WPK-017 | Receipts | 46 | 74 | 122 |
| WPK-018 | Trust core and export | 26 | 44 | 70 |
| WPK-019 | Onboarding, settings, empty states, accessibility | 20 | 34 | 56 |
| | **Milestone A, capture and import core** | **244** | **398** | **646** |
| WPK-020 | Budgets | 24 | 38 | 64 |
| WPK-021 | Obligations (bills, subscriptions) | 24 | 38 | 62 |
| WPK-022 | Reminders | 14 | 22 | 36 |
| WPK-023 | Foresight | 44 | 74 | 120 |
| WPK-024 | Notification capture | 26 | 44 | 80 |
| | **Milestone B, budgets, bills and foresight** | **132** | **216** | **362** |
| WPK-030 | Fact registry and guardrail tests | 20 | 32 | 52 |
| WPK-031 | Insights | 20 | 34 | 56 |
| WPK-032 | Suggestions and proof | 28 | 46 | 76 |
| WPK-033 | "Can I afford it?" | 8 | 14 | 24 |
| WPK-034 | Worth-it | 12 | 20 | 32 |
| | **Milestone C, coach, ask and worth-it** | **88** | **146** | **240** |
| WPK-040 | Non-functional requirements | 14 | 24 | 40 |
| (no ID yet) | Hardening of step 1: 15 / 20 / 25 % of its 478 / 784 / 1288 feature hours, iPhone parity included | 72 | 157 | 322 |
| | **MVP-1** | **550** | **941** | **1610** |
| | **Foundations + MVP-1** | **662** | **1125** | **1916** |
| WPK-050 | Detection of recurring charges | 14 | 22 | 36 |
| WPK-051 | Budget proposals | 10 | 16 | 28 |
| WPK-052 | Month in review | 12 | 20 | 32 |
| WPK-053 | Goals | 12 | 20 | 32 |
| WPK-054 | Question patterns | 18 | 30 | 50 |
| WPK-055 | Value by category and own price index | 10 | 18 | 30 |
| WPK-056 | Hardening of step 2 | 11 | 25 | 52 |
| | **MVP-2** (ruled 94 / 170 / 285) | **87** | **151** | **260** |

Checkpoint A1, the first usable app: Foundations plus ledger, currencies, quick add, file import, migration,
categorisation and trust core is about 452 likely hours without hardening; with receipts about 526.

**Items per work package** (2026-12-21; checked by script: every item the checker traces is in exactly one
package of its own phase, the packages sum to 662 / 1125 / 1916 and 87 / 151 / 260). `WPK-041` is the
hardening of step 1, split from the milestone rows so that no hours moved.

- WPK-001: FND-001
- WPK-002: FND-007
- WPK-003: FND-002, FND-004, FND-005, FND-006, ENG-002, ENG-004
- WPK-004: FND-003
- WPK-005: FND-008
- WPK-006: no item
- WPK-010: LED-001, LED-002, LED-003, LED-004, LED-005, LED-007, LED-008, ENG-001
- WPK-011: CUR-001, CUR-002, CUR-003, CUR-004, CUR-005, CUR-006, LED-006, ENG-003, ENG-013
- WPK-012: CAP-001
- WPK-013: LED-009, LED-010, LED-011, CAP-006, ENG-007
- WPK-014: CAP-002, CAP-003, ENG-006, ENG-015
- WPK-015: CAP-012, CAP-013, ENG-027
- WPK-016: RUL-001, RUL-002, RUL-004, ENG-005, ENG-026
- WPK-017: CAP-007, CAP-011, ENG-025
- WPK-018: TRU-001, TRU-002, TRU-003, TRU-004, TRU-005, TRU-006, TRU-007, ENG-014, ENG-028, GRD-011, GRD-015
- WPK-019: SET-001, SET-002, SET-003, SET-004
- WPK-020: BUD-001, BUD-002, BUD-003, BUD-004, BUD-005, ENG-011
- WPK-021: OBL-001, OBL-002, OBL-004, OBL-005, OBL-006, ENG-008
- WPK-022: OBL-003, ENG-012
- WPK-023: FOR-001, FOR-002, FOR-003, FOR-004, ENG-009, ENG-010, ENG-016
- WPK-024: CAP-004, CAP-005
- WPK-030: ENG-017, GRD-001, GRD-002, GRD-003, GRD-004, GRD-005, GRD-006, GRD-012, GRD-013, GRD-014, GRD-016
- WPK-031: COA-004, INS-001, INS-002, INS-003, INS-004, INS-005, INS-006, INS-007, INS-008, INS-009, INS-010, INS-011
- WPK-032: COA-001, COA-002, COA-003, ENG-018, ENG-019, SUG-001, SUG-002, SUG-003, SUG-004, SUG-005, SUG-006, SUG-007, SUG-008, GRD-007, GRD-009, GRD-010
- WPK-033: ASK-001, QRY-001
- WPK-034: WTH-001, WTH-002, GRD-008
- WPK-040: NFR-001, NFR-002, NFR-003, NFR-004, NFR-005, NFR-006
- WPK-041: no item
- WPK-050: OBL-007, ENG-020, INS-012, SUG-009
- WPK-051: BUD-006, ENG-021, SUG-010, SUG-011
- WPK-052: COA-005, INS-013
- WPK-053: COA-006, ENG-024, INS-016, SUG-012
- WPK-054: ASK-002, ENG-022, QRY-002, QRY-003, QRY-004, QRY-005, QRY-006, QRY-007, QRY-008
- WPK-055: WTH-003, WTH-004, ENG-023, INS-014, INS-015, SUG-013
- WPK-056: no item

**Verification tasks for 07** (each is already cited by a `[VERIFY: …]` marker in the spec)

| Task | Fact to confirm | Cited in |
|---|---|---|
| VER-001 | Encrypted database, a migration, a background task and a local notification work together, on Android and iPhone | 01:84 |
| VER-002, VER-003 | Android notification capture; two facts, read the item to split them | 01:288 |
| VER-004 | A capture template built by the user from a real message | 01:305 |
| VER-005 | The daily rate fetch and the published figure and unit of the rate source | 01:448, 03:483 |
| VER-006 | Reminders: 48 pending at most on iPhone, exact alarms on Android | 01:665, 03:346 |
| VER-007 | Minimum Android and iOS versions that the pinned toolchain requires | 01:1161 |
| VER-008 | The daily background refresh on iPhone | 01:1171 |
| VER-009 | Detection windows and budget-proposal floors, which are defaults | 03:687, 03:711 |
| VER-010 | The 20-receipt reader test, Arabic included; it picks the iPhone reader | 00:266, 01:330, 03:807 |
| VER-011 | The owner's real Money Manager export and backup import correctly | 00:259, 01:416, 03:991 |
| VER-012 | The category-word floors, measured on the user's own history | 03:914 |

**Pins re-read on 2026-12-21** [Verified: pub.dev API and Flutter's Linux release list, all 41 packages, none
discontinued]. These replace the figures of 2026-11-29 below; a package not named here has not moved.

- Flutter stable 3.50.3, Dart 3.14.3 (released 2026-12-10).
- Moved (16): drift 2.36.0, drift_dev 2.36.0, sqlite3 3.9.3, go_router 18.2.1, flutter_local_notifications 23.2.0,
  file_picker 13.6.3, csv 8.1.0, xml 7.2.0, path_provider 2.1.7, local_auth 3.0.4, uuid 4.7.0, http 1.7.0,
  build_runner 2.17.2, very_good_analysis 11.1.0; for v1 and v2 only: home_widget 0.11.0, powersync 2.6.5.

**Pins for 06** [Verified by session 52ccc120 against the pub.dev API and Flutter's release list on 2026-11-29;
not re-read on 2026-11-30]

- Flutter stable 3.50.1, Dart 3.14.0 (released 2026-11-20).
- Data: drift 2.35.4, drift_dev 2.35.3, drift_flutter 0.3.1, sqlite3 3.9.2. Encryption through the `sqlite3`
  build hook with `source: sqlite3mc` and `PRAGMA key` at open. `sqlcipher_flutter_libs` and
  `sqlite3_flutter_libs` are end of life: do not use them.
- State and navigation: flutter_riverpod 3.5.0, riverpod_annotation 4.0.8, riverpod_generator 4.0.10,
  go_router 18.1.4.
- Notifications and background: flutter_local_notifications 23.0.4, workmanager 0.10.10,
  notification_listener_service 1.0.0, timezone 0.11.2.
- Capture and files: tesseract_ocr 0.6.0, image_picker 1.2.4, image 4.13.1, file_picker 13.4.1,
  share_plus 13.3.1, receive_sharing_intent 1.9.0, csv 8.0.0, archive 4.7.1, xml 7.1.0, path_provider 2.1.6.
- Security: local_auth 3.0.2, flutter_secure_storage 11.2.0, cryptography 2.9.0, crypto 3.0.8.
- Values and display: decimal 3.2.7, intl 0.20.3, uuid 4.6.0, rrule 0.2.18, fl_chart 1.3.2, http 1.6.0.
- Build and test: freezed 4.0.3, json_serializable 6.15.2, build_runner 2.17.1, mocktail 1.0.5,
  flutter_lints 6.0.0, very_good_analysis 11.0.0.
- For v1 and v2 only: home_widget 0.10.0, powersync 2.6.2, drift_sqlite_async 0.3.1.

**Facts behind the reader and import choices** (same session, same date)

- `tesseract_ocr` 0.6.0 (published 2026-11-14, BSD-3) wraps Tesseract 4 on both platforms and can also call
  Apple's reader on iPhone. It returns plain text with no positions, so `ENG-025` parses a list of text lines.
  Language files are bundled in the app; `tessdata_fast` has French and Arabic under Apache-2.0.
- `flutter_tesseract_ocr` is discontinued. `apple_vision_recognize_text` 0.1.0 has an unverified publisher.
- Google ML Kit text recognition sends usage metrics and identifiers to Google with no off switch and has no
  Arabic script (ML Kit terms and data-disclosure pages, opened 2026-11-29). It is excluded by `DCN-024`.
- `excel` 4.0.6 and `spreadsheet_decoder` 2.3.0 were last published in 2024, so `.xlsx` is read with `archive`
  and `xml`.
- Money Manager (Realbyte): an `.xlsx` with the headers Period, Accounts, Category, Subcategory, Note,
  Income/Expense, Description, Amount; its `.mmbak` backup is an SQLite file. One third-party page each:
  unverified until `VER-011` passes.

**Safety copies and sources**

Local machine only: `var/` is ignored by git and the `refs/recovery/*` ref was never pushed, so a cloud
clone has none of the items below. In a cloud session, skip this list; the committed work in `0cf9c8d` is the
source of truth.

- Snapshot of the uncommitted work as found on 2026-11-30, in `var/claude/recovery/` (ignored by git):
  `wip-20261130T095520.patch` (this plan) and `wip-untracked-20261130T095520.tgz` (the spec, the checker, research
  08). The same state is held by the git ref `refs/recovery/wip-20261130T095520`. Delete the ref only after the
  work is committed and pushed.
- Extracts of both transcripts are beside it: `s1-*.txt` (session 7a651d11) and `s2-*.txt` (session 52ccc120).
  `s2-user.txt` lines 514 to 626 hold the long summary this section was built from.
- To undo this session's edit to the plan and return to the state of 2026-11-29:
  `git checkout -- docs/plans/expense-manager.plan.md && git apply var/claude/recovery/wip-20261130T095520.patch`.
