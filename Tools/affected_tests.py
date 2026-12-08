#!/usr/bin/env python3
"""Pick the gdUnit4 suites a diff can break, so an edit runs those instead of all 84.

    python Tools/affected_tests.py                    # working tree against HEAD + untracked
    python Tools/affected_tests.py --staged            # what a commit would carry
    python Tools/affected_tests.py --paths Core/Card.gd Scenes/HUD/SettingsPopup.tscn
    python Tools/affected_tests.py --json              # {"run_all": bool, "suites": [...]}

Why this exists: the correct inner loop after one edit is the *suites that can see the
edit*, and naming them by hand is the step an agent skips - so it runs `-All` (84 suites,
hundreds of PASSED lines spent for one answer) or nothing at all. This answers the
question from the diff instead, and `Tools/run_test.ps1 -Changed` is the thin wrapper.

How a suite is found, in the order it is tried:

  * a changed file already under `GDTest/` is its own suite;
  * `<Stem>Test` next to it - the convention most of the tree follows;
  * the suite's text names the script: its `res://` path, its `class_name`, or its bare
    file stem as a whole word, so `DebugMenuPopup.gd` reaches `DebugMenuTest.gd` (the
    suite that drives it) even though the names differ;
  * for a `.tscn`, the scripts it references count as changed too, plus a suite naming
    the scene path itself.

Text matching finds a *name*, and a name is not a reach: a suite can drive
`Scenes/HUD/InventoryInspector.gd` through the bench it sits in without ever spelling it
out, and `Managers/EventBus.gd` is an autoload every scene can touch. Those cases are
indistinguishable from dead code by grep, so the tool answers `ALL` rather than let a
scoped run certify a claim it never exercised - a runtime script no suite names, or an
`[autoload]` singleton, escalates and says so on stderr.

Two changes are deliberately *not* scoped to one suite - `project.godot` and anything
under `Data/json/` - because every suite builds its state through them. They print `ALL`
too, and the caller falls back to the full sweep.

A `.md`, a Python tool or an asset maps to nothing: there is no suite to run, and saying
so is the answer (`Tools/quick_check.ps1` is that loop).

Exit codes: 0 a suite list was produced (possibly empty), 2 git could not list the diff.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import subprocess
import sys

RUN_ALL = "ALL"

TEST_DIR = "GDTest"

# A change here reaches every suite: each one builds its state through these files, so a
# partial run would prove nothing about the run it claims to have exercised.
RUN_ALL_PREFIXES = ("Data/json/",)
RUN_ALL_FILES = ("project.godot",)

# The game's own code: a script here that no suite names is still reachable through the
# node tree, so grep silence is not evidence that nothing runs it. `Tools/` is editor
# tooling the game never loads, so a stray script there may honestly map to nothing.
RUNTIME_PREFIXES = ("Core/", "Managers/", "Scenes/", "Shaders/", "Skills/")

CLASS_NAME = re.compile(r"^class_name[ \t]+([A-Za-z_]\w*)", re.MULTILINE)
SCENE_SCRIPT = re.compile(r'path="res://([^"]+\.gd)"')


def git_output(root: pathlib.Path, *arguments: str) -> list[str] | None:
    """One git listing, or None when git refused (no repository, no HEAD)."""
    result = subprocess.run(
        ["git", "-C", str(root), *arguments],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        return None
    return [line.strip() for line in result.stdout.splitlines() if line.strip()]


def changed_paths(root: pathlib.Path, staged: bool = False) -> list[str] | None:
    """The paths a diff touches, repo-relative and forward-slashed by git already."""
    if staged:
        return git_output(root, "diff", "--cached", "--name-only", "--diff-filter=ACMRD")
    listed = git_output(root, "diff", "--name-only", "--diff-filter=ACMRD", "HEAD")
    if listed is None:
        return None
    # An untracked new script is exactly the edit an inner loop must not miss.
    untracked = git_output(root, "ls-files", "--others", "--exclude-standard") or []
    return sorted(set(listed) | set(untracked))


def load_suites(root: pathlib.Path) -> dict[str, str]:
    """Every suite by name, with its text: the match is a question about what it reads."""
    test_dir = root / TEST_DIR
    if not test_dir.is_dir():
        return {}
    suites: dict[str, str] = {}
    for path in sorted(test_dir.glob("*.gd")):
        suites[path.stem] = path.read_text(encoding="utf-8", errors="replace")
    return suites


def script_names(root: pathlib.Path, relative: str) -> set[str]:
    """The tokens a suite could use to reach this script."""
    path = root / relative
    names = {pathlib.PurePosixPath(relative).stem, "res://" + relative}
    if path.is_file():
        match = CLASS_NAME.search(path.read_text(encoding="utf-8", errors="replace"))
        if match:
            names.add(match.group(1))
    return names


def matching_suites(names: set[str], suites: dict[str, str]) -> set[str]:
    """Suites whose text names one of these tokens as a whole word."""
    patterns = [re.compile(r"\b" + re.escape(name) + r"\b") for name in sorted(names)]
    found: set[str] = set()
    for suite, text in suites.items():
        if any(pattern.search(text) for pattern in patterns):
            found.add(suite)
    return found


def scene_scripts(root: pathlib.Path, relative: str) -> set[str]:
    """The `.gd` resources a scene references, which are what a scene edit really changes."""
    path = root / relative
    if not path.is_file():
        return set()
    return set(SCENE_SCRIPT.findall(path.read_text(encoding="utf-8", errors="replace")))


def suites_for(root: pathlib.Path, relative: str, suites: dict[str, str]) -> set[str]:
    """The suites one changed path reaches, by convention, by name, or through a scene."""
    path = pathlib.PurePosixPath(relative)
    if path.suffix == ".gd":
        if relative.startswith(TEST_DIR + "/"):
            return {path.stem}
        found = matching_suites(script_names(root, relative), suites)
        # The convention is a promise about names, so it holds even when the suite never
        # spells the script out (`Core/TurnQueue.gd` -> `GDTest/TurnQueueTest.gd`).
        convention = path.stem + "Test"
        if convention in suites:
            found.add(convention)
        return found
    if path.suffix == ".tscn":
        found = set()
        for script in scene_scripts(root, relative):
            found |= matching_suites(script_names(root, script), suites)
        return found | {suite for suite, text in suites.items() if "res://" + relative in text}
    return set()


def autoload_names(root: pathlib.Path) -> set[str]:
    """The `[autoload]` singletons, whose script every scene can reach by name."""
    project = root / "project.godot"
    if not project.is_file():
        return set()
    names: set[str] = set()
    in_section = False
    for line in project.read_text(encoding="utf-8", errors="replace").splitlines():
        stripped = line.strip()
        if stripped.startswith("["):
            in_section = stripped == "[autoload]"
            continue
        if in_section and "=" in stripped:
            names.add(stripped.split("=", 1)[0].strip().strip('"'))
    return names


def unscoped_reason(relative: str, found: set[str], singletons: set[str]) -> str:
    """Why this path's answer is really "every suite", or "" when a scoped run is honest."""
    path = pathlib.PurePosixPath(relative)
    if path.suffix != ".gd" or relative.startswith(TEST_DIR + "/"):
        return ""
    if path.stem in singletons:
        return "an autoload every scene reaches"
    if not found and relative.startswith(RUNTIME_PREFIXES):
        return "runtime code no suite names, so a scoped run would not have looked at it"
    return ""


