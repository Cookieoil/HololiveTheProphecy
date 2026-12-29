---
paths:
  - "Scenes/**"
  - "Shaders/**"
  - "Core/Input/**"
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
- A **new** screen is a `.tscn` scene + a shared `Theme`, not 200 lines of `StyleBoxFlat.new()`/
  `Control.new()`: copy `Scenes/HUD/PauseMenuOverlay.tscn` on `Scenes/HUD/HudPanelTheme.tres`
  (`--diff` refuses a new `Scenes/` script with 15+ such calls). Prefer editing the `.gd` over a
  complex `.tscn`, never invent a `uid://`, and convert an existing popup only when you touch it.
- **Number before icon (`+N[icon]` / `-N[icon]`)** wherever a signed value sits in a row with
  its glyph (`FloatingCombatText`): add the `Label` first and the icon `TextureRect` second.
  A shield reading the player scans is the number they came for; never `[icon]+N`.
- **Pixel-crisp rails**: a 1px divider or tick (`UnitHealthBar._seam_rect` / `_tick_rect`) is a
  filled `draw_rect` on a `roundf()`-ed x with a whole-pixel width. An antialiased `draw_line`
  at a fractional x bleeds a grey column either side and reads as a thick blurred tick.
- **Hover tooltips are microcopy, not a manual.** `tooltip_text` is `Title\nBody` or
  `Title - Hotkey\nBody`: the title never repeats in the body, and the body says what the control
  does in the player's words instead of touring what it opens. English copy may run no line past
  48 characters and no body past 120 - `GDTest/HudTooltipTest.gd` holds the mounted top bar,
  options window and display dialog to it. The slab wraps a line past `HudTooltip.MAX_LINE_WIDTH`
  by the **measured** width of the interface font, never by a character count: a short CJK line is
  already wide, and a long line of narrow glyphs is not. A sentence that needs more room belongs in
  a page label or an inspection card (`SkillTooltipPopup`, `KeywordTooltipStack`), which wrap by
  design. Shipped shape: `"End Turn\nPass the turn to the enemy."` - not
  `"Menu\nPause the battle to open settings, give up or save and quit."`, which the gate refuses.
- **A tooltip is earned, not default.** Exactly four cases earn one: an icon with no visible
  word, hidden math or state (a status, a recipe, Convert's action-for-merge trade), a hidden
  constraint or disabled reason, or a non-obvious hotkey. A visible label, a sentence already
  printed beside it, an `X`/`Apply`/`Cancel`/`Restore Defaults`/`End Turn`, and every options
  row (its help reads in `SettingsPopup.show_description()`'s strip) carry none.
  Hover opens after `TooltipProfile.hover_delay_sec` (Normal 0.45 s, Relaxed 0.85 s, Instant is
  the slab as it shipped); hidden-state controls are capped at
  `HudTooltipOverlay.ESSENTIAL_MAX_DELAY_SEC` and mark themselves `TOOLTIP_ESSENTIAL_META`, so
  Minimal Tooltips keeps them and a Relaxed setting never slows a combat read.
