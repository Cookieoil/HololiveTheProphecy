#!/usr/bin/env python3
"""Regression suite for Tools/session_context.ps1 - the session-boot ledger itself.

    python Tools/session_context_test.py

Why this exists: the checklist section is the one part of the ledger a compaction must not
be allowed to fake. A summary that promotes an unchecked `- [ ]` line to done is exactly
the failure the section was added to prevent, so the parser is pinned here against
handoffs this suite writes itself: no handoff, no checklist, a partial one, a finished
one, and a fenced code block whose example boxes must never count.

Each case runs the script the way a session does - `pwsh -File` inside a scratch git
repository, reading stdout - rather than re-implementing the parse in Python, which would
pin a copy instead of the tool. Where `pwsh` is genuinely absent the suite says so and
exits 0: a skip on a machine that cannot run the script is honest, and silence is not.
"""

from __future__ import annotations

import importlib.util
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("session_context.ps1")
REPO = SCRIPT.parent.parent
PROGRESS_MARKER = "=== Task progress (checklist in PLAN.md / HANDOFF.md) ==="
HANDOFF_MARKER = "=== Handoff (HANDOFF.md) ==="
BRANCH_MARKER = "=== Branch ==="

_VERIFY_SPEC = importlib.util.spec_from_file_location(
    "verify_summary", Path(__file__).with_name("verify_summary.py")
)
verify_summary = importlib.util.module_from_spec(_VERIFY_SPEC)
_VERIFY_SPEC.loader.exec_module(verify_summary)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def history_row(when: str, passed: bool, probes: dict[str, str]) -> str:
    """One summary-history row stamped the way `Tools/verify_summary.py` writes it today."""
    return json.dumps(
        {"schema": verify_summary.RECORD_SCHEMA, "when": when, "passed": passed, "probes": probes}
    )


def tail(text: str, limit: int = 400) -> str:
    return text[-limit:]


def find_pwsh() -> str:
    for name in ("pwsh", "powershell"):
        found = shutil.which(name)
        if found:
            return found
    return ""


def progress_block(output: str) -> str:
    """Only the progress section, so the echoed note cannot satisfy a check about it."""
    start = output.find(PROGRESS_MARKER)
    if start < 0:
        return ""
    end = output.find(HANDOFF_MARKER, start)
    return output[start:end if end >= 0 else len(output)]


def branch_block(output: str) -> str:
    """Only the branch section, for the same reason as `progress_block`."""
    start = output.find(BRANCH_MARKER)
    if start < 0:
        return ""
    end = output.find("\n=== ", start + len(BRANCH_MARKER))
    return output[start:end if end > 0 else len(output)]


def git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", "-C", str(root), *args],
        capture_output=True,
        text=True,
        check=False,
    )


