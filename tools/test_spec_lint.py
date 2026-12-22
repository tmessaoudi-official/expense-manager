#!/usr/bin/env python3
"""Self-test of tools/spec_lint.py: one deliberate break per rule.

Each test copies docs/spec/ to a temporary folder, breaks one thing and requires the rule that guards it to
report it. The spec itself is never touched. A break that finds nothing to change is an error, not a pass, and
`test_every_rule_has_a_break` fails when a rule is added to the checker without a break here.

Usage: python3 tools/test_spec_lint.py
"""
from __future__ import annotations

import re
import shutil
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
RULE_RE = re.compile(r"^[^:]*:\d+: ([A-Z-]+): ")


def codes(spec: Path) -> list[str]:
    lint = spec_lint.Lint(spec)
    lint.load()
    lint.parse()
    lint.check()
    return [m.group(1) for f in lint.findings if (m := RULE_RE.match(f))]


def sub(file: str, pattern: str, replacement: str) -> Callable[[Path], None]:
    """Replace the first match of a pattern; refuse to run when it matches nothing or changes nothing."""

    def apply(spec: Path) -> None:
        path = spec / file
        before = path.read_text(encoding="utf-8")
        after, n = re.subn(pattern, replacement, before, count=1, flags=re.M)
        if n != 1 or after == before:
            raise AssertionError(f"the break did not land: {pattern!r} in {file}")
        path.write_text(after, encoding="utf-8")

    return apply


def append(file: str, text: str) -> Callable[[Path], None]:
    def apply(spec: Path) -> None:
        with (spec / file).open("a", encoding="utf-8") as fh:
            fh.write("\n" + text + "\n")

    return apply


REQ, DATA, ENG, INT = "01-requirements.md", "02-data-model.md", "03-engines.md", "04-intelligence.md"
PROD, ARCH, DEL = "00-product.md", "06-architecture.md", "07-delivery.md"

BREAKS: dict[str, Callable[[Path], None]] = {
    "FILES": lambda spec: (spec / ARCH).unlink(),
    "FENCE": append(REQ, "```"),
    "ID-DUP": append(REQ, "### LED-001 — Accounts again\n- **Phase:** v1"),
    "ENTITY-DUP": append(DATA, "### Entity: Account"),
    "HEAD": sub(REQ, r"^### LED-001 — ", "### LED-001 - "),
    "FIELD-DUP": sub(REQ, r"^(### LED-001 .*)$", r"\1\n- **Phase:** MVP-1"),
    "COLUMN-DUP": sub(DATA, r"^(\| `numeric_code` .*)$", r"\1\n\1"),
    "PHASE": sub(REQ, r"^(### LED-001 .*\n- \*\*Phase:\*\*) MVP-1", r"\1 MVP-9"),
    "FIELD": sub(REQ, r"^(### LED-001 .*\n(?:.*\n)*?)- \*\*iOS:\*\* .*\n", r"\1"),
    "ACCEPT": sub(REQ, r"^(### LED-008 (?:.*\n)*?- \*\*Acceptance:\*\*)\n(?:  +.*\n)+", r"\1 it works\n"),
    "VECTORS": sub(ENG, r"^(### ENG-014 (?:.*\n)*?- \*\*Test vectors:\*\*)\n(?:  +.*\n)+", r"\1 none yet\n"),
    "BASIS": sub(ENG, r"^- \*\*Basis:\*\* pocket$", "- **Basis:** euros"),
    "GUARD": sub(INT, r"^(### INS-001 (?:.*\n)*?- \*\*Guardrails:\*\*) .*$", r"\1 the usual ones"),
    "DECISION": sub(PROD, r"^- \*\*Status:\*\* Ruled$", "- **Status:** Maybe"),
    "GUARD-TEST": sub(INT, r"`guard_no_free_digits`", "A test"),
    "HOURS": sub(DEL, r"^- \*\*Hours:\*\* \d+ / \d+ / \d+", "- **Hours:** about a week"),
    "VERIFY-PHASE": sub(DEL, r"^(### VER-001 .*\n- \*\*Phase:\*\*) Foundations", r"\1 v1"),
    "PHASE-ORDER": sub(REQ, r"^(- \*\*Depends:\*\*) CAP-007, LED-004", r"\1 CAP-008"),
    "DATA": sub(REQ, r"`Account`, `PocketSetting`", "`Account`, `PocketSettings`"),
    "REF": append(REQ, "See `LED-099`."),
    "VERIFY": append(REQ, "This needs a VERIFY."),
    "OPEN": append(REQ, "The threshold is TBD."),
    "PLACEHOLDER": append(REQ, "The total is HOURS_F_MVP1 hours."),
    "LINK": append(REQ, "[gone](99-gone.md)"),
    "TRACE": sub(DEL, r"\bLED-009, ", ""),
    "TRACE-DUP": sub(DEL, r"\bLED-009, ", "LED-009, LED-001, "),
    "TRACE-PHASE": sub(DEL, r"^(### WPK-050 .*\n(?:.*\n)*?- \*\*Requirements:\*\*) ", r"\1 LED-009, "),
    "VERIFY-UNUSED": append(DEL, "### VER-099 — Nobody asks\n- **Phase:** MVP-1\n- **Exit:** It is known."),
    "HOURS-SUM": sub(DEL, r"^(- \*\*Hours:\*\*) \d+ /", r"\1 999 /"),
    "BUDGET": sub(DEL, r"^\| \*{0,2}MVP-2\*{0,2} \|.*\n", ""),
}


class SpecLintTest(unittest.TestCase):
    maxDiff = None

    def broken(self, change: Callable[[Path], None] | None) -> list[str]:
        with tempfile.TemporaryDirectory() as tmp:
            spec = Path(tmp) / "spec"
            shutil.copytree(SPEC, spec)
            if change:
                change(spec)
            return codes(spec)

    def test_the_spec_is_clean(self) -> None:
        self.assertEqual(self.broken(None), [])

    def test_every_rule_has_a_break(self) -> None:
        source = Path(spec_lint.__file__).read_text(encoding="utf-8")
        rules = set(re.findall(r"self\.err\([^\"]*?, \"([A-Z-]+)\", ", source))
        self.assertGreater(len(rules), 20)
        self.assertEqual(rules, set(BREAKS))

    def test_over_budget_without_a_decision(self) -> None:
        """The second half of BUDGET: planning more hours than ruled must name the decision that allows it."""
        found = self.broken(sub(DEL, r"^(\| \*{0,2}Foundations \+ MVP-1\*{0,2} \|.*)DCN-\d{3}", r"\1a decision"))
        self.assertIn("BUDGET", found)


def _add(rule: str, change: Callable[[Path], None]) -> None:
    def test(self: SpecLintTest) -> None:
        self.assertIn(rule, self.broken(change))

    test.__doc__ = f"breaking the spec for {rule} is reported as {rule}"
    setattr(SpecLintTest, "test_break_" + rule.lower().replace("-", "_"), test)


for _rule, _change in BREAKS.items():
    _add(_rule, _change)

if __name__ == "__main__":
    unittest.main()
