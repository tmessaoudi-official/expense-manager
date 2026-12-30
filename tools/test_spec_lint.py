#!/usr/bin/env python3
"""Self-test of tools/spec_lint.py: one deliberate break per finding it can report, and per condition behind it.

Each test copies docs/spec/ to a temporary folder, breaks one thing and requires the rule that guards it to
report it, in the words that go with that break. The spec itself is never touched. A break that finds nothing to
change is an error, not a pass, and `test_every_finding_has_a_break` fails when one is added to the checker without
a break here.

Usage: python3 tools/test_spec_lint.py
"""
from __future__ import annotations

import functools
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from collections.abc import Callable
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec_lint  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SPEC = ROOT / "docs" / "spec"
CHECKER = Path(spec_lint.__file__)

Change = Callable[[Path], None]


class Recorder(spec_lint.Lint):
    """Notes which lines of the checker reported something."""

    def __init__(self, spec_dir: Path) -> None:
        super().__init__(spec_dir)
        self.reported: set[int] = set()

    def err(self, file: str, line: int, rule: str, msg: str) -> None:
        self.reported.add(sys._getframe(1).f_lineno)
        super().err(file, line, rule, msg)


@functools.cache
def lint(change: Change | None) -> Recorder:
    with tempfile.TemporaryDirectory() as tmp:
        spec = Path(tmp) / "spec"
        shutil.copytree(SPEC, spec)
        if change:
            change(spec)
        found = Recorder(spec)
        found.load()
        found.parse()
        found.check()
        return found


def sub(file: str, pattern: str, replacement: str) -> Change:
    """Replace the first match of a pattern; refuse to run when it matches nothing or changes nothing."""

    def apply(spec: Path) -> None:
        path = spec / file
        before = path.read_text(encoding="utf-8")
        after, n = re.subn(pattern, replacement, before, count=1, flags=re.M)
        if n != 1 or after == before:
            raise AssertionError(f"the break did not land: {pattern!r} in {file}")
        path.write_text(after, encoding="utf-8")

    return apply


def append(file: str, text: str) -> Change:
    def apply(spec: Path) -> None:
        with (spec / file).open("a", encoding="utf-8") as fh:
            fh.write("\n" + text + "\n")

    return apply


REQ, DATA, ENG, INT = "01-requirements.md", "02-data-model.md", "03-engines.md", "04-intelligence.md"
PROD, ARCH, DEL = "00-product.md", "06-architecture.md", "07-delivery.md"

