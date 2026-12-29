#!/usr/bin/env python3
"""Regression suite for Tools/mutate_diff.py - the diff-scoped mutation check itself.

    python Tools/mutate_diff_test.py

Every case pins both directions: a mutant the suite misses is reported, a mutant the suite
kills is silent, and the gates that cannot judge (a red baseline, a missing suite, a timeout)
say so instead of returning a green zero.
"""

from __future__ import annotations

import importlib.util
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("mutate_diff.py")
WORK = Path(tempfile.mkdtemp(prefix="mutate-diff-test-"))

spec = importlib.util.spec_from_file_location("mutate_diff", MODULE)
mutate_diff = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mutate_diff)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


LOAD_PROBE = """\
import importlib.util, pathlib, sys
s = importlib.util.spec_from_file_location("mutate_diff", pathlib.Path(sys.argv[1]))
m = importlib.util.module_from_spec(s)
s.loader.exec_module(m)
diff = (
    "diff --git a/Core/A.gd b/Core/A.gd\\n"
    "--- a/Core/A.gd\\n+++ b/Core/A.gd\\n"
    "@@ -0,0 +1,1 @@\\n+\\tif a == b:\\n"
)
loaded = m._tool_module("clone_check").added_lines(diff)
assert loaded == {"Core/A.gd": [(1, "\\tif a == b:")]}, loaded
"""
probe = subprocess.run(
    [sys.executable, "-c", LOAD_PROBE, str(MODULE)],
    capture_output=True, text=True, cwd=str(WORK), check=False,
)
check(
    "the module and its clone_check sibling load by path with no Tools/ on sys.path",
    probe.returncode == 0,
    probe.stderr,
)


def repo(name: str, files: dict[str, str]) -> Path:
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def git(root: Path, *arguments: str) -> bool:
    completed = subprocess.run(
        ["git", "-C", str(root), *arguments], capture_output=True, text=True, check=False
    )
    return completed.returncode == 0


def git_fixture(root: Path) -> bool:
    identity = ("-c", "user.email=mutate@example.invalid", "-c", "user.name=mutate")
    return (
        git(root, "-c", "init.defaultBranch=main", "init", "--quiet")
        and git(root, *identity, "add", "--all")
        and git(root, *identity, "commit", "--quiet", "-m", "fixture")
    )


def added_diff(path: str, first_line: int, lines: list[str]) -> str:
    body = "".join(f"+{line}\n" for line in lines)
    return (
        f"diff --git a/{path} b/{path}\n--- a/{path}\n+++ b/{path}\n"
        f"@@ -{first_line - 1},0 +{first_line},{len(lines)} @@\n{body}"
    )


# the line flips themselves
flip_checks = (
    ("a boundary flip turns `>=` into `>`", "\tif count >= 3:", ("\tif count > 3:", ">= -> >")),
    ("an equality flip turns `==` into `!=`", '\tif state == "idle":', ('\tif state != "idle":', "== -> !=")),
    ("a boolean literal flips", "\tvar flag: bool = true", ("\tvar flag: bool = false", "true -> false")),
    ("a conjunction flips", "\tif a and b:", ("\tif a or b:", "and -> or")),
    ("an addition flips to subtraction", "\tvar total: int = count + 1", ("\tvar total: int = count - 1", "+ -> -")),
    ("a subtraction flips to addition", "\tvar total: int = count - 1", ("\tvar total: int = count + 1", "- -> +")),
    ("an apostrophe in a comment does not hide an arithmetic flip",
     "\tvar total: int = count + 1 # don't overflow",
     ("\tvar total: int = count - 1 # don't overflow", "+ -> -")),
)
for label, source_line, expected in flip_checks:
    check(label, mutate_diff._line_mutant(source_line) == expected, str(mutate_diff._line_mutant(source_line)))

quiet_checks = (
    ("a literal inside quotes is data, not a mutant", '\tvar note: String = "a or b"'),
    ("string concatenation is not an arithmetic mutant", '\tvar key: String = "card_" + card_id'),
    ("array concatenation is not an arithmetic mutant", "\tvar rows: Array = left + right"),
    ("unproven variable operands are not an arithmetic mutant", "\t_label = _prefix + _suffix"),
    ("string conversion is not an arithmetic mutant", "\t_title = prefix + str(index + 1)"),
    ("StringName is not an arithmetic mutant", "\t_name = prefix + StringName(index)"),
    ("a comment is not a mutant", "\t# if count >= 3:"),
    ("a function signature is not a mutant", "func apply(count: int = 3) -> void:"),
    ("an arrow return type is not a comparison", "\tvar cb: Callable = func() -> void: pass"),
    ("a plain statement is not a mutant", "\treturn count"),
    ("a compound assignment is not an arithmetic mutant", "\tcount += 1"),
    ("a negative literal is not an arithmetic mutant", "\tvar offset: int = -1"),
)
for label, source_line in quiet_checks:
    check(label, mutate_diff._line_mutant(source_line) is None, str(mutate_diff._line_mutant(source_line)))