def repo(name: str, handoff: str = "") -> Path:
    """A scratch git repository with one commit and, when given, a HANDOFF.md."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    if handoff:
        (root / "HANDOFF.md").write_text(handoff, encoding="utf-8")
    git(root, "init", "-q")
    git(
        root,
        "-c",
        "user.name=session context test",
        "-c",
        "user.email=test@example.com",
        "commit",
        "--allow-empty",
        "-q",
        "-m",
        "scratch",
    )
    return root


def run(
    root: Path,
    ceiling: str = "",
    arguments: tuple[str, ...] = (),
    extra_env: dict[str, str] | None = None,
    script: Path | None = None,
) -> tuple[int, str]:
    """`(exit code, stdout+stderr)` for one invocation; `script` defaults to the real tool."""
    target = script or SCRIPT
    environment = dict(os.environ)
    if extra_env:
        environment.update(extra_env)
    if ceiling:
        # Left to itself git walks up out of the scratch directory and can find a
        # repository above it - a dotfiles repo in the user's home, say - which would turn
        # the "outside a repository" case into a report about somebody else's tree.
        environment["GIT_CEILING_DIRECTORIES"] = ceiling
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(target), *arguments],
        cwd=str(root),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
        env=environment,
    )
    # PowerShell writes CRLF, and an assertion about a multi-line excerpt should not depend
    # on the line ending of the machine that ran it.
    text = (completed.stdout + completed.stderr).replace("\r\n", "\n")
    return completed.returncode, text


PWSH = find_pwsh()
if not PWSH:
    print("SKIPPED: no pwsh on PATH, so the ledger script cannot be run here.")
    print("The suite runs wherever PowerShell 7 does; CI installs it or skips this line.")
    raise SystemExit(0)

WORK = Path(tempfile.mkdtemp(prefix="session-context-test-"))


# --------------------------------------------------------------- no handoff at all
missing = repo("no-handoff")
code, out = run(missing)
check("with no handoff the ledger says the checklist is absent",
      "No handoff or PLAN.md yet, so no checklist." in out, tail(out))
check("...and still exits 0, because a boot report is not a failure", code == 0, str(code))
check("...after printing the branch it actually read", "=== Branch ===" in out, tail(out))

# ------------------------------------------------------- a handoff without boxes
plain = repo("no-checklist", "# Handoff\n\n## Verified\n- gate 3 passed\n")
code, out = run(plain)
check("a handoff with no boxes reports no checklist",
      "No checklist in PLAN.md or HANDOFF.md." in out, tail(out))
check("...and a plain list item is not mistaken for one",
      "criteria met" not in progress_block(out), progress_block(out))
check("...while the note itself is still printed in full", "- gate 3 passed" in out, tail(out))

# ------------------------------------------------------------- a partial checklist
partial = repo(
    "partial",
    "# Handoff\n\n## Checklist\n"
    "- [x] rename the workflow\n"
    "- [ ] add the collision test\n"
    "- [ ] run the gates\n",
)
code, out = run(partial)
check("a partial checklist counts the boxes and the open ones",
      "1/3 criteria met, 2 open." in out, tail(out))
check("...and names the first open box as the next step",
      "Next unchecked: add the collision test" in out, tail(out))

# --------------------------------------------------------------- a finished checklist
finished = repo("finished", "- [x] one\n- [X] two\n")
code, out = run(finished)
check("an uppercase X counts as done, as a hand-edited box may be",
      "2/2 criteria met, 0 open." in out, tail(out))
check("...and a finished list asks for the check command before it is called done",
      "Every criterion is checked" in out, tail(out))
# ------------------------------------------- a durable PLAN.md is the same list
# A feature that spans sessions keeps its boxes in PLAN.md at the repository root; the session
# note keeps its own. Reading them as one list is what stops "1/1 met" being reported twice.
planned = repo("planned", "- [x] rename the workflow\n")
(planned / "PLAN.md").write_text(
    "# Feature: collision\n- [ ] add the collision test\n", encoding="utf-8"
)
code, out = run(planned)
check("a PLAN.md box is counted beside the handoff's",
      "1/2 criteria met, 1 open." in out, tail(out))
check("...and it is named as the next unchecked item",
      "Next unchecked: add the collision test" in out, tail(out))

# ...and with only a PLAN.md, the ledger still reports progress instead of "no handoff".
only_plan = repo("only-plan")
(only_plan / "PLAN.md").write_text(
    "# Feature: collision\n- [ ] add the collision test\n", encoding="utf-8"
)
code, out = run(only_plan)
check("a PLAN.md alone is enough to report progress",
      "0/1 criteria met, 1 open." in out, tail(out))



# ------------------------------------------------- a fenced block is not a task
fenced = repo(
    "fenced",
    "- [x] ship the rename\n"
    "- [ ] add the collision test\n"
    "\n"
    "```markdown\n"
    "- [ ] example inside a fence\n"
    "- [x] nor this one\n"
    "```\n"
    "\n"
    "- [ ] run the gates\n",
)
code, out = run(fenced)
check("a box inside a fenced block is an example, not a task",
      "1/3 criteria met, 2 open." in out, tail(out))
check("...and it is never promoted to the next step",
      "Next unchecked: add the collision test" in out, tail(out))
check("...nor does it reach the progress section at all",
      "example inside a fence" not in progress_block(out), progress_block(out))

# ------------------------------------------------------- outside a repository
# A *loose* copy of the script: the real one anchors to the repository it belongs to, so "outside a
# repository" now means the copy has none either - the refusal still has to fire there, because a
# handoff note read from somebody's home directory is not a session state.
loose = WORK / "loose" / "Tools"
loose.mkdir(parents=True, exist_ok=True)
loose_script = loose / "session_context.ps1"
shutil.copy2(SCRIPT, loose_script)
outside = WORK / "outside"
outside.mkdir(parents=True, exist_ok=True)
code, out = run(outside, ceiling=str(WORK), script=loose_script)
check("outside a repository it refuses instead of reporting an empty session",
      code == 1 and "not inside a git repository" in out, tail(out))

# The other direction, and the failure an MCP server hit: the caller's directory is not a repository
# but the script's own tree is, and `repo_session` answered "not inside a git repository" over a
# checkout where every gate runs. The boot card must read the repository the script belongs to.
code, out = run(outside, ceiling=str(WORK))
check("a foreign working directory still reads the script's own repository",
      code == 0 and "=== Branch ===" in out, tail(out))
# WHY: the note's "Branch / commit" line satisfied the old whole-output form over no branch.
real_branch = (git(REPO, "rev-parse", "--abbrev-ref", "HEAD").stdout or "").strip()
check("...and the branch it prints is that repository's, not HEAD of nowhere",
      bool(real_branch) and real_branch in branch_block(out), tail(out))

# ------------------------------------------------- the compaction anchor (summary evidence)
# -ForCompaction is what `.cline/workflows/compress.md` hands to `/smol`, so these cases pin
# the three things an auto-summary gets wrong: it promotes an unverified gate to green, it
# loses the exact failing command, and it drops the "do not retry" list.
anchor = repo(
    "anchor",
    "# Handoff\n"
    "- Branch / commit: main @ abc1234\n"
    "\n"
    "## Verified (ran and passed)\n"
    "- `pwsh -File Tools/preflight.ps1 -Summary` - every gate green\n"
    "\n"
    "## Next step\n"
    "- Tools/session_context.ps1: add the anchor mode\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- guessing at the ledger format - it is tab separated\n"
    "\n"
    "## Checklist\n"
    "- [x] write the anchor\n"
    "- [ ] pin it\n",
)
(anchor / "reports").mkdir(parents=True)
(anchor / "reports" / "last_gate_summary.txt").write_text(
    "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: full - HEAD abc1234\n"
    "# result<TAB>gate<TAB>first line of failure output\n"
    "PASS\tImport project\t\n"
    "PASS\tCompile all scripts\t\n"
    "FAIL\tAnti-slop lint\tScenes/HUD/Thing.gd:12: banned pattern\n",
    encoding="utf-8",
)
code, out = run(anchor, arguments=("-ForCompaction",))
check("the anchor states the branch at its commit",
      re.search(r"^branch: \S+ @ [0-9a-f]{7,}", out, re.MULTILINE) is not None, tail(out))
check("...and the gate ledger as counts, not as a replay",
      "gates:  2 PASS, 1 FAIL, 0 SKIP" in out, tail(out))
check("...naming the failing gate with its first line",
      "FAIL Anti-slop lint - Scenes/HUD/Thing.gd:12: banned pattern" in out, tail(out))
check("...and leaving a passing gate out of the body", "Import project" not in out, tail(out))
check("...carrying the exact verified command verbatim",
      "=== Keep: Verified ===\n- `pwsh -File Tools/preflight.ps1 -Summary` - every gate green" in out,
      tail(out))
check("...the next step and the dead ends too",
      "=== Keep: Next step ===" in out and "=== Keep: Dead ends ===" in out, tail(out))
check("...and never echoing the whole note it summarised",
      HANDOFF_MARKER not in out, tail(out))
check("...while still reporting the checklist it must not promote",
      "checklist: 1/2 met, next unchecked: pin it" in out, tail(out))
check("...and exiting 0, because an anchor is a report", code == 0, str(code))

# ------------------------------------ the anchor derives work in progress from the diff
# A session that never wrote HANDOFF.md still has evidence on disk: the declarations its
# working tree changed. That is the part of "what was I doing" a summary invents when the
# note is empty, so it is read from the diff itself and printed as the keep-list.
derived = repo("derived", "# Handoff\n\n## Next step\n- Core/Bar.gd: finish the guard\n")
(derived / "Core").mkdir(parents=True, exist_ok=True)
(derived / "Core" / "Bar.gd").write_text(
    "class_name Bar\nextends RefCounted\n\nfunc keep_me() -> void:\n\tpass\n",
    encoding="utf-8",
)
git(derived, "add", "-A")
git(
    derived,
    "-c", "user.name=session context test",
    "-c", "user.email=test@example.com",
    "commit", "-q", "-m", "base",
)
(derived / "Core" / "Bar.gd").write_text(
    "class_name Bar\nextends RefCounted\n\nfunc renamed_guard() -> void:\n\tpass\n",
    encoding="utf-8",
)
(derived / "Core" / "Fresh.gd").write_text(
    "class_name Fresh\nextends RefCounted\n\nfunc first_step() -> void:\n\tpass\n",
    encoding="utf-8",
)
code, out = run(derived, arguments=("-ForCompaction",))
check("the anchor names the section the diff supplies",
      "=== In progress (derived from the diff) ===" in out, tail(out))
check("...with the file and the function being written",
      "Core/Bar.gd: func renamed_guard" in out, tail(out))
check("...and an untracked script as work with nothing in the diff yet",
      "Core/Fresh.gd: new script" in out, tail(out))
check("...so the note saying nothing about it is not a hole in the summary",
      "finish the guard" in out, tail(out))
check("...and the derived section costs no note edit, only a diff", code == 0, str(code))

# -------------------------------- the anchor reads the index, so a resume reads the lines
# A summary that names `Core/Both.gd: func added` still sends the next turn through the whole
# file to find it. Docs/symbols.tsv already knows the range, so the anchor carries it - and a
# file whose edit moved no declaration is still work in progress, so the diff names it too.
ranged = repo("ranges", "# Handoff\n\n## Next step\n- Core/Both.gd: finish the guard\n")
(ranged / "Core").mkdir(parents=True, exist_ok=True)
(ranged / "Docs").mkdir(parents=True, exist_ok=True)
BOTH_BASE = (
    "class_name Both\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "func target() -> void:\n"
    "\tpass\n"
)
BAZ_BASE = (
    "class_name Baz\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "func run() -> void:\n"
    "\tvar a := 1\n"
)
(ranged / "Core" / "Both.gd").write_text(BOTH_BASE, encoding="utf-8")
(ranged / "Core" / "Baz.gd").write_text(BAZ_BASE, encoding="utf-8")
(ranged / "Docs" / "symbols.tsv").write_text(
    "#name\tkind\tlocation\tdetail\n"
    "target\tfunc\tCore/Both.gd:5-6\t() -> void\n"
    "added\tfunc\tCore/Both.gd:9-11\t() -> void\n",
    encoding="utf-8",
)
git(ranged, "add", "-A")
git(
    ranged,
    "-c", "user.name=session context test",
    "-c", "user.email=test@example.com",
    "commit", "-q", "-m", "base",
)
(ranged / "Core" / "Both.gd").write_text(
    BOTH_BASE + "\n\nfunc added() -> void:\n\tpass\n", encoding="utf-8"
)
(ranged / "Core" / "Baz.gd").write_text(
    BAZ_BASE.replace("var a := 1", "var a := 2"), encoding="utf-8"
)
code, out = run(ranged, arguments=("-ForCompaction",))
check("the anchor carries the line range the index gives a changed declaration",
      "Core/Both.gd: func added (lines 9-11)" in out, tail(out))
check("...and names a file whose edit moved no declaration",
      "Core/Baz.gd: body-only edits, no declaration moved" in out, tail(out))
check("...citing the index it read, so a stale one is visible rather than implied",
      "(lines " in out and code == 0, tail(out))

code, out = run(ranged, arguments=("-Snapshot",))
ranged_note = (ranged / "HANDOFF.md").read_text(encoding="utf-8")
check("the snapshot carries the same working set, so the two modes cannot disagree",
      "Core/Both.gd: func added (lines 9-11)" in ranged_note, ranged_note[:900])


# ---------------------------------- the artifact trail (the files a summary forgets)
# Factory's compression benchmark ranked artifact recall as the field a summary loses most: a note
# that names the function being edited but not the JSON beside it sends the next turn hunting for
# the second file. The trail is read from git status, so it covers every extension - the working
# set above parses only `.gd` - and it leaves out the paths a tool rewrites.
trailed = repo("artifact-trail", "# Handoff\n\n## Next step\n- Data/json/skills.json: add the effect\n")
(trailed / "Core").mkdir(parents=True)
(trailed / "Core" / "Keep.gd").write_text("class_name Keep\nextends RefCounted\n", encoding="utf-8")
(trailed / "Core" / "Gone.gd").write_text("class_name Gone\nextends RefCounted\n", encoding="utf-8")
git(trailed, "add", "-A")
git(
    trailed,
    "-c", "user.name=session context test",
    "-c", "user.email=test@example.com",
    "commit", "-q", "-m", "base",
)
(trailed / "Core" / "Gone.gd").unlink()
(trailed / "Core" / "Keep.gd").write_text(
    "class_name Keep\nextends RefCounted\n\nfunc kept() -> void:\n\tpass\n", encoding="utf-8"
)
(trailed / "Data" / "json").mkdir(parents=True)
(trailed / "Data" / "json" / "skills.json").write_text('{"kept": true}\n', encoding="utf-8")
code, out = run(trailed, arguments=("-ForCompaction",))
check("the anchor names the data file the symbol diff cannot see",
      "=== Artifacts touched (created / modified / deleted) ===\n"
      "- created: Data/json/skills.json" in out, tail(out))
check("...and the tracked file the tree modified", "- modified: Core/Keep.gd" in out, tail(out))
check("...and the file the tree deleted", "- deleted: Core/Gone.gd" in out, tail(out))
check("...without listing the note the run wrote itself", "- created: HANDOFF.md" not in out, tail(out))

code, out = run(trailed, arguments=("-Snapshot",))
trail_note = (trailed / "HANDOFF.md").read_text(encoding="utf-8")
check("the snapshot carries the same trail, so the two modes cannot disagree",
      "- Artifacts (created / modified / deleted, generated output excluded):\n"
      "  - created: Data/json/skills.json" in trail_note, trail_note[:1400])

code, out = run(trailed, arguments=("-SmolPrompt",))
check("the smol prompt names every file the summary must not drop",
      "- Files touched (created/modified/deleted): 1/1/1: "
      "Data/json/skills.json, Core/Keep.gd, Core/Gone.gd" in out, tail(out))
check("...and the sections already carrying evidence, with their counts",
      "- Already recorded (carry these verbatim): Next step (1)" in out, tail(out))

(trailed / "Docs").mkdir(exist_ok=True)
(trailed / "Docs" / "CODEBASE_MAP.md").write_text("# map\n", encoding="utf-8")
# `-Snapshot` creates `reports/` for its own baseline file, so the ledger is written into a
# directory that already exists by the time this case adds one.
(trailed / "reports").mkdir(exist_ok=True)
(trailed / "reports" / "last_gate_summary.txt").write_text(
    "PASS\tImport project\t\n", encoding="utf-8"
)
code, out = run(trailed, arguments=("-SmolPrompt",))
check("generated output and the gate ledger are not work in progress",
      "Docs/CODEBASE_MAP.md" not in out and "reports/last_gate_summary.txt" not in out, tail(out))

# A scratch repository with no sweep recorded and no handoff sections: the anchor has to
# refuse to imply a green run rather than print an empty verdict, and it still has to fit
# one screen - that is the whole reason it exists next to the full ledger.
blank = repo(
    "anchor-blank",
    "- [ ] real task\n"
    "\n"
    "```markdown\n"
    "- [ ] example inside a fence\n"
    "```\n",
)
code, out = run(blank, arguments=("-ForCompaction",))
check("with no ledger the anchor refuses to imply a pass",
      "no sweep recorded" in out, tail(out))
check("...and a fenced box is still not the next task",
      "next unchecked: real task" in out, tail(out))
check("...and the whole anchor stays one screen",
      len([line for line in out.splitlines() if line.strip()]) <= 20,
      tail(out, 800))

# ------------------------------------------- the boot card (what a resumed session reads first)
# -Resume is the full ledger cut to the six lines that decide the first action of a resumed turn:
# the branch, the gate verdicts with only the failures, the open box *with the command that closes
# it*, the note's own Next step, and the dead ends still on the list. The Check line is the part
# that makes the card actionable - a task without its proof is what a summary promotes.
resumed = repo(
    "resume",
    "# Handoff\n"
    "\n"
    "## Next step\n"
    "- Tools/session_context.ps1: add the resume card\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- a hook - the extension runs none\n"
    "\n"
    "## Checklist\n"
    "- [x] write the card\n"
    "- [ ] pin it\n"
    "      Check: `python Tools/gate_stats_test.py`\n",
)
(resumed / "reports").mkdir(parents=True)
(resumed / "reports" / "last_gate_summary.txt").write_text(
    "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: full - HEAD abc1234\n"
    "PASS\tCompile all scripts\t\n"
    "FAIL\tAnti-slop lint\tScenes/HUD/Thing.gd:12: banned pattern\n",
    encoding="utf-8",
)
code, out = run(resumed, arguments=("-Resume",))
check("the resume card states the branch at its commit and the tree",
      re.search(r"^branch: \S+ @ [0-9a-f]{7,} \(tree: ", out, re.MULTILINE) is not None, tail(out))
check("...the verdicts with only the failing gate named",
      "gates:  1 PASS, 1 FAIL, 0 SKIP - FAIL Anti-slop lint - Scenes/HUD/Thing.gd:12: banned pattern"
      in out, tail(out))
check("...the open box with the Check command that closes it",
      "open:   1/2 met; next: pin it (Check: `python Tools/gate_stats_test.py`)" in out, tail(out))
check("...the note's own next step, which no derived fact can reproduce",
      "next:   Tools/session_context.ps1: add the resume card" in out, tail(out))
check("...and the dead ends still on the do-not-retry list",
      "avoid:  1 dead end(s) recorded" in out, tail(out))
check("...as a boot card rather than the ledger",
      "===" not in out and len([line for line in out.splitlines() if line.strip()]) <= 7,
      tail(out, 800))
check("...and silent about friction while nothing has repeated yet",
      "repeat:" not in out and "probes:" not in out, tail(out))
check("...and exiting 0, because a card is a report", code == 0, str(code))

# ---------------------------------- the friction a resumed session should not re-learn
# The boot card carries the one thing a fresh turn cannot read off the diff: that an approach has
# already failed twice, or that the summary check keeps losing the same field. Both are archived
# under reports/, so a missing file is silence and a repeat is a count - the retro rule as a
# first-turn nudge instead of a memory the session has to keep.
friction = repo("friction", "# Handoff\n")
(friction / "reports").mkdir(parents=True)
(friction / "reports" / "session_lessons.jsonl").write_text(
    '{"key": "a1", "section": "dead_ends", "text": "guessing the ledger format - it is tab separated"}\n'
    '{"key": "a2", "section": "dead_ends", "text": "Guessing the ledger format - a different excuse"}\n'
    '{"key": "a3", "section": "decisions", "text": "a tool, not a hook - the extension runs none"}\n',
    encoding="utf-8",
)
(friction / "reports" / "summary_history.jsonl").write_text(
    history_row("2026-01-01T00:00:00", False, {"artifact": "FAIL"}) + "\n"
    + history_row("2026-01-02T00:00:00", False, {"artifact": "FAIL", "recall": "PASS"}) + "\n",
    encoding="utf-8",
)
code, out = run(friction, arguments=("-Resume",))
check("the resume card names an approach that has already failed twice",
      "repeat: 1 approach(es) already failed twice (guessing the ledger format)" in out, tail(out))
check("...counting the same approach once however its reason was worded, and not a one-off",
      "a tool, not a hook" not in out, tail(out))
check("...and the summary probe that keeps failing, with the count beside the runs",
      "probes: artifact 2x of 2 summary check(s) failed" in out, tail(out))
check("...and the date of the newest check, so old evidence cannot read as a live alarm",
      "newest 2026-01-02" in out, tail(out))
check("...naming the command that turns each repeat into a rule",
      "Tools/session_lessons.py --report" in out and "verify_summary.py --stats" in out, tail(out))
check("...while a one-off failure stays off the card",
      "recall 1x" not in out, tail(out))

# WINDOW: the eval's last-10 rule, so six pre-fix FAILs from Dec 11 stop alarming the Dec 14 card.
aged = repo("friction-aged", "# Handoff\n")
(aged / "reports").mkdir(parents=True)
aged_rows = [
    history_row("2026-01-01T00:00:00", False, {"preservation": "FAIL"}),
    history_row("2026-01-02T00:00:00", False, {"preservation": "FAIL"}),
]
aged_rows += [
    history_row("2026-02-%02dT00:00:00" % day, True, {"preservation": "PASS"})
    for day in range(1, 11)
]
(aged / "reports" / "summary_history.jsonl").write_text("\n".join(aged_rows) + "\n", encoding="utf-8")
code, out = run(aged, arguments=("-Resume",))
check("a failure the keep-list has since fixed ages out of the card's window",
      "probes:" not in out, tail(out))

# AGE: the date names the newest failing check; a later NOTE must not re-date a stale FAIL.
failed_date = repo("friction-failed-date", "# Handoff\n")
(failed_date / "reports").mkdir(parents=True)
(failed_date / "reports" / "summary_history.jsonl").write_text(
    history_row("2026-01-01T00:00:00", False, {"preservation": "FAIL"}) + "\n"
    + history_row("2026-01-02T00:00:00", False, {"preservation": "FAIL"}) + "\n"
    + history_row("2026-01-09T00:00:00", True, {"preservation": "NOTE"}) + "\n",
    encoding="utf-8",
)
code, out = run(failed_date, arguments=("-Resume",))
check("the date on the friction line is the newest failing check, not the newest check",
      "newest 2026-01-02" in out and "newest 2026-01-09" not in out, tail(out))

intent_friction = repo("friction-intent", "# Handoff\n")
(intent_friction / "reports").mkdir(parents=True)
(intent_friction / "reports" / "summary_history.jsonl").write_text(
    history_row("2026-01-01T00:00:00", False, {"intent": "FAIL"}) + "\n"
    + history_row("2026-01-02T00:00:00", False, {"intent": "FAIL"}) + "\n",
    encoding="utf-8",
)
code, out = run(intent_friction, arguments=("-Resume",))
check("...and the intent probe the card used to skip is counted too",
      "probes: intent 2x of 2 summary check(s) failed" in out, tail(out))

# SCHEMA: a row written before the checker contract was stamped is history, not a live alarm.
legacy_friction = repo("friction-legacy", "# Handoff\n")
(legacy_friction / "reports").mkdir(parents=True)
(legacy_friction / "reports" / "summary_history.jsonl").write_text(
    '{"when": "2026-01-01T00:00:00", "passed": false, "probes": {"artifact": "FAIL"}}\n'
    '{"when": "2026-01-02T00:00:00", "passed": false, "probes": {"artifact": "FAIL"}}\n',
    encoding="utf-8",
)
code, out = run(legacy_friction, arguments=("-Resume",))
check("a summary row from before the schema stamp does not raise a friction line",
      "probes:" not in out, tail(out))

# The store holds decisions beside the dead ends, and a decision repeated is a convention being
# followed rather than an approach that failed: counting it would print "already failed twice" about
# a choice the session is deliberately keeping, which is how a reader learns to skip the line.
repeated_decision = repo("friction-decisions", "# Handoff\n")
(repeated_decision / "reports").mkdir(parents=True)
(repeated_decision / "reports" / "session_lessons.jsonl").write_text(
    '{"key": "d1", "section": "decisions", "text": "a tool, not a hook - the extension runs none"}\n'
    '{"key": "d2", "section": "decisions", "text": "A tool, not a hook - kept again"}\n',
    encoding="utf-8",
)
code, out = run(repeated_decision, arguments=("-Resume",))
check("a decision recorded twice is not an approach that keeps failing",
      "repeat:" not in out and "tool, not a hook" not in out, tail(out))

code, out = run(resumed, arguments=("-Resume", "-SmolPrompt"))
check("the resume card is refused beside another read mode",
      code == 1 and "Run one at a time" in out, tail(out))

# The Check line reaches the full ledger and the compaction anchor too, so the two modes that
# name the next task always name the proof with it.
code, out = run(resumed)
check("the full ledger names the open box with its Check command",
      "Next unchecked: pin it (Check: `python Tools/gate_stats_test.py`)" in out, tail(out))
code, out = run(resumed, arguments=("-ForCompaction",))
check("the compaction anchor carries the Check command as well",
      "checklist: 1/2 met, next unchecked: pin it (Check: `python Tools/gate_stats_test.py`)" in out,
      tail(out))

# A box must not inherit its neighbour's command: a criterion whose only proof belongs to another
# criterion is a tick over the wrong thing.
adjacent = repo(
    "adjacent-boxes",
    "# Handoff\n"
    "- [ ] one\n"
    "- [ ] two\n"
    "      Check: `run two`\n",
)
code, out = run(adjacent)
check("an open box does not inherit the Check line of the box below it",
      "Next unchecked: one\n" in out or "Next unchecked: one\r" in out, tail(out))

# ------------------------------------------------- the snapshot mode (a pre-compaction write)
# -Snapshot is the deterministic stand-in for a PreCompact hook that ADR 0007 keeps out of this
# Windows checkout: it writes the derived half of the note before an automatic compaction can
# drop it. These cases pin the two ways that write fails - a hand-written line overwritten, and
# a snapshot that copies `- [ ]` boxes and turns one open task into two.
snapshot_new = repo("snapshot-new")
code, out = run(snapshot_new, arguments=("-Snapshot",))
note = (snapshot_new / "HANDOFF.md").read_text(encoding="utf-8")
check("the snapshot creates the note when the session wrote none",
      note.startswith("# Handoff"), note[:300])
check("...with the derived block between its markers",
      "<!-- snapshot:start" in note and "<!-- snapshot:end -->" in note, note[:400])
check("...and the sections the next turn fills left in place",
      "## Dead ends (do not retry)" in note and "## Next step" in note, note[:400])
check("...deriving the branch it actually read",
      re.search(r"- Branch / commit: \S+ @ [0-9a-f]{7,}", note) is not None, note[:400])
check("...and exiting 0, because a snapshot is a write, not a verdict", code == 0, str(code))

code, out = run(snapshot_new, arguments=("-Snapshot",))
again = (snapshot_new / "HANDOFF.md").read_text(encoding="utf-8")
check("a second snapshot rewrites the block instead of appending a copy",
      again.count("<!-- snapshot:start") == 1 and again.count("<!-- snapshot:end -->") == 1,
      again[:600])
check("...carrying the note's own sections through both writes",
      "## Next step" in again and "## Open questions / assumptions" in again, again[:600])
code, out = run(snapshot_new, arguments=("-Snapshot",))
third = (snapshot_new / "HANDOFF.md").read_text(encoding="utf-8")
check("...and a third write is byte-identical, so a checkpoint costs no drift",
      third == again, third[:600])

snapshot_kept = repo(
    "snapshot-kept",
    "# Handoff\n"
    "- Goal: stop the drift\n"
    "\n"
    "## Verified (ran and passed)\n"
    "- `python Tools/doc_links.py` - every path resolves\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- guessing at the ledger format - it is tab separated\n",
)
code, out = run(snapshot_kept, arguments=("-Snapshot",))
kept = (snapshot_kept / "HANDOFF.md").read_text(encoding="utf-8")
check("a hand-written verified line survives the snapshot",
      "- `python Tools/doc_links.py` - every path resolves" in kept, kept)
check("...and so does a hand-written dead end", "it is tab separated" in kept, kept)
check("...without seeding a second copy of a section the note already has",
      kept.count("## Verified") == 1, kept)

code, out = run(snapshot_kept, arguments=("-Snapshot",))
twice = (snapshot_kept / "HANDOFF.md").read_text(encoding="utf-8")
check("a repeated snapshot over a real note is byte-identical",
      twice == kept, twice)
check("...so the note cannot grow a blank line on every checkpoint",
      "\n\n\n" not in twice, repr(twice[:400]))

snapshot_boxes = repo("snapshot-boxes", "# Handoff\n\n- [x] one\n- [ ] two\n")
code, out = run(snapshot_boxes, arguments=("-Snapshot",))
note_boxes = (snapshot_boxes / "HANDOFF.md").read_text(encoding="utf-8")
code, full = run(snapshot_boxes)
check("a snapshot never turns one open task into two",
      "1/2 criteria met, 1 open." in progress_block(full), progress_block(full))
check("...while still naming it in the derived block", "- open: two" in note_boxes, note_boxes[:700])

snapshot_gates = repo("snapshot-gates")
(snapshot_gates / "reports").mkdir(parents=True)
(snapshot_gates / "reports" / "last_gate_summary.txt").write_text(
    "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: full - HEAD abc1234\n"
    "PASS\tImport project\t\n"
    "FAIL\tAnti-slop lint\tScenes/HUD/Thing.gd:12: banned pattern\n",
    encoding="utf-8",
)
code, out = run(snapshot_gates, arguments=("-Snapshot",))
note_gates = (snapshot_gates / "HANDOFF.md").read_text(encoding="utf-8")
check("the snapshot records the ledger as counts",
      "- Gates: 1 PASS, 1 FAIL, 0 SKIP" in note_gates, note_gates[:700])
check("...naming the failing gate with its first line",
      "FAIL Anti-slop lint - Scenes/HUD/Thing.gd:12: banned pattern" in note_gates,
      note_gates[:700])
check("...and leaving a passing gate out of the note", "Import project" not in note_gates,
      note_gates[:700])

# ------------------------------------------- the append modes (a verified line, a dead end)
# -Verify / -DeadEnd exist because the two facts a compaction destroys first are the two nobody
# types often enough: the exact command that passed, and the reason an approach failed. These
# cases pin the three ways an append goes wrong - it duplicates a retried command, it clobbers a
# hand-written line, and it eats the placeholder the seed wrote (which would then read as proof).
append_verify = repo(
    "append-verify",
    "# Handoff\n"
    "\n"
    "## Verified (ran and passed)\n"
    "- `python Tools/doc_links.py` - every path resolves\n"
    "\n"
    "## Next step\n"
    "- Core/Card.gd: wire the resolver\n",
)
code, out = run(
    append_verify,
    arguments=("-Verify", "pwsh -File Tools/preflight.ps1 -Summary - all gates green"),
)
note_verify = (append_verify / "HANDOFF.md").read_text(encoding="utf-8")
check("-Verify appends a bullet to the Verified section", code == 0 and "all gates green" in note_verify, note_verify)
check("...without disturbing the line already there",
      "- `python Tools/doc_links.py` - every path resolves" in note_verify, note_verify)
check("...and the write mode names what it recorded",
      "appended under Verified (ran and passed)" in out, tail(out))

code, out = run(
    append_verify,
    arguments=("-Verify", "pwsh -File Tools/preflight.ps1 -Summary - all gates green"),
)
twice_note = (append_verify / "HANDOFF.md").read_text(encoding="utf-8")
check("a retried command is not a second proof",
      twice_note.count("all gates green") == 1 and twice_note == note_verify, twice_note)
check("...and the run says it was already recorded, not that it appended",
      "already recorded under Verified" in out, tail(out))

append_dead = repo("append-dead", "# Handoff\n\n## Verified (ran and passed)\n- `x` - y\n")
code, out = run(append_dead, arguments=("-DeadEnd", "guessing the ledger format - it is tab separated"))
note_dead = (append_dead / "HANDOFF.md").read_text(encoding="utf-8")
check("a section the note never had is created by the append", "## Dead ends (do not retry)" in note_dead, note_dead)
check("...with the entry under it and the earlier section intact",
      "it is tab separated" in note_dead and "- `x` - y" in note_dead, note_dead)

append_new = repo("append-new")
code, out = run(append_new, arguments=("-DeadEnd", "a retried timer hack - it desynced the turn"))
seeded = (append_new / "HANDOFF.md").read_text(encoding="utf-8")
check("with no note the append seeds the skeleton the anchor reads", seeded.startswith("# Handoff"), seeded[:300])
check("...writes the entry under its section", "it desynced the turn" in seeded, seeded[:600])
check("...and drops the unfilled placeholder, which must never read as evidence",
      "- <approach tried> - <why it failed>" not in seeded, seeded[:900])
check("...while the other empty sections stay to be answered", "## Next step" in seeded, seeded[:600])

append_snap = repo("append-snapshot")
run(append_snap, arguments=("-Snapshot",))
run(append_snap, arguments=("-Verify", "pwsh -File Tools/quick_check.ps1 - green"))
run(append_snap, arguments=("-Snapshot",))
merged = (append_snap / "HANDOFF.md").read_text(encoding="utf-8")
check("an appended line survives the next snapshot", "quick_check.ps1 - green" in merged, merged[:900])
check("...replacing the seed placeholder rather than sitting under it",
      "- `<exact command>` - <what it proved>" not in merged, merged[:900])
check("...which still owns exactly one block", merged.count("<!-- snapshot:start") == 1, merged[:900])
code, out = run(append_snap, arguments=("-ForCompaction",))
check("...and the compaction anchor carries it as a verified keep",
      "=== Keep: Verified ===\n- pwsh -File Tools/quick_check.ps1 - green" in out, out)

code, out = run(append_snap, arguments=("-DeadEnd", "one", "-Verify", "two"))
check("the two append modes are refused in one call instead of writing two sections",
      code == 1 and "Run one at a time" in out, tail(out))

code, out = run(append_snap, arguments=("-Snapshot", "-Quiet"))
check("-Quiet keeps a side-effect snapshot out of the output it would pollute",
      out.strip() == "" and code == 0, tail(out))

# ------------------------------------- the append keeps the note's shape (not just its content)
# The compaction anchor strips blank lines and matches on a prefix, so three defects are
# invisible to it and to any check that reads the note back through the tool: a blank line
# between the heading and its first bullet, a blank line between two bullets (which turns a
# tight list loose), and a second spelling of a section the note already had.
shape = repo(
    "append-shape",
    "# Handoff\n"
    "\n"
    "## Verified (ran and passed)\n"
    "- `python Tools/doc_links.py` - every path resolves\n"
    "\n"
    "## Next step\n"
    "- Core/Card.gd: wire the resolver\n",
)
run(shape, arguments=("-Verify", "first command - one proof"))
run(shape, arguments=("-Verify", "second command - another proof"))
shape_note = (shape / "HANDOFF.md").read_text(encoding="utf-8")
check("two appends build one tight list under the existing heading",
      "## Verified (ran and passed)\n"
      "- `python Tools/doc_links.py` - every path resolves\n"
      "- first command - one proof\n"
      "- second command - another proof\n" in shape_note,
      shape_note)
check("...with no blank line opening the list", "## Verified (ran and passed)\n\n" not in shape_note,
      shape_note)
check("...and no blank line between the two bullets", "- one proof\n\n" not in shape_note,
      shape_note)
check("...while the section below the insert is still intact",
      "## Next step\n- Core/Card.gd: wire the resolver" in shape_note, shape_note)

# A section the note lacks is created at the bottom, and creating it must not tidy up anything
# else: an unfilled `<...>` under another heading is the question the next turn answers, so
# sweeping every placeholder out of the file loses work rather than a placeholder.
spare = repo(
    "append-keeps-placeholders",
    "# Handoff\n"
    "- Goal: <one sentence: what \"done\" means>\n"
    "\n"
    "## Verified (ran and passed)\n"
    "- `x` - y\n"
    "\n"
    "## In progress\n"
    "- <file>:<symbol> - <what is half-done, and what is left>\n"
    "\n"
    "## Next step\n"
    "- <the single next concrete action: file plus edit>\n"
    "\n"
    "## Open questions / assumptions\n"
    "- <what a reviewer must decide, or what you assumed>\n",
)
code, out = run(spare, arguments=("-DeadEnd", "a timer hack - it desynced the turn"))
spare_note = (spare / "HANDOFF.md").read_text(encoding="utf-8")
check("a missing section is created under the seeded title, not the bare name",
      "## Dead ends (do not retry)\n- a timer hack - it desynced the turn" in spare_note, spare_note)
check("...and the other sections' placeholders are left to be answered",
      "- <file>:<symbol> - <what is half-done, and what is left>" in spare_note
      and "- <the single next concrete action: file plus edit>" in spare_note
      and "- <what a reviewer must decide, or what you assumed>" in spare_note,
      spare_note)

# A note a person wrote may use the bare heading. Prefix matching is what makes it one section:
# appending beside it instead of under it leaves two `## Verified` headings, and the anchor then
# reads whichever one it finds first.
short = repo("append-short-heading", "# Handoff\n\n## Verified\n- `x` - y\n")
code, out = run(short, arguments=("-Verify", "pwsh -File Tools/quick_check.ps1 - green"))
short_note = (short / "HANDOFF.md").read_text(encoding="utf-8")
check("a bare heading is the same section as the seeded one", short_note.count("## Verified") == 1,
      short_note)
check("...so the bullet lands under it instead of in a new section",
      "## Verified\n- `x` - y\n- pwsh -File Tools/quick_check.ps1 - green" in short_note, short_note)
check("...and the run reports the heading the note actually uses",
      "appended under Verified:" in out and "appended under Verified (ran and passed)" not in out,
      tail(out))

# An entry that is empty once trimmed would write a `- ` bullet that reads as evidence. It is
# refused before the note is touched - and a switch passed with an empty value must not fall
# through to the boot report, which is what testing the value instead of $PSBoundParameters does.
guarded = repo("append-guards", "# Handoff\n\n## Verified\n- `x` - y\n")
before = (guarded / "HANDOFF.md").read_text(encoding="utf-8")
code, out = run(guarded, arguments=("-Verify", "   "))
check("a whitespace-only entry is refused instead of writing a blank bullet",
      code == 1 and "nothing to append" in out, tail(out))
check("...leaving the note byte-identical", (guarded / "HANDOFF.md").read_text(encoding="utf-8") == before,
      (guarded / "HANDOFF.md").read_text(encoding="utf-8"))
code, out = run(guarded, arguments=("-Verify", ""))
check("...and an empty value does not silently become the boot report",
      code == 1 and "nothing to append" in out, tail(out))

# ------------------------------------------------- the decisions appendix (a why, not a what)
# A design choice - "a tool, not a hook", "JSON is the source of truth" - is the part of a session
# no diff can reconstruct: the code shows what was built, never why the alternative was dropped.
# -Decision records one, and the anchor carries it as a keep so a summary cannot lose it.
decided = repo(
    "append-decision",
    "# Handoff\n"
    "\n"
    "## Next step\n"
    "- Tools/session_context.ps1: add the decisions append\n",
)
code, out = run(
    decided,
    arguments=("-Decision", "a tool, not a hook - the extension runs no hooks"),
)
decisions_note = (decided / "HANDOFF.md").read_text(encoding="utf-8")
check("a decision lands under its own seeded section",
      "## Decisions (made in this session)\n- a tool, not a hook - the extension runs no hooks"
      in decisions_note, decisions_note)
check("...leaving the section beside it intact",
      "## Next step\n- Tools/session_context.ps1: add the decisions append" in decisions_note,
      decisions_note)
check("...and the write mode names the section the note uses",
      "appended under Decisions (made in this session)" in out, tail(out))

code, out = run(
    decided,
    arguments=("-Decision", "a tool, not a hook - the extension runs no hooks"),
)
check("a re-recorded decision is not a second line",
      (decided / "HANDOFF.md").read_text(encoding="utf-8") == decisions_note, decisions_note)
check("...and the run says it was already recorded",
      "already recorded under Decisions" in out, tail(out))

code, out = run(decided, arguments=("-ForCompaction",))
check("the anchor carries the decisions as a keep section",
      "=== Keep: Decisions ===\n- a tool, not a hook - the extension runs no hooks" in out, out)

code, out = run(decided, arguments=("-Decision", "one - two", "-Verify", "three - four"))
check("the three write modes still refuse to run in one call",
      code == 1 and "Run one at a time" in out, tail(out))

# ------------------------------------- the paste-ready /smol instruction (the text to send)
# -ForCompaction prints the evidence to read; /smol needs the instruction to send. These cases pin
# what that instruction must state - the branch, the verdicts with only the failing lines, the open
# box - and that it keeps the shape of an instruction: no section headings, and short enough that
# it cannot displace the summary it is asking for.
smol = repo("smol-prompt", "# Handoff\n\n## Checklist\n- [x] one\n- [ ] two\n")
(smol / "reports").mkdir(parents=True)
(smol / "reports" / "last_gate_summary.txt").write_text(
    "# Tools/preflight.ps1 - 2026-01-01 00:00:00 - mode: full - HEAD abc1234\n"
    "PASS\tImport project\t\n"
    "FAIL\tAnti-slop lint\tScenes/HUD/Thing.gd:12: banned pattern\n",
    encoding="utf-8",
)
code, out = run(smol, arguments=("-SmolPrompt",))
check("the smol prompt states the branch at its commit",
      re.search(r"^- Branch / commit: \S+ @ [0-9a-f]{7,} \(tree: ", out, re.MULTILINE) is not None,
      tail(out))
check("...the verdicts as counts plus the failing gate with its first line",
      "- Gates: 1 PASS, 1 FAIL, 0 SKIP (Anti-slop lint: Scenes/HUD/Thing.gd:12: banned pattern)"
      in out, tail(out))
check("...leaving the passing gate out of it", "Import project" not in out, tail(out))
check("...the open box it must not promote",
      "- Checklist: 1/2 met; next unchecked: two" in out, tail(out))
check("...and the two rules a summary breaks, stated once",
      "Never mark anything done without a passing command" in out
      and "unchecked `- [ ]` line to met" in out, tail(out))
check("...as an instruction rather than the ledger's sectioned report", "===" not in out, tail(out))
# The prompt asks for a fixed skeleton rather than a free-form note: a summary that answers in the
# same sections every time is one `/smol` can drop a field from visibly, and
# `Tools/verify_summary.py` then probes exactly those fields on the way out.
check("...asking for the fixed section skeleton instead of a free-form note",
      all(f"## {name}" in out for name in
          ("State", "Next step", "Verified", "Dead ends (do not retry)", "Decisions", "Open questions")),
      tail(out, 1200))
check("...with a labelled blank under each section the repository cannot fill",
      "- <file>: <the one edit that comes next>" in out
      and "- <the exact command that passed> - <what it proved>" in out, tail(out, 1200))
# One screen still: every extra line here is one the summary has to spend, so the ceiling grows for
# the section a fact needs and for nothing else (the old flat prompt was 16).
check("...one screen long, so it cannot displace the summary it asks for",
      len([line for line in out.splitlines() if line.strip()]) <= 32, tail(out, 1400))
check("...and exiting 0, because a prompt is a report", code == 0, str(code))

code, out = run(smol, arguments=("-SmolPrompt", "-Snapshot"))
check("two read modes are refused in one call instead of printing both",
      code == 1 and "Run one at a time" in out, tail(out))

note_before = (smol / "HANDOFF.md").read_text(encoding="utf-8")
code, out = run(smol, arguments=("-SmolPrompt", "-Verify", "pwsh -File Tools/quick_check.ps1 - green"))
check("a read mode beside a write mode is refused rather than doing one of them",
      code == 1 and "Run one at a time" in out, tail(out))
check("...before the note is touched, so a refused call leaves no half-written section",
      (smol / "HANDOFF.md").read_text(encoding="utf-8") == note_before, note_before)

# ------------------------- the keep record `Tools/verify_summary.py` probes against
# The prompt says what the summary must name, and that checker probes the *record* of it rather than
# re-deriving a demand from the note. Without this seam it asked for every changed path and every
# bullet in a note that had outgrown a screen - evidence no summarizer was ever shown - which is the
# 100% failure `verify_summary.py --stats` reported on the artifact and preservation probes. Two
# things are pinned: the file names the paths and bullets the prompt printed, and a section longer
# than the prompt can carry hands over its newest bullets with a count of the ones it left behind.
dead_ends = "".join(f"- approach {index} fails - reason {index}\n" for index in range(12))
kept = repo("smol-keep", "# Handoff\n\n## Dead ends (do not retry)\n" + dead_ends)
(kept / "reports").mkdir(parents=True)
(kept / "Tools").mkdir()
for name in ("a.py", "b.py"):
    (kept / "Tools" / name).write_text("print(1)\n", encoding="utf-8")

code, out = run(kept, arguments=("-SmolPrompt",))
keep_file = kept / "reports" / "smol_keep.txt"
check("the smol prompt records the evidence it handed over, for the checker to probe",
      code == 0 and keep_file.is_file(), tail(out))
recorded_keep = keep_file.read_text(encoding="utf-8").splitlines() if keep_file.is_file() else []
check("...one row per changed path it printed",
      "path\tTools/a.py" in recorded_keep and "path\tTools/b.py" in recorded_keep, str(recorded_keep))
check("...and one row per decision/dead-end bullet it printed",
      any(row.startswith("bullet\tDead ends\t- approach 11 fails - reason 11") for row in recorded_keep),
      str(recorded_keep))
check("...the newest bullets only, because those are the ones this task can still retry",
      "- approach 11 fails - reason 11" in out and "- approach 0 fails - reason 0" not in out, tail(out, 1600))
check("...and a count of the ones left in the note, so nothing reads as silently dropped",
      "Dead ends (8); newest 8 of 12, 4 older left in HANDOFF.md" in out, tail(out, 1600))
check("...never the dropped ones, so the record cannot ask for evidence it never supplied",
      not any("approach 0 fails" in row for row in recorded_keep), str(recorded_keep))

# The cap counts bullets, not lines, and the cut lands on a bullet boundary. A bullet that wraps
# onto continuation lines is ordinary in a note whose bullets explain *why*; slicing by line hands
# back the tail of a bullet whose first line was cut away, which is a fragment no summary can carry
# and a count that contradicts the section beside it. The wrapped bullet sits at the boundary here
# (the fourth of twelve), so a line-based cut would keep its continuation and drop its `-` line.
wrapped_ends = "".join(
    f"- wrapped {index} fails - reason {index}\n"
    + ("  the reason runs on\n  and on again\n  a third line\n" if index == 4 else "")
    for index in range(12)
)
wrapped = repo("smol-wrapped", "# Handoff\n\n## Dead ends (do not retry)\n" + wrapped_ends)
code, out = run(wrapped, arguments=("-SmolPrompt",))
check("a wrapped bullet is carried whole, so the summary is never handed half of one",
      code == 0 and "- wrapped 4 fails - reason 4" in out and "  a third line" in out, tail(out, 2000))
check("...and the cap counts bullets, so the count line matches the bullets beneath it",
      "Dead ends (8); newest 8 of 12, 4 older left in HANDOFF.md" in out, tail(out, 2000))
check("...with the older bullets left in the note rather than sliced away",
      "- wrapped 3 fails - reason 3" not in out, tail(out, 2000))


# The anchor a KEPT summary leaves behind. `Tools/verify_summary.py` writes one and this prompt
# reads it: a second compaction merges into that note instead of re-deriving it from a transcript
# that has already moved, which is where the first summary's decisions and dead ends go missing.
# Absent on a first compaction, so a session's opening prompt is exactly what it was.
anchored = repo("smol-anchor", "# Handoff\n\n## Dead ends (do not retry)\n- first fail - why it failed\n")
code, out = run(anchored, arguments=("-SmolPrompt",))
check("a first compaction asks for a fresh note, naming no anchor to merge into",
      code == 0 and "merge into it" not in out, tail(out, 400))
(anchored / "reports").mkdir(parents=True, exist_ok=True)
(anchored / "reports" / "last_summary.md").write_text("## State\n- prior\n", encoding="utf-8")
code, out = run(anchored, arguments=("-SmolPrompt",))
check("...and once a KEPT summary is anchored, the prompt says to merge into it",
      code == 0 and "merge into it" in out and "last_summary.md" in out, tail(out, 700))

# A note past its budget: the older bullets leave the note but not the record. `-TrimHandoff`
# archives them through `Tools/session_lessons.py --archive --note`, so the lesson key stays in the
# one place that computes it, and it never touches `## Verified` - nothing archives that section, so
# trimming it would delete the task's own evidence rather than move it.
trimmed = repo(
    "trim-handoff",
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(f"- end {index} fails - why {index}\n" for index in range(10))
    + "\n## Decisions\n- only choice - why\n\n## Verified\n- a command passed - it proved something\n",
)
(trimmed / "Tools").mkdir(parents=True, exist_ok=True)
shutil.copy2(SCRIPT.parent / "session_lessons.py", trimmed / "Tools" / "session_lessons.py")
code, out = run(trimmed, arguments=("-TrimHandoff", "-Keep", "4"))
note = (trimmed / "HANDOFF.md").read_text(encoding="utf-8")
store = trimmed / "reports" / "session_lessons.jsonl"
archived_rows = store.read_text(encoding="utf-8").splitlines() if store.is_file() else []
check("TrimHandoff keeps the newest bullets in the note and archives the rest",
      code == 0 and "- end 9 fails" in note and "- end 0 fails" not in note
      and len(archived_rows) == 6, tail(out, 700))
check("...leaves ## Verified alone, because nothing archives that section",
      "- a command passed - it proved something" in note, note[-300:])
again_code, again_out = run(trimmed, arguments=("-TrimHandoff", "-Keep", "4"))
check("...and a second run has nothing left to move",
      again_code == 0 and "nothing to move" in again_out, tail(again_out, 400))
code, out = run(trimmed, arguments=("-TrimHandoff", "-Keep", "0"))
check("TrimHandoff refuses a budget that would empty a section",
      code == 1 and "at least one bullet per section" in out, tail(out))
code, out = run(trimmed, arguments=("-TrimHandoff", "-SmolPrompt"))
check("...and it cannot share a call with another mode, so one call never means two outputs",
      code == 1 and "Run one at a time" in out, tail(out))
nowhere = repo("trim-empty")
code, out = run(nowhere, arguments=("-TrimHandoff",))
check("...while a checkout with no note has nothing to trim and says so",
      code == 1 and "to trim" in out, tail(out))

# WHY: the doctor points at -TrimHandoff, so its default must reach the cap the snapshot guard does.
over_pad = "  a reason long enough to spend a summary's window on a finished task\n" * 10
over_trim = repo(
    "trim-over-cap",
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(f"- spent {index} fails - why {index}\n{over_pad}" for index in range(10))
    + "\n## Decisions\n"
    + "".join(f"- chose {index} - because {index}\n" for index in range(10))
    + "\n## Verified\n- a command passed - it proved something\n",
)
(over_trim / "Tools").mkdir(parents=True, exist_ok=True)
shutil.copy2(SCRIPT.parent / "session_lessons.py", over_trim / "Tools" / "session_lessons.py")
over_trim_bytes = (over_trim / "HANDOFF.md").stat().st_size
code, out = run(over_trim, arguments=("-TrimHandoff",))
over_trim_after = (over_trim / "HANDOFF.md").stat().st_size
over_trim_note = (over_trim / "HANDOFF.md").read_text(encoding="utf-8")
over_trim_store = over_trim / "reports" / "session_lessons.jsonl"
over_trim_rows = over_trim_store.read_text(encoding="utf-8").splitlines() if over_trim_store.is_file() else []
check("TrimHandoff with no -Keep trims an over-cap note to the snapshot guard's floor",
      over_trim_bytes > 6000 and over_trim_after <= 6000 and code == 0 and "- spent 9 fails" in over_trim_note
      and "- spent 0 fails" not in over_trim_note and len(over_trim_rows) == 14, tail(out, 700))
check("...leaving ## Verified alone, because nothing archives that section",
      "- a command passed - it proved something" in over_trim_note, over_trim_note[-400:])
check("...and naming the budget it kept", "keeping the newest 3 per section" in out, tail(out, 500))

under_trim = repo(
    "trim-under-cap",
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(f"- small {index} fails - why {index}\n" for index in range(10))
    + "\n## Verified\n- a command passed\n",
)
(under_trim / "Tools").mkdir(parents=True, exist_ok=True)
shutil.copy2(SCRIPT.parent / "session_lessons.py", under_trim / "Tools" / "session_lessons.py")
under_trim_bytes = (under_trim / "HANDOFF.md").stat().st_size
code, out = run(under_trim, arguments=("-TrimHandoff",))
under_trim_note = (under_trim / "HANDOFF.md").read_text(encoding="utf-8")
check("TrimHandoff with no -Keep keeps the proactive eight on a note under the cap",
      under_trim_bytes < 6000 and code == 0 and "- small 9 fails" in under_trim_note
      and "- small 2 fails" in under_trim_note and "- small 1 fails" not in under_trim_note,
      tail(out, 700))

# WHY: the trim reaches only ## Dead ends and ## Decisions, so ## Verified can keep it over cap.
still_over = repo(
    "trim-still-over",
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(f"- spent {index} fails - why {index}\n{over_pad * 8}" for index in range(5))
    + "\n## Verified\n"
    + "".join(f"- a command passed - it proved something worth a line on the screen {index}\n" for index in range(80)),
)
(still_over / "Tools").mkdir(parents=True, exist_ok=True)
shutil.copy2(SCRIPT.parent / "session_lessons.py", still_over / "Tools" / "session_lessons.py")
still_over_bytes = (still_over / "HANDOFF.md").stat().st_size
code, out = run(still_over, arguments=("-TrimHandoff", "-Keep", "8"))
check("TrimHandoff with an explicit -Keep above the floor names the budget, not ## Verified",
      still_over_bytes > 6000 and code == 0 and "nothing to move" in out
      and "above the 3 floor" in out and "the rest is ## Verified" not in out, tail(out, 700))
code, out = run(still_over, arguments=("-TrimHandoff",))
still_over_after = (still_over / "HANDOFF.md").stat().st_size
check("TrimHandoff that moved bullets and left the note over its cap says so",
      still_over_after > 6000 and code == 0
      and "moved 2 older bullet(s)" in out and "still over its 6000 B cap" in out
      and "the rest is ## Verified" in out, tail(out, 700))
code, out = run(still_over, arguments=("-TrimHandoff",))
check("...and a second run with nothing left to move names the same cap and the reset",
      code == 0 and "nothing to move" in out and "still over its 6000 B cap" in out
      and "-ResetSession" in out, tail(out, 700))

# The rewrite is the destructive half, so an archive that failed stops the trim exactly as it stops
# `-ResetSession`: the note keeps its bullets and the caller gets a refusal, not a warning above
# deleted lessons. `-Force` is that caller saying the copy is known lost.
wrapped_note = (
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(
        f"- bulk {index} fails - why {index}\n"
        + ("  the reason runs on\n  and on again\n" if index == 1 else "")
        for index in range(10)
    )
)
unarchived = repo("trim-archive-failed", wrapped_note)
(unarchived / "Tools").mkdir()
(unarchived / "Tools" / "session_lessons.py").write_text("import sys\nsys.exit(1)\n", encoding="utf-8")
code, out = run(unarchived, arguments=("-TrimHandoff", "-Keep", "4"))
kept_note = (unarchived / "HANDOFF.md").read_text(encoding="utf-8")
check("a trim whose archive failed refuses instead of rewriting the note",
      code == 1 and "HANDOFF.md is untouched" in out, tail(out))
check("...naming the archiver's exit code rather than a generic failure",
      "session_lessons.py exited 1" in out, tail(out))
check("...with every bullet still in the note it refused to touch",
      "- bulk 0 fails" in kept_note and "- bulk 9 fails" in kept_note, kept_note[:300])
code, out = run(unarchived, arguments=("-TrimHandoff", "-Keep", "4", "-Force"))
forced_note = (unarchived / "HANDOFF.md").read_text(encoding="utf-8")
check("-Force still trims when the caller knows the copy is lost",
      code == 0 and "- bulk 9 fails" in forced_note and "- bulk 0 fails" not in forced_note, tail(out))

# A bullet that wraps is archived as one entry, because the store holds one line per lesson: copying
# only its `-` line would file the approach without the reason a continuation line carries, and the
# ranking a retro acts on would name a mistake with nothing about why it failed.
folded = repo(
    "trim-wrapped",
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(
        f"- fold {index} fails - why {index}\n"
        + ("  the reason runs on\n  and on again\n" if index == 1 else "")
        for index in range(10)
    ),
)
(folded / "Tools").mkdir()
shutil.copy2(SCRIPT.parent / "session_lessons.py", folded / "Tools" / "session_lessons.py")
code, out = run(folded, arguments=("-TrimHandoff", "-Keep", "4"))
folded_store = folded / "reports" / "session_lessons.jsonl"
folded_rows = folded_store.read_text(encoding="utf-8").splitlines() if folded_store.is_file() else []
folded_text = "\n".join(folded_rows)
check("a wrapped bullet is archived whole, with the reason its continuation line carries",
      code == 0 and "fold 1 fails - why 1 the reason runs on and on again" in folded_text,
      folded_text[:600])
check("...on one row, so the store still holds one line per lesson",
      len(folded_rows) == 6, folded_text[:600])


# A note past the one-screen budget is trimmed by the snapshot that finds it, because a checkpoint is
# refreshed by commands nobody aimed at it and an automatic compaction fires without asking. The same
# three directions the manual mode pins are pinned here: the older bullets leave the note but reach
# the store, `## Verified` is never touched, and an archive that failed leaves the note long rather
# than failing a gate the note was refreshed by.
pad = "  a reason long enough to spend a summary's window on a finished task\n" * 10
over = repo(
    "snapshot-trim",
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(f"- overspent {index} fails - why {index}\n{pad}" for index in range(10))
    + "\n## Decisions\n"
    + "".join(f"- chose {index} - because {index}\n" for index in range(10))
    + "\n## Verified\n- a command passed - it proved something\n",
)
(over / "Tools").mkdir(parents=True, exist_ok=True)
shutil.copy2(SCRIPT.parent / "session_lessons.py", over / "Tools" / "session_lessons.py")
before_bytes = (over / "HANDOFF.md").stat().st_size
code, out = run(over, arguments=("-Snapshot",))
over_note = (over / "HANDOFF.md").read_text(encoding="utf-8")
over_store = over / "reports" / "session_lessons.jsonl"
over_rows = over_store.read_text(encoding="utf-8").splitlines() if over_store.is_file() else []
after_bytes = (over / "HANDOFF.md").stat().st_size
check("a snapshot whose note is over the cap trims it, keeping the newest bullets",
      before_bytes > 6000 and code == 0 and "- overspent 9 fails" in over_note
      and "- overspent 0 fails" not in over_note, tail(out, 700))
check("...archiving the ones it moved, so the note shrinks instead of losing the lesson",
      len(over_rows) == 14 and after_bytes < before_bytes, f"{len(over_rows)} row(s), {before_bytes} -> {after_bytes} B")
check("...and leaving ## Verified alone, because nothing archives that section",
      "- a command passed - it proved something" in over_note, over_note[-400:])
check("...naming the cap it enforced rather than trimming silently",
      ("over its 6000 B cap" in out), tail(out, 700))

fits = repo("snapshot-fits", "# Handoff\n\n## Dead ends (do not retry)\n- one fail - why it failed\n")
(fits / "Tools").mkdir(parents=True, exist_ok=True)
shutil.copy2(SCRIPT.parent / "session_lessons.py", fits / "Tools" / "session_lessons.py")
code, out = run(fits, arguments=("-Snapshot",))
fits_store = fits / "reports" / "session_lessons.jsonl"
check("a snapshot whose note fits the cap trims nothing and writes no lesson",
      code == 0 and "- one fail - why it failed" in (fits / "HANDOFF.md").read_text(encoding="utf-8")
      and not fits_store.is_file() and "lessons store" not in out, tail(out, 500))

stuck = repo(
    "snapshot-archive-failed",
    "# Handoff\n\n## Dead ends (do not retry)\n"
    + "".join(f"- overspent {index} fails - why {index}\n{pad}" for index in range(10)),
)
(stuck / "Tools").mkdir(parents=True, exist_ok=True)
(stuck / "Tools" / "session_lessons.py").write_text("import sys\nsys.exit(1)\n", encoding="utf-8")
code, out = run(stuck, arguments=("-Snapshot",))
stuck_note = (stuck / "HANDOFF.md").read_text(encoding="utf-8")
check("a snapshot whose archive failed leaves the long note alone instead of failing a gate",
      code == 0 and "- overspent 0 fails" in stuck_note and "- overspent 9 fails" in stuck_note,
      tail(out, 600))

# Two numbers, one rule: the guard is only useful if it enforces the cap the budget report already
# judges the note by, so the pair is pinned here instead of being rediscovered when they drift.
budget_source = SCRIPT.with_name("context_budget.py").read_text(encoding="utf-8")
declared = re.search(r"^SESSION_CAP = ([\d_]+)", budget_source, re.MULTILINE)
budget_cap = int(declared.group(1).replace("_", "")) if declared else -1
check("the snapshot's handoff cap is the one Tools/context_budget.py holds the note to",
      budget_cap > 0 and f"$handoffCap = {budget_cap}" in SCRIPT.read_text(encoding="utf-8"),
      f"context_budget SESSION_CAP = {budget_cap}")


# summary already anchored - that is where an anchored summary drifts. `-Snapshot` records a
# baseline and the prompt/anchor print only what moved since. Four directions are pinned: nothing
# moved, a path created after it, a flipped gate verdict, and a HEAD that moved (which makes every
# path look new, so it has to be reported as a stale baseline rather than as surprises).
delta = repo("snapshot-delta", "# Handoff\n\n## Next step\n- Tools/a.py: keep going\n")
(delta / "Tools").mkdir()
(delta / "Tools" / "a.py").write_text("print('a')\n", encoding="utf-8")
(delta / "reports").mkdir()
(delta / "reports" / "last_gate_summary.txt").write_text("PASS\tCompile all scripts\n", encoding="utf-8")
git(delta, "add", "-A")
git(delta, "-c", "user.name=session context test", "-c", "user.email=test@example.com",
    "commit", "-q", "-m", "seed")

code, out = run(delta, arguments=("-Snapshot",))
check("the snapshot records the baseline the next prompt diffs against",
      code == 0 and (delta / "reports" / "snapshot_state.txt").is_file(), tail(out))

code, out = run(delta, arguments=("-SmolPrompt",))
check("a prompt with nothing moved says so instead of implying new work",
      "- Since the last snapshot: nothing has changed since the last snapshot" in out, tail(out))

(delta / "Tools" / "b.py").write_text("print('b')\n", encoding="utf-8")
code, out = run(delta, arguments=("-SmolPrompt",))
check("...and a file created after the snapshot is named as the delta", "new: Tools/b.py" in out, tail(out))

(delta / "reports" / "last_gate_summary.txt").write_text(
    "FAIL\tCompile all scripts\tboom\n", encoding="utf-8"
)
code, out = run(delta, arguments=("-ForCompaction",))
check("a flipped gate verdict is carried as the delta, not left to be guessed",
      "=== Since the last snapshot (the delta this summary adds) ===" in out
      and "- gates: Compile all scripts: PASS -> FAIL" in out, tail(out))

git(delta, "add", "-A")
git(delta, "-c", "user.name=session context test", "-c", "user.email=test@example.com",
    "commit", "-q", "-m", "moved")
code, out = run(delta, arguments=("-SmolPrompt",))
check("a HEAD that moved since the snapshot is reported as a stale baseline, not as new work",
      "the last snapshot was against" in out and "treat every path as new" in out, tail(out))

# ------------------------- the verification-gated task list (a done that is a passing command)
# `Tools/task_progress.py` owns `reports/task_progress.json`, where a task reaches `passes: true`
# only by running its check to exit 0. Carrying that one line into the anchor, the resume card, the
# /smol prompt and the snapshot is what stops a summary restating an unverified task as done. The
# line is only ever printed when the file holds a task, so a session that never used the tool reads
# exactly as it did before - which is why every other case here stays unchanged.
tasks = repo("task-progress", "# Handoff\n\n## Checklist\n- [ ] pin the collision test\n")
(tasks / "reports").mkdir(parents=True)
(tasks / "reports" / "task_progress.json").write_text(
    '{"items": [{"id": 1, "description": "pin the collision test", '
    '"check": "python Tools/collision_test.py", "passes": false}], "next_id": 2}\n',
    encoding="utf-8",
)
code, out = run(tasks, arguments=("-ForCompaction",))
check("the anchor carries the gated task list as one line with its proof",
      "tasks: 0/1 met, next: pin the collision test (Check: python Tools/collision_test.py)" in out,
      tail(out))
check("...beside the checklist rather than replacing it", "checklist: 0/1 met" in out, tail(out))
code, out = run(tasks, arguments=("-Resume",))
check("the resume card names the task work with its count",
      "work:   tasks: 0/1 met, next: pin the collision test" in out, tail(out))
code, out = run(tasks, arguments=("-SmolPrompt",))
check("the /smol prompt carries the task line for the summary to keep",
      "- tasks: 0/1 met, next: pin the collision test" in out, tail(out))
code, out = run(tasks, arguments=("-Snapshot",))
task_note = (tasks / "HANDOFF.md").read_text(encoding="utf-8")
check("the snapshot writes the task line into the derived block",
      "- tasks: 0/1 met, next: pin the collision test" in task_note, task_note[:900])

# A fully verified list changes the phrasing to "re-run each Check", never to a bare "done".
(tasks / "reports" / "task_progress.json").write_text(
    '{"items": [{"id": 1, "description": "pin the collision test", '
    '"check": "python Tools/collision_test.py", "passes": true}], "next_id": 2}\n',
    encoding="utf-8",
)
code, out = run(tasks, arguments=("-ForCompaction",))
check("an all-met list still asks for the checks to be re-run before it is called done",
      "tasks: 1/1 met - re-run each Check before calling it done" in out, tail(out))

# ------------------------------------------------- the recorded goal (the field a summary drops)
# `-Intent` records the one line a compaction forgets first. It is state, not a bullet: a second call
# replaces the goal instead of stacking a second one, and every read mode states it, so a summary
# full of correct paths cannot leave out what the work was for.
goal = repo("session-intent", "# Handoff\n\n## Next step\n- Tools/a.py: keep going\n")
code, out = run(goal, arguments=("-Intent", "ship the suffix rename - done when preflight is green"))
check("the intent is recorded where the other session state lives",
      code == 0 and (goal / "reports" / "session_intent.txt").is_file(), tail(out))
code, out = run(goal, arguments=("-Resume",))
check("the resume card states the recorded goal", "intent: ship the suffix rename" in out, tail(out))
code, out = run(goal, arguments=("-ForCompaction",))
check("...and so does the compaction anchor", "intent: ship the suffix rename" in out, tail(out))
code, out = run(goal, arguments=("-SmolPrompt",))
check("...while the /smol prompt fills the intent section instead of handing out a blank",
      "## Session intent\n- ship the suffix rename - done when preflight is green" in out, tail(out))
code, out = run(goal, arguments=("-Snapshot",))
check("...and the snapshot carries the goal into the note itself",
      "- Intent: ship the suffix rename" in (goal / "HANDOFF.md").read_text(encoding="utf-8"), tail(out))
code, out = run(goal, arguments=("-Intent", "a second goal"))
intent_text = (goal / "reports" / "session_intent.txt").read_text(encoding="utf-8")
check("a second goal replaces the first rather than stacking two",
      code == 0 and "a second goal" in intent_text and "suffix rename" not in intent_text, intent_text)
code, out = run(goal, arguments=("-Intent", "   "))
check("an empty intent is refused rather than recorded blank",
      code == 1 and "one-line goal" in out, tail(out))
# The file is read back as `$lines[0]`, so a goal that arrives with a line break in it (a client
# pasting a paragraph, say) has to be folded into the one line the reader will see the whole of.
code, out = run(goal, arguments=("-Intent", "ship the rename\nand the docs that follow it"))
folded = (goal / "reports" / "session_intent.txt").read_text(encoding="utf-8").replace("\r\n", "\n")
check("a goal carrying a line break is folded to the one line the reader keeps",
      code == 0 and folded.strip() == "ship the rename and the docs that follow it",
      repr(folded))
code, out = run(goal, arguments=("-Intent", "x", "-Snapshot"))
check("...and the intent mode refuses to share a call with another mode",
      code == 1 and "Run one at a time" in out, tail(out))

# `Tools/repo_mcp.py` records the declarations it has opened; the keep-list names them so the next
# turn does not spend its window re-opening a file the transcript already covered.
reads = repo("session-reads")
(reads / "reports").mkdir(parents=True)
(reads / "reports" / "session_reads.txt").write_text(
    "repo_read_symbol: get_effective_value (Core/Card.gd:4-5)\n"
    "repo_context: Core/GameUI.gd\n",
    encoding="utf-8",
)
code, out = run(reads, arguments=("-SmolPrompt",))
check("the /smol prompt names what the session already read",
      "- Already opened (do not re-read): repo_read_symbol: get_effective_value (Core/Card.gd:4-5); "
      "repo_context: Core/GameUI.gd" in out, tail(out))
code, out = run(reads, arguments=("-ForCompaction",))
check("...and the anchor carries the same list rather than re-reading them",
      "=== Already opened (do not re-read) ===\n"
      "- repo_read_symbol: get_effective_value (Core/Card.gd:4-5)\n"
      "- repo_context: Core/GameUI.gd" in out, tail(out))
code, out = run(reads, arguments=("-Resume",))
check("...while the boot card stays six lines and leaves the trail to the keep-list",
      "Already opened" not in out, tail(out))

# `-Finding` annotates that trail: a path plus what the file answered, so the next turn does not
# re-open it to remember one sentence. It is state beside the trail rather than a bullet in the note,
# because the note is the session's own words and the trail is the transport's record of reads.
findings = repo("session-findings", "# Handoff\n\n## Next step\n- Core/Card.gd: keep going\n")
code, out = run(findings, arguments=(
    "-Finding", "Tools/repo_mcp.py - the cap spills the whole answer to reports/mcp/<tool>.log"))
trail_file = findings / "reports" / "session_findings.txt"
check("a finding is recorded beside the read trail, not in the note",
      code == 0 and "the cap spills the whole answer" in trail_file.read_text(encoding="utf-8")
      and "the cap spills the whole answer" not in (findings / "HANDOFF.md").read_text(encoding="utf-8"),
      tail(out))
run(findings, arguments=("-Finding", "Core/Card.gd - get_effective_value clamps the multiplier at 1"))
code, out = run(findings, arguments=("-SmolPrompt",))
check("...and the /smol prompt carries the takeaway with the path it annotates",
      "Tools/repo_mcp.py - the cap spills the whole answer" in out
      and "Core/Card.gd - get_effective_value clamps the multiplier at 1" in out, tail(out))
# A finding and the read it explains are one file named twice; the annotated line wins, because it
# is the half a summary can carry - the path alone sends the next turn back to the file anyway.
(findings / "reports" / "session_reads.txt").write_text(
    "repo_context: Core/Card.gd\nrepo_read_symbol: play (Core/Deck.gd:3-4)\n", encoding="utf-8")
code, out = run(findings, arguments=("-Reanchor",))
check("...a finding supersedes the bare read it explains instead of naming the file twice",
      "opened: do not re-read - Tools/repo_mcp.py - the cap spills the whole answer to reports/mcp/<tool>.log; "
      "Core/Card.gd - get_effective_value clamps the multiplier at 1; repo_read_symbol: play (Core/Deck.gd:3-4)" in out
      and "repo_context: Core/Card.gd" not in out, tail(out))
code, out = run(findings, arguments=("-Finding", "Core/Card.gd - get_effective_value clamps the multiplier at 1"))
check("...and recording the same finding twice leaves one line, because a retry is not a second proof",
      len([line for line in trail_file.read_text(encoding="utf-8").splitlines()
           if "clamps the multiplier" in line]) == 1,
      trail_file.read_text(encoding="utf-8"))
code, out = run(findings, arguments=("-Finding", "   "))
check("an empty finding is refused rather than recorded blank",
      code == 1 and "<what the file answered>" in out, tail(out))
code, out = run(findings, arguments=("-Finding", "x - y", "-SmolPrompt"))
check("...and a finding refuses to share a call with a read mode",
      code == 1 and "Run one at a time" in out, tail(out))

# -Reanchor is the card pasted *after* /smol replaced the transcript: the goal, the state, the one next
# action and the files the turn already read - the list a summary drops, because it keeps the files the
# tree changed and not the ones the turn opened.
reanchor = repo(
    "reanchor",
    "# Handoff\n"
    "\n"
    "## Next step\n"
    "- Core/Card.gd: thread the flag through play()\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- a hook - the extension runs none\n"
    "\n"
    "## Checklist\n"
    "- [ ] pin it\n"
    "      Check: `python Tools/gate_stats_test.py`\n",
)
(reanchor / "reports").mkdir(parents=True)
(reanchor / "reports" / "session_intent.txt").write_text(
    "ship the flag - done when preflight is green\n", encoding="utf-8"
)
(reanchor / "reports" / "session_reads.txt").write_text(
    "repo_context: Core/GameUI.gd\n", encoding="utf-8"
)
code, out = run(reanchor, arguments=("-Reanchor",))
check("the re-anchor card states the goal and the one next action",
      "intent: ship the flag - done when preflight is green" in out
      and "next:   Core/Card.gd: thread the flag through play()" in out, tail(out))
check("...carries the open box with the Check that closes it",
      "open:   0/1 met; next: pin it (Check: `python Tools/gate_stats_test.py`)" in out, tail(out))
check("...and the do-not-re-read trail a summary drops",
      "opened: do not re-read - repo_context: Core/GameUI.gd" in out, tail(out))
check("...refusing to imply a pass with no sweep on disk",
      "none recorded" in out and "SKIP" not in out, tail(out))
# A red gate is the one line the resumed turn must not have to ask for: the verdict counts alone
# would let it start on the next box with a broken tree, so the card carries the first failures
# with the detail the ledger recorded (capped at two, because the card is a screen, not the ledger).
(reanchor / "reports" / "last_gate_summary.txt").write_text(
    "# fixture\nPASS\tCompile all scripts\t\nFAIL\tUnit tests (gdUnit4)\tCardTest.gd:42 expected 3\n"
    "FAIL\tAnti-slop lint\tCore/Card.gd:9 banned phrase\n",
    encoding="utf-8",
)
code, out = run(reanchor, arguments=("-Reanchor",))
check("...and a red gate is carried with its failing line, not only counted",
      "gates:  1 PASS, 2 FAIL, 0 SKIP - FAIL Unit tests (gdUnit4) - CardTest.gd:42 expected 3" in out
      and "FAIL Anti-slop lint - Core/Card.gd:9 banned phrase" in out, tail(out))
check("...while the card stays a screen and does not paste the whole ledger",
      "Compile all scripts" not in out, tail(out))
code, out = run(reanchor, arguments=("-Reanchor", "-Resume"))
check("...and refusing to share a call with another read mode",
      code == 1 and "Run one at a time" in out, tail(out))

# The card pasted after `/smol` is the moment the transcript really was replaced, so that is where the
# compaction boundary is written - the row the pressure line restarts from. A wiring that silently
# stopped running would leave the card warning about a conversation nobody can see any more.
(reanchor / "Tools").mkdir(exist_ok=True)
shutil.copy(Path(__file__).with_name("repo_mcp.py"), reanchor / "Tools" / "repo_mcp.py")
code, out = run(reanchor, arguments=("-Reanchor",))
pressure_log = reanchor / "reports" / "context_pressure.jsonl"
check("the re-anchor card records the compaction the pressure line restarts from",
      code == 0 and pressure_log.is_file() and '"compact"' in pressure_log.read_text(encoding="utf-8"),
      pressure_log.read_text(encoding="utf-8") if pressure_log.is_file() else "no pressure log")

# ------------------------------- the pre-compaction transcript (where a fact the summary dropped lives)
# `/smol` replaces the transcript with a summary, so a fact the keep-list never named survives only if
# the card says where the history is. Two failures would make the line worse than silence: naming a
# path that does not exist, and staying silent where the client *does* persist one. `CLINE_TASK_DIR` is
# the tool's own override - a history directory holding one directory per task, which is what a client
# writes - so the case needs no editor and no real task behind it.
PYTHON = shutil.which("python") or shutil.which("python3") or shutil.which("py")
transcript_hint = repo("transcript-hint", "# Handoff\n\n## Checklist\n- [ ] one\n")
client_history = WORK / "client-history"
task_dir = client_history / "task-abc123"
task_dir.mkdir(parents=True)
# The checkout is named the way the reader resolves it (`Path.resolve`), because that is the string the
# checkout gate compares against - a fixture written with an unresolved temp path would pass a rule the
# real client cannot satisfy, or fail one it can.
(task_dir / "api_conversation_history.json").write_text(
    json.dumps([{"role": "user", "content": f"work in {transcript_hint.resolve().as_posix()}"}]),
    encoding="utf-8",
)
if PYTHON:
    code, out = run(transcript_hint, arguments=("-SmolPrompt",),
                    extra_env={"CLINE_TASK_DIR": str(client_history)})
    check("the /smol prompt names the transcript a dropped fact can be grepped out of",
          "Pre-compaction transcript" in out and "api_conversation_history.json" in out, tail(out))
    code, out = run(transcript_hint, arguments=("-Reanchor",),
                    extra_env={"CLINE_TASK_DIR": str(client_history)})
    check("...and the re-anchor card says how to recover it instead of re-exploring",
          code == 0 and "transcript_search.py" in out and "api_conversation_history.json" in out,
          tail(out))
    empty_history = WORK / "client-history-empty"
    (empty_history / "task-empty").mkdir(parents=True)
    (empty_history / "task-empty" / "settings.json").write_text("{}", encoding="utf-8")
    code, out = run(transcript_hint, arguments=("-SmolPrompt",),
                    extra_env={"CLINE_TASK_DIR": str(empty_history)})
    check("...and a client that persists no history gets no line, not a path to nothing",
          code == 0 and "Pre-compaction transcript" not in out, tail(out))
else:
    print("NOTE: no python on PATH, so the pre-compaction transcript cases were not run.")

# ------------------------------------- the summary is handed the evidence, not a head of it
# Two probes of `Tools/verify_summary.py` failed on every recorded run of this checkout - artifact (a
# summary that named only some of the changed files) and preservation (a decision the summary
# paraphrased away) - and both were prompt bugs rather than summary bugs: the keep-list truncated the
# artifact list at five paths and reported the note's own bullets as a count. These cases pin the fix,
# because that failure is invisible unless the prompt itself is read.
carry = repo(
    "smol-carry",
    "# Handoff\n"
    "\n"
    "## Verified (ran and passed)\n"
    "- `python Tools/gate_stats_test.py` - 12/12\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- a hook - the extension runs none\n"
    "- a timer hack - it desynced the turn\n"
    "\n"
    "## Decisions\n"
    "- a tool, not a hook - the hook path is unproven here\n",
)
for name in ("a.py", "b.py", "c.py", "d.py", "e.py", "f.py", "g.py"):
    (carry / name).write_text("print('x')\n", encoding="utf-8")
code, out = run(carry, arguments=("-SmolPrompt",))
check("the smol prompt lists every changed file, not a truncated head of them",
      "- Files touched (created/modified/deleted): 7/0/0: "
      "a.py, b.py, c.py, d.py, e.py, f.py, g.py" in out, tail(out, 1800))
check("...and carries the note's dead ends instead of asking for them again",
      "- a timer hack - it desynced the turn" in out, tail(out, 1800))
check("...with the decisions a summary would otherwise paraphrase",
      "- a tool, not a hook - the hook path is unproven here" in out, tail(out, 1800))
check("...and the verified command it must copy character for character",
      "- `python Tools/gate_stats_test.py` - 12/12" in out, tail(out, 1800))
check("...while a section the note never filled keeps its labelled blank",
      "- <what a reviewer must decide, or what you assumed>" in out, tail(out, 1800))
check("...and the counts say how much evidence the note already holds",
      "- Already recorded (carry these verbatim): Verified (1), Decisions (1), Dead ends (2)" in out,
      tail(out, 1800))

# --------------------------------------------- starting the next task from a clean note
# `handoff` tells a session to overwrite HANDOFF.md, and that overwrite is exactly what deletes the
# Dead ends and Decisions a retro needs. `-ResetSession` archives them first, clears the per-task
# trails beside the note, and rewrites the note as the seed - refusing while the note still owes a box,
# because the rewrite would delete work. PLAN.md is never in reach of it.
reset = repo(
    "reset-session",
    "# Handoff\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- a hook - the extension runs none\n"
    "\n"
    "## Decisions\n"
    "- a tool, not a hook - the hook path is unproven here\n"
    "\n"
    "## Next step\n"
    "- Core/Card.gd: finish play()\n"
    "\n"
    "## Checklist\n"
    "- [ ] pin it\n",
)
# The archiver the reset shells out to, copied in so the case proves the wiring instead of the
# fallback line that says it is missing.
(reset / "Tools").mkdir(exist_ok=True)
shutil.copy(Path(__file__).with_name("session_lessons.py"), reset / "Tools" / "session_lessons.py")
(reset / "reports").mkdir(exist_ok=True)
for trail in ("session_intent.txt", "session_reads.txt", "session_findings.txt",
              "context_pressure.jsonl", "snapshot_state.txt", "smol_keep.txt", "last_summary.md"):
    (reset / "reports" / trail).write_text("stale\n", encoding="utf-8")
code, out = run(reset, arguments=("-ResetSession",))
check("a reset refuses while the note still owes an unchecked box",
      code == 1 and "pin it" in out and "1 unchecked box" in out, tail(out))
check("...and the note is untouched by the refusal",
      "## Dead ends (do not retry)" in (reset / "HANDOFF.md").read_text(encoding="utf-8"),
      (reset / "HANDOFF.md").read_text(encoding="utf-8")[:300])

code, out = run(reset, arguments=("-ResetSession", "-SmolPrompt"))
check("...and it cannot share a call with another mode",
      code == 1 and "Run one at a time" in out, tail(out))

code, out = run(reset, arguments=("-ResetSession", "-Force"))
check("-Force archives the lessons before the note is rewritten",
      code == 0 and "archived 2 lesson(s)" in out, tail(out))
store = reset / "reports" / "session_lessons.jsonl"
check("...into the store the retro ranks rather than out of existence",
      store.is_file() and "a hook - the extension runs none" in store.read_text(encoding="utf-8"),
      store.read_text(encoding="utf-8") if store.is_file() else "no store")
note_after = (reset / "HANDOFF.md").read_text(encoding="utf-8")
check("...and the note is the seed again, so the next task starts clean",
      note_after.startswith("# Handoff") and "- a tool, not a hook" not in note_after
      and "- [ ] pin it" not in note_after, note_after[:600])
check("...with every per-task trail cleared, so no card describes the task that ended",
      all(not (reset / "reports" / trail).exists() for trail in
          ("session_intent.txt", "session_reads.txt", "session_findings.txt",
           "context_pressure.jsonl", "snapshot_state.txt", "smol_keep.txt")), "a trail survived")
# The anchor a KEPT summary left describes the task that just ended. A new task whose `-SmolPrompt`
# still told it to merge into that note would carry the finished work's sections into a fresh
# summary - the one way the anchored merge can go wrong - so the reset clears it with the rest.
anchor_path = reset / "reports" / "last_summary.md"
check("...including the summary anchor, so a new task cannot inherit the old note's sections",
      not anchor_path.exists(), str(anchor_path))

# ---------------------------------------------- a reset whose archive failed keeps the note
# The rewrite is the destructive half: it replaces the only copy of the two sections the archiver was
# meant to copy. So a copy that failed is a refusal, not a warning line above a deleted lesson - and
# `-Force` is the caller saying it knows that copy is lost.
lost = repo(
    "reset-archive-failed",
    "# Handoff\n"
    "\n"
    "## Dead ends (do not retry)\n"
    "- a hook - the extension runs none\n"
    "\n"
    "## Decisions\n"
    "- a tool, not a hook - the hook path is unproven here\n",
)
(lost / "Tools").mkdir(exist_ok=True)
# The stub records the arguments it was handed, so the `--root` this mode passes is pinned by the
# process that read it rather than by the default the archiver would have inferred anyway.
(lost / "Tools" / "session_lessons.py").write_text(
    "import pathlib\n"
    "import sys\n"
    "pathlib.Path(__file__).with_name('seen.txt').write_text(' '.join(sys.argv[1:]), encoding='utf-8')\n"
    "sys.exit(1)\n",
    encoding="utf-8",
)
code, out = run(lost, arguments=("-ResetSession",))
check("a reset whose archive failed refuses instead of rewriting the note",
      code == 1 and "HANDOFF.md is untouched" in out, tail(out))
check("...naming the archiver's exit code rather than a generic failure",
      "session_lessons.py exited 1" in out, tail(out))
check("...with the lessons still in the note it refused to touch",
      "a hook - the extension runs none" in (lost / "HANDOFF.md").read_text(encoding="utf-8"),
      (lost / "HANDOFF.md").read_text(encoding="utf-8")[:300])
seen = lost / "Tools" / "seen.txt"
check("...and the archive was handed this checkout by name, not left to infer it",
      seen.is_file() and "--root" in seen.read_text(encoding="utf-8")
      and "reset-archive-failed" in seen.read_text(encoding="utf-8"),
      seen.read_text(encoding="utf-8") if seen.is_file() else "the archiver recorded nothing")
code, out = run(lost, arguments=("-ResetSession", "-Force"))
note_forced = (lost / "HANDOFF.md").read_text(encoding="utf-8")
check("-Force still resets when the caller knows the copy is lost",
      code == 0 and note_forced.startswith("# Handoff") and "- a hook" not in note_forced, tail(out))

# A launcher hands this script the PATH its own process had, and an MCP server started before Git was
# installed answers `git not found on PATH` over a machine where `git` runs - which reads as "no
# repository" on the card a resumed session trusts most. The fallback names the install instead.
fallback_git = Path(os.environ.get("ProgramFiles", "")) / "Git" / "cmd" / "git.exe"
empty_path = WORK / "empty-path"
empty_path.mkdir(parents=True, exist_ok=True)
if fallback_git.is_file():
    code, out = run(repo("no-git-on-path"), arguments=("-Resume",), extra_env={"PATH": str(empty_path)})
    check("a boot card still finds git when the launcher's PATH left it out",
          code == 0 and "branch: " in out and "git not found" not in out, tail(out))
else:
    print("skipped: git at a well-known install path, so the fallback has nothing to find")

# The loop a compaction starts is named on both cards, because the file it names is the one the summary
# just dropped. Silent when the store holds no conversation for this checkout, which is every scratch
# root above - that silence is why the case is written with a store that does hold one.
loop_repo = repo("loop-guard")
store = WORK / "loop-store"
(store / "1797_loop").mkdir(parents=True, exist_ok=True)
(store / "1797_loop" / "1797_loop.messages.json").write_text(json.dumps({"messages": [
    {"role": "user", "content": [{"type": "text", "text": f"work in {loop_repo.as_posix()}"}]},
    *[{"role": "assistant", "content": [{"type": "tool_use", "name": "read_files",
                                        "input": {"files": [{"path": f"{loop_repo.as_posix()}/Core/Card.gd"}]}}]}
      for _ in range(9)],
]}), encoding="utf-8")
(store / "no-tasks").mkdir(parents=True, exist_ok=True)
loop_env = {"CLINE_SESSIONS_DIR": str(store), "CLINE_TASK_DIR": str(store / "no-tasks")}
code, out = run(loop_repo, arguments=("-Resume",), extra_env=loop_env)
check("the boot card names a session that keeps re-opening the same file",
      code == 0 and "loop-guard: Card.gd 9x" in out, tail(out))
code, out = run(loop_repo, arguments=("-Reanchor",), extra_env=loop_env)
check("...and so does the card pasted right after a compaction",
      code == 0 and "loop-guard: Card.gd 9x" in out, tail(out))
code, out = run(repo("loop-guard-quiet"), arguments=("-Resume",), extra_env=loop_env)
check("...while a checkout the store says nothing about gets no loop line",
      code == 0 and "loop-guard" not in out, tail(out))

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
