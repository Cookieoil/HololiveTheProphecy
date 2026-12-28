#!/usr/bin/env python3
"""Regression suite for Tools/check_plan.py - the Plan -> Act handoff contract.

    python Tools/check_plan_test.py

Why this exists: the linter's whole job is to refuse a plan a fast model would guess at, so both of
its failure directions are silent. Too lax and the handoff reads `OK` over the exact brief
(`add a fade`, a `TBD` duration, a box with no command) that made the implementer invent the design;
too eager and a planner learns to skip the check instead of filling the blank. Every rule is
therefore pinned with a passing plan, the one edit that breaks it, and the message that names it -
plus the template's own refusal, because a template that lints clean is a template nobody filled in.

The `Check:` pairing is pinned in the shape `Get-Checklist` (Tools/session_context.ps1) reads: an
indented line under its own box, never an unindented one two lines below.
"""

from __future__ import annotations

import importlib.util
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
SCRIPT = TOOLS / "check_plan.py"
TEMPLATE = TOOLS.parent / ".agents" / "templates" / "execution_plan.md"
WORK = Path(tempfile.mkdtemp(prefix="check-plan-test-"))

spec = importlib.util.spec_from_file_location("check_plan", SCRIPT)
check_plan = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_plan)

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def scratch(name: str) -> Path:
    """A checkout the plan's paths resolve against, built fresh per case."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    (root / "Scenes" / "HUD").mkdir(parents=True)
    (root / "GDTest").mkdir(parents=True)
    (root / "Core").mkdir(parents=True)
    (root / "Data" / "json").mkdir(parents=True)
    (root / "Scenes" / "HUD" / "EndTurnButton.gd").write_text(
        "\n".join(f"# line {number}" for number in range(1, 21)) + "\n", encoding="utf-8"
    )
    (root / "Core" / "Card.gd").write_text("\n".join("var x: int" for _ in range(30)) + "\n", encoding="utf-8")
    (root / "Core" / "GameState.gd").write_text("\n".join("var x: int" for _ in range(30)) + "\n", encoding="utf-8")
    (root / "GDTest" / "CardTest.gd").write_text("extends GdUnitTestSuite\n", encoding="utf-8")
    (root / "GDTest" / "BattleScenePlaytestTest.gd").write_text(
        'const DRIVER := preload("res://Tools/UiInteractionDriver.gd")\n', encoding="utf-8"
    )
    (root / "Data" / "json" / "features.json").write_text(
        '{"flags": {"hud_intro_fade": {"enabled": true, "rollout_percent": 100, "description": "fixture"}}}\n',
        encoding="utf-8",
    )
    return root


def run(plan: Path, root: Path, *arguments: str) -> tuple[int, str]:
    completed = subprocess.run(
        [sys.executable, str(SCRIPT), str(plan), "--root", str(root), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")


def verdict(text: str, root: Path, tier: str = "standard") -> tuple[list[str], int, int]:
    report = check_plan.check(text, root, tier)
    return [message for _, message in report.findings], report.steps, report.anchors


def named(messages: list[str], fragment: str) -> bool:
    return any(fragment in message for message in messages)


def edited(text: str, old: str, new: str) -> str:
    """One targeted change, so the case proves the rule and not the fixture's shape."""
    if old not in text:
        raise AssertionError(f"the fixture no longer contains {old!r}")
    return text.replace(old, new, 1)