BASE = """extends RefCounted


func clamp(count: int) -> int:
\tif count > 10:
\t\treturn 10
\treturn count
"""

CHANGED = """extends RefCounted


func clamp(count: int) -> int:
\tif count == 0:
\t\treturn 0
\tif count > 10:
\t\treturn 10
\treturn count
"""

root = repo("work", {"Core/Thing.gd": BASE, "GDTest/ThingTest.gd": "extends GdUnitTestSuite\n"})
if git_fixture(root):
    (root / "Core" / "Thing.gd").write_text(CHANGED, encoding="utf-8")
    seen: list[list[str]] = []

    def passing(_root: Path, suites: list[str], _timeout: int) -> bool:
        seen.append(list(suites))
        return True

    messages, counts = mutate_diff.run(root, None, 4, 8, 5, passing)
    check(
        "an unasserted boundary flip is reported as a survivor",
        counts["survived"] == 1
        and any("Core/Thing.gd:5" in m and "ERROR: mutant survived" in m for m in messages),
        str(messages),
    )
    check(
        "...naming the flipped line and the suites that still passed",
        any("ThingTest" in m and "if count != 0:" in m for m in messages),
        str(messages),
    )
    check(
        "...and the source file is restored byte for byte",
        (root / "Core" / "Thing.gd").read_text(encoding="utf-8") == CHANGED,
        (root / "Core" / "Thing.gd").read_text(encoding="utf-8"),
    )
    check("the baseline runs before any mutant", bool(seen) and seen[0] == ["ThingTest"], str(seen))

    calls = {"count": 0}

    def killing(_root: Path, _suites: list[str], _timeout: int) -> bool:
        calls["count"] += 1
        return calls["count"] == 1

    messages, counts = mutate_diff.run(root, None, 4, 8, 5, killing)
    check(
        "a mutant the suite kills is counted and stays silent",
        counts["killed"] == 1 and counts["survived"] == 0 and messages == [],
        str(messages),
    )

    messages, counts = mutate_diff.run(root, None, 4, 8, 5, lambda *_: False)
    check(
        "a red baseline is named instead of read as a survivor",
        any("baseline" in m for m in messages) and counts["survived"] == 0,
        str(messages),
    )

    messages, counts = mutate_diff.run(root, None, 4, 8, 5, lambda *_: None)
    check(
        "a run with no verdict is named, not silently green",
        any("no verdict" in m for m in messages) and counts["survived"] == 0,
        str(messages),
    )

    messages, counts = mutate_diff.run(root, None, 4, 0, 5, lambda *_: None)
    check(
        "a file over --max-suites is skipped and named",
        counts["skipped"] == 1 and any("--max-suites" in m for m in messages),
        str(messages),
    )
    capped = repo("capped", {
        "Core/Thing.gd": BASE,
        "GDTest/ThingTest.gd": "extends GdUnitTestSuite\n",
        "GDTest/ExtraTest.gd": "extends GdUnitTestSuite\n# Core/Thing.gd\n",
    })
    if git_fixture(capped):
        (capped / "Core" / "Thing.gd").write_text(CHANGED, encoding="utf-8")
        capped_seen: list[list[str]] = []

        def capped_runner(_root: Path, suites: list[str], _timeout: int) -> bool:
            capped_seen.append(list(suites))
            return True

        messages, counts = mutate_diff.run(capped, None, 4, 1, 5, capped_runner)
        check(
            "a file over --max-suites still mutates with its mirrored suite first",
            counts["mutants"] == 1
            and counts["skipped"] == 0
            and any("first 1" in m for m in messages)
            and capped_seen[0] == ["ExtraTest", "ThingTest"]
            and ["ThingTest"] in capped_seen
            and ["ExtraTest"] in capped_seen,
            str((messages, capped_seen)),
        )

        spare_calls = {"count": 0}

        def spare_killer(_root: Path, _suites: list[str], _timeout: int) -> bool:
            spare_calls["count"] += 1
            return spare_calls["count"] < 3

        messages, counts = mutate_diff.run(capped, None, 4, 1, 5, spare_killer)
        check(
            "a suite dropped by --max-suites still kills a capped survivor",
            counts["killed"] == 1 and counts["survived"] == 0,
            str(messages),
        )
        _, trailing_notes, _, _ = mutate_diff._plan(
            root, added_diff("Core/Thing.gd", 5, ["\tif count == 0:", "\t# note"]), 1, 8
        )
        check(
            "a comment past the mutant limit is not reported as a skipped mutant",
            not any("past --limit" in note for note in trailing_notes),
            str(trailing_notes),
        )
        _, capped_notes, _, _ = mutate_diff._plan(
            root, added_diff("Core/Thing.gd", 5, ["\tif count == 0:", "\tif count != 1:"]), 1, 8
        )
        check(
            "a second mutable line past --limit is named",
            any("past --limit" in note for note in capped_notes),
            str(capped_notes),
        )

    messages, counts = mutate_diff.run(root, None, 4, 8, 5, lambda *_: None, report_only=True)
    check(
        "--report names the mutant without running anything",
        any("would flip" in m and "Core/Thing.gd:5" in m for m in messages),
        str(messages),
    )
