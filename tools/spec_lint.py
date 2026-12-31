#!/usr/bin/env python3
"""Spec checker for docs/spec/.

Checks the spec against itself so its chapters cannot drift apart. Prints one
line per finding as `file:line: RULE: message` and exits 1 when any exist.

Usage: python3 tools/spec_lint.py [spec_dir]      (default: <repo>/docs/spec)

Conventions it enforces are described in docs/spec/README.md. In short:
  - An item is a heading `### ABC-123 — Title` followed by `- **Field:** value` lines.
  - A table is a heading `### Entity: Name` followed by a Markdown table whose
    first column is the column name.
  - Text inside code fences is never scanned.
"""
from __future__ import annotations

import re
import sys
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path

REQUIRED_FILES = [
    "README.md",
    "00-product.md",
    "01-requirements.md",
    "02-data-model.md",
    "03-engines.md",
    "04-intelligence.md",
    "05-ux.md",
    "06-architecture.md",
    "07-delivery.md",
]
PHASES = ["Foundations", "MVP-1", "MVP-2", "v1", "v2", "Later"]
BUILD_PHASES = {"Foundations", "MVP-1", "MVP-2"}
BASES = {
    "pocket",
    "line currency",
    "charge currency",
    "account currency",
    "reporting at planning rate",
    "rate of the day",
    "none",
}
MOMENTS = ["when one writes", "at a glance", "over time", "as advice", "after a new install"]
DECISION_STATES = {"Ruled", "Default", "Open"}

# Fields an item must carry, by (file, prefix). "*" = every prefix in that file
# not listed explicitly. Second tuple = fields required only in build phases.
RULES: dict[tuple[str, str], tuple[tuple[str, ...], tuple[str, ...]]] = {
    ("00-product.md", "DCN"): (("Status", "Ruling"), ()),
    ("01-requirements.md", "*"): (
        ("Phase",),
        ("Data", "Android", "iOS", "Acceptance", "Source"),
    ),
    ("03-engines.md", "*"): (
        ("Phase", "Basis"),
        ("Data", "Inputs", "Outputs", "Rules", "Test vectors"),
    ),
    ("04-intelligence.md", "GRD"): (("Rule", "Check"), ()),
    ("04-intelligence.md", "*"): (
        ("Phase", "Basis"),
        ("Data", "Min data", "Cold start", "Drill-down", "Guardrails"),
    ),
    ("05-ux.md", "NTF"): (("Phase", "Requirements"), ("Trigger", "Text")),
    ("05-ux.md", "*"): (("Phase", "Requirements"), ("States",)),
    ("07-delivery.md", "VER"): (("Phase", "Exit"), ()),
    ("07-delivery.md", "WPK"): (("Phase", "Requirements", "Hours"), ()),
}
# Items in these files must be covered by a work package when in a build phase.
TRACED_FILES = {"01-requirements.md", "03-engines.md", "04-intelligence.md"}
# Guardrails carry no phase: each one must still be built by some work package.
ALWAYS_TRACED_PREFIXES = {"GRD"}
# A field that may point forward to a later phase ("this grows into X").
FORWARD_FIELDS = {"Extended by"}
# Look like item ids but are ordinary technical tokens (AES-256, SHA-256, ...).
IGNORED_PREFIXES = {"AES", "SHA", "ISO", "RFC", "UTF", "RSA"}