PLAN = """# Plan: fade the battle chrome in

## Persona & Task

- **Persona:** senior Godot 4 UI engineer on the battle HUD
- **Task:** the hand and the Moxie rails fade in on the first turn instead of snapping on
- **Blast radius:** medium - the HUD chrome only
- **Reversibility:** two-way door
- **Feature flag:** hud_intro_fade

## Context & References

### Current Behaviour

- the chrome is at full alpha on the launch frame - `Scenes/HUD/EndTurnButton.gd:1-8`

### File Touch Map

| Action | Path | Responsibility | Anchor |
| --- | --- | --- | --- |
| EDIT | `Scenes/HUD/EndTurnButton.gd` | owns the plate alpha | `Scenes/HUD/EndTurnButton.gd:1-20` |
| CREATE | `GDTest/HudIntroFadeTest.gd` | locks the gesture through `Tools/UiInteractionDriver.gd` | - |

### Do Not Touch

- `Scenes/BattleScene/BattleScene.tscn` - its anchors are hand tuned

## Constraints

### Locked Values

- duration = 0.35 s - the user's answer
- curve = TRANS_CUBIC, EASE_OUT - matches HudIntroFade.gd

### Contracts

```gdscript
signal intro_finished
func play_intro_fade(duration: float) -> void
```

### Edge Cases

| State | Trigger | Guard | Next state | Side effect |
| --- | --- | --- | --- | --- |
| idle | scene reload | - | fading | alpha resets to 0 |
| fading | cancel pressed | input blocked | idle | alpha snaps to 1 |

## Output Format & Chain of Thought

1. Before each step, name the file and the edge-case row it covers.
2. Apply the steps in order and run each Check, then tick the box with its output.

## Steps

- [ ] the chrome fades in over 0.35 s
      Check: `pwsh -File Tools/run_test.ps1 -Suite HudIntroFadeTest`
- [ ] flag-off path unchanged
      Check: `pwsh -File Tools/run_test.ps1 -Suite BattleScenePlaytestTest`

## Out of Scope

- the victory overlay

## Open Questions
"""

ROOT = scratch("base")

messages, steps, anchors = verdict(PLAN, ROOT)
check("a filled standard plan is act-ready", messages == [], str(messages))
check("...and the report counts its steps and verified anchors", (steps, anchors) == (2, 2), f"{steps} steps, {anchors} anchors")

plan_file = ROOT / "PLAN.md"
plan_file.write_text(PLAN, encoding="utf-8")
code, out = run(plan_file, ROOT)
check("the CLI prints one OK line and exits 0", code == 0 and "act-ready" in out, out)
check("...naming the tier, so the reader knows the table was required", "standard" in out, out)
check("the micro tier accepts the same text", run(plan_file, ROOT, "--tier", "micro")[0] == 0, "")

messages, _, _ = verdict(edited(PLAN, "## Steps", "## Outcomes"), ROOT)
check("a missing section is named rather than assumed", named(messages, "missing `## Steps`"), str(messages))
messages, _, _ = verdict(edited(PLAN, "## Constraints", "## Notes"), ROOT)
check("...and so is a renamed Constraints section", named(messages, "missing `## Constraints`"), str(messages))
messages, _, _ = verdict(edited(PLAN, "### Do Not Touch", "### Notes"), ROOT)
check("a missing sub-block is named", named(messages, "missing `### Do Not Touch`"), str(messages))

messages, _, _ = verdict(edited(PLAN, "duration = 0.35 s - the user's answer", "duration = TBD"), ROOT)
check("a deferred value (`TBD`) is refused, because the implementer would choose it", named(messages, "`tbd`"), str(messages))
messages, _, _ = verdict(edited(PLAN, "senior Godot 4 UI engineer on the battle HUD", "<role>"), ROOT)
check("an unfilled `<blank>` is refused", named(messages, "`<role>`"), str(messages))
messages, _, _ = verdict(edited(PLAN, "** medium - the HUD chrome only", "** huge - everything"), ROOT)
check("a blast radius outside the tool's tiers is refused", named(messages, "Blast radius"), str(messages))

messages, _, _ = verdict(
    edited(PLAN, "      Check: `pwsh -File Tools/run_test.ps1 -Suite HudIntroFadeTest`",
           "Check: `pwsh -File Tools/run_test.ps1 -Suite HudIntroFadeTest`"),
    ROOT,
)
check("an unindented `Check:` belongs to no box, exactly as Get-Checklist reads it",
      named(messages, "no indented `Check:`"), str(messages))
