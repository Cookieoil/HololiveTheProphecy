# Skill — verify

**Use when** you have written or changed behaviour and need to *prove* it works the way a
player would experience it, not merely that the gates are green. This is the "done means
proof" loop: run the product, watch it, and save what you watched so the next session
re-verifies it for free instead of trusting a memory.

The green gates (`Tools/preflight.ps1`) rasterise nothing and see no click. This skill is
the step between "the compiler is happy" and "I saw it work".

## Steps

1. **Name the feature in the player's words.** Open [`../feature-map.md`](../feature-map.md)
   and find the row. That gives you the owning scripts, the playtest targets and any
   scenario that already exists — so you verify the thing the report is about, not the
   nearest file you happened to open.

2. **Run what already exists.** If the row has a scenario, run it:
   ```powershell
   godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn -- --scenario Tools/scenarios/<NN>_<name>.txt
   ```
   Read the step list it prints and the `reports/ui-playtest/manifest.json` it writes. If a
   step fails, the change is wrong — fix the change, not the scenario.

3. **Play the new gesture before you write a test.** With no scenario yet, copy the closest
   one from `Tools/scenarios/` and aim at the row's targets (`Tools/PlaytestActions.gd`
   syntax: `click #NodeName`, `drag card:0 -> card:1`, `scrub slider:Music 0.75`,
   `key F1`, `assert_blocked #EndTurnButton`, `wait`, `shot`). Iterate until the steps read
   like what a player does.

4. **Capture the pixels if it moved.** For anything under `Scenes/` or `Shaders/`, render
   before and after and let the comparator decide instead of asserting:
   ```powershell
   godot ... --fixed-fps 60 ... res://Tools/snapshot_runner.tscn -- --output-dir reports/ui-snapshots/after
   python Tools/compare_snapshots.py --before reports/ui-snapshots/before --after reports/ui-snapshots/after --write-diff reports/ui-snapshots/diffs
   ```
   The table it prints is the `Visual proof: required` evidence.

5. **Keep the proof.** Save the scenario under `Tools/scenarios/` and lock the behaviour in
   a `GDTest/` case that pushes real input through `Tools/UiInteractionDriver.gd`
   (`GDTest/BattleScenePlaytestTest.gd` is the reference). A gesture nobody saved is a check
   nobody reruns — the whole point is that the *next* change re-verifies it automatically.

## Guardrails

- **Green gates are not the same as verified gates.** `pwsh -File Tools/verify_done.ps1 -Strict`
  is the check that the sweep still covers the bytes you are about to call done; the moment you
  edit anything after the sweep it says so, where memory would say "I already ran that".
- Never fake the input: `pressed.emit()` and a direct `_gui_input` call skip the engine's hit
  test, so a backdrop over the button stays invisible. `review_diff.gd` flags that as
  `synthetic_ui_bypass`.
- A screenshot taken on the same frame as a `hover` catches the tween at zero — leave a
  `wait` before a `shot` of anything that animates in.
- If the feature is behind a flag, verify it with the flag **on** (set
  `BattleScene.flag_overrides` or the entry in `Data/json/features.json`) and confirm the
  flag-off path is unchanged.
