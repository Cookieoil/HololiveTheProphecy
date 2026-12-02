# 0004. UI changes are proven with real input and pixels, not synthetic emits

- **Status:** Accepted
- **Decision:** a UI change is verified by (a) rendering it to PNGs and (b) driving it with
  real `InputEvent`s, never by calling `pressed.emit()` or a widget's `_gui_input` handler.

## Context

Every headless gate uses the dummy renderer, which rasterises nothing, so a layout or shader
regression is invisible to them. And a snapshot proves the screen *looks* right but cannot
prove a *click lands* — a backdrop left over the buttons, a hit box collapsed to nothing, or
a modal that never unblocks the board all look fine and are broken.

## Decision

`Tools/snapshot_runner.tscn` renders canonical screens to `reports/ui-snapshots/` under
real OpenGL with `--fixed-fps 60`, and `Tools/compare_snapshots.py` diffs two runs pixel by
pixel (the `Visual proof: required` line). `Tools/playtest_runner.tscn`, through
`Tools/UiInteractionDriver.gd`, sends real pointer and keyboard events at the coordinates a
player would aim at and reads each assertion back with `Viewport.gui_get_hovered_control()` —
the engine's own hit test.

Any change under `Scenes/` or `Shaders/` must run the playtest, read the step list, and lock
the gesture in a `GDTest/` case that pushes real input. `Tools/review_diff.gd` flags a test
that calls `pressed.emit()` / `_gui_input()` directly as `synthetic_ui_bypass`.

## Consequences

- Interaction bugs (occlusion, dead hit boxes) are caught, not green-lit by a passing test.
- A UI refactor can be proven to change nothing by comparing before/after snapshots.
- A hand-written widget test is more work, because it must go through the driver.

## Alternatives considered

- **Snapshot tests alone.** Rejected: they cannot see a click that never lands.
- **`pressed.emit()` in tests.** Rejected: it bypasses the hit test, which is exactly where
  the bug lives.
