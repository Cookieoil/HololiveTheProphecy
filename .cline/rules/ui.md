---
paths:
  - "Scenes/**"
  - "Shaders/**"
---

# UI and shaders

- Gate 13 (real input) is required for anything here, not optional: the recipe is
  `.agents/runbooks/ui-proof.md`.
- A `GDTest/` case must drive the gesture through `Tools/UiInteractionDriver.gd`; a
  `pressed.emit()` or a direct `_gui_input` call skips the engine hit test, so it proves
  nothing about a player being able to click it.
- Every icon is an authored `Texture2D` behind an `@export` slot: keep the placeholder
  `res://Scenes/BattleScene/Assets/icon.svg` until the hand-drawn one lands, and never draw a
  pixel mask in code - `set_pixel` in `Scenes/` is architecture-lint red.
- Prefer editing the `.gd` over hand-editing a complex `.tscn`, and never invent a `uid://`.
