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
- Prefer editing the `.gd` over hand-editing a complex `.tscn`, and never invent a `uid://`.