else:
    check("git is available to build the fixture", False, "git fixture failed")

lonely = repo("lonely", {"Core/Thing.gd": BASE, "GDTest/ThingTest.gd": "extends GdUnitTestSuite\n"})
if git_fixture(lonely):
    (lonely / "Core" / "Loose.gd").write_text(
        "extends RefCounted\n\n\nfunc odd(count: int) -> bool:\n\treturn count == 1\n",
        encoding="utf-8",
    )
    git(lonely, "add", "Core/Loose.gd")
    messages, counts = mutate_diff.run(lonely, None, 4, 8, 5, lambda *_: None)
    check(
        "a script no suite names is skipped and named",
        any("Loose.gd" in m and "no suite names this script" in m for m in messages),
        str(messages),
    )
    check(
        "--fail-on-unmutated turns an unmutated trunk change into a red gate",
        mutate_diff.main(["--root", str(lonely), "--fail-on-unmutated"]) == 1,
    )
    original_tool = mutate_diff._tool_module
    mutate_diff._tool_module = lambda name: None if name == "affected_tests" else original_tool(name)
    try:
        messages, counts = mutate_diff.run(lonely, None, 4, 8, 5, lambda *_: None, report_only=True)
    finally:
        mutate_diff._tool_module = original_tool
    check(
        "an unavailable affected_tests module still counts as unmutated",
        counts.get("unmutated") == 1 and any("affected_tests.py is missing" in m for m in messages),
        str(counts),
    )
    mutate_diff._tool_module = lambda name: None if name == "clone_check" else original_tool(name)
    try:
        messages, counts = mutate_diff.run(lonely, None, 4, 8, 5, lambda *_: None, report_only=True)
    finally:
        mutate_diff._tool_module = original_tool
    check(
        "a missing clone_check is named, never a silent zero-mutant pass",
        counts.get("unmutated") == 1 and any("clone_check.py is missing" in m for m in messages),
        str(messages),
    )
    commented = repo("comment-only", {"README.md": "fixture\n"})
    if git_fixture(commented):
        (commented / "Core").mkdir()
        (commented / "Core" / "Comment.gd").write_text(
            "extends RefCounted\n\n## A documented file with no mutable line.\n", encoding="utf-8"
        )
        git(commented, "add", "Core/Comment.gd")
        messages, counts = mutate_diff.run(
            commented, None, 4, 8, 5, lambda *_: None, report_only=True
        )
        check(
            "a comment-only trunk file with no suite is not counted as unmutated",
            counts["unmutated"] == 0 and not any("Comment.gd" in m for m in messages),
            str((messages, counts)),
        )
else:
    check("git is available to build the lonely fixture", False, "git fixture failed")

drifted = repo("drift", {"Core/Thing.gd": BASE, "GDTest/ThingTest.gd": "extends GdUnitTestSuite\n"})
if git_fixture(drifted):
    identity = ("-c", "user.email=mutate@example.invalid", "-c", "user.name=mutate")
    git(drifted, "checkout", "--quiet", "-b", "feature")
    (drifted / "Core" / "Thing.gd").write_text(CHANGED, encoding="utf-8")
    committed = git(drifted, *identity, "add", "--all") and git(
        drifted, *identity, "commit", "--quiet", "-m", "change"
    )
    shifted = CHANGED.replace("\tif count == 0:", "\tif count == 1:")
    (drifted / "Core" / "Thing.gd").write_text(shifted, encoding="utf-8")
    ran = {"count": 0}

    def recording(_root: Path, _suites: list[str], _timeout: int) -> bool:
        ran["count"] += 1
        return True

    messages, counts = mutate_diff.run(drifted, "main", 4, 8, 5, recording)
    check(
        "a line the working tree moved since HEAD is named, never mutated in place",
        committed
        and counts["inconclusive"] == 1
        and counts["survived"] == 0
        and any("moved since HEAD" in m for m in messages)
        and ran["count"] == 1,
        str(messages),
    )
    check(
        "...and the working file is left exactly as it was",
        (drifted / "Core" / "Thing.gd").read_text(encoding="utf-8") == shifted,
        (drifted / "Core" / "Thing.gd").read_text(encoding="utf-8"),
    )
else:
    check("git is available to build the drift fixture", False, "git fixture failed")

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
