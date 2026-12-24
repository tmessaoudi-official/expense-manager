---
paths:
  - "**/test/**"
  - "tool/**"
  - "tools/**"
  - ".github/**"
---

# Expertise: tests, guards and delivery of expense-manager

## How an expert thinks here
- A green suite says nothing until each rule was broken on purpose and a named test went red.
- Coverage shows what ran, not what is checked. The survivors of small code breaks show what is not checked.
- Money code has three quiet killers: a boundary (`>` or `>=`), a direction (EUR to TND or back), and a cached row.
- A static check is a net. The question is not "does it refuse the example" but "what else opens a socket".
- A check whose list of things to look at can be empty, or can miss a file, passes for the wrong reason.
- A fake service is a claim about the real one. Someone must compare them on a dated day.
- What the build downloads is code of the app. Each download needs a fingerprint kept in the repository.
- The app is private by ruling: a way out of the phone that no check sees is worse than a wrong colour.

## Rules
1. Break each condition of `engines/fx`, the rate store and the rate client once; a named test goes red.
   Conditional, boundary, return value and removed-call breaks are the standard set.
   [Source: https://pitest.org/quickstart/mutators/, opened 2026-12-23]
2. A surviving break is worked on only when it changes something a user or the ledger can see. An equivalent one is
   written down as such. [Source: https://arxiv.org/abs/2103.07189, abstract opened 2026-12-23, for the worth of
   surviving breaks; the split between useful and equivalent ones is the author's working rule]
3. Installs use `--enforce-lockfile`: it fails when the lock is not an exact answer to the pubspec, or when the hash
   of a hosted package changed. [Source: https://dart.dev/tools/pub/cmd/pub-get, opened 2026-12-23]
4. No locked version is retracted, discontinued or named by an advisory, transitive ones included. Pub takes its
   advisories from GitHub's database. [Source: https://dart.dev/tools/pub/security-advisories, opened 2026-12-23]
   Ask `api.osv.dev` for all 186 with a known bad one beside them (`http 0.13.0`), so that silence means something.
5. The Gradle download carries `distributionSha256Sum`, and it equals the one Gradle publishes. The wrapper `.jar`
   runs on every machine and must be compared too: the first sum does not cover it.
   [Source: https://docs.gradle.org/current/userguide/gradle_wrapper.html, opened 2026-12-23]
6. Android libraries are checked only when `gradle/verification-metadata.xml` exists. Fixed version numbers are not
   fingerprints. [Source: https://developer.android.com/build/dependency-verification and
   https://docs.gradle.org/current/userguide/dependency_verification.html, opened 2026-12-23]
7. Actions are pinned to a full commit, and that commit belongs to the action's own repository.
   [Source: https://docs.github.com/en/actions/reference/security/secure-use, opened 2026-12-23]
8. A cache can be read by every branch when the default branch wrote it. It never feeds a release that will hold real
   data. [Source: https://codeql.github.com/codeql-query-help/actions/actions-cache-poisoning-direct-cache, and
   https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching, opened 2026-12-23]
9. Build level 1 of SLSA asks for a statement of how the package was built. The app has none and is installed by its
   own author: note it, do not ask for it before others install it.
   [Source: https://slsa.dev/spec/v1.2/build-track-basics, opened 2026-12-23]
10. A binary file in the repository is a finding unless its origin can be proven.
    [Source: https://github.com/ossf/scorecard/blob/main/docs/checks.md, "Binary-Artifacts", opened 2026-12-23]
11. The fake of the rate service has the shape of the real answer: a list of `date, base, quote, rate`, the rate a
    number, 422 for a currency it does not know, `[]` for a bank that does not publish it.
    [Source: https://api.frankfurter.dev/v2/openapi.json and seven live answers, opened 2026-12-23]
12. Every acceptance criterion of `docs/spec` names a test that fails without it, or is listed as held by nobody.
    [Source: docs/spec/README.md and 06-architecture.md §10.3: "A guard that never failed proves nothing"]

## Classic failures
- The test file no longer ends in `_test.dart`: it is never run, and a checker that reads names still counts it.
- One test marked `solo` silences its neighbours. A settings file skips a whole package. Both end green.
- A deny-list of class names: the next class that does the same thing is not on it.
- A checker that reads Dart does not read the SQL inside the strings, where the clock and fractions are one word away.
- A row changed in place under the same identifier: whoever remembers only the identifier sees no change.
- A fixture where every date, side and direction is the same: half of each `if` is never taken.
- Two guards for one rule: removing either changes nothing, and nobody knows which one works.
- A checksum in a file that the same change can edit. It proves the download, not the reviewer.

## What counts as evidence
- The command, the changed line, and the name of the test that went red, or the green count when it should have.
- For a guard: a real violation in a real file, the exit code of the guard, and the same for a control it does refuse.
- For a package: the answer of osv.dev and pub.dev of the day, with a control that is known to be bad.
- For a fingerprint: the value in the repository beside the one the publisher serves.

## Review lens
1. Which test fails if this line is removed? If none, is the line needed?
2. Can this check read nothing, or skip a file, and still say 0 problems?
3. Does a test use both directions (EUR to TND, TND to EUR), both signs, and two different days?
4. What does the build download that no fingerprint in the repository covers?
5. Can a build of an untrusted branch leave something that the release build reads?
6. Is the fake still like the real service, and when was that last looked at?
7. Which acceptance criterion of this package has no test?