# Each: the rule, words of the finding, the change that causes it.
BREAKS: list[tuple[str, str, Change]] = [
    ("FILES", "required spec file", lambda spec: (spec / ARCH).unlink()),
    ("FENCE", "unclosed", append(REQ, "```")),
    ("ID-DUP", "LED-001 already", append(REQ, "### LED-001 — Accounts again\n- **Phase:** v1")),
    ("ENTITY-DUP", "table Account defined twice", append(DATA, "### Entity: Account")),
    ("HEAD", "item heading", sub(REQ, r"^### LED-001 — ", "### LED-001 - ")),
    ("FIELD-DUP", "two `Phase`", sub(REQ, r"^(### LED-001 .*)$", r"\1\n- **Phase:** MVP-1")),
    ("COLUMN-DUP", "numeric_code listed twice", sub(DATA, r"^(\| `numeric_code` .*)$", r"\1\n\1")),
    ("PHASE", "`MVP-9`", sub(REQ, r"^(### LED-001 .*\n- \*\*Phase:\*\*) MVP-1", r"\1 MVP-9")),
    ("FIELD", "LED-001 is missing `iOS`", sub(REQ, r"^(### LED-001 .*\n(?:.*\n)*?)- \*\*iOS:\*\* .*\n", r"\1")),
    (
        "ACCEPT",
        "LED-008 needs",
        sub(REQ, r"^(### LED-008 (?:.*\n)*?- \*\*Acceptance:\*\*)\n(?:  +.*\n)+", r"\1 it works\n"),
    ),
    (
        "VECTORS",
        "ENG-014 needs",
        sub(ENG, r"^(### ENG-014 (?:.*\n)*?- \*\*Test vectors:\*\*)\n(?:  +.*\n)+", r"\1 none yet\n"),
    ),
    ("BASIS", "`euros`", sub(ENG, r"^- \*\*Basis:\*\* pocket$", "- **Basis:** euros")),
    (
        "GUARD",
        "INS-001 lists no",
        sub(INT, r"^(### INS-001 (?:.*\n)*?- \*\*Guardrails:\*\*) .*$", r"\1 the usual ones"),
    ),
    ("DECISION", "`Maybe`", sub(PROD, r"^- \*\*Status:\*\* Ruled$", "- **Status:** Maybe")),
    ("GUARD-TEST", "must name a build-time test", sub(INT, r"`guard_no_free_digits`", "A test")),
    ("HOURS", "must read", sub(DEL, r"^- \*\*Hours:\*\* \d+ / \d+ / \d+", "- **Hours:** about a week")),
    ("VERIFY-PHASE", "VER-001 must", sub(DEL, r"^(### VER-001 .*\n- \*\*Phase:\*\*) Foundations", r"\1 v1")),
    ("PHASE-ORDER", "in `Depends`", sub(REQ, r"^(- \*\*Depends:\*\*) CAP-007, LED-004", r"\1 CAP-008")),
    ("DATA", "table `PocketSettings`", sub(REQ, r"`Account`, `PocketSetting`", "`Account`, `PocketSettings`")),
    ("REF", "LED-099 is referenced but never", append(REQ, "See `LED-099`.")),
    ("VERIFY", "a bare VERIFY", append(REQ, "This needs a VERIFY.")),
    ("OPEN", "placeholder text", append(REQ, "The threshold is TBD.")),
    ("PLACEHOLDER", "HOURS_F_MVP1", append(REQ, "The total is HOURS_F_MVP1 hours.")),
    ("LINK", "99-gone.md", append(REQ, "[gone](99-gone.md)")),
    ("TRACE", "LED-009", sub(DEL, r"\bLED-009, ", "")),
    ("TRACE-DUP", "LED-001 is in both", sub(DEL, r"\bLED-009, ", "LED-009, LED-001, ")),
    (
        "TRACE-PHASE",
        "builds LED-009",
        sub(DEL, r"^(### WPK-050 .*\n(?:.*\n)*?- \*\*Requirements:\*\*) ", r"\1 LED-009, "),
    ),
    (
        "VERIFY-UNUSED",
        "VER-099",
        append(DEL, "### VER-099 — Nobody asks\n- **Phase:** MVP-1\n- **Exit:** It is known."),
    ),
    ("HOURS-SUM", "add up to", sub(DEL, r"^(- \*\*Hours:\*\*) \d+ /", r"\1 999 /")),
    ("BUDGET", "phase MVP-2 has no row", sub(DEL, r"^\| \*{0,2}MVP-2\*{0,2} \|.*\n", "")),
    # The other conditions behind the same rules.
    ("FILES", "directory does not exist", lambda spec: shutil.rmtree(spec)),
    ("DATA", "column `Account.nothing`", sub(REQ, r"`Account`, `PocketSetting`", "`Account.nothing`")),
    ("REF", "unknown prefix `XYZ`", append(REQ, "See XYZ-001.")),
    ("VERIFY", "LED-001 is not a verification task", append(REQ, "[VERIFY: LED-001]")),
    ("PHASE-ORDER", "in `Android`", sub(REQ, r"^(### LED-001 (?:.*\n)*?- \*\*Android:\*\*) ", r"\1 CAP-008 ")),
    ("TRACE", "ENG-003 (MVP-1) is in no", sub(DEL, r"\bENG-003, ", "")),
    ("TRACE", "INS-002 (MVP-1) is in no", sub(DEL, r"\bINS-002, ", "")),
    ("TRACE", "GRD-002 (no phase) is in no", sub(DEL, r"\bGRD-002, ", "")),
    ("BUDGET", "`MVP-2` needs a ruled", sub(DEL, r"^(\| \*{0,2}MVP-2\*{0,2} \|)[^|]*\|", r"\1 enough |")),
    (
        "BUDGET",
        "names no decision",
        sub(DEL, r"^(\| \*{0,2}Foundations \+ MVP-1\*{0,2} \|.*?)`DCN-\d{3}`.*`DCN-\d{3}`", r"\1a decision"),
    ),
    ("MOMENTS", "says nothing of: over time", sub(DEL, r"^(\| Budgets: WPK-020 \|[^|]*\|[^|]*\|)[^|]*\|", r"\1  |")),
    ("MOMENTS", "says nothing of: after a new install", sub(DEL, r"^(\| Budgets: WPK-020 \|.*)\|[^|]*\|$", r"\1|")),
    ("MOMENTS", "names no package", sub(DEL, r"^(\| Other currencies: WPK-011 \|.*) Later: WPK-031 ", r"\1 Later ")),
    ("MOMENTS", "names no package", sub(DEL, r"^(\| Other currencies: WPK-011 \|.*) Later: WPK-031 ", r"\1 later: `GRD-016` ")),
    ("MOMENTS", "and not why", sub(DEL, r"None: a photo gives no advice", "None")),
    ("MOMENTS", "and not why", sub(DEL, r"None: a photo gives no advice", "none.")),
    ("MOMENTS", "WPK-020 is in no row", sub(DEL, r"^\| Budgets: WPK-020 \|.*\n", "")),
    ("MOMENTS", "WPK-010 is in no row", sub(DEL, r"^\| Feature \|", "| Thing |")),
]


class SpecLintTest(unittest.TestCase):
    maxDiff = None

    def test_the_spec_is_clean(self) -> None:
        self.assertEqual(lint(None).findings, [])

    def test_every_finding_has_a_break(self) -> None:
        source = CHECKER.read_text(encoding="utf-8").splitlines()
        calls = {n for n, line in enumerate(source, 1) if "self.err(" in line}
        self.assertGreater(len(calls), 30)
        reported = set().union(*(lint(change).reported for _, _, change in BREAKS))
        self.assertEqual({n: source[n - 1].strip() for n in sorted(calls - reported)}, {})

    def test_a_finding_stops_the_build(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            for spec, code in ((SPEC, 0), (Path(tmp), 1)):
                done = subprocess.run([sys.executable, CHECKER, spec], stdout=subprocess.DEVNULL, check=False)
                self.assertEqual(done.returncode, code)


def _add(number: int, rule: str, words: str, change: Change) -> None:
    def test(self: SpecLintTest) -> None:
        found = [line for line in lint(change).findings if f": {rule}: " in line and words in line]
        self.assertTrue(found, lint(change).findings)

    test.__doc__ = f"breaking the spec for {rule} is reported as {rule}: {words}"
    setattr(SpecLintTest, f"test_break_{number:02}_{rule.lower().replace('-', '_')}", test)


for _number, _break in enumerate(BREAKS, 1):
    _add(_number, *_break)

if __name__ == "__main__":
    unittest.main()
