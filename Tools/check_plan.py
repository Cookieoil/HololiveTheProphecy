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
describes a tree the planner never looked at, so it is refused, and a path in both the touch map
and `Do Not Touch` is a contradiction the act model would have to resolve by itself. The two gates
a plan can still walk into - real input for a player-facing screen (13) and `Tools/validator.tscn`
for a `Data/json/` edit (1) - are checked here instead, so the plan names the proof it owes.

Every rule reads Markdown *prose*: a fenced block is an example, so a `#` comment, a `path:range`
or a `<blank>` inside one is the sample it looks like rather than a citation. A sensor is kept
only where the shape it names is almost always a real defect - one that cries wolf is a linter a
planner learns to skip instead of one that fills the blank.

Exit codes: 0 the plan is act-ready, 1 at least one finding (each names its line), 2 the plan or
the root cannot be read.
"""

from __future__ import annotations

import argparse
import json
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
# The heading text a finding quotes, so the message spells `Chain of Thought` as the plan does.
DISPLAY = {
    "persona & task": "Persona & Task",
    "context & references": "Context & References",
    "constraints": "Constraints",
    "output format & chain of thought": "Output Format & Chain of Thought",
    "steps": "Steps",
    "current behaviour": "Current Behaviour",
    "file touch map": "File Touch Map",
    "do not touch": "Do Not Touch",
    "locked values": "Locked Values",
    "contracts": "Contracts",
    "edge cases": "Edge Cases",
    "open questions": "Open Questions",
}
MIN_EDGE_ROWS = 2
EDGE_COLUMNS = 5
# WHY: the skill defines `micro` as a one- or two-file fix; a third file is a feature in disguise.
MAX_MICRO_FILES = 2
TOUCH_ACTIONS = ("EDIT", "CREATE", "DELETE")
# WHY: gate 13 arrives here, so a player-facing edit names its real-input proof before act mode.
UI_PREFIXES = ("scenes/", "shaders/")
# The tokens `runbooks/ui-proof.md` names, not any suite that happens to be green.
UI_PROOF_MARKERS = ("uiinteractiondriver", "playtest_runner", "scenarios/", "ui_snapshot", "record_anim")
UI_DRIVER = "uiinteractiondriver"
# WHY: gate 1 arrives here too - game data without the validator ships JSON nobody read.
DATA_PREFIX = "data/json/"
DATA_PROOF = "validator.tscn"
# SYNC: PowerShell matches parameters without case, and a caller may quote the argument.
SUITE = re.compile(r"-Suite\s+(\S+)", re.IGNORECASE)
# The flag-off half `.agents/templates/feature_checklist.md` requires of any flag-gated change.
FLAG_OFF = re.compile(r"(?<![a-z0-9])(?:off|disabled|unchanged)(?![a-z0-9])")
# TRIM: a trunk touch owes the edge-case table at any tier - state transitions nobody tests.
TRUNK_TOUCH_PREFIXES = ("core/", "managers/", "skills/")
SAVE_TOUCH_MARKERS = ("core/save/", "gamestate")
SAVE_ROW = re.compile(r"\b(?:save[sd]?|loads?|loading|round-?trip|serial\w*|deserial\w*)\b", re.IGNORECASE)
SCENE_TOUCH_PREFIX = "scenes/"
CANCEL_ROW = re.compile(r"\b(?:cancel\w*|abort\w*|escape|close[sd]?|interrupt\w*)\b", re.IGNORECASE)
FLAG_OFF_LITERAL = "=false"
FLAG_NONE = ("none", "no flag", "n a")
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
# WHOLE: a word matched whole, so `mastodon` is prose and `# TODO` inside a fence is an example.
VAGUE_WORD = re.compile(
    r"(?<![a-z0-9])(?:" + "|".join(re.escape(word) for word in VAGUE) + r")(?![a-z0-9])"
)
# WHY: a placeholder starts with a letter; `alpha < 1.0` does not, so it stays prose.
PLACEHOLDER = re.compile(r"<([A-Za-z][A-Za-z0-9 _/.,'’\-]{0,60})>")
INLINE_CODE = re.compile(r"`[^`\n]*`")
HEADING = re.compile(r"^(#{1,6})\s+(.+?)\s*$")
# CommonMark: a fence opens with three or more backticks or tildes, and closes on its own marker.
FENCE_OPEN = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")
FENCE_MARKS = ("```", "~~~")
ANCHOR_SUFFIX = re.compile(r":\d+(?:-\d+)?$")
# A path-shaped span in prose: a slash-separated path, or a bare `Name.ext` token.
PATH_LIKE = re.compile(r"[\w.\-]+(?:/[\w.\-]+)+|[\w\-]+\.\w+")
# The note a planner writes after a value: an em-dash, a pipe, a bracket or a spaced hyphen.
COMMENTARY = re.compile(r"[—|(]|\s+-\s+")
BOX_OPEN = re.compile(r"^\s*-\s*\[\s*\]\s*(.+?)\s*$")
BOX_ANY = re.compile(r"^\s*-\s*\[\s*[ xX]?\]\s*(.+?)\s*$")
# SYNC: mirrors Get-Checklist in session_context.ps1 - an unindented Check: proves nothing.
CHECK_LINE = re.compile(r"^\s+[-*]?\s*Check:\s*(.+?)\s*$")
ANCHOR = re.compile(r"`([^`\s]+?):(\d+)(?:-(\d+))?`")
BACKTICKED = re.compile(r"`([^`\s]+)`")


class Report(NamedTuple):
    findings: list[tuple[int, str]]
    steps: int
    anchors: int


def normalise(text: str) -> str:
    """A heading or a value compared without case, punctuation or spacing noise."""
    return re.sub(r"[^a-z0-9&]+", " ", text.strip().lower()).strip()


def title(name: str) -> str:
    """A section key spelled the way the template writes it, so a finding quotes the heading."""
    return DISPLAY.get(name, name.title())


def unfenced(lines: list[str]) -> list[bool]:
    """Per line, whether it sits outside a fenced block.

    CommonMark closure, so a ```` block may quote a ``` one and `~~~` is a fence too: a fence ends
    only on a marker of the same character, at least as long, with nothing after it.
    """
    outside: list[bool] = []
    fence: tuple[str, int] | None = None
    for line in lines:
        match = FENCE_OPEN.match(line)
        if fence is None:
            if match:
                fence = (match.group(1)[0], len(match.group(1)))
                outside.append(False)
                continue
            outside.append(True)
            continue
        outside.append(False)
        if (
            match
            and match.group(1)[0] == fence[0]
            and len(match.group(1)) >= fence[1]
            and not match.group(2).strip()
        ):
            fence = None
    return outside


def sections(lines: list[str], outside: list[bool]) -> dict[str, tuple[int, list[str]]]:
    """Heading text -> its one-based line and the body below it, until the next peer heading.

    A `#` comment inside a fenced GDScript block is code, not Markdown, so the walk follows
    `unfenced` rather than the raw text. A section closes on a heading of its own rank or above,
    so `### Phase 1` inside `## Steps` is body there rather than the end of the step list.
    """
    found: dict[str, tuple[int, list[str]]] = {}
    starts: list[tuple[int, int, str]] = []
    for index, line in enumerate(lines):
        if not outside[index]:
            continue
        match = HEADING.match(line)
        if match:
            starts.append((index, len(match.group(1)), normalise(match.group(2))))
    for position, (index, rank, name) in enumerate(starts):
        end = len(lines)
        for later, later_rank, _ in starts[position + 1:]:
            if later_rank <= rank:
                end = later
                break
        found.setdefault(name, (index + 1, lines[index + 1:end]))
    return found


def meaningful(body: list[str]) -> list[str]:
    """The body lines that carry a decision: blanks, comments, separators and fence marks dropped."""
    kept: list[str] = []
    for line in body:
        text = line.strip()
        if not text or text.startswith("<!--") or text.startswith(FENCE_MARKS) or set(text) <= set("-*_ "):
            continue
        kept.append(text)
    return kept


def numbered(start: int, body: list[str]) -> list[tuple[int, str]]:
    """Each body line with its one-based file line, so a finding points at the line it means."""
    return [(start + 1 + index, line) for index, line in enumerate(body)]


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
    """The value of a `**Label:** value` bullet, with its markdown dressing removed.

    The three shapes a planner writes - `- **Persona:** x`, `- **Persona**: x` and `Persona: x` -
    all resolve to `x`, and an empty one resolves to `""` so it is refused rather than read as
    `**` and left looking filled in.
    """
    pattern = re.compile(r"(?im)^[ \t>*_`+-]*" + re.escape(label) + r"[ \t]*[*_`]*[ \t]*:[ \t]*[*_`]*[ \t]*(.*)$")
    found = pattern.search("\n".join(body))
    return found.group(1).strip() if found else ""


def bare(value: str) -> str:
    """A labelled value with its markdown dressing and any trailing note removed, for comparison."""
    text = value.replace("`", "").replace("*", "").strip()
    return normalise(COMMENTARY.split(text)[0])


def flag_name(value: str) -> str:
    """The flag a `Feature flag:` bullet names: quotes dropped and the note after it cut away."""
    head = COMMENTARY.split(value.replace("`", "").replace("*", "").strip())[0].split()
    return head[0].strip("'\"_ ") if head else ""


def is_none(value: str) -> bool:
    """`none`, `no flag` or a dash all mean the control path is untouched; a blank means unset."""
    return bare(value) in FLAG_NONE or not bare(value)


def declares_none(body: list[str]) -> bool:
    """A section that says `none` is a decision; one that is blank, or only a fence, is not."""
    words = [re.sub(r"[*_`\s]+", "", line).lower() for line in meaningful(body)]
    return any(word in ("none", "n/a", "na") for word in words)


def path_tokens(text: str) -> list[str]:
    """The paths a prose line names, backticked or bare, with any `:start-end` suffix removed."""
    named = list(BACKTICKED.findall(text))
    named.extend(PATH_LIKE.findall(BACKTICKED.sub(" ", text)))
    return [stripped for stripped in (ANCHOR_SUFFIX.sub("", raw.strip()) for raw in named) if stripped]


def path_key(raw: str) -> str:
    """A path compared across two sections: separators, `res://` and case normalised."""
    return raw.strip().strip("`*_ ").replace("\\", "/").replace("res://", "").strip("/").lower()


def resolve(root: pathlib.Path, raw: str) -> pathlib.Path:
    cleaned = raw.strip().strip("`").replace("\\", "/")
    if cleaned.startswith("res://"):
        cleaned = cleaned[len("res://"):]
    return (root / cleaned).resolve()


def escapes(root: pathlib.Path, target: pathlib.Path) -> bool:
    """A path that climbs out of the checkout is a guessed path, not a planned one."""
    try:
        return not target.is_relative_to(root.resolve())
    except (OSError, ValueError):
        return True


def existing_suite(root: pathlib.Path, stem: str) -> pathlib.Path | None:
    """The `GDTest/<stem>.gd` a `-Suite` names, matched without case so Linux agrees with Windows."""
    folder = root / "GDTest"
    if not folder.is_dir():
        return None
    for candidate in folder.glob("*.gd"):
        if candidate.stem.lower() == stem.lower():
            return candidate
    return None


def line_count(path: pathlib.Path) -> int:
    return len(path.read_text(encoding="utf-8", errors="replace").splitlines())


def scan_vague(lines: list[str], outside: list[bool]) -> list[tuple[int, str]]:
    """The words and blanks that hand a decision back to the model that has to guess it.

    Inline code is blanked first: a plan that names a `todo` token as the thing it parses is
    writing about the code, not deferring the decision that code makes.
    """
    findings: list[tuple[int, str]] = []
    for index, line in enumerate(lines):
        if not outside[index]:
            continue
        prose = INLINE_CODE.sub(" ", line)
        hit = VAGUE_WORD.search(prose.lower())
        if hit:
            findings.append((index + 1, f"`{hit.group(0)}` defers a decision to the model that would have to guess it"))
            continue
        for blank in PLACEHOLDER.finditer(prose):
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


def check_touch_map(body: list[str], root: pathlib.Path, line: int) -> list[tuple[int, str]]:
    """Every row resolvable: an EDIT of a file that is not there is a guessed path.

    A row says one of three verbs, and the file says whether that verb makes sense - a `CREATE`
    of an existing file is a plan describing a tree it never looked at, a `DELETE` of a missing
    one is nothing to delete, and a directory is not a file to edit. Anchor bounds are judged by
    `check_anchors`, so a bad range is reported once, against the file it actually names. A row
    also says what its file owns, once: an empty responsibility, or the same path on two rows, is
    a decision the act model would otherwise make.
    """
    findings: list[tuple[int, str]] = []
    rows = table_rows(body)
    if not rows:
        findings.append((line, "empty `File Touch Map` - the act model would choose the files itself"))
        return findings
    seen: set[str] = set()
    for row in rows:
        if len(row) < 3:
            findings.append((line, f"a touch-map row has {len(row)} cell(s); it needs action, path and responsibility"))
            continue
        action = row[0].strip().strip("`*_ ").upper()
        if action not in TOUCH_ACTIONS:
            findings.append((line, f"`{row[0].strip()}` is not an action; write one of {', '.join(TOUCH_ACTIONS)}"))
            continue
        relative = row[1].strip().strip("`*_ ").replace("\\", "/").replace("res://", "")
        target = resolve(root, relative)
        if escapes(root, target):
            findings.append((line, f"`{relative}` resolves outside the checkout - a plan cannot edit what it cannot see"))
            continue
        key = path_key(relative)
        if key in seen:
            findings.append((line, f"`{relative}` is on two touch-map rows - one verb per file, or the act model picks one"))
            continue
        seen.add(key)
        if not row[2].strip().strip("`*_ -—"):
            findings.append((line, f"`{relative}` has no responsibility - say what that file owns, or the act model decides"))
            continue
        if action == "CREATE":
            if target.exists():
                findings.append((line, f"`CREATE {relative}` already exists - the plan is describing a tree it has not seen; make it EDIT"))
            elif not target.suffix:
                findings.append((line, f"`CREATE {relative}` names a directory - a new file carries its extension"))
            continue
        if not target.is_file():
            why = "is a directory, not a file" if target.is_dir() else "does not exist"
            findings.append((line, f"`{action} {relative}` {why} - a guessed path cannot be edited"))
            continue
    return findings


def check_overlap(touch: list[list[str]], protect: list[tuple[int, str]]) -> list[tuple[int, str]]:
    """A path in both lists is a contradiction, and the act model would resolve it by itself.

    The path is read whether it is backticked or bare, and with a `:start-end` suffix stripped:
    a protected *range* of a file the plan edits is still a contradiction over that range.
    """
    touched = {path_key(row[1]) for row in touch if len(row) > 1}
    findings: list[tuple[int, str]] = []
    for line, text in protect:
        for named in path_tokens(text):
            if path_key(named) in touched:
                findings.append((line, f"`{named}` is in `Do Not Touch` and in the File Touch Map - the act model cannot obey both"))
    return findings


def check_trunk_edge_invariants(
    touch: list[list[str]], found: dict[str, tuple[int, list[str]]]
) -> list[tuple[int, str]]:
    """Trunk-touching plans carry the edge-case table, with the row their state owes.

    A one-file fix in `Core/` is still a state machine: without the table the act model
    invents the reload, cancel and flag-off behaviour the plan was supposed to name. So a
    trunk touch requires the section at any tier, a `Core/Save/` or `GameState` touch names
    a save/load row, and a `Scenes/` touch names a cancel or abort row when the table exists.
    """
    touched = [path_key(row[1]) for row in touch if len(row) > 1]
    findings: list[tuple[int, str]] = []
    if "edge cases" not in found:
        if any(path.startswith(TRUNK_TOUCH_PREFIXES) for path in touched):
            line = found["file touch map"][0] if "file touch map" in found else 0
            findings.append((
                line,
                (
                    "a plan touching `Core/`/`Managers/`/`Skills/` must carry the `### Edge Cases` "
                    "table even at `--tier micro` - trunk state transitions are what nobody tests"
                ),
            ))
        return findings
    line, body = found["edge cases"]
    text = " ".join(" ".join(row) for row in table_rows(body))
    if any(any(marker in path for marker in SAVE_TOUCH_MARKERS) for path in touched) and not SAVE_ROW.search(text):
        findings.append((
            line,
            (
                "a plan touching `Core/Save/` or `GameState` needs an edge-case row naming the "
                "save/load round-trip - a field that does not survive save is the silent loss"
            ),
        ))
    if any(path.startswith(SCENE_TOUCH_PREFIX) for path in touched) and not CANCEL_ROW.search(text):
        findings.append((
            line,
            (
                "a plan touching `Scenes/` needs an edge-case row naming cancel/abort or close - "
                "the player's way out of the state the plan adds"
            ),
        ))
    return findings


def check_anchors(lines: list[str], outside: list[bool], root: pathlib.Path) -> tuple[list[tuple[int, str]], int]:
    """Every cited `path:start-end` is read here, so a stale range cannot travel into act mode.

    A range inside a fenced block is an example in a sample command, not a claim about the tree.
    """
    findings: list[tuple[int, str]] = []
    checked = 0
    for index, line in enumerate(lines):
        if not outside[index]:
            continue
        for found in ANCHOR.finditer(line):
            relative = found.group(1).replace("res://", "")
            start = int(found.group(2))
            end = int(found.group(3)) if found.group(3) else start
            target = resolve(root, relative)
            if escapes(root, target):
                findings.append((index + 1, f"anchor `{relative}` resolves outside the checkout"))
                continue
            if not target.is_file():
                findings.append((index + 1, f"anchor `{relative}` names a file that is not there"))
                continue
            checked += 1
            depth = line_count(target)
            if start < 1 or end < start or end > depth:
                findings.append((index + 1, f"anchor `{relative}:{start}-{end}` is outside the file's {depth} lines"))
    return findings, checked


def check_steps(
    lines: list[str], outside: list[bool], span: tuple[int, int]
) -> tuple[list[tuple[int, str]], list[str], list[str]]:
    """Every box under `## Steps` carries its own indented `Check:`, the pairing Get-Checklist reads.

    The scan is scoped to the section: a box in `Out of Scope` is prose about what will not be
    built, so counting it as a step is how an empty step list passed.
    """
    findings: list[tuple[int, str]] = []
    boxes: list[str] = []
    proofs: list[str] = []
    first, last = span
    for index in range(first, min(last, len(lines))):
        line = lines[index]
        if not outside[index] or not BOX_ANY.match(line):
            continue
        opened = BOX_OPEN.match(line)
        text = (opened or BOX_ANY.match(line)).group(1).strip()
        proof = ""
        for later in range(index + 1, min(last, len(lines))):
            if not lines[later].strip():
                continue
            match = CHECK_LINE.match(lines[later])
            proof = match.group(1).strip() if match else ""
            break
        if not opened:
            continue
        boxes.append(text)
        proofs.append(proof)
        if not proof:
            findings.append((index + 1, "this box has no indented `Check:` beneath it, so nothing can settle it"))
        elif not proof.strip("`").strip():
            findings.append((index + 1, "the `Check:` is empty; name the exact command"))
    return findings, boxes, proofs


def check_ui_proof(
    touch: list[list[str]], boxes: list[str], proofs: list[str], root: pathlib.Path
) -> list[tuple[int, str]]:
    """Gate 13, moved forward: a player-facing edit without a real-input proof is not planned.

    A proof is a token `runbooks/ui-proof.md` names, or a `-Suite` whose own script drives
    `Tools/UiInteractionDriver.gd` - an existing suite, or the one this plan creates. A green
    `Core/` suite proves nothing about a click, so naming one is not proof.
    """
    touched = [row[1].strip().strip("`") for row in touch if len(row) > 1 and path_key(row[1]).startswith(UI_PREFIXES)]
    if not touched:
        return []
    planned = {
        path_key(row[1]).rsplit("/", 1)[-1].removesuffix(".gd")
        for row in touch
        if len(row) > 1 and UI_DRIVER in " ".join(row[2:]).lower()
    }
    for box, proof in zip(boxes, proofs):
        text = f"{box} {proof}".lower()
        if any(marker in text for marker in UI_PROOF_MARKERS):
            return []
        for requested in SUITE.findall(text):
            stem = requested.strip("`'\"").replace("\\", "/").replace("res://", "").rsplit("/", 1)[-1]
            if stem.endswith(".gd"):
                stem = stem[:-3]
            suite = existing_suite(root, stem)
            if stem.lower() in planned or (suite and UI_DRIVER in suite.read_text(encoding="utf-8", errors="replace").lower()):
                return []
    return [(
        0,
        f"`{touched[0]}` is player-facing, so a step must drive it through `Tools/UiInteractionDriver.gd`, `Tools/playtest_runner.tscn` or `Tools/scenarios/` (gate 13)",
    )]


def check_flag(flag: str, boxes: list[str], proofs: list[str]) -> list[tuple[int, str]]:
    """The flag-off half of every flag-gated change, as a tickable step rather than a promise."""
    if is_none(flag):
        return []
    for box, proof in zip(boxes, proofs):
        text = f"{box} {proof}".lower()
        if FLAG_OFF_LITERAL in text:
            return []
        if "flag" in text and FLAG_OFF.search(text):
            return []
    return [(
        0,
        f"flag `{flag_name(flag)}` is declared but no step proves the flag-off path is unchanged",
    )]


def check_flag_declared(flag: str, touch: list[list[str]], root: pathlib.Path) -> list[tuple[int, str]]:
    """A declared flag is in `features.json`, or this plan is the edit that adds it.

    An unknown flag is off for every run (`AGENTS.md`), so a typo'd name ships a change nobody
    meets, and a new flag with no registry edit is staged nowhere.
    """
    name = flag_name(flag)
    registry = root / "Data" / "json" / "features.json"
    if is_none(flag) or not name or not registry.is_file():
        return []
    try:
        data = json.loads(registry.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    known = data.get("flags") if isinstance(data, dict) else None
    if isinstance(known, dict) and name in known:
        return []
    if any(len(row) > 1 and path_key(row[1]) == "data/json/features.json" for row in touch):
        return []
    return [(
        0,
        f"flag `{name}` is not in Data/json/features.json and no row edits that file - an unknown flag is off for every run",
    )]


def check_data_proof(touch: list[list[str]], boxes: list[str], proofs: list[str]) -> list[tuple[int, str]]:
    """Gate 1, moved forward: a `Data/json/` edit names the validator that proves the data.

    The validator reads `features.json` too, so a plan that stages a flag owes the same command as
    one that rebalances a card - and `preflight.ps1 -Fast` does not run gate 1, so the exact script
    has to be the thing a step names.
    """
    edited = [row[1].strip().strip("`") for row in touch if len(row) > 1 and path_key(row[1]).startswith(DATA_PREFIX)]
    if not edited:
        return []
    for box, proof in zip(boxes, proofs):
        if DATA_PROOF in f"{box} {proof}".lower():
            return []
    return [(
        0,
        f"`{edited[0]}` is game data, so a step must run `res://Tools/validator.tscn -- --strict` (gate 1)",
    )]


def check(text: str, root: pathlib.Path, tier: str) -> Report: # noqa: C901 - legacy: complexity 29, do not grow
    lines = text.splitlines()
    outside = unfenced(lines)
    found = sections(lines, outside)
    findings: list[tuple[int, str]] = list(scan_vague(lines, outside))

    for name in REQUIRED:
        if name not in found:
            findings.append((0, f"missing `## {title(name)}` - every plan carries one, filled in"))
    for name in REQUIRED_SUB[tier]:
        if name not in found:
            findings.append((0, f"missing `### {title(name)}` under its section"))

    if "persona & task" in found:
        findings.extend(check_persona(found["persona & task"][1], found["persona & task"][0]))
    for name in ("current behaviour", "do not touch"):
        if name in found and not meaningful(found[name][1]):
            findings.append((found[name][0], f"empty `{title(name)}` - a heading with nothing under it decides nothing"))
    if "current behaviour" in found:
        behaviour_line, behaviour = found["current behaviour"]
        cited = any(
            ANCHOR.search(line_text)
            for offset, line_text in enumerate(behaviour)
            if outside[behaviour_line + offset]
        )
        if meaningful(behaviour) and not cited:
            findings.append((behaviour_line, "`Current Behaviour` cites no `path:start-end` anchor outside a fence - a claim with no anchor is a guess"))
    if "output format & chain of thought" in found:
        line, body = found["output format & chain of thought"]
        if len(meaningful(body)) < 2:
            findings.append((line, "the output protocol needs two lines: the reasoning first, then the edit order"))

    touch_rows: list[list[str]] = []
    if "file touch map" in found:
        line, body = found["file touch map"]
        touch_rows = table_rows(body)
        findings.extend(check_touch_map(body, root, line))
        if tier == "micro" and len(touch_rows) > MAX_MICRO_FILES:
            findings.append((line, f"`--tier micro` takes one or two files, but the touch map lists {len(touch_rows)}; plan it at the standard tier"))
    if "do not touch" in found:
        protect_line, protect_body = found["do not touch"]
        findings.extend(check_overlap(touch_rows, numbered(protect_line, protect_body)))
    findings.extend(check_trunk_edge_invariants(touch_rows, found))
    for name in ("locked values", "contracts"):
        if name in found:
            line, body = found[name]
            if not meaningful(body) and not declares_none(body):
                findings.append((line, f"empty `{title(name)}` - write the exact value, or the word `none`"))
    if "edge cases" in found:
        line, body = found["edge cases"]
        rows = table_rows(body)
        if tier == "standard" and len(rows) < MIN_EDGE_ROWS:
            findings.append((line, f"the edge-case table needs at least {MIN_EDGE_ROWS} rows: reload, cancel, interrupt, empty, flag-off"))
        for row in rows:
            if len(row) < EDGE_COLUMNS:
                findings.append((line, f"an edge-case row has {len(row)} columns, so one of state, trigger, guard, next, effect is missing"))

    anchor_findings, anchors = check_anchors(lines, outside, root)
    findings.extend(anchor_findings)

    steps = 0
    boxes: list[str] = []
    proofs: list[str] = []
    if "steps" in found:
        step_line, step_body = found["steps"]
        step_findings, boxes, proofs = check_steps(lines, outside, (step_line, step_line + len(step_body)))
        findings.extend(step_findings)
        steps = len(boxes)
        if not boxes:
            findings.append((step_line, "no `- [ ]` box - a step list nothing can tick is a paragraph"))

    findings.extend(check_ui_proof(touch_rows, boxes, proofs, root))
    findings.extend(check_data_proof(touch_rows, boxes, proofs))
    if "persona & task" in found:
        flag = labelled(found["persona & task"][1], "feature flag")
        if flag:
            findings.extend(check_flag(flag, boxes, proofs))
            findings.extend(check_flag_declared(flag, touch_rows, root))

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
