#!/usr/bin/env python3
"""Regression suite for Tools/review_bundle.py - the review of a change against its own spec.

    python Tools/review_bundle_test.py

Why this exists: this bundle is what a fresh-context review reads instead of four separate commands,
so a section that is silently empty is the failure mode that matters. The reviewer would read "no
open checklist" as "the spec is met" and "no sweep recorded" as "nothing to worry about", when both
mean the tool looked at the wrong place. Each case pins one of those directions:

  * the diff - a modified file, a new one and a clean tree each read as what they are;
  * the suites - a change to core code names its suite, `Data/json/` escalates to ALL, and a `.md`
    edit honestly maps to nothing;
  * the checklist - the open box carries the `Check:` command under it, a fenced example box is
    skipped, and `--paths` judges a change the tree does not contain;
  * the gates - only FAIL lines are carried, and a missing ledger says so rather than implying green;
  * the caps - a wide change reports its count, so the bundle stays a screen.

Every case drives the script as a caller does - a subprocess over a scratch git repository - rather
than importing it, which would pin a copy instead of the tool.
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("review_bundle.py")
WORK = Path(tempfile.mkdtemp(prefix="review-bundle-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def tail(text: str, limit: int = 600) -> str:
    return text[-limit:]


def commit(root: Path) -> None:
    subprocess.run(
        ["git", "-C", str(root), "-c", "user.email=test@example.com", "-c", "user.name=test",
         "commit", "-m", "seed", "-q"],
        capture_output=True,
        check=False,
    )


def repo(name: str, files: dict[str, str]) -> Path:
    """A committed scratch repository with these files, reset for every case that needs one."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    subprocess.run(["git", "-C", str(root), "init", "-q"], capture_output=True, check=False)
    subprocess.run(["git", "-C", str(root), "add", "-A"], capture_output=True, check=False)
    commit(root)
    return root


def write(root: Path, relative: str, text: str) -> None:
    (root / relative).parent.mkdir(parents=True, exist_ok=True)
    (root / relative).write_text(text, encoding="utf-8")


