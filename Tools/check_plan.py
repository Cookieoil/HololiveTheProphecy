#!/usr/bin/env python3
"""Is `PLAN.md` specific enough that a fast implementation model cannot guess?

    python Tools/check_plan.py PLAN.md
    python Tools/check_plan.py PLAN.md --tier micro
    python Tools/check_plan.py PLAN.md --root <checkout>

Why this exists: fourteen gates judge the code and none of them reads the brief the
implementation turn acts on. So a plan written as "add an opening fade" reaches a fast model as
an invitation - it invents the owning script, the tween curve, the input lock and the tests, and
it invents them differently on the next run. A studio technical design document removes that
freedom instead of trusting judgement: the persona is named, the files are listed, the values are
literal, the edge cases are a table, and every step carries the command that proves it.

This is the rule `.agents/README.md` states for the rest of the repository - when a rule can be
checked by a tool, build the check - applied to the planning document itself.

Two tiers, because a one-file fix and a new subsystem are not the same document:

  * `standard` (default) - a feature, or anything multi-file. Adds the edge-case table and the
    emptied `Open questions` section a handoff needs.
  * `micro` - one or two files. Keeps the persona, the touch map, the locked values, the
    contracts and the checkable steps; drops the table.

A plan is act-ready *before* implementation starts: a `CREATE` row whose file already exists
describes a tree the planner never looked at, so it is refused.

Exit codes: 0 the plan is act-ready, 1 at least one finding (each names its line), 2 the plan or
the root cannot be read.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys
from typing import NamedTuple

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
REPO_ROOT = TOOLS_DIR.parent

TIERS = ("standard", "micro")
# WHY: one section per prompt principle, so none can be dropped by simply not thinking of it.
REQUIRED = (
    "persona & task",
    "context & references",
    "constraints",
    "output format & chain of thought",
    "steps",
)
# The sub-blocks each tier must carry. `micro` differs only by the absence of the table.
REQUIRED_SUB = {
    "standard": (
        "current behaviour",
        "file touch map",
        "do not touch",
        "locked values",
        "contracts",
        "edge cases",
    ),
    "micro": (
        "current behaviour",
        "file touch map",
        "do not touch",
        "locked values",
        "contracts",
    ),
}
MIN_EDGE_ROWS = 2
EDGE_COLUMNS = 5
# WHY: gate 13 arrives here, so a player-facing edit names its real-input proof before act mode.
UI_PREFIXES = ("Scenes/", "Shaders/")
UI_PROOF_MARKERS = ("GDTest/", "playtest_runner", "UiInteractionDriver", "scenarios/", "run_test")
# The flag-off half `.agents/templates/feature_checklist.md` requires of any flag-gated change.
FLAG_OFF_MARKERS = ("off", "disabled", "unchanged")
FLAG_NONE = ("none", "no flag", "n a", "-")
BLAST_RADII = ("high", "medium", "low")
REVERSIBILITY = ("one-way door", "two-way door")
# Words that mean the planner deferred a decision to the model that would have to improvise it.
VAGUE = (
    "tbd",
    "todo",
    "fixme",
    "???",
    "as needed",
    "if needed",
    "when necessary",
    "appropriate value",
    "some value",
    "to be decided",
    "etc.",
    "[nodename]",
    "[paste",
)
# WHY: a placeholder starts with a letter; `alpha < 1.0` does not, so it stays prose.
PLACEHOLDER = re.compile(r"<([A-Za-z][A-Za-z0-9 _/.,'’\-]{0,60})>")
HEADING = re.compile(r"^(#{1,6})\s+(.+?)\s*$")
FENCE = "```"
BOX_OPEN = re.compile(r"^\s*-\s*\[\s*\]\s*(.+?)\s*$")
BOX_ANY = re.compile(r"^\s*-\s*\[\s*[ xX]?\]\s*(.+?)\s*$")
# SYNC: mirrors Get-Checklist in session_context.ps1 - an unindented Check: proves nothing.
CHECK_LINE = re.compile(r"^\s+[-*]?\s*Check:\s*(.+?)\s*$")
ANCHOR = re.compile(r"`([^`\s]+?):(\d+)-(\d+)`")


class Report(NamedTuple):
    findings: list[tuple[int, str]]
    steps: int
    anchors: int


def normalise(text: str) -> str:
    """A heading or a value compared without case, punctuation or spacing noise."""
    return re.sub(r"[^a-z0-9&]+", " ", text.strip().lower()).strip()


def unfenced(lines: list[str]) -> list[bool]:
    """Per line, whether it sits outside a fenced block (the same walk `Get-Checklist` does)."""
    outside: list[bool] = []
    in_fence = False
    for line in lines:
        if line.strip().startswith(FENCE):
            in_fence = not in_fence
            outside.append(False)
            continue
        outside.append(not in_fence)
    return outside


def sections(lines: list[str]) -> dict[str, tuple[int, list[str]]]:
    """Heading text -> its one-based line and the body below it, until the next heading."""
    found: dict[str, tuple[int, list[str]]] = {}
    starts: list[tuple[int, str]] = []
    for index, line in enumerate(lines):
        match = HEADING.match(line)
        if match:
            starts.append((index, normalise(match.group(2))))
    for position, (index, name) in enumerate(starts):
        end = starts[position + 1][0] if position + 1 < len(starts) else len(lines)
        found.setdefault(name, (index + 1, lines[index + 1:end]))
    return found


def meaningful(body: list[str]) -> list[str]:
    """The body lines that carry a decision: blanks, comments and separators dropped."""
    kept: list[str] = []
    for line in body:
        text = line.strip()
        if not text or text.startswith("<!--") or set(text) <= set("-*_ "):
            continue
        kept.append(text)
    return kept


def table_rows(body: list[str]) -> list[list[str]]:
    """Markdown table data rows, the header dropped so a plan cannot pass on a header alone."""
    rows: list[list[str]] = []
    for line in body:
        text = line.strip()
        if not text.startswith("|"):
            continue
        cells = [cell.strip() for cell in text.strip("|").split("|")]
        if all(set(cell) <= set("-: ") for cell in cells):
            continue
        rows.append(cells)
    return rows[1:]


def labelled(body: list[str], label: str) -> str:
    pattern = re.compile(r"(?im)^[^\n]*?\b" + re.escape(label) + r"\s*:\s*(.+)$")
    found = pattern.search("\n".join(body))
    return found.group(1).strip() if found else ""


def bare(value: str) -> str:
    """A labelled value with its markdown dressing removed, for comparison."""
    text = value.replace("`", "").replace("*", "").strip()
    return normalise(re.split(r"[—|(]", text)[0])


def is_none(value: str) -> bool:
    return bare(value) in FLAG_NONE


def resolve(root: pathlib.Path, raw: str) -> pathlib.Path:
    cleaned = raw.strip().strip("`").replace("\\", "/")
    if cleaned.startswith("res://"):
        cleaned = cleaned[len("res://"):]
    return (root / cleaned).resolve()


def line_count(path: pathlib.Path) -> int:
    return len(path.read_text(encoding="utf-8", errors="replace").splitlines())


def scan_vague(lines: list[str]) -> list[tuple[int, str]]:
    """The words and blanks that hand a decision back to the model that has to guess it."""
    findings: list[tuple[int, str]] = []
    for index, line in enumerate(lines):
        lowered = line.lower()
        hit = next((word for word in VAGUE if word in lowered), "")
        if hit:
            findings.append((index + 1, f"`{hit}` defers a decision to the model that would have to guess it"))
            continue
        for blank in PLACEHOLDER.finditer(line):
            findings.append((index + 1, f"`<{blank.group(1)}>` is an unfilled blank; write the value"))
    return findings


def check_persona(body: list[str], line: int) -> list[tuple[int, str]]:
    """The five labels that make the act model a builder rather than an architect."""
    findings: list[tuple[int, str]] = []
    if not labelled(body, "persona"):
        findings.append((line, "no `Persona:` - the act model falls back on generic habits instead of this subsystem's"))
    if not labelled(body, "task"):
        findings.append((line, "no `Task:` - one sentence stating what is true when the change lands"))
    radius = set(bare(labelled(body, "blast radius")).split())
    if not radius & set(BLAST_RADII):
        findings.append((line, f"`Blast radius:` must be one of {', '.join(BLAST_RADII)}, the tier `Tools/review_diff.gd` reports"))
    if not any(word in labelled(body, "reversibility").lower() for word in REVERSIBILITY):
        findings.append((line, "`Reversibility:` must say `ONE-WAY DOOR` or `two-way door`"))
    if not labelled(body, "feature flag"):
        findings.append((line, "no `Feature flag:` - name the flag, or write `none`, so the control path is a decision"))
    return findings


def row_ranges(row: list[str]) -> list[tuple[int, int]]:
    spans: list[tuple[int, int]] = []
    for cell in row:
        for found in ANCHOR.finditer(cell):
            spans.append((int(found.group(2)), int(found.group(3))))
    return spans


def check_touch_map(body: list[str], root: pathlib.Path, line: int) -> list[tuple[int, str]]:
    """Every row resolvable: an EDIT of a file that is not there is a guessed path."""
    findings: list[tuple[int, str]] = []
    rows = table_rows(body)
    if not rows:
        findings.append((line, "empty `File Touch Map` - the act model would choose the files itself"))
        return findings
    for row in rows:
        if len(row) < 3:
            findings.append((line, f"a touch-map row has {len(row)} cell(s); it needs action, path and responsibility"))
            continue
        action = row[0].upper()
        relative = row[1].strip().strip("`").replace("res://", "")
        target = resolve(root, relative)
        if action == "CREATE":
            if target.exists():
                findings.append((line, f"`CREATE {relative}` already exists - the plan is describing a tree it has not seen; make it EDIT"))
            continue
        if not target.exists():
            findings.append((line, f"`{action} {relative}` does not exist - a guessed path cannot be edited"))
            continue
        if not target.is_file():
            continue
        depth = line_count(target)
        for start, end in row_ranges(row):
            if start < 1 or end < start or end > depth:
                findings.append((line, f"`{relative}:{start}-{end}` is outside the file's {depth} lines"))
    return findings


def check_anchors(lines: list[str], root: pathlib.Path) -> tuple[list[tuple[int, str]], int]:
    """Every cited `path:start-end` is read here, so a stale range cannot travel into act mode."""
    findings: list[tuple[int, str]] = []
    checked = 0
    for index, line in enumerate(lines):
        for found in ANCHOR.finditer(line):
            relative = found.group(1).replace("res://", "")
            target = resolve(root, relative)
            start, end = int(found.group(2)), int(found.group(3))
            if not target.is_file():
                findings.append((index + 1, f"anchor `{relative}` names a file that is not there"))
                continue
            checked += 1
            depth = line_count(target)
            if start < 1 or end < start or end > depth:
                findings.append((index + 1, f"anchor `{relative}:{start}-{end}` is outside the file's {depth} lines"))
    return findings, checked


def check_steps(lines: list[str], outside: list[bool]) -> tuple[list[tuple[int, str]], int, list[str], list[str]]:
    """Every box carries its own indented `Check:` - the pairing `Get-Checklist` depends on."""
    findings: list[tuple[int, str]] = []
    boxes: list[str] = []
    proofs: list[str] = []
    for index, line in enumerate(lines):
        if not outside[index] or not BOX_ANY.match(line):
            continue
        opened = BOX_OPEN.match(line)
        text = (opened or BOX_ANY.match(line)).group(1).strip()
        proof = ""
        for later in range(index + 1, len(lines)):
            if not lines[later].strip():
                continue
            match = CHECK_LINE.match(lines[later])
            proof = match.group(1).strip() if match else ""
            break
        if not opened:
            continue
        boxes.append(text)
        if proof:
            proofs.append(proof)
        if not proof:
            findings.append((index + 1, "this box has no indented `Check:` beneath it, so nothing can settle it"))
        elif not proof.strip("`").strip():
            findings.append((index + 1, "the `Check:` is empty; name the exact command"))
    return findings, len(boxes), boxes, proofs


def check_ui_proof(rows: list[list[str]], proofs: list[str]) -> list[tuple[int, str]]:
    """Gate 13, moved forward: a player-facing edit without a real-input proof is not planned."""
    touched = [
        row[1].strip().strip("`").replace("res://", "")
        for row in rows
        if len(row) > 1 and row[1].strip().strip("`").replace("res://", "").startswith(UI_PREFIXES)
    ]
    if not touched:
        return []
    if any(marker in proof for proof in proofs for marker in UI_PROOF_MARKERS):
        return []
    return [(
        0,
        f"`{touched[0]}` is player-facing, so a step must run `GDTest/`, `Tools/scenarios/` or `playtest_runner` (gate 13)",
    )]


def check_flag(flag: str, boxes: list[str]) -> list[tuple[int, str]]:
    """The flag-off half of every flag-gated change, as a tickable step rather than a promise."""
    if is_none(flag):
        return []
    for box in boxes:
        lowered = box.lower()
        if "flag" in lowered and any(marker in lowered for marker in FLAG_OFF_MARKERS):
            return []
    return [(
        0,
        f"flag `{flag.strip('`')}` is declared but no step proves the flag-off path is unchanged",
    )]


def check(text: str, root: pathlib.Path, tier: str) -> Report:
    lines = text.splitlines()
    outside = unfenced(lines)
    found = sections(lines)
    findings: list[tuple[int, str]] = list(scan_vague(lines))

    for name in REQUIRED:
        if name not in found:
            findings.append((0, f"missing `## {name.title()}` - every plan carries one, filled in"))
    for name in REQUIRED_SUB[tier]:
        if name not in found:
            findings.append((0, f"missing `### {name.title()}` under its section"))

    if "persona & task" in found:
        findings.extend(check_persona(found["persona & task"][1], found["persona & task"][0]))
    for name in ("current behaviour", "do not touch"):
        if name in found and not meaningful(found[name][1]):
            findings.append((found[name][0], f"empty `{name.title()}` - a heading with nothing under it decides nothing"))
    if "output format & chain of thought" in found:
        line, body = found["output format & chain of thought"]
        if len(meaningful(body)) < 2:
            findings.append((line, "the output protocol needs two lines: the reasoning first, then the edit order"))

    touch_rows: list[list[str]] = []
    if "file touch map" in found:
        line, body = found["file touch map"]
        touch_rows = table_rows(body)
        findings.extend(check_touch_map(body, root, line))
    for name in ("locked values", "contracts"):
        if name in found:
            line, body = found[name]
            if not meaningful(body) and not is_none(" ".join(body)):
                findings.append((line, f"empty `{name.title()}` - write the exact value, or the word `none`"))
    if "edge cases" in found:
        line, body = found["edge cases"]
        rows = table_rows(body)
        if tier == "standard" and len(rows) < MIN_EDGE_ROWS:
            findings.append((line, f"the edge-case table needs at least {MIN_EDGE_ROWS} rows: reload, cancel, interrupt, empty, flag-off"))
        for row in rows:
            if len(row) < EDGE_COLUMNS:
                findings.append((line, f"an edge-case row has {len(row)} columns, so one of state, trigger, guard, next, effect is missing"))

    anchor_findings, anchors = check_anchors(lines, root)
    findings.extend(anchor_findings)
    step_findings, steps, boxes, proofs = check_steps(lines, outside)
    findings.extend(step_findings)
    if "steps" in found and steps == 0:
        findings.append((found["steps"][0], "no `- [ ]` box - a step list nothing can tick is a paragraph"))

    findings.extend(check_ui_proof(touch_rows, proofs))
    if "persona & task" in found:
        flag = labelled(found["persona & task"][1], "feature flag")
        if flag:
            findings.extend(check_flag(flag, boxes))

    if "open questions" in found:
        leftover = meaningful(found["open questions"][1])
        if leftover:
            findings.append((found["open questions"][0], f"`Open Questions` still holds {len(leftover)} line(s); resolve each or move it to `Out of Scope`"))
    elif tier == "standard":
        findings.append((0, "missing `## Open Questions` - it must exist and be empty, so a deferred decision cannot hide in it"))

    findings.sort(key=lambda item: (item[0], item[1]))
    return Report(findings, steps, anchors)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Reject a PLAN.md a fast model would have to guess at.")
    parser.add_argument("plan", nargs="?", default="PLAN.md", help="the plan to judge (default PLAN.md)")
    parser.add_argument("--tier", choices=TIERS, default="standard", help="standard (multi-file) or micro (one or two files)")
    parser.add_argument("--root", default=str(REPO_ROOT), help="the checkout the plan's paths resolve against")
    args = parser.parse_args(argv)

    root = pathlib.Path(args.root)
    if not root.is_dir():
        print(f"check_plan: {root} is not a directory", file=sys.stderr)
        return 2
    plan = pathlib.Path(args.plan)
    if not plan.is_file():
        print(f"check_plan: {plan} is not a file", file=sys.stderr)
        return 2

    text = plan.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n")
    report = check(text, root, args.tier)
    if not report.findings:
        print(f"OK: {plan} is act-ready ({args.tier}, {report.steps} step(s), {report.anchors} anchor(s) verified)")
        return 0

    for line, message in report.findings:
        where = f"{plan}:{line}" if line else str(plan)
        print(f"FAIL {where} {message}")
    print(f"check_plan: {len(report.findings)} finding(s) - a plan a fast model must guess at is not a plan")
    return 1


if __name__ == "__main__":
    sys.exit(main())
