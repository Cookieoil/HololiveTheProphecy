# Runbook — prove a UI change (pixels and input)

The headless gates rasterise nothing and cannot see a click. Two runners exist for the two
things they are blind to. **Required for any change under `Scenes/` or `Shaders/`.**

## 1. Look at the pixels — snapshot

```powershell
godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/snapshot_runner.tscn
```

Renders nine canonical screens to `reports/ui-snapshots/` (real OpenGL, plus a
`manifest.json`): the seeded board, the ultimate callout, the debug palette, a charged orb
beside an enemy one roll from its Ultimate, a cast ripple with the flipped tooltip, a hand
caught mid-deal, and the victory cutscene. `--fixed-fps 60` pins the frame delta, so the
same code produces the same pixels every run (measured: 0 changed pixels across two runs).

Through the `repo` MCP server (`.agents/runbooks/repo-mcp.md`) this is one call instead of a
shell start: `repo_ui_snapshot` runs the capture and names every shot it wrote, so the frame
comes back as a path to `read_files` rather than a layout inferred from the control tree.
`label: "before"` captures into a branch directory and `compare_to: "before"` runs the diff
table in the same call.

### Prove a refactor changed nothing

Capture both sides and let the comparator decide instead of asserting:

```powershell
godot ... --fixed-fps 60 ... res://Tools/snapshot_runner.tscn -- --output-dir reports/ui-snapshots/before
# ...refactor...
godot ... --fixed-fps 60 ... res://Tools/snapshot_runner.tscn -- --output-dir reports/ui-snapshots/after
python Tools/compare_snapshots.py --before reports/ui-snapshots/before --after reports/ui-snapshots/after --write-diff reports/ui-snapshots/diffs
```

It prints changed pixels, the worst channel delta, the RMSE and the bounding box per screen,
writes a red-marked diff image per screen that moved, and exits `1` on any difference (both
thresholds default to `0`). Paste that table into the PR body — it is the
`Visual proof: required` line.

## 2. Play it — real input

```powershell
godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn
```

Drives the same seeded battle through `Tools/UiInteractionDriver.gd`: every step is a real
`InputEvent` at the coordinates a player would aim at, and every assertion reads
`Viewport.gui_get_hovered_control()`, the engine's own hit test. It asserts the consent gate
blocks the top bar and releases it, a hovered stat keeps its own hover, the Settings slider
is dragged with a pointer, `F1` opens the tester palette, a cancelled drag hands its card
back and a dropped card merges. Steps and every control's reachability go to
`reports/ui-playtest/manifest.json`; `-- --dump-ui` prints them.

### Take one frame to look at it yourself

```powershell
godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn -- --screenshot opening.png
```

Captures the board the run ended on — consent dismissed, the hand real and every step already
drawn — to `reports/ui-playtest/opening.png`, and prints the path. Read the image back
(`read_files` on that path) rather than inferring the layout from the control audit: a clipped
label or a panel over the board is visible in the frame and invisible in every assertion. For a
frame mid-gesture, put a `shot` step in a scenario instead.

**Lock the gesture in a `GDTest/` case** that pushes real input through the driver —
`GDTest/BattleScenePlaytestTest.gd` is the reference. Never call `pressed.emit()` or a
`_gui_input` handler directly: that shortcut hides an occlusion behind a green test.

## 3. Ad-hoc: play a scenario before writing a test

`-- --scenario <file>` runs an action script (`Tools/PlaytestActions.gd`):

```
click #SettingsButton
drag card:0 -> card:1
key F1
assert_blocked #EndTurnButton
wait 0.4
shot step1.png
```

Three worked scripts live in `Tools/scenarios/` — copy one and edit it:

- `01_settings_window.txt` — open Settings, drag its header, scrub two channel sliders, mute
  one, cancel.
- `02_card_drag_and_end_turn.txt` — hover a card, cancel its drag, end the turn.
- `03_debug_palette.txt` — `F1`, move the palette, click a tab header, confirm the board
  behind it still takes clicks.

Run one with:

```powershell
godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn -- --scenario Tools/scenarios/01_settings_window.txt
```

### Targets

Named the way a player sees them, not as a node tree: `#NodeName`, `$NodePath`, `card:N`,
`ally:N` / `enemy:N`, `orb:ally:N`, `slider:<Bus>`, `mute:<Bus>`,
`field:<Popup>:<property>` (e.g. `field:SettingsPopup:header`), and `@x,y` for a board point.

`drag_by <target> <dx,dy>` moves a panel by its header; `scrub slider:Music 0.75` puts a
slider at a normalised level. A screenshot taken on the same frame as a `hover` catches the
tween at zero — leave a `wait` before a `shot` of anything that animates in.
