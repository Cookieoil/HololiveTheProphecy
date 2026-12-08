#!/usr/bin/env python3
"""Regression suite for Tools/affected_tests.py - which suites a diff can break.

    python Tools/affected_tests_test.py

Why this exists: the tool decides what the inner loop does *not* run, so a mapping that is
too eager wastes the sweep it was meant to save and one that is too shy quietly skips the
suite that would have caught the regression - the second is a green tick over an untested
edit. Every case below is one of those two failures: a name that must match (`DebugMenuPopup`
reaching the differently-named `DebugMenuTest`), a name that must not (`Card` never reaching
`CardUITest`), the two changes that are not scoped at all (`project.godot`, `Data/json/`),
and the diff that maps to nothing because there is nothing to run.

Each case runs the script the way a caller does - a subprocess reading stdout - against a
scratch tree this suite writes itself, rather than importing the module, which would pin a
copy instead of the tool.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("affected_tests.py")

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


# The scratch tree: two suites whose names follow the convention, one whose text names a
# differently-named script, one that only knows a scene, and one that reaches a script it
# never names because the script is gone.
FILES = {
    "GDTest/CardTest.gd": "class_name CardTest\nfunc t() -> void:\n\tvar card: Card = Card.new(4)\n",
    "GDTest/CardUITest.gd": "class_name CardUITest\nfunc t() -> void:\n\tvar ui: CardUI = null\n",
    "GDTest/DebugMenuTest.gd": "class_name DebugMenuTest\nfunc t() -> void:\n\tvar p: DebugMenuPopup = null\n",
    "GDTest/SceneKeeperTest.gd": "class_name SceneKeeperTest\nfunc t() -> void:\n\tvar s := 'res://Scenes/Keeper.tscn'\n",
    "GDTest/TurnQueueTest.gd": "class_name TurnQueueTest\nfunc t() -> void:\n\tpass\n",
    "GDTest/GoneTest.gd": "class_name GoneTest\nfunc t() -> void:\n\tvar s := 'res://Core/Missing.gd'\n",
    "GDTest/BusTest.gd": "class_name BusTest\nfunc t() -> void:\n\tvar b: EventBus = null\n",
    "Core/Card.gd": "class_name Card\nextends RefCounted\n",
    "Core/TurnQueue.gd": "class_name TurnQueue\nextends RefCounted\n",
    "Core/Missing.gd": "class_name Missing\nextends RefCounted\n",
    "Managers/EventBus.gd": "extends Node\nsignal changed\n",
    "Scenes/HUD/DebugMenuPopup.gd": "class_name DebugMenuPopup\nextends Control\n",
    "Scenes/HUD/InventoryChrome.gd": "class_name InventoryChrome\nextends Control\n",
    "Tools/orphan_tool.gd": "extends EditorScript\n",
    "Scenes/Keeper.tscn": (
        "[gd_scene load_steps=2 format=3]\n\n"
        '[ext_resource type="Script" path="res://Scenes/HUD/DebugMenuPopup.gd" id="1_abc"]\n'
    ),
    "Data/json/cards.json": '{"cards": []}\n',
    "project.godot": 'config_version=5\n\n[autoload]\n\nEventBus="*uid://ddut3jex7xgkl"\n',
    "README.md": "# readme\n",
}

WORK = Path(tempfile.mkdtemp(prefix="affected-tests-test-"))
ROOT = WORK / "repo"
for relative, text in FILES.items():
    target = ROOT / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(text, encoding="utf-8")


def execute(*arguments: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(SCRIPT), "--root", str(ROOT), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )


def run(*arguments: str) -> tuple[int, list[str], str]:
    completed = execute(*arguments)
    lines = [line.strip() for line in completed.stdout.splitlines() if line.strip()]
    return completed.returncode, lines, (completed.stdout + completed.stderr).strip()


# --------------------------------------------------- a convention suite, and only that one
code, lines, out = run("--paths", "Core/Card.gd")
check("a script with a `<Stem>Test` suite maps to it", lines == ["CardTest"], out)
check("...and a suite naming only a longer type is not swept in", "CardUITest" not in lines, out)
check("...with a clean exit, because a list is the answer", code == 0, str(code))

# ------------------------------------------------ a differently-named suite, by class_name
code, lines, out = run("--paths", "Scenes/HUD/DebugMenuPopup.gd")
check("a suite that names the class is found when the file name differs",
      lines == ["DebugMenuTest"], out)

# ------------------------------------------------------------ a change to a suite itself
code, lines, out = run("--paths", "GDTest/DebugMenuTest.gd")
check("a changed suite is its own target", lines == ["DebugMenuTest"], out)

# ------------------------------------------------------- the convention, spelled nowhere
code, lines, out = run("--paths", "Core/TurnQueue.gd")
check("the convention holds even when the suite never mentions the script",
      lines == ["TurnQueueTest"], out)

# ------------------------------------------------------------ a scene reaches its scripts
code, lines, out = run("--paths", "Scenes/Keeper.tscn")
check("a scene maps to the suite that names it", "SceneKeeperTest" in lines, out)
check("...and to the suite of the script it references", "DebugMenuTest" in lines, out)

# ----------------------------------------------------------- a diff with nothing to run
code, lines, out = run("--paths", "README.md")
check("a markdown change maps to no suite", lines == [], out)
check("...and still exits 0, because 'nothing to run' is an answer", code == 0, str(code))
code, lines, out = run("--paths")
check("an empty path list is empty, not the whole sweep", lines == [] and code == 0, out)

# ------------------------------------------------------- the two unscoped kinds of change
code, lines, out = run("--paths", "Data/json/cards.json")
check("a data change asks for every suite", lines == ["ALL"], out)
code, lines, out = run("--paths", "project.godot")
check("a project setting change asks for every suite", lines == ["ALL"], out)

# ------------------------------------------- a runtime script no suite names: not scoped
# grep silence is not evidence nothing runs it - the bench a script sits in drives it - so
# the honest answer is the sweep, and the reason has to travel on stderr where a caller
# reading a suite list cannot mistake it for one.
completed = execute("--paths", "Scenes/HUD/InventoryChrome.gd")
check("a runtime script no suite names asks for every suite",
      completed.stdout.split() == ["ALL"], completed.stdout + completed.stderr)
check("...and says which file escalated, on a channel a suite list does not read",
      "InventoryChrome.gd" in completed.stderr and "ALL" not in completed.stderr,
      completed.stderr)
code, lines, out = run("--json", "--paths", "Scenes/HUD/InventoryChrome.gd")
check("...in the machine-readable shape too",
      json.loads(lines[0]) == {"run_all": True, "suites": []}, out)

# An autoload is a singleton by name, so one suite naming it does not make the change
# scoped: the other 83 suites can still touch it without ever writing the name.
completed = execute("--paths", "Managers/EventBus.gd")
check("a suite naming the script does not scope an autoload singleton",
      completed.stdout.split() == ["ALL"], completed.stdout + completed.stderr)
check("...and the reason names the autoload rule", "autoload" in completed.stderr,
      completed.stderr)

# Editor tooling is not reachable from a scene, so a tool no suite names honestly maps to
# nothing - escalating here would spend 84 suites to answer a question quick_check owns.
code, lines, out = run("--paths", "Tools/orphan_tool.gd")
check("an unnamed editor tool maps to nothing rather than the whole sweep",
      lines == [] and code == 0, out)

# ----------------------------------------------------------- a deleted script still maps
code, lines, out = run("--paths", "Core/Missing.gd")
check("a deleted script still maps through the suites that name its path",
      lines == ["GoneTest"], out)

# ---------------------------------------------------------------------- duplicates collapse
code, lines, out = run("--paths", "Core/Card.gd", "GDTest/CardTest.gd", "Core/Card.gd")
check("a path named twice is one suite, sorted", lines == ["CardTest"], out)

# ------------------------------------------------------------------------ machine-readable
code, lines, out = run("--json", "--paths", "Core/Card.gd")
parsed = json.loads(out) if out.startswith("{") else {}
check("--json carries the same answer in a shape a caller can read",
      parsed == {"run_all": False, "suites": ["CardTest"]}, out)
code, lines, out = run("--json", "--paths", "project.godot")
parsed = json.loads(out) if out.startswith("{") else {}
check("...including the run-all answer", parsed == {"run_all": True, "suites": []}, out)

# ------------------------------------------------------ outside a repository, with no diff
outside = WORK / "not-a-repo"
outside.mkdir(parents=True, exist_ok=True)
# Left to itself git walks up out of the scratch directory and can find a repository
# above it - a dotfiles repo in the user's home, say - which would turn "no diff" into a
# report about somebody else's tree.
environment = dict(os.environ)
environment["GIT_CEILING_DIRECTORIES"] = str(WORK)
completed = subprocess.run(
    [sys.executable, str(SCRIPT), "--root", str(outside)],
    capture_output=True,
    text=True,
    encoding="utf-8",
    errors="replace",
    check=False,
    env=environment,
)
check("with no diff to read it says so instead of claiming an empty list",
      completed.returncode == 2, (completed.stdout + completed.stderr).strip())

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