fenced = PLAN.replace(
    "## Out of Scope\n\n- the victory overlay",
    "## Out of Scope\n\n```\n- [ ] a sample nobody meant\n```\n\n- the victory overlay",
)
messages, steps, _ = verdict(fenced, ROOT)
check("a box inside a fence is not a step", messages == [] and steps == 2, f"{steps} steps, {messages}")

messages, _, _ = verdict(edited(PLAN, "| EDIT | `Scenes/HUD/EndTurnButton.gd` |", "| EDIT | `Scenes/HUD/Missing.gd` |"), ROOT)
check("an EDIT of a path that is not there is refused as a guess", named(messages, "does not exist"), str(messages))
existing = ROOT / "GDTest" / "ExistingTest.gd"
existing.write_text("extends Node\n", encoding="utf-8")
messages, _, _ = verdict(edited(PLAN, "`GDTest/HudIntroFadeTest.gd`", "`GDTest/ExistingTest.gd`"), ROOT)
check("a CREATE of a file that already exists is refused, so a stale plan cannot pass",
      named(messages, "already exists"), str(messages))
existing.unlink()
messages, _, _ = verdict(edited(PLAN, "`Scenes/HUD/EndTurnButton.gd:1-20`", "`Scenes/HUD/EndTurnButton.gd:1-99`"), ROOT)
check("an anchor past the end of its file is refused", named(messages, "outside the file's 20 lines"), str(messages))

messages, _, _ = verdict(edited(PLAN, "- [ ] flag-off path unchanged", "- [ ] the last step"), ROOT)
check("a declared flag with no flag-off step is refused", named(messages, "flag-off path is unchanged"), str(messages))
messages, _, _ = verdict(edited(PLAN, "** hud_intro_fade", "** none"), ROOT)
check("...while `Feature flag: none` needs no flag-off step", messages == [], str(messages))
ui = edited(PLAN, "pwsh -File Tools/run_test.ps1 -Suite HudIntroFadeTest", "pwsh -File Tools/quick_check.ps1")
ui = edited(ui, "pwsh -File Tools/run_test.ps1 -Suite BattleScenePlaytestTest", "pwsh -File Tools/quick_check.ps1")
messages, _, _ = verdict(ui, ROOT)
check("a player-facing edit with no real-input proof is refused before act mode (gate 13)",
      named(messages, "gate 13"), str(messages))
core = edited(PLAN, "`Scenes/HUD/EndTurnButton.gd`", "`Core/Card.gd`")
core = edited(core, "`Scenes/HUD/EndTurnButton.gd:1-20`", "`Core/Card.gd:1-10`")
core = edited(core, "`Scenes/HUD/EndTurnButton.gd:1-8`", "`Core/Card.gd:1-8`")
messages, _, _ = verdict(core, ROOT)
check("...while a core-only change needs no such proof", messages == [], str(messages))

micro_core = core[:core.index("### Edge Cases")] + core[core.index("## Output Format"):]
messages, _, _ = verdict(micro_core, ROOT, "micro")
check("a micro plan touching Core/ still owes the edge-case table",
      named(messages, "must carry the `### Edge Cases` table even at `--tier micro`"), str(messages))
messages, _, _ = verdict(micro_core, ROOT)
check("...and a standard plan without the table is refused for the same reason",
      named(messages, "must carry the `### Edge Cases` table"), str(messages))

save_plan = edited(core, "`Core/Card.gd`", "`Core/GameState.gd`")
save_plan = edited(save_plan, "`Core/Card.gd:1-10`", "`Core/GameState.gd:1-10`")
save_plan = edited(save_plan, "`Core/Card.gd:1-8`", "`Core/GameState.gd:1-8`")
messages, _, _ = verdict(save_plan, ROOT)
check("a GameState plan needs an edge-case row naming the save/load round-trip",
      named(messages, "save/load round-trip"), str(messages))