def run_bundle(root: Path, *arguments: str) -> tuple[int, str]:
    completed = subprocess.run(
        [sys.executable, str(SCRIPT), "--root", str(root), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")


BASE = {
    "GDTest/CardTest.gd": "class_name CardTest\nfunc t() -> void:\n\tvar c: Card = null\n",
    "Core/Card.gd": "class_name Card\nextends RefCounted\n\n\nfunc play() -> void:\n\tpass\n",
    "Docs/symbols.tsv": "#name\tkind\tlocation\tdetail\nplay\tfunc\tCore/Card.gd:5-6\t() -> void\n",
}


# ------------------------------------------------------------ the diff and its suite
modified = repo("modified", BASE)
write(modified, "Core/Card.gd", BASE["Core/Card.gd"].replace("\tpass", "\tvar x := 1"))
code, out = run_bundle(modified)
check("the bundle states the branch and counts the change",
      "review_bundle: " in out and "1 changed file(s)" in out, tail(out))
check("...the modified file with its own +/- counts and the declaration it sits in",
      "Mod    Core/Card.gd" in out and "func play" in out, tail(out))
check("...the suite the change reaches, by the naming convention",
      "## Suites this change reaches\nCardTest" in out, tail(out))
check("...and the open checklist section rather than silence",
      "## Open checklist (PLAN.md / HANDOFF.md)" in out, tail(out))
check("...with no sweep recorded reported instead of implied green",
      "no sweep recorded" in out and "all green" not in out, tail(out))
check("...exiting 0, because a bundle is a report", code == 0, str(code))

clean = repo("clean", BASE)
code, out = run_bundle(clean)
check("a clean tree says there is nothing to review",
      "the working tree is clean - nothing to review" in out, tail(out))
check("...rather than printing an empty diff section", "0 changed file(s)" in out, tail(out))

# `Data/json/` is read by every suite, so a balance edit is never scoped to one of them.
data = repo("data", {**BASE, "Data/json/cards.json": '{"cards": []}\n'})
write(data, "Data/json/cards.json", '{"cards": [{"id": 1}]}\n')
code, out = run_bundle(data)
check("a data change escalates to every suite instead of naming one",
      "ALL - the change reaches every suite" in out, tail(out))

# A prose edit maps to nothing to run, and saying so is the answer rather than an empty section.
prose = repo("prose", {**BASE, "README.md": "# readme\n"})
write(prose, "README.md", "# readme\n\nmore prose\n")
code, out = run_bundle(prose)
check("an edit no suite can see says so instead of returning nothing",
      "none - no suite reaches this diff" in out, tail(out))

# `--paths` judges a change the working tree does not contain, so a review can ask about a file
# before it is edited.
code, out = run_bundle(clean, "--paths", "Core/Card.gd")
check("--paths answers for the paths named rather than for the tree",
      "## Suites this change reaches\nCardTest" in out, tail(out))
check("...and still reports the tree it did not find changed",
      "nothing to review" in out, tail(out))
check("...saying the diff below is the tree, not the list it judged",
      "judged: 1 path(s) by name" in out, tail(out))

# ------------------------------------------------------------------- the open checklist
planned = repo(
    "planned",
    {
        **BASE,
        "PLAN.md": (
            "# Feature: collision\n"
            "- [x] write the parser\n"
            "- [ ] add the collision test\n"
            "      Check: `pwsh -File Tools/run_test.ps1 -Suite CardTest`\n"
            "- [ ] run the gates\n"
            "\n"
            "```markdown\n"
            "- [ ] example inside a fence\n"
            "```\n"
        ),
    },
)
write(planned, "Core/Card.gd", BASE["Core/Card.gd"].replace("\tpass", "\tvar x := 1"))
code, out = run_bundle(planned)
check("an open box is carried with the Check command that closes it",
      "- [ ] add the collision test (Check: `pwsh -File Tools/run_test.ps1 -Suite CardTest`)" in out,
      tail(out))
check("...while a checked box is not work the reviewer owes",
      "- [x] write the parser" not in out, tail(out))
check("...and a box inside a fenced block is an example, not a task",
      "example inside a fence" not in out, tail(out))

# ------------------------------------------------------------------------- the gates
gated = repo("gated", {**BASE, "reports/last_gate_summary.txt": ""})
write(gated, "Core/Card.gd", BASE["Core/Card.gd"].replace("\tpass", "\tvar x := 1"))
write(
    gated,
    "reports/last_gate_summary.txt",
    "# fixture\nPASS\tImport project\t\nFAIL\tAnti-slop lint\tScenes/HUD/Thing.gd:12: banned\n",
)
code, out = run_bundle(gated)
check("the failing gate is carried with its first line",
      "FAIL Anti-slop lint - Scenes/HUD/Thing.gd:12: banned" in out, tail(out))
check("...and a passing gate is left out of the section",
      "FAIL Import project" not in out and "Import project" not in out, tail(out))

write(gated, "reports/last_gate_summary.txt", "# fixture\nPASS\tImport project\t\n")
code, out = run_bundle(gated)
check("a sweep with no failure says so instead of printing an empty section",
      "all green" in out, tail(out))

# --------------------------------------------------------------------------- the caps
wide = repo(
    "wide",
    {**BASE, **{f"Core/File{index:02}.gd": "class_name X\nextends RefCounted\n" for index in range(8)}},
)
for index in range(8):
    write(wide, f"Core/File{index:02}.gd", "class_name X\nextends RefCounted\n\n\nvar touched := 1\n")
code, out = run_bundle(wide, "--limit", "2")
check("a wide change reports how many files the cap hid",
      "... 6 more file(s); --limit raises this cap" in out, tail(out))
check("...and prints only the cap it was given", "Core/File00.gd" in out and "Core/File07.gd" not in out,
      tail(out))

# The single-session review runs against what the session set out to do: the recorded goal leads the
# bundle, and a checkout that never recorded one says so with the command that records it - "no
# intent" read as a blank section is how scope creep passes a review.
goal = repo("goal", {**BASE, "reports/session_intent.txt": "ship the suffix rename - done when preflight is green\n"})
write(goal, "Core/Card.gd", BASE["Core/Card.gd"].replace("\tpass", "\tvar x := 1"))
code, out = run_bundle(goal)
check("a recorded session goal leads the bundle so the diff can be judged against it",
      "## Session intent (reports/session_intent.txt)\n"
      "ship the suffix rename - done when preflight is green" in out, tail(out))
code, out = run_bundle(clean)
check("...and a checkout with no goal says so and names the command that records one",
      "none recorded - the review has no goal to judge scope against" in out
      and "session_context.ps1 -Intent" in out, tail(out))

# ------------------------------------------------------------------- outside a repository
outside = WORK / "outside"
outside.mkdir(parents=True, exist_ok=True)
code, out = run_bundle(outside)
check("a root that is not a repository is refused rather than answered about its parent",
      code == 2 and "git does not answer for this root" in out, tail(out))

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
