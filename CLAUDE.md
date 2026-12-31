# expense-manager

A Flutter expense manager (Android first, iPhone committed; France and Tunisia; EUR and TND), built from its own
spec. What is built so far: the status table of the plan.

## Resume here

- Read `docs/plans/expense-manager.plan.md`, section "Handoff — resume here", then "Needs input": the next
  steps are listed there in order.
- `tool/setup` once, then `tool/check code` before every commit: formats, lint, the project's own checks, every
  test. A new check needs a deliberate break in `test/`. The build server does the Android and iPhone builds.
- The code follows `docs/spec/06-architecture.md` §4: calculations in `packages/engines`, data in `packages/store`,
  the phone and the screens in `app`, the way to Google Drive in `packages/drive_access`. No text is written in a screen: `app/lib/l10n/app_fr.arb`, then `app_en.arb`.
- The spec is `docs/spec/` (its README first), complete since 2026-12-21. Checker: `python3 tools/spec_lint.py`;
  it must print 0 findings before a commit that touches the spec. After changing the checker, run
  `python3 tools/test_spec_lint.py`: each rule needs a deliberate break there.

## Rules for every session

- The repository is public. Never commit a real export, receipt or statement; keep them in `samples/` (ignored).
- Free to run and private are rulings (`DCN-021`, `DCN-024`): no paid service, no cloud model, nothing leaves
  the phone except the exchange-rate request and, once the user connected it, a sealed backup to their own Google Drive (`DCN-034`).
- Product decisions belong to the user: they go to the plan's "Needs input", never decided alone.
- On the developer's machine, commits happen only when the user asks. A cloud session: see below.
- `.claude/push-batch` is `1`: every push goes through unmarked. It was set when the repo had no CI; it has one since
  2026-12-22 (free, the repository is public), so the value is the user's to review.

## A cloud session

Detected by `CLAUDE_CODE_REMOTE=true` with `HOME` resolving to `/root`. The kit's `cloud/machine-notes.md`
§ Git governs git there and wins over this file.

- Work on the branch the harness gave (`claude/...` or `ccr-...`); never push `master`. Commit and push that
  branch after each verified step without waiting to be asked, as two separate commands: work left unpushed
  when the session ends never reaches the PC. This is the user's standing request (ruling 2026-11-30, plan
  Decisions Log), not a breach of commit-on-request.
- Before the first commit, check `git config user.name` and `git config user.email` are the developer's.
  Commits are unsigned, with no `Co-Authored-By` or `Claude-Session` trailer. The developer lands the branch on
  the PC with `land.sh`, which signs it.
- A new numbered item (`DCN-`, `VER-`, a plan row): take the next free number at write time (`git fetch origin`,
  then read the file at `origin/master`), so the two sides never pick the same one.
- Flutter: `.claude/cloud-setup.sh` installs it when the environment is made. Run `tool/setup` first all the same: it is short
  when Flutter is there, and repairs what is missing. Then `tool/check code` before every commit, as on the PC.
- The session has no Android SDK, no emulator, no Mac and no `samples/`. The build server makes the Android build from every
  pushed branch: `gh run list --branch <branch>`, then `gh run view <id>`. A red `check` is a fault to look at. Android 17 is
  checked in part only, and its warning says what was left out. The iPhone build runs when `app/ios`, a pubspec, the lock or its own
  tools change, and each night on `master`; for any other change that matters there: `gh workflow run iphone.yml --ref <branch>`. A run
  that "was not acquired by Runner" never got a Mac: start it again (`gh run rerun <id>`), and claim nothing before it is green.
- For the user's phone: the package `android-release-without-key` of a green run, on its page on GitHub, kept for 7 days.
- GitHub refuses on `master` an unsigned commit, a forced push and a deletion, for everyone (since 2026-12-28; the first and the
  last were tried, on a branch of its own). It cannot refuse a commit that GitHub signs itself (its web page, its API, a tool that uses it), nor a push of
  commits the PC signed. Never use these: `master` moves from the PC only.
- `var/` and `refs/recovery/*` exist only on the PC. The checker needs only `python3` 3.9+ (standard library).

## On the developer's machine

- Commits are signed, made by pathspec, and pushed to `master` (the remote's default branch).