save_rows = save_plan.replace(
    "| idle | scene reload | - | fading | alpha resets to 0 |",
    "| idle | save then load | - | fading | the field survives the round-trip |",
)
messages, _, _ = verdict(save_rows, ROOT)
check("...and naming the round-trip row clears the finding",
      not named(messages, "save/load round-trip"), str(messages))

no_cancel = PLAN.replace("cancel pressed", "click elsewhere")
messages, _, _ = verdict(no_cancel, ROOT)
check("a Scenes/ plan needs an edge-case row naming cancel or abort",
      named(messages, "cancel/abort or close"), str(messages))

messages, _, _ = verdict(PLAN + "- is the curve right?\n", ROOT)
check("a non-empty Open Questions is refused, so a guess cannot hide in it",
      named(messages, "Open Questions` still holds"), str(messages))
messages, _, _ = verdict(PLAN.replace("## Open Questions\n", ""), ROOT)
check("...and its absence is refused at the standard tier", named(messages, "missing `## Open Questions`"), str(messages))

micro = PLAN[:PLAN.index("### Edge Cases")] + PLAN[PLAN.index("## Output Format"):]
micro = micro[:micro.index("## Open Questions")]
messages, _, _ = verdict(micro, ROOT)
check("the standard tier requires the edge-case table", named(messages, "missing `### Edge Cases`"), str(messages))
messages, _, _ = verdict(micro, ROOT, "micro")
check("...and the micro tier drops only that table", messages == [], str(messages))
short_rows = edited(PLAN, "| fading | cancel pressed | input blocked | idle | alpha snaps to 1 |\n", "")
messages, _, _ = verdict(short_rows, ROOT)
check("a one-row table is refused, because one row is not the edge cases", named(messages, "at least 2 rows"), str(messages))
narrow = edited(PLAN, "| idle | scene reload | - | fading | alpha resets to 0 |", "| idle | reload | fading |")
messages, _, _ = verdict(narrow, ROOT)
check("a row that lost a column is refused", named(messages, "columns"), str(messages))

shadow = edited(PLAN, "```gdscript\nsignal intro_finished", "```gdscript\n## Example\nsignal intro_finished")
messages, _, _ = verdict(shadow, ROOT)
check("a `## ` line inside a fence does not end the section above it", messages == [], str(messages))
fenced_todo = edited(PLAN, "signal intro_finished", "# TODO: rename\nsignal intro_finished")
messages, _, _ = verdict(fenced_todo, ROOT)
check("a `TODO` inside a fence belongs to the sample, not the plan", messages == [], str(messages))
fenced_anchor = edited(PLAN, "signal intro_finished", "# see `Scenes/HUD/EndTurnButton.gd:1-99`\nsignal intro_finished")
messages, _, anchors = verdict(fenced_anchor, ROOT)
check("a heading and a `path:range` inside a fence are the sample, not a citation",
      messages == [] and anchors == 2, f"{anchors} anchors, {messages}")
fenced_code = edited(PLAN, "signal intro_finished\nfunc play_intro_fade(duration: float) -> void", "if a<b and b>0:\n    pass")
messages, _, _ = verdict(fenced_code, ROOT)
check("a comparison inside a fence is code, not an unfilled blank", messages == [], str(messages))
inline = edited(PLAN, "- the victory overlay", "- the `a<b and b>0` guard")
messages, _, _ = verdict(inline, ROOT)
check("...and inside backticks it is prose about code", messages == [], str(messages))
empty_fence = edited(PLAN, "```gdscript\nsignal intro_finished\nfunc play_intro_fade(duration: float) -> void\n```", "```\n```")
messages, _, _ = verdict(empty_fence, ROOT)
check("an empty fence carries no contract", named(messages, "empty `Contracts`"), str(messages))

messages, _, _ = verdict(edited(PLAN, "- **Persona:** senior Godot 4 UI engineer on the battle HUD", "- **Persona:**"), ROOT)
check("an empty `**Persona:**` is refused instead of reading as `**`",
      named(messages, "no `Persona:`") and not named(messages, "`**`"), str(messages))
