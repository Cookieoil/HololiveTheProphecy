#!/usr/bin/env python3
"""Regression suite for Tools/audit_entropy.py - the drift audit itself.

    python Tools/audit_entropy_test.py

Why this exists: the audit reads three files of prose-shaped data (a JSON flag table, an
EventBus signal list and whatever the runtime scripts name), so both of its failure modes
are silent. A rule that is too eager turns a green repository red for a flag a tool reads,
and the next change deletes the audit instead of the dead flag; a rule that is too lax
reports "0 findings" for a flag no run ever reads, which is the worse answer because it
looks like proof.

So each rule is pinned against a repository the suite writes itself, in both directions:
one shape that must pass, one that must be named. The "nothing was judged" case is pinned
too - a gate that has stopped seeing sources must not report a clean pass.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import shutil
import sys
import tempfile
from pathlib import Path

MODULE = Path(__file__).with_name("audit_entropy.py")
WORK = Path(tempfile.mkdtemp(prefix="audit-entropy-test-"))

spec = importlib.util.spec_from_file_location("audit_entropy", MODULE)
audit_entropy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audit_entropy)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def flags(*entries: tuple[str, str]) -> str:
    """A features.json whose flags are the given (name, entry-json) pairs."""
    body = ",".join(f'"{name}": {entry}' for name, entry in entries)
    return '{"flags": {' + body + "}}\n"


def repo(name: str, files: dict[str, str]) -> Path:
    """A scratch repository with the given files, built fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    for relative, text in files.items():
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
        (root / relative).write_text(text, encoding="utf-8")
    return root


def run_cli(root: Path) -> tuple[int, str]:
    """main() as the gate is actually called, with stdout captured."""
    buffer = io.StringIO()
    argv = sys.argv
    try:
        sys.argv = ["audit_entropy.py", "--root", str(root)]
        with contextlib.redirect_stdout(buffer):
            code = audit_entropy.main()
    finally:
        sys.argv = argv
    return code, buffer.getvalue()


# --------------------------------------------------- a flag the runtime actually reads
live = repo("live", {
    "Data/json/features.json": flags(
        ("live_flag", '{"enabled": true, "rollout_percent": 25, "canary": "why"}'),
    ),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": 'const FLAG := "live_flag"\n\nfunc go(flags: Dictionary) -> bool:\n\treturn flags.has(FLAG)\n',
    "Scenes/HUD/Hud.gd": "func _ready() -> void:\n\tEventBus.turn_started.connect(_on_turn)\n",
})
code, printed = run_cli(live)
check("a flag the runtime names is not a finding", code == 0, printed[-300:])
check("...and a signal something connects is not one either",
      "turn_started" not in printed, printed[-300:])
check("...while the audit still says what it judged",
      "1 flag(s) read, 1 EventBus signal(s)" in printed, printed[-300:])

# ------------------------------------------------------------- a flag nothing gates
dead = repo("dead", {
    "Data/json/features.json": flags(("ghost_flag", '{"enabled": true, "rollout_percent": 100}')),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
})
problems, _, _ = audit_entropy.check(dead)
check("a flag no runtime script reads is a finding", len(problems) == 1, str(problems))
check("...named with the file it belongs to and the flag",
      bool(problems) and "features.json" in problems[0] and "ghost_flag" in problems[0],
      str(problems))

# A flag named only by a test is the same drift: the run does not gate on it.
test_only = repo("test-only", {
    "Data/json/features.json": flags(("ghost_flag", '{"enabled": true, "rollout_percent": 100}')),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
    "GDTest/FlagTest.gd": 'const NAME := "ghost_flag"\n',
})
problems, _, _ = audit_entropy.check(test_only)
check("a flag only a test names is still dead for the run",
      len(problems) == 1 and "ghost_flag" in problems[0], str(problems))

# a mention in a comment is not a use: the flag has to be read by code, not by prose.
commented = repo("commented", {
    "Data/json/features.json": flags(("ghost_flag", '{"enabled": true, "rollout_percent": 100}')),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        "## The `ghost_flag` rollout is decided in Managers/GameManager.gd.\n"
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n"
    ),
})
problems, _, _ = audit_entropy.check(commented)
check("a flag named only in a doc comment is still dead",
      len(problems) == 1 and "ghost_flag" in problems[0], str(problems))

# ------------------------------------------------------------------- an orphan signal
orphan = repo("orphan", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\nsignal nobody_listens(node: Node)\n",
    "Core/Thing.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
})
problems, _, _ = audit_entropy.check(orphan)
check("a signal with no emitter and no listener is a finding",
      len(problems) == 1 and "nobody_listens" in problems[0], str(problems))
