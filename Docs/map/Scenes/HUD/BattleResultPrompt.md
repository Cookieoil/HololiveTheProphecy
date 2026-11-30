<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/BattleResultPrompt.gd` — `class_name BattleResultPrompt` extends `MarginContainer`

`179` lines · [back to the map](../../../CODEBASE_MAP.md)

> The end screen's action prompt, drawn the way big-budget menus do it: no box, no border and no fill at rest - just wide-tracked lettering flanked by two small d…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L12 `pressed`

Constants:
- L16 `LABEL_TEXT: String = "PLAY AGAIN"`
- L17 `FONT_SIZE: int = 15`
- L20 `GLYPH_SPACING: int = 6` — Letter spacing in pixels. The tracking is what makes the prompt read as typography instead of a form control.
- L22 `PAD_X: int = 34`
- L23 `PAD_Y: int = 13`
- L28 `WASH_COLS: int = 26` — The hover wash is painted as a coarse grid of rects, so both of its edges can fall off smoothly without a shader. Cheap, and only redrawn while the hover blend…
- L29 `WASH_ROWS: int = 5`
- L30 `WASH_PEAK: float = 0.42`
- L31 `WASH_PRESS_BOOST: float = 1.25`
- L32 `WASH_H_FEATHER: float = 0.26`
- L33 `WASH_V_FEATHER: float = 0.42`
- L35 `HOVER_TIME: float = 0.18`
- L37 `TEXT_REST: Color = Color(0.82, 0.85, 0.90, 0.90)`
- L38 `TEXT_HOVER: Color = Color(0.98, 0.95, 0.86, 1.0)`
- L39 `WASH_COLOR: Color = Color(0.02, 0.02, 0.03, 1.0)`

State:
- L44 `interactive: bool = true` — False while the cutscene is still playing: a disabled prompt takes no clicks.
- L48 `_label: Label`
- L49 `_font_variation: FontVariation`
- L50 `_hover_blend: float = 0.0`
- L51 `_hover_tween: Tween`
- L52 `_is_hovered: bool = false`
- L53 `_is_pressed: bool = false`

Public API:
- L87-93 `set_interactive(enabled: bool) -> void` — Gates the prompt: a disabled prompt takes no clicks and stops pointing.

Private:
- L58-82 `_init`
- L97-100 `_draw`
- L105-123 `_draw_wash`
- L126-137 `_set_hovered`
- L140-143 `_set_hover_blend`
- L146-149 `_kill_hover_tween`
- L153-155 `_on_mouse_entered`
- L158-161 `_on_mouse_exited`
- L164-177 `_gui_input`

Uses: AccessibilityProfile
Used by: GDTest/BattleEndTest.gd, Scenes/HUD/BattleResultOverlay.gd
Loads: —