ID_RE = re.compile(r"\b([A-Z]{3})-(\d{3})\b")
HEAD_RE = re.compile(r"^###\s+([A-Z]{3}-\d{3})\s+—\s+(\S.*?)\s*$")
ENTITY_RE = re.compile(r"^###\s+Entity:\s+`?([A-Za-z][A-Za-z0-9]*)`?\s*$")
ANY_HEAD_RE = re.compile(r"^#{1,6}\s")
FIELD_RE = re.compile(r"^- \*\*([A-Za-z][A-Za-z -]*):\*\*\s*(.*)$")
NUMBERED_RE = re.compile(r"^\s+\d+\.\s+\S")
VERIFY_RE = re.compile(r"\[VERIFY:\s*([A-Z]{3}-\d{3})\]")
FORBIDDEN_RE = re.compile(r"\b(TBD|TODO|FIXME)\b|\?\?\?")
# A name standing in for a figure, such as TOTAL_HOURS. Code names belong in backticks and are not matched.
PLACEHOLDER_RE = re.compile(r"\b[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+\b")
CODE_SPAN_RE = re.compile(r"`[^`]*`")
LINK_RE = re.compile(r"\]\(([^)#\s]+\.md)(#[^)]*)?\)")
HOURS_RE = re.compile(r"^(\d+)\s*/\s*(\d+)\s*/\s*(\d+)")
TRIPLE_RE = re.compile(r"(\d[\d ]*)\s*/\s*(\d[\d ]*)\s*/\s*(\d[\d ]*)")
GUARD_TEST_RE = re.compile(r"`guard_[a-z0-9_]+`")


@dataclass
class Item:
    id: str
    file: str
    line: int
    fields: dict[str, str] = field(default_factory=dict)
    numbered: Counter = field(default_factory=Counter)

    @property
    def prefix(self) -> str:
        return self.id[:3]

    @property
    def phase(self) -> str:
        return self.fields.get("Phase", "").split(" ")[0].strip()


