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
- **Number before icon (`+N[icon]` / `-N[icon]`)** wherever a signed value sits in a row with
  its glyph (`FloatingCombatText`): add the `Label` first and the icon `TextureRect` second.
  A shield reading the player scans is the number they came for; never `[icon]+N`.
- **Pixel-crisp rails**: a 1px divider or tick (`UnitHealthBar._seam_rect` / `_tick_rect`) is a
  filled `draw_rect` on a `roundf()`-ed x with a whole-pixel width. An antialiased `draw_line`
  at a fractional x bleeds a grey column either side and reads as a thick blurred tick.