check("...and the one in use is not reported", "turn_started" not in str(problems), str(problems))

# An EventBus whose declarations stopped matching (indented inside a region, say) must be a
# finding: a parser that sees nothing and passes is the gate that has stopped gating.
unparsed = repo("unparsed", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "#region Signals\n\tsignal turn_started(turn: int)\n#endregion\n",
    "Core/Thing.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
})
problems, _, counts = audit_entropy.check(unparsed)
check("an EventBus whose declarations no longer parse is a finding, not a green zero",
      len(problems) == 1 and "stopped seeing this file" in problems[0] and counts["signals"] == 0,
      str(problems))



# ------------------------------------------------------- launch-ready is a note, not a fail
graduated = repo("graduated", {
    "Data/json/features.json": flags(
        ("shipped_flag", '{"enabled": true, "rollout_percent": 100}'),
        ("staged_flag", '{"enabled": true, "rollout_percent": 25, "canary": "why"}'),
    ),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        'const SHIPPED := "shipped_flag"\n'
        'const STAGED := "staged_flag"\n'
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n"
    ),
})
problems, notes, counts = audit_entropy.check(graduated)
check("a 100% flag with no canary is a note, not a finding", problems == [], str(problems))
check("...naming the flag the review has to decide about",
      any("shipped_flag" in note for note in notes), str(notes))
check("...and leaving the staged canary out of it",
      not any("staged_flag" in note for note in notes), str(notes))
check("...while the count says how many are waiting", counts["graduated"] == 1, str(counts))

# A parked flag is the mirror of a graduated one: the review's decision, never a finding.
parked = repo("parked", {
    "Data/json/features.json": flags(
        ("parked_flag", '{"enabled": false, "rollout_percent": 100}'),
    ),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        'const PARKED := "parked_flag"\n'
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n"
    ),
})
problems, notes, counts = audit_entropy.check(parked)
check("a parked flag is a note, not a finding", problems == [], str(problems))
check("...naming the flag the next release has to decide about",
      any("parked_flag" in note for note in notes), str(notes))
check("...counted apart from the graduation candidates",
      counts["parked"] == 1 and counts["graduated"] == 0, str(counts))

# A rollout of 0 is the same decision as `enabled: false`, so the audit reads both as parked.
zero = repo("parked_zero", {
    "Data/json/features.json": flags(
        ("zero_flag", '{"enabled": true, "rollout_percent": 0, "canary": "why"}'),
    ),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        'const ZERO := "zero_flag"\n'
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n"
    ),
})
problems, notes, counts = audit_entropy.check(zero)
check("a zero rollout is parked too, not a graduation candidate",
      problems == [], str(problems))
check("...named in the parked note", any("zero_flag" in note for note in notes), str(notes))
check("...counted as parked", counts["parked"] == 1 and counts["graduated"] == 0, str(counts))


# ------------------------------------------------ a tree with no runtime script at all
empty = repo("empty", {"Data/json/features.json": flags()})
problems, _, counts = audit_entropy.check(empty)
check("a tree with no runtime script is a finding, not a clean pass",
      len(problems) == 1 and counts["flags"] == 0, str(problems))

# ------------------------------------------------------------- unreadable flag data
broken = repo("broken", {
    "Data/json/features.json": "{ not json\n",
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
})
problems, _, _ = audit_entropy.check(broken)
check("features.json that will not parse is a finding with its reason",
      len(problems) == 1 and "cannot be read" in problems[0], str(problems))

code, printed = run_cli(dead)
check("the CLI exits 1 when the audit finds drift", code == 1, printed[-300:])
check("...and says the drift has to be fixed, not baselined",
      "nothing gates" in printed, printed[-300:])


# --------------------------------------------------------------- the grade is a pointer, not a gate
# The scorecard ranks where work could start, so the two ways it misleads are pinned: a script a
# suite names must not be listed as unreached (it would send a cleanup at a covered file), and a
# tree full of drift must still exit 0 (`--grade` reports, the findings above judge).
graded = repo("graded", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Covered.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
    "Core/Lonely.gd": "func _wait() -> void:\n\tpass\n",
    "Scenes/HUD/Hud.gd": "\n".join(f"# note {index}" for index in range(12)) + "\n",
    "GDTest/CoveredTest.gd": 'var _target := Covered.new()\n\nfunc test_covered() -> void:\n\tpass\n',
})
buffer = io.StringIO()
argv = sys.argv
try:
    sys.argv = ["audit_entropy.py", "--root", str(graded), "--grade"]
    with contextlib.redirect_stdout(buffer):
        grade_code = audit_entropy.main()