def resolve(
    root: pathlib.Path, changed: list[str], suites: dict[str, str]
) -> tuple[set[str], bool]:
    """The suites the diff reaches, and whether the answer is really "all of them"."""
    singletons = autoload_names(root)
    wanted: set[str] = set()
    for raw in changed:
        relative = raw.strip().strip('"').replace("\\", "/")
        if not relative:
            continue
        if relative in RUN_ALL_FILES or relative.startswith(RUN_ALL_PREFIXES):
            return set(suites), True

        found = suites_for(root, relative, suites) & set(suites)
        reason = unscoped_reason(relative, found, singletons)
        if reason:
            # Naming the file matters: an ALL that looks like a data change's ALL would
            # teach a caller to distrust the tool the one time it is being careful.
            print(f"affected_tests: {relative} is {reason}; every suite.", file=sys.stderr)
            return set(suites), True
        wanted |= found
    return wanted, False


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="Print the gdUnit4 suites a diff can break, one name per line.",
    )
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument("--paths", nargs="*", default=None, help="judge these paths, not a diff")
    parser.add_argument("--staged", action="store_true", help="judge the index, not the work tree")
    parser.add_argument("--json", action="store_true", help="machine-readable answer")
    arguments = parser.parse_args(argv)

    root = (
        pathlib.Path(arguments.root).resolve()
        if arguments.root
        else pathlib.Path(__file__).resolve().parent.parent
    )
    suites = load_suites(root)

    if arguments.paths is not None:
        changed = list(arguments.paths)
    else:
        listed = changed_paths(root, staged=arguments.staged)
        if listed is None:
            print("affected_tests: git could not list the diff from this tree.", file=sys.stderr)
            return 2
        changed = listed

    wanted, run_all = resolve(root, changed, suites)
    if run_all:
        print(json.dumps({"run_all": True, "suites": []}) if arguments.json else RUN_ALL)
        return 0

    ordered = sorted(wanted)
    if arguments.json:
        print(json.dumps({"run_all": False, "suites": ordered}))
    else:
        for suite in ordered:
            print(suite)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