class Lint:
    def __init__(self, spec_dir: Path) -> None:
        self.dir = spec_dir
        self.findings: list[str] = []
        self.items: dict[str, Item] = {}
        self.entities: dict[str, set[str]] = {}
        self.lines: dict[str, list[tuple[int, str]]] = {}  # non-fenced lines

    def err(self, file: str, line: int, rule: str, msg: str) -> None:
        self.findings.append(f"{file}:{line}: {rule}: {msg}")

    # ---------------------------------------------------------------- parsing
    def load(self) -> bool:
        ok = True
        if not self.dir.is_dir():
            self.err(str(self.dir), 0, "FILES", "spec directory does not exist")
            return False
        for name in REQUIRED_FILES:
            if not (self.dir / name).is_file():
                self.err(name, 0, "FILES", "required spec file is missing")
                ok = False
        for path in sorted(self.dir.glob("*.md")):
            fenced = False
            kept: list[tuple[int, str]] = []
            for n, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if raw.lstrip().startswith("```"):
                    fenced = not fenced
                    continue
                if not fenced:
                    kept.append((n, raw))
            if fenced:
                self.err(path.name, 0, "FENCE", "unclosed code fence")
            self.lines[path.name] = kept
        return ok

    def parse(self) -> None:
        for name, lines in self.lines.items():
            item: Item | None = None
            entity: str | None = None
            last_field: str | None = None
            for n, text in lines:
                head = HEAD_RE.match(text)
                ent = ENTITY_RE.match(text)
                if head:
                    entity, last_field = None, None
                    item = Item(head.group(1), name, n)
                    if item.id in self.items:
                        first = self.items[item.id]
                        self.err(name, n, "ID-DUP", f"{item.id} already defined at {first.file}:{first.line}")
                    else:
                        self.items[item.id] = item
                    continue
                if ent:
                    item, last_field = None, None
                    entity = ent.group(1)
                    if entity in self.entities:
                        self.err(name, n, "ENTITY-DUP", f"table {entity} defined twice")
                    self.entities.setdefault(entity, set())
                    continue
                if ANY_HEAD_RE.match(text):
                    if text.startswith("### ") and ID_RE.search(text.split("—")[0]):
                        self.err(name, n, "HEAD", "item heading must be `### ABC-123 — Title`")
                    item, entity, last_field = None, None, None
                    continue
                if item is not None:
                    fm = FIELD_RE.match(text)
                    if fm:
                        last_field = fm.group(1).strip()
                        if last_field in item.fields:
                            self.err(name, n, "FIELD-DUP", f"{item.id} has two `{last_field}` fields")
                        item.fields[last_field] = fm.group(2).strip()
                    elif last_field and text[:1].isspace() and text.strip():
                        # only an indented line continues a field; a flush line is free description
                        item.fields[last_field] += " " + text.strip()
                        if NUMBERED_RE.match(text):
                            item.numbered[last_field] += 1
                elif entity is not None and text.startswith("|"):
                    cell = text.strip().strip("|").split("|")[0].strip().strip("`")
                    if cell and not set(cell) <= set("-: ") and cell.lower() != "column":
                        if cell in self.entities[entity]:
                            self.err(name, n, "COLUMN-DUP", f"{entity}.{cell} listed twice")
                        self.entities[entity].add(cell)

    # ----------------------------------------------------------------- checks
    def check_items(self) -> None:
        for it in self.items.values():
            rule = RULES.get((it.file, it.prefix)) or RULES.get((it.file, "*"))
            if rule is None:
                continue
            always, build_only = rule
            needed = list(always)
            if "Phase" in always:
                if it.phase not in PHASES:
                    self.err(it.file, it.line, "PHASE", f"{it.id} phase `{it.phase}` is not one of {PHASES}")
                elif it.phase in BUILD_PHASES:
                    needed += build_only
            for name in needed:
                if not it.fields.get(name, "").strip():
                    self.err(it.file, it.line, "FIELD", f"{it.id} is missing `{name}`")
            if "Acceptance" in needed and it.numbered["Acceptance"] < 1:
                self.err(it.file, it.line, "ACCEPT", f"{it.id} needs at least one numbered acceptance criterion")
            if "Test vectors" in needed and it.numbered["Test vectors"] < 1:
                self.err(it.file, it.line, "VECTORS", f"{it.id} needs at least one numbered test vector")
            if "Basis" in it.fields:
                basis = it.fields["Basis"].split("(")[0].split(";")[0].strip().lower()
                if basis not in BASES:
                    self.err(it.file, it.line, "BASIS", f"{it.id} currency basis `{basis}` is not one of {sorted(BASES)}")
            if "Guardrails" in needed:
                refs = [m.group(0) for m in ID_RE.finditer(it.fields.get("Guardrails", ""))]
                if not any(r.startswith("GRD-") for r in refs):
                    self.err(it.file, it.line, "GUARD", f"{it.id} lists no guardrail")
            if it.prefix == "DCN":
                state = it.fields.get("Status", "").split(" ")[0]
                if state not in DECISION_STATES:
                    self.err(it.file, it.line, "DECISION", f"{it.id} status `{state}` is not one of {sorted(DECISION_STATES)}")
            if it.prefix == "GRD" and not GUARD_TEST_RE.search(it.fields.get("Check", "")):
                self.err(it.file, it.line, "GUARD-TEST", f"{it.id} `Check` must name a build-time test, e.g. `guard_no_free_digits`")
            if it.prefix == "WPK" and not HOURS_RE.match(it.fields.get("Hours", "")):
                self.err(it.file, it.line, "HOURS", f"{it.id} hours must read `O / L / P`")
            if it.prefix == "VER" and it.phase not in BUILD_PHASES:
                self.err(it.file, it.line, "VERIFY-PHASE", f"{it.id} must be scheduled in a build phase")

    def check_phase_order(self) -> None:
        """An item may not rely on anything scheduled in a later phase, wherever it names it."""
        for it in self.items.values():
            if it.phase not in PHASES:
                continue
            for name, value in it.fields.items():
                if name in FORWARD_FIELDS:
                    continue
                for ref in sorted({m.group(0) for m in ID_RE.finditer(value)}):
                    dep = self.items.get(ref)
                    if dep is None or dep.phase not in PHASES:
                        continue  # unresolved ids are reported by check_refs
                    if PHASES.index(dep.phase) > PHASES.index(it.phase):
                        self.err(it.file, it.line, "PHASE-ORDER", f"{it.id} ({it.phase}) relies on {dep.id} ({dep.phase}), a later phase, in `{name}`")

    def check_data(self) -> None:
        for it in self.items.values():
            raw = it.fields.get("Data", "")
            if not raw or raw.strip().lower().startswith("none"):
                continue
            for token in re.findall(r"`([^`]+)`", raw):
                table, _, column = token.partition(".")
                if table not in self.entities:
                    self.err(it.file, it.line, "DATA", f"{it.id} names table `{table}`, not defined in 02-data-model.md")
                elif column and column not in self.entities[table]:
                    self.err(it.file, it.line, "DATA", f"{it.id} names column `{token}`, not in table {table}")

    def check_refs(self) -> None:
        prefixes = {i.prefix for i in self.items.values()}
        for name, lines in self.lines.items():
            for n, text in lines:
                for m in ID_RE.finditer(text):
                    ref = m.group(0)
                    if ref in self.items or m.group(1) in IGNORED_PREFIXES:
                        continue
                    if m.group(1) in prefixes:
                        self.err(name, n, "REF", f"{ref} is referenced but never defined")
                    else:
                        self.err(name, n, "REF", f"{ref} uses an unknown prefix `{m.group(1)}`")
                stripped = VERIFY_RE.sub("", text)
                if "VERIFY" in stripped:
                    self.err(name, n, "VERIFY", "write `[VERIFY: VER-123]`, a bare VERIFY is not allowed")
                for m in VERIFY_RE.finditer(text):
                    target = self.items.get(m.group(1))
                    if target is not None and target.prefix != "VER":
                        self.err(name, n, "VERIFY", f"{m.group(1)} is not a verification task")
                if FORBIDDEN_RE.search(text):
                    self.err(name, n, "OPEN", "placeholder text; use a [VERIFY: VER-123] marker or an Open decision")
                for m in PLACEHOLDER_RE.finditer(CODE_SPAN_RE.sub("", text)):
                    self.err(name, n, "PLACEHOLDER", f"{m.group(0)} stands in for a value that was never written")
                for m in LINK_RE.finditer(text):
                    target_path = (self.dir / m.group(1)).resolve()
                    if "://" not in m.group(1) and not target_path.is_file():
                        self.err(name, n, "LINK", f"link target {m.group(1)} does not exist")

    def check_trace(self) -> None:
        covered: dict[str, str] = {}
        for it in self.items.values():
            if it.prefix != "WPK":
                continue
            for ref in sorted({m.group(0) for m in ID_RE.finditer(it.fields.get("Requirements", ""))}):
                if ref in covered:
                    self.err(it.file, it.line, "TRACE-DUP", f"{ref} is in both {covered[ref]} and {it.id}")
                covered.setdefault(ref, it.id)
                item = self.items.get(ref)
                if item and item.phase in PHASES and item.phase != it.phase:
                    self.err(it.file, it.line, "TRACE-PHASE", f"{it.id} ({it.phase}) builds {ref}, an item of {item.phase}")
        for it in self.items.values():
            traced = it.file in TRACED_FILES and it.phase in BUILD_PHASES
            if (traced or it.prefix in ALWAYS_TRACED_PREFIXES) and it.id not in covered:
                self.err(it.file, it.line, "TRACE", f"{it.id} ({it.phase or 'no phase'}) is in no work package in 07-delivery.md")
        for it in self.items.values():
            if it.prefix == "VER" and not any(
                VERIFY_RE.search(text) and it.id in text
                for lines in self.lines.values()
                for _, text in lines
            ):
                self.err(it.file, it.line, "VERIFY-UNUSED", f"{it.id} is referenced by no [VERIFY: …] marker")

    def check_budget(self) -> None:
        """Work-package hours must add up to the phase budget table, and may not pass a ruled figure silently."""
        sums: dict[str, list[int]] = {}
        for it in self.items.values():
            m = HOURS_RE.match(it.fields.get("Hours", "")) if it.prefix == "WPK" else None
            if m and it.phase in PHASES:
                tot = sums.setdefault(it.phase, [0, 0, 0])
                for i in range(3):
                    tot[i] += int(m.group(i + 1))
        seen: set[str] = set()
        name = "07-delivery.md"
        for n, text in self.lines.get(name, []):
            if not text.startswith("|"):
                continue
            cells = [c.strip().strip("*") for c in text.strip().strip("|").split("|")]
            phases = [c.strip() for c in cells[0].split("+")]
            if not phases or any(ph not in PHASES for ph in phases):
                continue
            triples = [
                [int(g.replace(" ", "")) for g in m.groups()]
                for m in (TRIPLE_RE.search(c) for c in cells[1:3]) if m
            ]
            if len(triples) < 2:
                self.err(name, n, "BUDGET", f"budget row `{cells[0]}` needs a ruled and a planned `O / L / P`")
                continue
            ruled, planned = triples
            seen.update(phases)
            actual = [sum(sums.get(ph, [0, 0, 0])[i] for ph in phases) for i in range(3)]
            if planned != actual:
                self.err(name, n, "HOURS-SUM", f"`{cells[0]}` says planned {planned} but its work packages add up to {actual}")
            if planned[1] > ruled[1] and not re.search(r"\bDCN-\d{3}\b", text):
                self.err(name, n, "BUDGET", f"`{cells[0]}` plans {planned[1]} h likely against a ruled {ruled[1]} h and names no decision")
        if name in self.lines:
            for ph in sorted(BUILD_PHASES - seen):
                self.err(name, 0, "BUDGET", f"phase {ph} has no row in the phase budget table")

    def check_moments(self) -> None:
        """Each feature answers its five moments (DCN-033), and each package of step 1 is in a row of that table."""
        name = "07-delivery.md"
        named: set[str] = set()
        for n, cells in self._moments(name):
            named.update(found.group(0) for found in ID_RE.finditer(cells[0]))
            for moment, said in zip(MOMENTS, [*cells[1:], *[""] * len(MOMENTS)]):
                if not re.search(r"\w", said):
                    self.err(name, n, "MOMENTS", f"`{cells[0]}` says nothing of: {moment}")
                elif re.match(r"later\b", said, re.I) and not re.search(r"\bWPK-\d{3}\b", said):
                    self.err(name, n, "MOMENTS", f"`{cells[0]}` says later of: {moment}, and names no package")
                elif re.fullmatch(r"none\W*", said, re.I):
                    self.err(name, n, "MOMENTS", f"`{cells[0]}` says none of: {moment}, and not why")
        for it in self.items.values():
            if it.prefix == "WPK" and it.phase == "MVP-1" and it.id not in named:
                self.err(name, it.line, "MOMENTS", f"{it.id} is in no row of the five moments")

    def _moments(self, name: str) -> list[tuple[int, list[str]]]:
        rows: list[tuple[int, list[str]]] = []
        inside = False
        for n, text in self.lines.get(name, []):
            cells = [c.strip() for c in text.strip().strip("|").split("|")] if text.startswith("|") else []
            if cells and [c.lower() for c in cells] == ["feature", *MOMENTS]:
                inside = True
            elif not cells:
                inside = False
            elif inside and not re.fullmatch(r"[-: ]+", cells[0]):
                rows.append((n, cells))
        return rows

    # ------------------------------------------------------------------ report
    def check(self) -> None:
        self.check_items()
        self.check_phase_order()
        self.check_data()
        self.check_refs()
        self.check_trace()
        self.check_budget()
        self.check_moments()

    def run(self) -> int:
        self.load()
        if self.lines:  # check whatever exists, even while files are still missing
            self.parse()
            self.check()
        for line in self.findings:
            print(line)
        by_phase = Counter(i.phase or "-" for i in self.items.values())
        by_prefix = Counter(i.prefix for i in self.items.values())
        print(
            f"spec-lint: {len(self.findings)} finding(s); {len(self.items)} items, "
            f"{len(self.entities)} tables; phases {dict(sorted(by_phase.items()))}; "
            f"prefixes {dict(sorted(by_prefix.items()))}"
        )
        return 1 if self.findings else 0


def main(argv: list[str]) -> int:
    default = Path(__file__).resolve().parent.parent / "docs" / "spec"
    return Lint(Path(argv[1]) if len(argv) > 1 else default).run()


if __name__ == "__main__":
    sys.exit(main(sys.argv))