messages, _, _ = verdict(edited(PLAN, "- **Persona:** senior", "- **Persona**: senior"), ROOT)
check("a label whose colon sits outside the bold is read", messages == [], str(messages))
messages, _, _ = verdict(edited(PLAN, "- the victory overlay", "- the mastodon overlay"), ROOT)
check("a word that merely contains `todo` is prose, not a deferred decision", messages == [], str(messages))

overlap = edited(PLAN, "- `Scenes/BattleScene/BattleScene.tscn` - its anchors are hand tuned", "- `Scenes/HUD/EndTurnButton.gd` - its anchors are hand tuned")
messages, _, _ = verdict(overlap, ROOT)
check("a path in both `Do Not Touch` and the touch map is refused", named(messages, "cannot obey both"), str(messages))
messages, _, _ = verdict(edited(PLAN, "| EDIT | `Scenes/HUD/EndTurnButton.gd` |", "| FROBNICATE | `Scenes/HUD/EndTurnButton.gd` |"), ROOT)
check("an invented action verb is refused", named(messages, "is not an action"), str(messages))
messages, _, _ = verdict(edited(PLAN, "| EDIT | `Scenes/HUD/EndTurnButton.gd` |", "| `EDIT` | `Scenes/HUD/EndTurnButton.gd` |"), ROOT)
check("...while a backticked verb is read as the verb it names", messages == [], str(messages))
messages, _, _ = verdict(edited(PLAN, "| CREATE | `GDTest/HudIntroFadeTest.gd` | locks the gesture through `Tools/UiInteractionDriver.gd` | - |", "| DELETE | `GDTest/Gone.gd` | drops a test | - |"), ROOT)
check("a `DELETE` of a file that is not there is refused", named(messages, "does not exist"), str(messages))
messages, _, _ = verdict(edited(PLAN, "| EDIT | `Scenes/HUD/EndTurnButton.gd` |", "| EDIT | `../../outside.gd` |"), ROOT)
check("a path that climbs out of the checkout is refused", named(messages, "outside the checkout"), str(messages))
duplicate = edited(PLAN, "`Scenes/HUD/EndTurnButton.gd:1-20`", "`Scenes/HUD/EndTurnButton.gd:1-99`")
messages, _, _ = verdict(duplicate, ROOT)
check("a stale range is reported once, not once per section that mentions it",
      sum("outside the file's 20 lines" in message for message in messages) == 1, str(messages))
messages, _, _ = verdict(edited(PLAN, " - `Scenes/HUD/EndTurnButton.gd:1-8`", ""), ROOT)
check("a `Current Behaviour` with no anchor is a guess",
      named(messages, "cites no `path:start-end` anchor"), str(messages))

moved = PLAN.replace(
    "- [ ] the chrome fades in over 0.35 s\n      Check: `pwsh -File Tools/run_test.ps1 -Suite HudIntroFadeTest`\n"
    "- [ ] flag-off path unchanged\n      Check: `pwsh -File Tools/run_test.ps1 -Suite BattleScenePlaytestTest`\n",
    "",
).replace("## Out of Scope\n\n", "## Out of Scope\n\n- [ ] a box someone left here\n      Check: `pwsh -File Tools/run_test.ps1 -Suite CardTest`\n\n")
messages, open_steps, _ = verdict(moved, ROOT)
check("a box outside `## Steps` is not a step", named(messages, "no `- [ ]` box") and open_steps == 0,
      f"{open_steps} steps, {messages}")
messages, _, _ = verdict(edited(PLAN, "- [ ] flag-off path unchanged", "- [ ] flag offset tuned"), ROOT)
check("`flag offset` does not stand in for the flag-off path", named(messages, "flag-off path is unchanged"), str(messages))
messages, _, _ = verdict(edited(PLAN, "- [ ] flag-off path unchanged", "- [ ] the intro plays with hud_intro_fade=false"), ROOT)
check("...while an invocation with `=false` proves it", messages == [], str(messages))
messages, _, _ = verdict(edited(PLAN, "** hud_intro_fade", "** hud_intro_fadee"), ROOT)
check("a flag missing from features.json is refused, because an unknown flag is off",
      named(messages, "not in Data/json/features.json"), str(messages))
