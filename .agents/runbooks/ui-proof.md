# Runbook — prove a UI change (pixels and input)

The headless gates rasterise nothing and cannot see a click. Two runners exist for the two
things they are blind to. **Required for any change under `Scenes/` or `Shaders/`.**

## 0. Layout invariants at more than one viewport — headless, every change

`GDTest/UiLayoutResolutionTest.gd` mounts the shipped battle scene and runs
`Tools/UiLayoutAudit.gd` at a 1280x720 and a 1920x1080 logical canvas
(`content_scale_size`): no visible button leaves the screen, no two sibling buttons overlap,
and no unwrapped label is wider than the panel holding it. It runs in the unit-test gate, so
a screen that only fits one resolution fails without a snapshot, a window, or a player
noticing a button they cannot reach.

## 1. Look at the pixels — snapshot

```powershell
godot --audio-driver Dummy --position '-4000,-4000' --fixed-fps 60 --path . res://Tools/snapshot_runner.tscn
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
godot --audio-driver Dummy --position '-4000,-4000' --fixed-fps 60 --path . res://Tools/playtest_runner.tscn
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
godot --audio-driver Dummy --position '-4000,-4000' --fixed-fps 60 --path . res://Tools/playtest_runner.tscn -- --screenshot opening.png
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
wait 24
shot step1.png
record end_turn 90 stride=3 watch=enemy:0
```

Three worked scripts live in `Tools/scenarios/` — copy one and edit it:

- `01_settings_window.txt` — open Settings, drag its header, scrub two channel sliders, mute
  one, cancel.
- `02_card_drag_and_end_turn.txt` — hover a card, cancel its drag, end the turn.
- `03_debug_palette.txt` — `F1`, move the palette, click a tab header, confirm the board
  behind it still takes clicks.

Run one with:

```powershell
godot --audio-driver Dummy --position '-4000,-4000' --fixed-fps 60 --path . res://Tools/playtest_runner.tscn -- --scenario Tools/scenarios/01_settings_window.txt
```

### Targets

Named the way a player sees them, not as a node tree: `#NodeName`, `$NodePath`, `card:N`,
`ally:N` / `enemy:N`, `orb:ally:N`, `slider:<Bus>`, `mute:<Bus>`,
`field:<Popup>:<property>` (e.g. `field:SettingsPopup:header`), and `@x,y` for a board point.

`drag_by <target> <dx,dy>` moves a panel by its header; `scrub slider:Music 0.75` puts a
slider at a normalised level. A screenshot taken on the same frame as a `hover` catches the
tween at zero — leave a `wait` before a `shot` of anything that animates in.

## 4. Record an animation — the trace, not the video

A video shows *that* something popped. It cannot say which frame, how far, or whether a Spine
clip was even advancing — and a 1-frame alpha snap is invisible at playback speed. So the capture
is a **trace**: `record <name> <frames> [stride=N] [watch=a,b]` samples **every** frame per
watched target into `reports/…/records/<name>/trace.json` (`r` rect in canvas space — a camera cut
moves it — plus `c`, the union of the visible children, `s` scale, `rot`, `a` alpha, `v` visible,
`z`, and the Spine clip name, playback time, length and loop flag), and writes one downscaled PNG
every `stride` frames. `watch` takes the same shorthands a gesture does (`card:0`, `enemy:1`,
`orb:ally:0`, `#NodeName`, `$NodePath` for a plain Node2D), so the row names what the player saw. A
`record` directly after a gesture starts on that gesture's own frame — the 24-frame settle is
skipped for exactly that pair, so `drag card:0 -> card:1` then `record merge 40 stride=1` catches
the merge.

A card's face lives in its own `SubViewport` (the supersampled `CardSurface`), so it is measured in
that surface's coordinates and is deliberately left out of `c`: the `FakeCard3D` warp has no
board-space rect to report. The card's hover lift, deal flight and merge pop happen on the visual
root outside it and are in `c`; a change the shader makes *inside* the face — a merge glow, the
flip — is what the captured PNGs are for.

A staged feature is A/B'd from the same command line instead of an edit to the runner:

```powershell
godot ... res://Tools/playtest_runner.tscn -- --scenario Tools/scenarios/02_card_drag_and_end_turn.txt --flag battle_parallax_stage=false
```

`--flag name=true|false` is repeatable and lands in `BattleScene.flag_overrides`; `manifest.json`
records the set the run resolved (`"flags"`) beside the overrides it was configured with
(`"forced_flags"`), so an override that never resolved is visible there rather than assumed. A
runner's own default set (`FORCED_FLAGS`) is filtered through the registry's kill switch first, so a
parked flag cannot be forced back on by a default - only by the `--flag` the capture states out loud.

Then `Tools/analyze_anim.py --record <dir>` reads it back and **names the breakage by frame**:
TELEPORT (a jump over a quarter of the window in one frame), ALPHA_POP, SCALE_POP, VISIBILITY,
FLICKER (hidden and back within 3 frames), STALL (a clip reporting itself without advancing),
CLIPPED (rests outside the window) and FROZEN (nothing moved at all — usually "the animation
never started"). A STALL is judged against the clip's recorded length: a **non-looping** clip
parked on its final frame has finished, not frozen, so it is not reported — while a freeze short
of the length, or in a looping clip, still is. It also prints each target's travel, peak px/frame
and settle frame, tiles the PNGs into one labelled `filmstrip.png` (finding frames marked `!` in
red), and `--mp4` writes `clip.mp4` when `ffmpeg` is installed.

Two readings the numbers cannot make on their own. `r` is canvas space, so a camera cut moves a
target: a `CLIPPED` on the last frame of a capture that ended **mid-shot** is a unit out of frame
*during* the cut, not stuck there — record long enough for the last beat to ease home (the `settles
fN` column says where that is) before treating it as a bug. And a `FROZEN` on a unit is only a
finding when something could have moved: with no Spine runtime in the build, `SpinePortrait` falls
back to a still image, so every unit target reads FROZEN and the PNGs are again the evidence.

```powershell
godot --audio-driver Dummy --position '-4000,-4000' --fixed-fps 60 --path . res://Tools/playtest_runner.tscn `
  -- --scenario Tools/scenarios/02_card_drag_and_end_turn.txt --output-dir res://reports/anim
python Tools/analyze_anim.py --record reports/anim/records/end_turn --mp4
```

Run these two commands as written: the record-anim MCP wrapper that used to bundle them was retired
with the other never-called wrappers, so the engine run and `Tools/analyze_anim.py` are the recipe.
`--flag battle_parallax_stage=false` on the first command is the override a `flags` entry used to
carry. Read the findings table first — a text-only answer with a frame number beats an image — and
open the filmstrip only when the question is what the pixels did.

