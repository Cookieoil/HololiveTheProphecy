#!/usr/bin/env python3
"""Regression suite for Tools/line_godot_slop.py - the anti-slop gate itself.

    python Tools/line_godot_slop_test.py

Why this exists: the lint is what stops the next change from quietly growing a class,
flattening a function or slipping an imperative timer back in. A gate nobody tests is a
gate that silently stops gating, so its rules are pinned here - first as units, then end
to end against a scratch tree the suite writes itself.

The interesting cases are the ones a naive implementation gets wrong:

  * a banned pattern that only appears as *data* (a reviewer's own rule list, a fixture
    that feeds the parser a diff) is not a call, and must not fail the gate;
  * a `##` doc block belongs to the declaration *below* it, not to the function above,
    or every documented function measures longer than it is;
  * an entry sitting exactly on its ceiling passes - the ratchet tightens when the code
    shrinks, it does not forbid the current size.

Run it after touching the lint, the baseline format or the exclusion rules.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("line_godot_slop.py")
REPO_ROOT = MODULE.resolve().parent.parent
WORK = Path(tempfile.mkdtemp(prefix="slop-test-"))

spec = importlib.util.spec_from_file_location("slop", MODULE)
slop = importlib.util.module_from_spec(spec)
spec.loader.exec_module(slop)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def write(rel: str, text: str) -> Path:
    """Writes one scratch script, so the gate can be judged end to end."""
    path = WORK / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")
    return path


def write_baseline(data: dict) -> None:
    """Replaces the scratch ratchet baseline (missing sections are filled in)."""
    payload = dict(data)
    payload.setdefault("tools_lines", {"total": slop._tools_line_count(WORK)})
    payload.setdefault("legacy_clones", {"pairs": slop._legacy_clone_count(WORK)})
    path = WORK / slop.BASELINE_RELATIVE
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload), encoding="utf-8")


def clear() -> None:
    """Empties the scratch tree, so every end-to-end run starts from nothing."""
    if not WORK.is_dir():
        WORK.mkdir(parents=True, exist_ok=True)
        return
    for child in WORK.iterdir():
        if child.is_dir():
            shutil.rmtree(child)
        else:
            child.unlink()


def scene(scripts: dict, baseline: dict | None = None) -> None:
    """Lays out one whole tree: the scripts, plus the ratchet baseline judging them.

    Every end-to-end run goes through here, because `clear()` takes the baseline with
    it - a scenario that forgot to re-write one would fail as a missing-baseline crash
    rather than as the rule under test.
    """
    clear()
    for rel, text in scripts.items():
        write(rel, text)
    write_baseline(baseline if baseline is not None else {})


def run_lint(strict: bool = False, files: list[str] | None = None) -> tuple[int, str]:
    """Runs the real gate over the scratch tree, capturing what it printed.

    `files` is the `--files` scope: the same entry point an editor-driven after-edit check
    uses, so the scoped cases below are pinned against the tool rather than a copy of it.
    """
    buffer = io.StringIO()
    with contextlib.redirect_stdout(buffer):
        code = slop.lint(WORK, strict, files)
    return code, buffer.getvalue()


def expect_exit(function) -> bool:
    """True when calling `function` exits via SystemExit (how the lint reports)."""
    try:
        function()
    except SystemExit:
        return True
    except Exception:  # noqa: BLE001 - an unexpected type is a failed check
        return False
    return False


def non_blank(text: str) -> str:
    return " | ".join(line.strip() for line in text.splitlines() if line.strip())


# ------------------------------------------------- the string-literal exemption
code_line = "    var timer = create_timer(1.0)"
literal_line = '    push_warning("create_timer(1.0)")'
check("a call in code is not inside a literal",
      not slop._inside_string(code_line, code_line.index("create_timer")))
check("a call in a literal is inside one",
      slop._inside_string(literal_line, literal_line.index("create_timer")))
check("single quotes count as a literal", slop._inside_string("    x = 'get_parent()'", 12))
escaped = '    x = "a\\"b get_parent()'
check("an escaped quote keeps the literal open",
      slop._inside_string(escaped, escaped.index("get_parent")))
closed = '    x = "s" + get_parent()'
check("text after a closed literal is code again",
      not slop._inside_string(closed, closed.index("get_parent")))

check("create_timer in code is reported", len(slop._banned_matches(code_line)) == 1)
check("create_timer in a literal is data, not a call", not slop._banned_matches(literal_line))
check("the frame pump is reported",
      len(slop._banned_matches("    await get_tree().process_frame")) == 1)
check("a relative parent walk is reported", len(slop._banned_matches('    get_node("../HUD")')) == 1)
check("one message per pattern per line",
      len(slop._banned_matches("    create_timer(1); create_timer(2)")) == 1)

# ------------------------------------------------------------------- measuring
branchy = [
    "func f() -> void:",
    "\tif a:",
    "\t\tpass",
    "\tfor i in 3:",
    "\t\tpass",
    "\twhile b:",
    "\t\tpass",
    "\tmatch c:",
    "\t\t_:",
    "\t\t\tpass",
    "\tvar x = 1 if y else 2",
    "\t# if z: a comment is not a branch",
]
check("branch score is 1 plus one per if/for/while/match",
      slop._complexity(branchy, 0, len(branchy)) == 5)
check("an empty body still scores 1", slop._complexity([], 0, 0) == 1)

spans = {name: (start, end) for name, start, end in slop._function_bodies([
    "func first() -> void:",
    "\tpass",
    "",
    "",
    "## doc for second",
    "func second(a: int) -> int:",
    "\treturn a",
    "#endregion",
    "static func third() -> void:",
    "\tpass",
])}
check("a doc block belongs to the declaration below it", spans["first"] == (0, 2), str(spans))
check("a function ends at the next top-level declaration", spans["second"] == (5, 7), str(spans))
check("a static function is a top-level function", spans["third"] == (8, 10), str(spans))

walkers = [
    "func f() -> void:",
    "\tvar a = get_parent()",
    "\t# var b = get_parent()",
    '\tpush_warning("get_parent()")',
]
check("get_parent is counted in code only", slop._count_get_parent(walkers) == 1)


# -------------------------------------------------------------- comment hygiene
header_errors: list = []
slop._check_comments("x.gd", ["# CardUI.gd", "extends RefCounted"], header_errors)
check("a file-path header is a banned comment", len(header_errors) == 1, str(header_errors))
below_first: list = []
slop._check_comments("x.gd", ["extends RefCounted", "", "# CardUI.gd"], below_first)
check("a path-looking comment below line 1 is not a header", not below_first, str(below_first))
check("a path header with extra prose is not one",
      not slop._junk_comments("x.gd", 1, "# See Core/Card.gd for the merge rules"))
check("a divider banner is a banned comment",
      len(slop._junk_comments("x.gd", 1, "# === Glow ===")) == 1)
check("a box-drawing banner is a banned comment",
      len(slop._junk_comments("x.gd", 1, "# ── Step 2: reset ──")) == 1)
check("a negative number is not a banner",
      not slop._junk_comments("x.gd", 1, "# -1 = no cap"))
check("an excuse is a banned comment",
      len(slop._junk_comments("x.gd", 1, "# temporary workaround for the race")) == 1)
check("a paste instruction is a banned comment",
      len(slop._junk_comments("x.gd", 1, "# Add this to GameState")) == 1)
check("commented-out code is a banned comment",
      len(slop._junk_comments("x.gd", 1, "# var unused: int = 1")) == 1)
check("a why comment is not a banned comment",
      not slop._junk_comments("x.gd", 1, "# The engine fires it twice, so ignore the echo."))
check("a comment inside a literal is not a comment",
      slop._comment_text('var s: String = "# === banner ==="') == "")
check("a trailing comment is a comment", slop._comment_text("var x = 1 # note") == "# note")
check("a line with no comment has none", slop._comment_text("var x = 1") == "")

DOC_FIXTURE = [
    "## Public contract.",
    "func f() -> void:",
    "\tpass",
    "",
    "## Private doc.",
    "func _g() -> void:",
    "\tpass",
]
doc_errors: list = []
doc_count = slop._check_comments("x.gd", DOC_FIXTURE, doc_errors)
check("a doc on a private declaration fails", len(doc_errors) == 1, str(doc_errors))
check("a `##` line is not counted as a `#` comment", doc_count == 0, str(doc_count))

META_FIXTURE = [
    "class_name X",
    "extends RefCounted",
    "## Header.",
    "##",
    "## @author Nobody",
    "",
]
meta_errors: list = []
slop._check_comments("x.gd", META_FIXTURE, meta_errors)
check("a doc tag git owns fails", len(meta_errors) == 1, str(meta_errors))

REGION_FIXTURE = ["#region Constants", "const A: int = 1", "#endregion"]
region_errors: list = []
check("regions are structure, not comments",
      slop._check_comments("x.gd", REGION_FIXTURE, region_errors) == 0, str(region_errors))
check("a region is never a violation", not region_errors, str(region_errors))


# ------------------------------------------- narration, restatement and block rules
check("a numbered step is narrated junk",
      len(slop._junk_run_findings(["func f() -> void:", "\t# Step 2: reset the board", "\tpass"])) == 1)
check("a plural step range is narrated junk",
      len(slop._junk_run_findings(["# Steps 1-3: intents, resets, draw", "func f() -> void:",
                                   "\tpass"])) == 1)
check("a phase range is narrated junk",
      len(slop._junk_run_findings(["# Phases 1-2: warm-up", "func f() -> void:", "\tpass"])) == 1)
check("a numbered list in a `##` contract is not narration",
      not slop._junk_run_findings(["## 1. the card is in hand", "func f() -> void:", "\tpass"]))
check("a change-log line is narrated junk",
      len(slop._junk_run_findings(["# Added for the new flag", "var x: int = 1"])) == 1)
check("a past-tense domain term is not a change log",
      not slop._junk_run_findings(["# Fixed timestep keeps the sim stable", "var x: int = 1"]))
check("a code-shaped comment is narrated junk",
      len(slop._junk_run_findings(["# reset_allies()", "var x: int = 1"])) == 1)
check("a parenthetical in prose is not a call",
      not slop._junk_run_findings(["# fallback (should never be reached)", "var x: int = 1"]))
check("a label that restates the code below it is junk",
      len(slop._junk_run_findings(["# update health", "update_health(unit)"])) == 1)
check("a why that mentions a name is not a restatement",
      not slop._junk_run_findings(
          ["# Health is clamped after the heal, or a revive overshoots", "update_health(unit)"]))
check("a wrapped comment's last line is not read as a restatement",
      not slop._junk_run_findings(
          ["# the chain in", "# a function", "_drawer_of(chain)"]))

TRAILING_RESTATE = (
    "--- a/x.gd\n+++ b/x.gd\n@@ -1,0 +1,1 @@\n"
    "+var is_dead: bool = current_hp <= 0 # is_dead\n"
)
check("a trailing comment that restates its added line is refused",
      any("trailing comment restates" in m for m in slop._check_added(TRAILING_RESTATE)))
TRAILING_WHY = (
    "--- a/x.gd\n+++ b/x.gd\n@@ -1,0 +1,1 @@\n"
    "+var cap: int = -1 # a negative value disables the cap\n"
)
check("a trailing why is not refused as a restatement",
      not any("trailing comment restates" in m for m in slop._check_added(TRAILING_WHY)))
check("an untracked file's lines are judged as added",
      isinstance(slop._untracked_lines(REPO_ROOT), list))

CONDENSE_DIFF = (
    "--- a/x.gd\n+++ b/x.gd\n@@ -1,8 +1,6 @@\n"
    + "".join(f"-# prose {i}\n" for i in range(8))
    + "".join(f"+# prose {i}\n" for i in range(6))
)
check("a condensing change is not read as prose instead of code",
      not any("commentary lines against" in m for m in slop._check_added(CONDENSE_DIFF)))
GROW_DIFF = (
    "--- a/x.gd\n+++ b/x.gd\n@@ -1,2 +1,9 @@\n"
    + "".join(f"+# prose {i}\n" for i in range(8))
    + " \n"
)
check("a prose-growing change is still refused",
      any("commentary lines against" in m for m in slop._check_added(GROW_DIFF)))

# RT-14: a value assertion relaxed to a weaker matcher
RELAX_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(value).is_not_null()\n"
)
relax_errors = slop._check_added(RELAX_DIFF)
check("relaxing a value assertion to a weaker matcher is refused",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m for m in relax_errors), str(relax_errors))
TIGHTEN_DIFF = RELAX_DIFF.replace(
    "-\tassert_int(value).is_equal(3)\n+\tassert_int(value).is_not_null()\n",
    "-\tassert_int(value).is_not_null()\n+\tassert_int(value).is_equal(3)\n",
)
check("tightening an assertion is not refused",
      not any("weaker" in m for m in slop._check_added(TIGHTEN_DIFF)),
      str(slop._check_added(TIGHTEN_DIFF)))
QUOTED_ASSERT_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,2 +10,2 @@\n"
    " func test_thing() -> void:\n"
    "-\tvar message: String = \"assert_int(value).is_equal(3)\"\n"
    "+\tvar message: String = \"assert_int(value).is_not_null()\"\n"
)
check("a quoted assertion string is data, not a relaxation",
      not any("weaker" in m for m in slop._check_added(QUOTED_ASSERT_DIFF)),
      str(slop._check_added(QUOTED_ASSERT_DIFF)))
NEW_TEST_ABOVE_RELAX_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -1,2 +1,4 @@\n"
    " pass\n"
    "+\tfunc test_added() -> void:\n"
    "+\t\tassert_int(0).is_equal(0)\n"
    "@@ -10,3 +12,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(value).is_not_null()\n"
)
check("a new test added elsewhere in the file does not excuse a relaxed hunk",
      any("weaker" in m for m in slop._check_added(NEW_TEST_ABOVE_RELAX_DIFF)),
      str(slop._check_added(NEW_TEST_ABOVE_RELAX_DIFF)))
WRAPPED_RELAX_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tassert_int(value) \\\n"
    "-\t\t.is_equal(3)\n"
    "+\t\t.is_not_null()\n"
)
check("relaxing a matcher wrapped onto its own line is refused",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m for m in slop._check_added(WRAPPED_RELAX_DIFF)),
      str(slop._check_added(WRAPPED_RELAX_DIFF)))
MASKED_RELAX_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,4 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(value).is_not_null()\n"
    "+\tassert_bool(true).is_true()\n"
)
check("a strong assertion added beside a weakened one does not hide it",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m for m in slop._check_added(MASKED_RELAX_DIFF)),
      str(slop._check_added(MASKED_RELAX_DIFF)))
DIFFERENT_SUBJECT_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(other).is_not_null()\n"
)
check("a weak assertion on another subject is not read as the relaxed one",
      not any("weaker" in m for m in slop._check_added(DIFFERENT_SUBJECT_DIFF)),
      str(slop._check_added(DIFFERENT_SUBJECT_DIFF)))
HELPER_SWITCH_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_that(value).is_not_null()\n"
)
check("swapping the assertion helper while dropping the value matcher is refused",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m
          for m in slop._check_added(HELPER_SWITCH_DIFF)),
      str(slop._check_added(HELPER_SWITCH_DIFF)))
DROPPED_CHAIN_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar cards: Array = [a]\n"
    "-\tassert_array(cards).is_not_empty().contains_exactly([a])\n"
    "+\tassert_array(cards).is_not_empty()\n"
)
check("dropping the value matcher behind a presence check is refused",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m
          for m in slop._check_added(DROPPED_CHAIN_DIFF)),
      str(slop._check_added(DROPPED_CHAIN_DIFF)))
STRENGTHENED_CHAIN_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar name: String = \"x\"\n"
    "-\tassert_str(name).is_equal(\"x\")\n"
    "+\tassert_str(name).is_not_empty().is_equal(\"x\")\n"
)
check("a chain that keeps its value matcher beside a presence check is not refused",
      not any("weaker" in m for m in slop._check_added(STRENGTHENED_CHAIN_DIFF)),
      str(slop._check_added(STRENGTHENED_CHAIN_DIFF)))
SPLIT_ASSERTION_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,4 @@\n"
    " func test_thing() -> void:\n"
    " \tvar card: Card = make()\n"
    "-\tassert_object(card).is_equal(expected)\n"
    "+\tassert_object(card).is_not_null()\n"
    "+\tassert_object(card).is_equal(wanted)\n"
)
check("a subject that keeps a value assertion on the new side is not read as relaxed",
      not any("weaker" in m for m in slop._check_added(SPLIT_ASSERTION_DIFF)),
      str(slop._check_added(SPLIT_ASSERTION_DIFF)))
check("a subject that keeps a value assertion on the new side is not read as relaxed",
      not any("weaker" in m for m in slop._check_added(SPLIT_ASSERTION_DIFF)),
      str(slop._check_added(SPLIT_ASSERTION_DIFF)))
BEFORE_AFTER_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,4 +10,4 @@\n"
    " func test_thing() -> void:\n"
    " \tassert_int(unit.current_hp).is_equal(10)\n"
    " \tunit.take_damage(3)\n"
    "-\tassert_int(unit.current_hp).is_equal(7)\n"
    "+\tassert_int(unit.current_hp).is_not_null()\n"
)
check("an untouched assertion on the same subject does not excuse the replacement",
      any("GDTest/ThingTest.gd:13" in m and "weaker" in m
          for m in slop._check_added(BEFORE_AFTER_DIFF)),
      str(slop._check_added(BEFORE_AFTER_DIFF)))
TRAILING_COMMENT_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(value).is_not_null() # was .is_equal(3)\n"
)
check("a trailing comment naming the old matcher does not hide the relaxation",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m
          for m in slop._check_added(TRAILING_COMMENT_DIFF)),
      str(slop._check_added(TRAILING_COMMENT_DIFF)))
COMMENTED_OUT_ASSERTION_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,4 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\t# assert_int(value).is_equal(3)\n"
    "+\tassert_int(value).is_not_null()\n"
)
check("a commented-out value assertion is not a surviving value assertion",
      any("GDTest/ThingTest.gd:13" in m and "weaker" in m
          for m in slop._check_added(COMMENTED_OUT_ASSERTION_DIFF)),
      str(slop._check_added(COMMENTED_OUT_ASSERTION_DIFF)))
APOSTROPHE_COMMENT_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,4 +10,4 @@\n"
    " func test_thing() -> void:\n"
    " \t# the hero (ally's) HP\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(value).is_not_null()\n"
)
check("an apostrophe in a comment does not swallow the assertion below it",
      any("GDTest/ThingTest.gd:13" in m and "weaker" in m
          for m in slop._check_added(APOSTROPHE_COMMENT_DIFF)),
      str(slop._check_added(APOSTROPHE_COMMENT_DIFF)))
STR_KEYED_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tassert_str(data[\"id\"]).is_equal(\"y\")\n"
    "-\tassert_str(data[\"name\"]).is_equal(\"x\")\n"
    "+\tassert_str(data[\"name\"]).is_not_empty()\n"
)
check("two string-keyed subjects do not collide into one another",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m
          for m in slop._check_added(STR_KEYED_DIFF)),
      str(slop._check_added(STR_KEYED_DIFF)))
STR_KEYED_OTHER_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar data: Dictionary = {}\n"
    "-\tassert_str(data[\"name\"]).is_equal(\"x\")\n"
    "+\tassert_str(data[\"other\"]).is_not_empty()\n"
)
check("a weak assertion on another string-keyed subject is not read as the relaxed one",
      not any("weaker" in m for m in slop._check_added(STR_KEYED_OTHER_DIFF)),
      str(slop._check_added(STR_KEYED_OTHER_DIFF)))
FAILURE_MESSAGE_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(value).override_failure_message(\"missing\").is_not_null()\n"
)
check("a failure-message modifier is not mistaken for a value matcher",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m
          for m in slop._check_added(FAILURE_MESSAGE_DIFF)),
      str(slop._check_added(FAILURE_MESSAGE_DIFF)))
FAILURE_MESSAGE_CALL_DIFF = (
    "--- a/GDTest/ThingTest.gd\n+++ b/GDTest/ThingTest.gd\n@@ -10,3 +10,3 @@\n"
    " func test_thing() -> void:\n"
    " \tvar value: int = 1\n"
    "-\tassert_int(value).is_equal(3)\n"
    "+\tassert_int(value).override_failure_message(\"got %d\" % items.size()).is_not_null()\n"
)
check("a call inside the failure-message argument is not a value matcher",
      any("GDTest/ThingTest.gd:12" in m and "weaker" in m
          for m in slop._check_added(FAILURE_MESSAGE_CALL_DIFF)),
      str(slop._check_added(FAILURE_MESSAGE_CALL_DIFF)))
check("any assert_-prefixed helper counts as an assertion call",
      slop._calls_assertion("assert_value(value).is_not_null()"))
check("...while a function that only ends in an assertion word is not one",
      not slop._calls_assertion("check_assert_value(value).is_not_null()"))
check("the subject is the expression the assertion tests, not the helper name",
      slop._assertion_parts("assert_int(value).is_not_null()") == ("value", ".is_not_null()"))

check("an inflected label is the same restatement",
      len(slop._junk_run_findings(["# updates health", "update_health(unit)"])) == 1)
check("a plural label is the same restatement",
      len(slop._junk_run_findings(["# draw cards", "draw_card(1)"])) == 1)
check("a gerund label is the same restatement",
      len(slop._junk_run_findings(["# resetting turn state", "reset_turn_state()"])) == 1)
check("an adverb lead-in folds into the restatement",
      len(slop._junk_run_findings(["# Now update the UI", "update_ui()"])) == 1)
check("a why that folds onto a name is still not a restatement",
      not slop._junk_run_findings(["# clamping stops a revive overshoot", "update_health(unit)"]))
check("an ordinal step is narrated junk",
      len(slop._junk_run_findings(["# First, check the target", "var x: int = 1"])) == 1)
check("a parenthesized step is narrated junk",
      len(slop._junk_run_findings(["# (1) Check HP", "var x: int = 1"])) == 1)
check("a bracketed step is narrated junk",
      len(slop._junk_run_findings(["# [1] Apply buffs", "var x: int = 1"])) == 1)
check("a changelog colon is narrated junk",
      len(slop._junk_run_findings(["# Fix: handle a null target", "var x: int = 1"])) == 1)
check("a changelog dash is narrated junk",
      len(slop._junk_run_findings(["# FIX - clamp damage", "var x: int = 1"])) == 1)
check("a dead return is code-shaped junk",
      len(slop._junk_run_findings(["# return null", "var x: int = 1"])) == 1)
check("a lone pass is code-shaped junk",
      len(slop._junk_run_findings(["# pass", "var x: int = 1"])) == 1)
check("`return the value` is prose, not a dead return",
      not slop._junk_run_findings(["# return the value", "var x: int = 1"]))
check("a trailing restatement is junk in the whole-tree run too",
      len(slop._junk_run_findings(["card.discard() # discard card"])) == 1)
check("a trailing why is not a restatement",
      not slop._junk_run_findings(["var cap: int = -1 # a negative value disables the cap"]))
check("a status glyph is junk",
      bool(slop._junk_comments("x.gd", 1, "# \u2705 done")))
check("a specimen of the output below is junk",
      bool(slop._junk_comments("x.gd", 1, '# Base message: "Goblin deals 5 damage"')))
check("a label naming the constant below is not a specimen",
      not slop._junk_comments("x.gd", 1, "# THREAT_CRIMSON"))
check("a numbered step of a method-named loop is junk",
      bool(slop._junk_comments("x.gd", 1, "# a lethal turn never reaches Step 8")))
check("a leading numbered step is caught once as narration",
      len(slop._junk_run_findings(["# Step 2: reset the shields", "var x: int = 1"])) == 1)
check("prose about a step size is not a step reference",
      not slop._junk_comments("x.gd", 1, "# The step size is the die's sides."))

PY_BANNER = (
    "--- a/Tools/x.py\n+++ b/Tools/x.py\n@@ -1,0 +1,1 @@\n"
    "+# --- helpers ---\n"
)
check("a banner on an added Python line is refused",
      any("divider-banner" in m for m in slop._check_added(PY_BANNER)))
PS1_EXCUSE = (
    "--- a/Tools/x.ps1\n+++ b/Tools/x.ps1\n@@ -1,0 +1,1 @@\n"
    "+# temp fix: the loader races on startup\n"
)
check("an excuse on an added PowerShell line is refused",
      any("rationalises a hack" in m for m in slop._check_added(PS1_EXCUSE)))

write("blind/x.gd", "func f() -> void:\n\t# update health\n\tupdate_health(unit)\n")
BLIND_DIFF = "--- a/blind/x.gd\n+++ b/blind/x.gd\n@@ -1,0 +2,1 @@\n+\t# update health\n"
check("a comment added above an untouched line is still judged when root is given",
      any("restates the line below it" in m for m in slop._check_added(BLIND_DIFF, None, WORK)))
check("without root that same comment is the blind spot the root closes",
      not slop._check_added(BLIND_DIFF))

check("five `#` lines in a row are one run", slop._long_comment_runs(
    ["# one", "# two", "# three", "# four", "# five"]) == [(1, 5)])
check("a blank line splits a run",
      slop._long_comment_runs(["# one", "", "# two"]) == [(1, 1), (3, 1)])
check("a region marker splits a run",
      slop._long_comment_runs(["# one", "#endregion", "# two"]) == [(1, 1), (3, 1)])
check("a `##` doc is not part of a `#` run",
      slop._long_comment_runs(["# one", "## doc", "# two"]) == [(1, 1), (3, 1)])


# ------------------------------------------------------------- doc-block ceilings
# A member doc and a file-header doc are told apart by what sits above them: a header has only
# the class_name/extends preamble above it, a member doc has a real declaration above it. Every
# fixture below keeps a declaration above the doc under test so the classification is exercised.
HDR = ["class_name X", "extends RefCounted", "## Header one.", "## Header two.", ""]
check("a block under only the preamble is a file header", slop._is_header_block(HDR, 2))
MEMBER = [
    "class_name X", "extends RefCounted", "", "func g() -> void:", "\tpass", "",
    "## A member doc.", "## second line.", "func f() -> void:", "\tpass",
]
check("a block above a func (after another member) is not a header",
      not slop._is_header_block(MEMBER, 6))
check("one header block of two lines",
      slop._doc_blocks(HDR) == [(2, 2, True)], str(slop._doc_blocks(HDR)))

SYM = (
    ["extends RefCounted", "", "func g() -> void:", "\tpass", ""]
    + ["## line %d" % index for index in range(9)]
    + ["func f() -> void:", "\tpass"]
)
sym_errors: list = []
slop._check_doc_blocks("x.gd", SYM, slop.DEFAULT_MAX_SYMBOL_DOC_LINES, sym_errors)
check("a 9-line member doc is over the 8-line cap", len(sym_errors) == 1, str(sym_errors))
check("the member-doc error names the line", ":6:" in sym_errors[0], str(sym_errors))

OK_DOC = ["extends RefCounted", "", "func g() -> void:", "\tpass", "",
          "## a", "## b", "func f() -> void:", "\tpass"]
ok_doc_errors: list = []
slop._check_doc_blocks("x.gd", OK_DOC, slop.DEFAULT_MAX_SYMBOL_DOC_LINES, ok_doc_errors)
check("a short member doc passes", not ok_doc_errors, str(ok_doc_errors))

# An over-cap header is not a member-doc error - _check_doc_blocks returns its length so the
# caller can ratchet it per file instead.
long_header = ["class_name X", "extends RefCounted"] + ["## h%d" % i for i in range(20)] + [""]
header_errors: list = []
longest = slop._check_doc_blocks("x.gd", long_header, slop.DEFAULT_MAX_SYMBOL_DOC_LINES, header_errors)
check("an over-cap header is not a member-doc error", not header_errors, str(header_errors))
check("_check_doc_blocks returns the header length", longest == 20, str(longest))

# A member doc can follow the class header (a blank line between them). It is not a second
# header: a block with another `##` block above it is capped as a member, so a 9-line doc
# there trips the 8-line ceiling while only the real contract is measured.
BEHIND_HEADER = (
    ["class_name X", "extends RefCounted", "", "## Header contract.", ""]
    + ["## member line %d" % index for index in range(9)]
    + ["func f() -> void:", "\tpass"]
)
check("a doc below the class header is not a header", not slop._is_header_block(BEHIND_HEADER, 5))
behind_errors: list = []
behind_longest = slop._check_doc_blocks(
    "x.gd", BEHIND_HEADER, slop.DEFAULT_MAX_SYMBOL_DOC_LINES, behind_errors)
check("a 9-line member doc below the header is capped", len(behind_errors) == 1, str(behind_errors))
check("only the real header is measured below the header case", behind_longest == 1, str(behind_longest))

# The always-loaded steering docs are capped by bytes, because every turn pays for them in full.
steer = Path(tempfile.mkdtemp(prefix="steer-"))
(steer / "AGENTS.md").write_text("x" * (slop.STEERING_DOC_CAPS["AGENTS.md"] + 1), encoding="utf-8")
steer_errors: list = []
slop._check_steering_docs(steer, steer_errors)
check("an over-cap AGENTS.md fails", len(steer_errors) == 1 and "AGENTS.md" in steer_errors[0],
      str(steer_errors))
(steer / "AGENTS.md").write_text("ok", encoding="utf-8")
steer_ok: list = []
slop._check_steering_docs(steer, steer_ok)
check("a small AGENTS.md passes and a missing .clinerules is skipped", not steer_ok, str(steer_ok))
shutil.rmtree(steer, ignore_errors=True)



# --------------------------------------------------------------- ratchet maths
def ratchet(measured: int, allowed: int, tracked: bool) -> tuple[list, list]:
    errors: list = []
    warnings: list = []
    slop._check_ratchet("thing", measured, allowed, tracked, "hint", errors, warnings)
    return errors, warnings


errors, warnings = ratchet(901, 900, True)
check("over the ceiling is an error", bool(errors) and not warnings)
errors, warnings = ratchet(900, 900, True)
check("exactly on the ceiling passes", not errors and not warnings)
errors, warnings = ratchet(800, 900, True)
check("below a tracked baseline warns, so it gets tightened", not errors and bool(warnings))
errors, warnings = ratchet(800, 900, False)
check("below an untracked default is silent", not errors and not warnings)


# ------------------------------------------------------------ baseline loading
clear()
check("a missing baseline exits", expect_exit(lambda: slop._load_baseline(WORK)))
write_baseline({"files": {}})
(WORK / slop.BASELINE_RELATIVE).write_text("{not json", encoding="utf-8")
check("a corrupt baseline exits", expect_exit(lambda: slop._load_baseline(WORK)))
write_baseline({"defaults": {"max_file_lines": 900}})
loaded = slop._load_baseline(WORK)
check("missing sections are filled in", all(
    section in loaded
    for section in ("defaults", "files", "functions", "complexity", "get_parent", "comments",
                    "doc_header")
))


# ----------------------------------------------------------- end to end: bans
CLEAN_SCRIPT = "extends RefCounted\n\n\nfunc f() -> void:\n\tpass\n"
TIMER_SCRIPT = "extends Node\n\n\nfunc f() -> void:\n\tvar t = create_timer(1.0)\n"
PUMP_SCRIPT = "extends Node\n\n\nfunc f() -> void:\n\tawait get_tree().process_frame\n"

scene({"Managers/Thing.gd": CLEAN_SCRIPT})
code, output = run_lint()
check("a clean tree passes", code == 0, output)

scene({"Managers/Thing.gd": TIMER_SCRIPT})
code, output = run_lint()
check("an imperative timer fails the gate", code == 1 and "create_timer" in output, output)

scene({"GDTest/ThingTest.gd": PUMP_SCRIPT})
code, output = run_lint()
check("a frame pump is allowed in the test suite", code == 0, output)

scene({"Managers/Thing.gd": PUMP_SCRIPT})
code, output = run_lint()
check("the same frame pump is banned in shipped code", code == 1 and "process_frame" in output, output)

scene({"addons/ThirdParty.gd": TIMER_SCRIPT})
code, output = run_lint()
check("addons/ is never linted", code == 0, output)

PRINT_SCRIPT = "extends RefCounted\n\n\nfunc f() -> void:\n\tprint(\"debug\")\n"

scene({"Managers/Thing.gd": PRINT_SCRIPT})
code, output = run_lint()
check("a print() in shipped code fails the gate", code == 1 and "print()" in output, output)

scene({"Tools/Thing.gd": PRINT_SCRIPT})
code, output = run_lint()
check("a print() in Tools/ is the CLI interface, not slop", code == 0, output)

scene({"GDTest/ThingTest.gd": PRINT_SCRIPT})
code, output = run_lint()
check("a print() in GDTest/ is test reporting, not slop", code == 0, output)

_shipped_errors: list = []
slop._check_shipped_prints("Managers/Thing.gd", ["\tpass  # print() would be a bug\n"], _shipped_errors)
check("a print() named in a trailing comment is not a leak", not _shipped_errors, _shipped_errors)

_shipped_errors = []
slop._check_shipped_prints("Managers/Thing.gd", ["\tprints(\"debug\")\n"], _shipped_errors)
check("prints() is caught like print()", bool(_shipped_errors), _shipped_errors)

_shipped_errors = []
slop._check_shipped_prints("Managers/Thing.gd", ["\tprint_verbose(\"debug\")\n"], _shipped_errors)
check("print_verbose() is caught like print()", bool(_shipped_errors), _shipped_errors)


# ------------------------------------------------------ end to end: core purity
scene({"Core/Thing.gd": "extends Node\n"})
code, output = run_lint()
check("a Node in Core/ fails the purity rule", code == 1 and "pure logic" in output, output)

scene({"Core/GameUI.gd": "extends Node\n"})
code, output = run_lint()
check("Core/GameUI.gd is the one documented exception", code == 0, output)


# -------------------------------------------------------- end to end: ratchets
BIG_FILE = "extends RefCounted\n\n\nfunc f() -> void:\n" + "\n".join("\tpass" for _ in range(30)) + "\n"
BIG_LINES = len(BIG_FILE.splitlines())

scene({"Managers/Big.gd": BIG_FILE}, {"files": {"Managers/Big.gd": BIG_LINES}})
check("a file exactly on its baseline passes", run_lint()[0] == 0)
scene({"Managers/Big.gd": BIG_FILE}, {"files": {"Managers/Big.gd": BIG_LINES - 1}})
code, output = run_lint()
check("a file over its baseline fails", code == 1 and "ratchet ceiling" in output, output)
scene({"Managers/Big.gd": BIG_FILE}, {"files": {"Managers/Big.gd": BIG_LINES + 5}})
code, output = run_lint()
check("a file under its baseline asks for a tighter entry", code == 0 and "tighten" in output, output)

# 90 body lines is over the 80-line default ceiling, so the entries below are what is
# being measured, not the default.
LONG_FUNCTION = "extends RefCounted\n\n\nfunc f() -> void:\n" + "\n".join(
    "\tpass" for _ in range(90)
)
FUNCTION_SPAN = slop._function_bodies(LONG_FUNCTION.splitlines())[0]
FUNCTION_LENGTH = FUNCTION_SPAN[2] - FUNCTION_SPAN[1]
check("the fixture really is over the default ceiling", FUNCTION_LENGTH > 80, str(FUNCTION_LENGTH))
scene({"Managers/Long.gd": LONG_FUNCTION})
code, output = run_lint()
check("a function past the default ceiling fails", code == 1, output)
scene({"Managers/Long.gd": LONG_FUNCTION}, {"functions": {"Managers/Long.gd::f": FUNCTION_LENGTH}})
check("a recorded function passes at its own size", run_lint()[0] == 0)

BRANCHY = "extends RefCounted\n\n\nfunc f() -> void:\n" + "\n".join("\tif x:" for _ in range(12))
scene({"Managers/Branchy.gd": BRANCHY}, {"complexity": {"Managers/Branchy.gd::f": 13}})
check("branch score exactly on its baseline passes", run_lint()[0] == 0)
scene({"Managers/Branchy.gd": BRANCHY}, {"complexity": {"Managers/Branchy.gd::f": 12}})
code, output = run_lint()
check("branch score over its baseline fails", code == 1, output)

WALKER = "extends RefCounted\n\n\nfunc f() -> void:\n\tvar p = get_parent()\n"
scene({"Managers/Walker.gd": WALKER})
code, output = run_lint()
check("an upward tree walk fails by default", code == 1 and "get_parent" in output, output)
scene({"Managers/Walker.gd": WALKER}, {"get_parent": {"Managers/Walker.gd": 1}})
code, output = run_lint()
check("a recorded walk passes, so the ratchet only holds", code == 0, output)


# ------------------------------------------------------- end to end: staleness
scene({"Managers/Thing.gd": CLEAN_SCRIPT}, {"files": {"Managers/Gone.gd": 10}})
code, output = run_lint()
check("a stale baseline entry only warns", code == 0 and "Gone.gd" in output, output)
check("--strict makes a stale entry fatal", run_lint(strict=True)[0] == 1)

scene({"Managers/Thing.gd": CLEAN_SCRIPT}, {"functions": {"Managers/Thing.gd::vanished": 5}})
check("a stale function entry warns too", "vanished" in run_lint()[1])

scene({"Managers/Thing.gd": CLEAN_SCRIPT}, {"get_parent": {"Managers/Nowhere.gd": 2}})
check("a stale get_parent entry warns too", "Nowhere.gd" in run_lint()[1])


# ------------------------------------------------------ end to end: comment rules
scene({"Managers/Thing.gd": "# Thing.gd\n" + CLEAN_SCRIPT})
code, output = run_lint()
check("a file-path header fails the gate", code == 1 and "file-path header" in output, output)

scene({"Managers/Thing.gd": CLEAN_SCRIPT + "\n\n# === Helpers ===\n"})
code, output = run_lint()
check("a divider banner fails the gate", code == 1 and "divider-banner" in output, output)

scene({"Managers/Thing.gd": CLEAN_SCRIPT + "\n\n# a temporary workaround for the race\n"})
code, output = run_lint()
check("an excuse comment fails the gate", code == 1 and "rationalises" in output, output)

scene({"Managers/Thing.gd": "extends RefCounted\n\n\n## Doc for a private helper.\nfunc _g() -> void:\n\tpass\n"})
code, output = run_lint()
check("a private doc block fails the gate", code == 1 and "private declaration" in output, output)

scene({"Managers/Thing.gd": "## @author Nobody\n" + CLEAN_SCRIPT})
code, output = run_lint()
check("a doc tag git owns fails the gate", code == 1 and "@author" in output, output)

scene({"Managers/Thing.gd": CLEAN_SCRIPT + "\n\n# The engine fires it twice, so ignore the echo.\n"})
code, output = run_lint()
check("a comment stating a real constraint passes", code == 0, output)

NOISY = "extends RefCounted\n\n\nfunc f() -> void:\n" + "\n".join(
    "\t# note %d" % index for index in range(slop.DEFAULT_MAX_COMMENTS + 5)
)
scene({"Managers/Noisy.gd": NOISY})
code, output = run_lint()
check("too many comment lines fails the ceiling", code == 1 and "comment lines" in output, output)
scene({"Managers/Noisy.gd": NOISY}, {"comments": {"Managers/Noisy.gd": slop.DEFAULT_MAX_COMMENTS + 5},
                                       "comment_block": {"Managers/Noisy.gd": slop.DEFAULT_MAX_COMMENTS + 5}})
check("a recorded comment count passes", run_lint()[0] == 0)

scene({"Managers/Thing.gd": CLEAN_SCRIPT}, {"comments": {"Managers/Gone.gd": 3}})
check("a stale comment entry warns too", "Gone.gd" in run_lint()[1])

# A file with slack on its comment ceiling can still absorb a narrated comment, which is why
# the narration and block rules are their own ratchets rather than part of the `#` count.
NARRATED = CLEAN_SCRIPT + "\n\n# Step 1: warm up\nvar ready: bool = true\n"
scene({"Managers/Thing.gd": NARRATED})
code, output = run_lint()
check("a numbered step comment fails the gate", code == 1 and "narrated" in output, output)
check("the narration error names the line", "Managers/Thing.gd:8:" in output, output)
scene({"Managers/Thing.gd": NARRATED}, {"junk": {"Managers/Thing.gd": 1}})
check("a recorded narration count passes", run_lint()[0] == 0)

BLOCK_CAP = slop.DEFAULT_MAX_COMMENT_BLOCK_LINES
OVER_BLOCK = CLEAN_SCRIPT + "\n\n" + "\n".join(
    "# line %d" % index for index in range(BLOCK_CAP + 1)) + "\n"
scene({"Managers/Thing.gd": OVER_BLOCK})
code, output = run_lint()
check("a `#` block over the block ceiling fails the gate",
      code == 1 and "consecutive" in output, output)
scene({"Managers/Thing.gd": OVER_BLOCK}, {"comment_block": {"Managers/Thing.gd": BLOCK_CAP + 1}})
check("a recorded block length passes", run_lint()[0] == 0)
scene({"Managers/Thing.gd": CLEAN_SCRIPT + "\n\n" + "\n".join(
    "# line %d" % index for index in range(BLOCK_CAP)) + "\n"})
check("a block exactly on the ceiling passes", run_lint()[0] == 0)

LONG_COMMENT = "# " + "x" * slop.DEFAULT_MAX_COMMENT_LINE_CHARS
long_errors: list = []
slop._check_comments("x.gd", [LONG_COMMENT, "var x: int = 1"], long_errors)
check("a standalone `#` line over the char ceiling fails", len(long_errors) == 1, str(long_errors))
SHORT_COMMENT = "# " + "x" * (slop.DEFAULT_MAX_COMMENT_LINE_CHARS - 2)
short_errors: list = []
slop._check_comments("x.gd", [SHORT_COMMENT, "var x: int = 1"], short_errors)
check("a `#` line exactly on the char ceiling passes", not short_errors, str(short_errors))
LONG_DIFF = (
    "+++ b/Core/Card.gd\n@@ -1,0 +2,1 @@\n+"
    "# " + "x" * slop.DEFAULT_MAX_COMMENT_LINE_CHARS + "\n"
)
check("a long `#` line added by a change is refused",
      any("char ceiling" in message for message in slop._check_added(LONG_DIFF)),
      str(slop._check_added(LONG_DIFF)))

scene({"Managers/Thing.gd": CLEAN_SCRIPT}, {"junk": {"Managers/Gone.gd": 2}})
check("a stale junk entry warns too", "Gone.gd" in run_lint()[1])
scene({"Managers/Thing.gd": CLEAN_SCRIPT}, {"comment_block": {"Managers/Gone.gd": 6}})
check("a stale block entry warns too", "Gone.gd" in run_lint()[1])


# --------------------------------------------------- end to end: region balance
# The markers are read as the file's structure, so an unmatched pair silently mislabels
# every section below it - and no other gate in the set looks at them.
BALANCED = (
    "extends RefCounted\n\n\n#region Constants\nconst A: int = 1\n#endregion\n"
    "\n\n#region Methods\nfunc f() -> void:\n\tpass\n#endregion\n"
)
unit_errors: list = []
slop._check_region_balance("x.gd", BALANCED.splitlines(), unit_errors)
check("a balanced pair raises nothing", not unit_errors, str(unit_errors))

stray: list = []
slop._check_region_balance(
    "x.gd", ["#region Constants", "const A: int = 1", "#endregion", "#endregion"], stray
)
check("a stray #endregion is an error", len(stray) == 1 and "no open" in stray[0], str(stray))
check("the stray #endregion reports its own line", ":4:" in stray[0], str(stray))

unclosed: list = []
slop._check_region_balance("x.gd", ["#region Constants", "const A: int = 1"], unclosed)
check("an unclosed #region is an error", len(unclosed) == 1 and "never closed" in unclosed[0],
      str(unclosed))
check("the unclosed #region reports its opening line", ":1:" in unclosed[0], str(unclosed))


INPUT_ACCEPT = ["func _input(event: InputEvent) -> void:", "\taccept_event()"]
input_accept_errors: list = []
slop._check_input_accept("x.gd", INPUT_ACCEPT, input_accept_errors)
check("accept_event() in _input() is reported", len(input_accept_errors) == 1,
      str(input_accept_errors))
check("the report names the callback and its line",
      ":2:" in input_accept_errors[0] and "_input" in input_accept_errors[0],
      str(input_accept_errors))

GUI_INPUT_ACCEPT = ["func _gui_input(event: InputEvent) -> void:", "\taccept_event()"]
gui_accept_errors: list = []
slop._check_input_accept("x.gd", GUI_INPUT_ACCEPT, gui_accept_errors)
check("accept_event() in _gui_input() is the call that works", not gui_accept_errors,
      str(gui_accept_errors))

QUOTED_ACCEPT = [
    "func _input(event: InputEvent) -> void:",
    "\t# LINT: name the viewport call, never accept_event(), in a modal.",
    '\tpush_warning("accept_event()")',
]
quoted_accept_errors: list = []
slop._check_input_accept("x.gd", QUOTED_ACCEPT, quoted_accept_errors)
check("accept_event() named by a comment or a literal is data, not a call",
      not quoted_accept_errors, str(quoted_accept_errors))

scene({"Managers/Thing.gd": BALANCED})
code, output = run_lint()
check("a balanced file passes the gate", code == 0, output)

scene({"Managers/Thing.gd": "extends RefCounted\n\n\n#region Methods\nfunc f() -> void:\n\tpass\n"})
code, output = run_lint()
check("an unclosed region fails the gate", code == 1 and "never closed" in output, output)

scene({"Managers/Thing.gd": CLEAN_SCRIPT + "\n\n#endregion\n"})
code, output = run_lint()
check("a stray close fails the gate", code == 1 and "no open" in output, output)

clicky = "## A doc line that mentions #region is prose, not a marker.\n"
scene({"Managers/Thing.gd": clicky + CLEAN_SCRIPT})
code, output = run_lint()
check("a region word inside a doc line is not a marker", code == 0, output)


# ------------------------------------- end to end: doc ceilings and steering docs
LONG_MEMBER = (
    "extends RefCounted\n\n\nfunc g() -> void:\n\tpass\n\n"
    + "\n".join("## line %d" % index for index in range(10))
    + "\nfunc f() -> void:\n\tpass\n"
)
scene({"Managers/Thing.gd": LONG_MEMBER})
code, output = run_lint()
check("a 10-line member doc fails the gate", code == 1 and "member is over" in output, output)

LONG_HEADER = (
    "class_name X\nextends RefCounted\n"
    + "\n".join("## h%d" % index for index in range(20))
    + "\n"
)
scene({"Managers/Thing.gd": LONG_HEADER})
code, output = run_lint()
check("an over-cap header with no baseline fails", code == 1 and "file-header" in output, output)
scene({"Managers/Thing.gd": LONG_HEADER}, {"doc_header": {"Managers/Thing.gd": 20}})
check("a recorded header passes at its own size", run_lint()[0] == 0)

STALE_HEADER = {"doc_header": {"Managers/Gone.gd": 18}}
scene({"Managers/Thing.gd": CLEAN_SCRIPT}, STALE_HEADER)
check("a stale doc_header entry warns too", "Gone.gd" in run_lint()[1])



# ------------------------------------------------- the scoped after-edit run (--files)
# `--files` is the loop an edit closes on, so it has to be honest in two directions: it
# judges only what it was handed, and it never reports as the gate.
scene({"Managers/Good.gd": CLEAN_SCRIPT, "Managers/Bad.gd": "# Bad.gd\n" + CLEAN_SCRIPT})
code, output = run_lint(files=["Managers/Good.gd"])
check("a scoped run passes when the named file is clean",
      code == 0 and "scoped to 1 file(s)" in output, output)
check("...and never claims to be the whole-tree gate",
      "whole-tree" in output and "Run it with no --files" in output, output)

code, output = run_lint(files=["Managers/Bad.gd"])
check("a scoped run still fails the file it was handed",
      code == 1 and "file-path header" in output, output)

code, output = run_lint(files=["Managers/Missing.gd"])
check("a scope naming a file that is not there errors instead of passing",
      code == 1 and "not a file" in output, output)

code, output = run_lint(files=["res://Managers/Good.gd"])
check("a res:// path names the same file the editor has open",
      code == 0 and "scoped to 1 file(s)" in output, output)

scene({"Managers/Thing.gd": CLEAN_SCRIPT}, {"files": {"Managers/Gone.gd": 10}})
code, output = run_lint(strict=True, files=["Managers/Thing.gd"])
check("a scoped run does not warn about baselines it never read",
      code == 0 and "Gone.gd" not in output, output)
check("...while the whole-tree strict run still does",
      run_lint(strict=True)[0] == 1)

# ------------------------------------------------- the diff-scoped added-line run (--diff)
# The whole-tree ratchet holds a total, so a file with slack can absorb one narrated comment
# and still pass. The diff mode reads the lines a change ADDS, which is the only place an
# in-progress edit's comment is visible before it becomes someone's baseline.
DIFF_TEXT = (
    "diff --git a/Managers/Thing.gd b/Managers/Thing.gd\n"
    "index 1111111..2222222 100644\n"
    "--- a/Managers/Thing.gd\n"
    "+++ b/Managers/Thing.gd\n"
    "@@ -1,3 +1,5 @@\n"
    "+# Update health\n"
    "+update_health(unit)\n"
    "+# Step 3: reset\n"
)
added = slop._added_lines(DIFF_TEXT)
check("the diff reader keeps the new line numbers",
      added == [("Managers/Thing.gd", 1, "# Update health"),
                ("Managers/Thing.gd", 2, "update_health(unit)"),
                ("Managers/Thing.gd", 3, "# Step 3: reset")], str(added))
diff_errors = slop._check_added(DIFF_TEXT)
check("an added restatement and an added step are both refused", len(diff_errors) == 2,
      str(diff_errors))

SPLIT_DIFF = (
    "+++ b/Managers/Thing.gd\n@@ -10,0 +11,1 @@\n+# Update health\n"
    "+++ b/Managers/Thing.gd\n@@ -200,0 +201,1 @@\n+update_health(unit)\n"
)
check("a comment is not read against the line a later hunk adds",
      not slop._check_added(SPLIT_DIFF), str(slop._check_added(SPLIT_DIFF)))

DOC_DIFF = (
    "+++ b/Managers/Thing.gd\n@@ -10,0 +11,2 @@\n"
    "+## The merge keeps the base card's art.\n"
    "+func merge(base: int) -> int:\n"
)
check("an added `##` contract is not refused", not slop._check_added(DOC_DIFF),
      str(slop._check_added(DOC_DIFF)))

PY_DIFF = "+++ b/Tools/probe.py\n@@ -1,0 +2,1 @@\n+# Step 2: walk the tree\n"
check("a narrated comment added to a tool is refused",
      len(slop._check_added(PY_DIFF)) == 1, str(slop._check_added(PY_DIFF)))

RUN_DIFF = (
    "+++ b/Scenes/HUD/Bar.gd\n@@ -10,0 +11,5 @@\n"
    + "".join("+# line %d\n" % index for index in range(5))
)
check("a 5-line `#` block added by a change is refused",
      len(slop._check_added(RUN_DIFF)) == 1, str(slop._check_added(RUN_DIFF)))

RATIO_DIFF = (
    "+++ b/Core/Card.gd\n@@ -10,0 +11,7 @@\n"
    + "".join("+# the rule %d\n" % index for index in range(6))
    + "+var x: int = 1\n"
)
ratio_errors = slop._check_added(RATIO_DIFF)
check("a change that writes more commentary than code is refused",
      any("commentary lines against" in message for message in ratio_errors), str(ratio_errors))

check("a diff over no script is silent", not slop._check_added(
    "+++ b/Data/json/config.json\n@@ -1,0 +2,1 @@\n+# Step 1\n"))

# BIRTH: a new file is the one place a god object can be born, so --diff judges it at birth.
def new_file_diff(path: str, lines: list[str]) -> str:
    body = "".join("+%s\n" % line for line in lines)
    return (
        "diff --git a/%s b/%s\n" % (path, path)
        + "new file mode 100644\n"
        + "index 0000000..1111111\n"
        + "--- /dev/null\n"
        + "+++ b/%s\n" % path
        + "@@ -0,0 +1,%d @@\n" % len(lines)
        + body
    )

BIG_SCENE = new_file_diff("Scenes/HUD/Big.gd", ["var x%d: int = 1" % i for i in range(500)])
check("a new 500-line game script is refused",
      any("over the 450-line ceiling" in m for m in slop._check_added(BIG_SCENE)),
      str(slop._check_added(BIG_SCENE)))

IMPERATIVE_SCENE = new_file_diff("Scenes/HUD/Built.gd", ["Label.new()" for _ in range(20)])
check("a new screen of 20 imperative UI nodes is refused",
      any("hand-builds 20 UI nodes" in m for m in slop._check_added(IMPERATIVE_SCENE)),
      str(slop._check_added(IMPERATIVE_SCENE)))

SMALL_SCENE = new_file_diff("Scenes/HUD/Fine.gd", ["Label.new()" for _ in range(5)])
check("a new screen with few imperative nodes is not refused",
      not any("hand-builds" in m for m in slop._check_added(SMALL_SCENE)),
      str(slop._check_added(SMALL_SCENE)))

COMMENTED_SCENE = new_file_diff(
    "Scenes/HUD/Documented.gd",
    ["var x%d: int = 1" % i for i in range(20)]
    + ["# the UI lives in a .tscn scene, not in imperative Label.new() calls"] * 20,
)
check("a new screen whose comments mention Label.new() is not refused",
      not any("hand-builds" in m for m in slop._check_added(COMMENTED_SCENE)),
      str(slop._check_added(COMMENTED_SCENE)))

TRAILING_SCENE = new_file_diff(
    "Scenes/HUD/Trailing.gd",
    ["var node%d = Label.new() # one node per row" % i for i in range(20)],
)
check("a trailing comment does not double-count an imperative node",
      any("hand-builds 20 UI nodes" in m for m in slop._check_added(TRAILING_SCENE)),
      str(slop._check_added(TRAILING_SCENE)))

EDITED_SCENE = (
    "diff --git a/Scenes/HUD/Old.gd b/Scenes/HUD/Old.gd\n"
    "index 1111111..2222222 100644\n"
    "--- a/Scenes/HUD/Old.gd\n"
    "+++ b/Scenes/HUD/Old.gd\n"
    "@@ -10,0 +11,20 @@\n"
    + "".join("+Label.new()\n" for _ in range(20))
)
check("an edited (not new) screen is not held to the birth rule",
      not any("hand-builds" in m for m in slop._check_added(EDITED_SCENE)),
      str(slop._check_added(EDITED_SCENE)))

TOOL_BIG = new_file_diff("GDTest/BigTest.gd", ["var x%d: int = 1" % i for i in range(500)])
check("a new 500-line test script is not held to the game-script ceiling",
      not any("over the 450-line ceiling" in m for m in slop._check_added(TOOL_BIG)),
      str(slop._check_added(TOOL_BIG)))

TOOL_OVER = new_file_diff("GDTest/OverTest.gd", ["var x%d: int = 1" % i for i in range(501)])
check("a new 501-line test script is refused at the tool ceiling",
      any("over the 500-line ceiling" in m for m in slop._check_added(TOOL_OVER)),
      str(slop._check_added(TOOL_OVER)))

PY_OVER = new_file_diff("Tools/over.py", ["pass"] + ["x = 1"] * 500)
check("a new 501-line Python tool is refused at the tool ceiling",
      any("over the 500-line ceiling" in m for m in slop._check_added(PY_OVER)),
      str(slop._check_added(PY_OVER)))

UNTRACKED_SCENE = [("Scenes/HUD/Untracked.gd", index + 1, "Label.new()") for index in range(20)]
check("an untracked new screen is judged at birth through the extra lines",
      any("hand-builds 20 UI nodes" in m for m in slop._check_added("", UNTRACKED_SCENE)),
      str(slop._check_added("", UNTRACKED_SCENE)))

UNTRACKED_BIG = [
    ("Scenes/HUD/UntrackedBig.gd", index + 1, "var x%d: int = 1" % index) for index in range(500)
]
check("an untracked new 500-line game script is refused at birth",
      any("over the 450-line ceiling" in m for m in slop._check_added("", UNTRACKED_BIG)),
      str(slop._check_added("", UNTRACKED_BIG)))

TOOLS_COUNT_ROOT = Path(tempfile.mkdtemp(prefix="slop-tools-"))
(TOOLS_COUNT_ROOT / "Tools").mkdir()
(TOOLS_COUNT_ROOT / "Tools" / "tool.py").write_text("x = 1\n" * 5, encoding="utf-8")
(TOOLS_COUNT_ROOT / "Tools" / "tool_test.py").write_text("x = 1\n" * 50, encoding="utf-8")
check("the harness line count ignores test files",
      slop._tools_line_count(TOOLS_COUNT_ROOT) == 5,
      str(slop._tools_line_count(TOOLS_COUNT_ROOT)))
tree_errors: list[str] = []
slop._check_tree_ratchets(
    TOOLS_COUNT_ROOT,
    {"tools_lines": {"total": 4}, "legacy_clones": {"pairs": 0}},
    tree_errors,
    [],
)
check("the harness-size ratchet rejects growth above its baseline",
      any("`Tools/` non-test lines" in item and "over the ratchet" in item for item in tree_errors),
      str(tree_errors))
tree_errors = []
slop._check_tree_ratchets(TOOLS_COUNT_ROOT, {}, tree_errors, [])
check("a missing tree ratchet section is an error instead of a disabled gate",
      len(tree_errors) == 2 and all("missing" in item for item in tree_errors),
      str(tree_errors))
TREE_COUNT_ROOT = Path(tempfile.mkdtemp(prefix="slop-tree-"))
(TREE_COUNT_ROOT / "Core").mkdir()
duplicate_body = (
    "extends RefCounted\n\nfunc _same(value: int) -> int:\n"
    + "".join(f"\tif value == {i}:\n\t\treturn {i}\n" for i in range(1, 8))
    + "\treturn 0\n"
)
(TREE_COUNT_ROOT / "Core" / "A.gd").write_text(duplicate_body, encoding="utf-8")
(TREE_COUNT_ROOT / "Core" / "B.gd").write_text(duplicate_body, encoding="utf-8")
tree_errors = []
slop._check_tree_ratchets(
    TREE_COUNT_ROOT,
    {"tools_lines": {"total": 0}, "legacy_clones": {"pairs": 0}},
    tree_errors,
    [],
)
check("the legacy-clone ratchet rejects a duplicate pair even at zero",
      any("legacy duplicate" in item and "over the ratchet" in item for item in tree_errors),
      str(tree_errors))
shutil.rmtree(TOOLS_COUNT_ROOT, ignore_errors=True)
shutil.rmtree(TREE_COUNT_ROOT, ignore_errors=True)

if shutil.which("git") is not None:
    BASE_REPO = Path(tempfile.mkdtemp(prefix="slop-base-"))

    def base_git(*args: str) -> str:
        completed = subprocess.run(
            ["git", "-C", str(BASE_REPO), *args],
            capture_output=True, text=True, encoding="utf-8", errors="replace", check=False,
        )
        return completed.stdout.strip()

    def lint_base(base: str) -> tuple[int, str]:
        buffer = io.StringIO()
        with contextlib.redirect_stdout(buffer):
            code = slop.lint_diff(BASE_REPO, False, base)
        return code, buffer.getvalue()

    try:
        base_git("init", "-q")
        base_git("config", "user.email", "slop-test@example.invalid")
        base_git("config", "user.name", "Slop Test")
        tracked = BASE_REPO / "Managers" / "Thing.gd"
        tracked.parent.mkdir(parents=True, exist_ok=True)
        tracked.write_text("extends RefCounted\nvar health: int = 1\n", encoding="utf-8")
        base_git("add", "Managers/Thing.gd")
        base_git("-c", "commit.gpgsign=false", "commit", "-q", "-m", "base")
        base_ref = base_git("rev-parse", "HEAD")
        tracked.write_text(
            "extends RefCounted\nvar health: int = 1\n# Update health\nupdate_health(unit)\n",
            encoding="utf-8",
        )
        base_git("add", "Managers/Thing.gd")
        base_git("-c", "commit.gpgsign=false", "commit", "-q", "-m", "head")
        code, output = lint_base(base_ref)
        check("--base judges the committed range against that ref",
              code == 1 and "restates the line below it" in output, output)
        code, output = lint_base("HEAD")
        check("--base over an empty range passes",
              code == 0 and "passed" in output, output)
        code, output = lint_base("refs/heads/never-fetched")
        check("an unreachable --base fails loudly instead of skipping the gate",
              code == 1 and "could not diff" in output, output)
    finally:
        shutil.rmtree(BASE_REPO, ignore_errors=True)


clear()
shutil.rmtree(WORK, ignore_errors=True)
check(
    "this repository passes its own gate",
    slop.lint(REPO_ROOT, strict=True) == 0,
    "run `python Tools/line_godot_slop.py --strict` for the detail",
)


# -------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {non_blank(detail)}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