staged = edited(
    edited(PLAN, "** hud_intro_fade", "** hud_intro_fadee"),
    "| CREATE | `GDTest/HudIntroFadeTest.gd` | locks the gesture through `Tools/UiInteractionDriver.gd` | - |",
    "| CREATE | `GDTest/HudIntroFadeTest.gd` | locks the gesture through `Tools/UiInteractionDriver.gd` | - |\n"
    "| EDIT | `Data/json/features.json` | stages `hud_intro_fadee` at 100% | - |",
)
messages, _, _ = verdict(staged, ROOT)
check("a `Data/json/` edit with no validator step is refused, so gate 1 cannot arrive unplanned",
      named(messages, "is game data"), str(messages))
validated = edited(
    staged,
    "      Check: `pwsh -File Tools/run_test.ps1 -Suite BattleScenePlaytestTest`",
    "      Check: `pwsh -File Tools/run_test.ps1 -Suite BattleScenePlaytestTest`\n"
    "- [ ] the data still validates\n"
    "      Check: `pwsh -File Tools/run_godot.ps1 --headless --path . res://Tools/validator.tscn -- --strict`",
)
messages, _, _ = verdict(validated, ROOT)
check("...and the plan that stages it by editing features.json and running the validator is accepted",
      messages == [], str(messages))

core_only = PLAN.replace("-Suite HudIntroFadeTest", "-Suite CardTest").replace("-Suite BattleScenePlaytestTest", "-Suite CardTest")
core_only = core_only.replace("locks the gesture through `Tools/UiInteractionDriver.gd`", "a plain helper test")
messages, _, _ = verdict(core_only, ROOT)
check("a pure-Core suite is not gate 13 proof for a player-facing edit", named(messages, "gate 13"), str(messages))
planned_only = edited(PLAN, "Check: `pwsh -File Tools/run_test.ps1 -Suite BattleScenePlaytestTest`", "Check: `pwsh -File Tools/quick_check.ps1`")
messages, _, _ = verdict(planned_only, ROOT)
check("a suite this plan creates, whose row names the driver, is gate 13 proof", messages == [], str(messages))
on_disk = edited(PLAN, "locks the gesture through `Tools/UiInteractionDriver.gd`", "a plain helper test")
on_disk = edited(on_disk, "Check: `pwsh -File Tools/run_test.ps1 -Suite HudIntroFadeTest`", "Check: `pwsh -File Tools/run_test.ps1 -Suite CardTest`")
messages, _, _ = verdict(on_disk, ROOT)
check("...and so is an existing suite whose own script drives the driver", messages == [], str(messages))
windows = PLAN.replace("-Suite HudIntroFadeTest", "-Suite CardTest")
windows = windows.replace("-Suite BattleScenePlaytestTest", "-Suite CardTest")
windows = windows.replace("locks the gesture through `Tools/UiInteractionDriver.gd`", "a plain helper test")
windows = windows.replace("| EDIT | `Scenes/HUD/EndTurnButton.gd` | owns the plate alpha | `Scenes/HUD/EndTurnButton.gd:1-20` |",
                          r"| EDIT | `Scenes\HUD\EndTurnButton.gd` | owns the plate alpha | - |")
messages, _, _ = verdict(windows, ROOT)
check("a Windows path still reaches gate 13, so the separator cannot bypass it", named(messages, "gate 13"), str(messages))

template_text = TEMPLATE.read_text(encoding="utf-8")
template_messages, _, _ = verdict(template_text, TOOLS.parent)
check("the shipped template is refused, because a fenced sample is not a plan",
      bool(template_messages), str(template_messages[:3]))