finally:
    sys.argv = argv
scorecard = buffer.getvalue()
check("--grade exits 0 even over a tree the audit reports drift in", grade_code == 0, scorecard)
check("...naming the script no suite reaches and the folder it sits in",
      "Core/Lonely.gd" in scorecard and "Size by folder" in scorecard, scorecard)
unreached = scorecard.split(f"## Scripts no {audit_entropy.TEST_DIR}/ suite names")[-1].split("## Comment lines")[0]
check("...but not the one a suite names, because a wrong pointer costs the cleanup it guides",
      "Core/Lonely.gd" in unreached and "Core/Covered.gd" not in unreached, unreached)
check("...and the comment count is single-`#` lines, so `##` docs are not a cleanup target",
      "Scenes/HUD/Hud.gd" in scorecard and "12 line(s)" in scorecard, scorecard)


# A scratch name left behind is a finding: nothing else sees one, so it ships in the next commit.
scratch = repo("scratch", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
    "Tools/_tmp_samples.gd": "extends SceneTree\n",
    "GDTest/ZzDealProbeTest.gd": "extends GdUnitTestSuite\n",
})
problems, _, counts = audit_entropy.check(scratch)
check("a scratch script left in the tree is a finding",
      len(problems) == 2 and counts["scratch"] == 2, str(problems))
check("...naming each leftover",
      any("_tmp_samples.gd" in problem for problem in problems)
      and any("ZzDealProbeTest.gd" in problem for problem in problems), str(problems))

# `tmp` inside a word is not a probe, so a tool named for its job is not reported.
real_tool = repo("real-tool", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n",
    "Tools/TemplateTool.gd": "extends RefCounted\n",
})
problems, _, counts = audit_entropy.check(real_tool)
check("a tool with `tmp` inside its name is not a scratch script",
      problems == [] and counts["scratch"] == 0, str(problems))


# a dead private probe left behind
dead_probe = repo("dead-probe", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n\n\n"
        "func _old_probe() -> int:\n\treturn 1\n"
    ),
})
problems, _, counts = audit_entropy.check(dead_probe)
check("a private function nothing references is a finding",
      len(problems) == 1 and "_old_probe" in problems[0], str(problems))
check("...naming the file and line it sits on",
      bool(problems) and problems[0].startswith("Core/Thing.gd:5"), str(problems))
check("...and the engine virtual `_ready` is never read as dead",
      "_ready" not in str(problems) and counts["private"] == 1, str(problems))

called_probe = repo("called-probe", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        "func _ready() -> void:\n\t_run()\n\tEventBus.turn_started.emit(1)\n\n\n"
        "func _run() -> void:\n\tpass\n"
    ),
})
problems, _, _ = audit_entropy.check(called_probe)
check("a private function called from its own file is not dead", problems == [], str(problems))

scene_probe = repo("scene-probe", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n\n\n"
        "func _on_button_pressed() -> void:\n\tpass\n"
    ),
    "Scenes/Hud.tscn": '[connection signal="pressed" from="Button" to="." method="_on_button_pressed"]\n',
})
problems, _, _ = audit_entropy.check(scene_probe)
check("a handler a scene connects is a caller, not dead code", problems == [], str(problems))

commented_probe = repo("commented-probe", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n\n\n"
        "func _old_probe() -> int:\n\treturn 1\n"
    ),
    "GDTest/ThingTest.gd": "# _old_probe used to be called here\n",
})
problems, _, _ = audit_entropy.check(commented_probe)
check("a private function named only in a comment is still dead",
      len(problems) == 1 and "_old_probe" in problems[0], str(problems))

masked_probe = repo("masked-probe", {
    "Data/json/features.json": flags(),
    "Managers/EventBus.gd": "signal turn_started(turn: int)\n",
    "Core/Thing.gd": (
        "func _ready() -> void:\n\tEventBus.turn_started.emit(1)\n\n\n"
        "func _old_probe() -> int:\n\treturn 1\n"
    ),
    "GDTest/SharedHelper.gd": "func _old_probe() -> int:\n\treturn 2\n",
})
problems, _, _ = audit_entropy.check(masked_probe)
check("a same-named test helper does not mask a dead runtime private",
      len(problems) == 1 and problems[0].startswith("Core/Thing.gd"), str(problems))


# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)