block = template_text.split("````markdown", 1)[1].split("````", 1)[0]
block_messages, _, _ = verdict(block, TOOLS.parent)
check("...and the block it hands a planner is refused until every blank is filled in",
      bool(block_messages) and named(block_messages, "unfilled blank"), str(block_messages[:3]))

mixed = edited(
    PLAN,
    "| EDIT | `Scenes/HUD/EndTurnButton.gd` | owns the plate alpha | `Scenes/HUD/EndTurnButton.gd:1-20` |",
    "| EDIT | `Scenes/HUD/EndTurnButton.gd` | owns the plate alpha | `Scenes/HUD/EndTurnButton.gd:1-20` |\n"
    "| EDIT | `Core/Card.gd` | the draw pile | `Core/Card.gd:1-10` |\n"
    "| DELETE | `GDTest/CardTest.gd` | drops the old suite | - |",
)
messages, _, _ = verdict(mixed, ROOT, "micro")
check("three files under `--tier micro` is refused, because micro is one or two",
      named(messages, "takes one or two files"), str(messages))
messages, _, _ = verdict(mixed, ROOT)
check("...while the same three files are a standard-tier plan", messages == [], str(messages))

fenced_behaviour = edited(
    PLAN,
    "- the chrome is at full alpha on the launch frame - `Scenes/HUD/EndTurnButton.gd:1-8`",
    "```gdscript\nvar alpha: float = 1.0  # see `Scenes/HUD/EndTurnButton.gd:1-8`\n```\n- the chrome snaps on",
)
messages, _, _ = verdict(fenced_behaviour, ROOT)
check("an anchor that only exists inside a fence does not describe the current behaviour",
      named(messages, "cites no `path:start-end` anchor"), str(messages))

anchored_protect = edited(PLAN, "- `Scenes/BattleScene/BattleScene.tscn` - its anchors are hand tuned",
                          "- `Scenes/HUD/EndTurnButton.gd:1-8` - its anchors are hand tuned")
messages, _, _ = verdict(anchored_protect, ROOT)
check("a protected range of a file the plan edits is still a contradiction",
      named(messages, "cannot obey both"), str(messages))
bare_protect = edited(PLAN, "- `Scenes/BattleScene/BattleScene.tscn` - its anchors are hand tuned",
                      "- Scenes/HUD/EndTurnButton.gd - its anchors are hand tuned")
messages, _, _ = verdict(bare_protect, ROOT)
check("...and so is a protected path written without backticks", named(messages, "cannot obey both"), str(messages))

lowered = PLAN.replace("-Suite HudIntroFadeTest", "-suite HudIntroFadeTest")
lowered = lowered.replace("-Suite BattleScenePlaytestTest", "-suite BattleScenePlaytestTest")
messages, _, _ = verdict(lowered, ROOT)
check("PowerShell matches `-suite` without case, so a lowercase proof still counts (gate 13)",
      messages == [], str(messages))
quoted = edited(PLAN, "-Suite BattleScenePlaytestTest", "-Suite 'BattleScenePlaytestTest'")
messages, _, _ = verdict(quoted, ROOT)
check("a quoted suite name is read as the suite it names", messages == [], str(messages))

token_mention = edited(PLAN, "- the victory overlay", "- the `todo` token the parser skips")
messages, _, _ = verdict(token_mention, ROOT)
check("a vague word named in inline code is prose about the code, not a deferred decision",
      messages == [], str(messages))

directory_edit = edited(
    PLAN,
    "| EDIT | `Scenes/HUD/EndTurnButton.gd` | owns the plate alpha | `Scenes/HUD/EndTurnButton.gd:1-20` |",
    "| EDIT | `Scenes/HUD` | owns the plate alpha | - |",
)
messages, _, _ = verdict(directory_edit, ROOT)
check("an `EDIT` of a directory is refused, because a directory is not a file",
      named(messages, "is a directory, not a file"), str(messages))
twice = edited(
    PLAN,
    "| CREATE | `GDTest/HudIntroFadeTest.gd` | locks the gesture through `Tools/UiInteractionDriver.gd` | - |",
    "| CREATE | `GDTest/HudIntroFadeTest.gd` | locks the gesture through `Tools/UiInteractionDriver.gd` | - |\n"
    "| EDIT | `Scenes/HUD/EndTurnButton.gd` | a second owner | - |",
)
messages, _, _ = verdict(twice, ROOT)
check("the same path on two touch-map rows is refused, so one file has one verb",
      named(messages, "is on two touch-map rows"), str(messages))
ownerless = edited(PLAN, "| owns the plate alpha |", "|  |")
messages, _, _ = verdict(ownerless, ROOT)
check("a touch-map row with no responsibility is refused", named(messages, "has no responsibility"), str(messages))

phased = edited(PLAN, "## Steps\n", "## Steps\n\n### Phase 1\n")
messages, steps, _ = verdict(phased, ROOT)
check("a `### Phase 1` sub-heading inside `## Steps` does not empty the step list",
      messages == [] and steps == 2, f"{steps} steps, {messages}")
nested_fence = edited(
    PLAN,
    "```gdscript\nsignal intro_finished\nfunc play_intro_fade(duration: float) -> void\n```",
    "````markdown\n```gdscript\n## not a heading\nsignal intro_finished\n```\n````",
)
messages, _, _ = verdict(nested_fence, ROOT)
check("a ```` block may quote ``` and a `## ` line inside it, without ending the section",
      messages == [], str(messages))
tilde = edited(
    PLAN,
    "## Steps\n\n",
    "## Steps\n\n~~~\n- [ ] a sample nobody meant\n      Check: `pwsh -File Tools/quick_check.ps1`\n~~~\n\n",
)
messages, steps, _ = verdict(tilde, ROOT)
check("a `~~~` fence hides its boxes exactly as a ``` one does",
      messages == [] and steps == 2, f"{steps} steps, {messages}")

flagged = edited(PLAN, "** hud_intro_fade", "** `hud_intro_fade` — gated in the HUD")
messages, _, _ = verdict(flagged, ROOT)
check("a flag named with a note after it is read as the flag, not the note", messages == [], str(messages))
messages, _, _ = verdict(edited(PLAN, "** hud_intro_fade", "** none - a small visual tweak"), ROOT)
check("`none - a note` with an ASCII hyphen still means no flag", messages == [], str(messages))

line_anchor = edited(PLAN, "`Scenes/HUD/EndTurnButton.gd:1-8`", "`Scenes/HUD/EndTurnButton.gd:8`")
messages, _, anchors = verdict(line_anchor, ROOT)
check("a one-line anchor is verified like a range", messages == [] and anchors == 2,
      f"{anchors} anchors, {messages}")
line_past = edited(PLAN, "`Scenes/HUD/EndTurnButton.gd:1-8`", "`Scenes/HUD/EndTurnButton.gd:99`")
messages, _, _ = verdict(line_past, ROOT)
check("...and a one-line anchor past the end of the file is refused",
      named(messages, "outside the file's 20 lines"), str(messages))

absent_code, absent_out = run(ROOT / "absent.md", ROOT)
check("a plan that is not there is exit 2, not a pass", absent_code == 2, absent_out)
check("an unknown tier is exit 2 rather than a silently weaker check", run(plan_file, ROOT, "--tier", "huge")[0] == 2, "")
bad = ROOT / "bad.md"
bad.write_text(edited(PLAN, "duration = 0.35 s - the user's answer", "duration = TBD"), encoding="utf-8")
bad_code, bad_out = run(bad, ROOT)
check("a refused plan exits 1 and names the file and line",
      bad_code == 1 and f"{bad}:" in bad_out and "`tbd`" in bad_out, bad_out)
check("...and the last line counts the findings instead of implying success",
      "finding(s)" in bad_out, bad_out)


failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)



