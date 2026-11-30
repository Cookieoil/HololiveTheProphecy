<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsRowChrome.gd` — `class_name SettingsRowChrome` extends `RefCounted`

`254` lines · [back to the map](../../../CODEBASE_MAP.md)

> Shared row chrome for the record-backed options pages. Graphics and Accessibility are two pages of one window, so a setting on either page has to be the same wi…

Sections: Constants · Public Methods · Private Methods

Constants:
- L20 `CONTROL_WIDTH: float = 190.0` — Every row's control column. One width for dropdowns, steppers and switches is what makes the right edge a single line instead of a ragged one.
- L21 `CAPTION_SIZE: int = 12`
- L22 `VALUE_SIZE: int = 12`
- L23 `SECTION_SIZE: int = HotkeysTabView.SECTION_FONT_SIZE`
- L25 `CHECK_SIZE: Vector2 = Vector2(22.0, 22.0)` — A switch tall enough to be a real pointer target beside a 12 px caption.
- L26 `STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)`
- L27 `STEP_SEPARATION: int = 4`
- L28 `READOUT_SEPARATION: int = 8`
- L29 `ROW_SEPARATION: int = 6`
- L30 `CORNER_RADIUS: int = 0`
- L31 `BORDER_WIDTH: int = 1`
- L32 `CONTROL_STATES: Array[String]`
- L34 `CONTROL_BG: Color = HotkeysTabView.KEYCAP_BG`
- L35 `CONTROL_HOVER_BG: Color = HotkeysTabView.KEYCAP_HOVER_BG`
- L36 `CONTROL_PRESSED_BG: Color = HotkeysTabView.KEYCAP_PRESSED_BG`
- L37 `CONTROL_BORDER: Color = HotkeysTabView.KEYCAP_BORDER`
- L38 `CONTROL_ACTIVE_BORDER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER`
- L40 `CONTROL_DISABLED_BG: Color = Color(0.09, 0.10, 0.13, 1.0)` — An option the current choice has taken out of play reads as inert, not as broken.
- L41 `CONTROL_DISABLED_BORDER: Color = Color(0.24, 0.27, 0.32, 0.9)`
- L42 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L43 `CAPTION_COLOR: Color = HotkeysTabView.CAPTION_COLOR`
- L44 `VALUE_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L46 `INACTIVE_ALPHA: float = 0.4` — How far a control that is waiting on another setting is dimmed.
- L47 `STEP_PREV_TEXT: String = "<"`
- L48 `STEP_NEXT_TEXT: String = ">"`
- L51 `ARROW_INSET: float = 16.0` — Room a dropdown keeps on its right for the arrow it draws, so a long entry elides before the arrow instead of running underneath it.

Public API:
- L56-63 `static add_section(page: VBoxContainer, title: String) -> Label` — Opens a group under a heading, the way the Hotkeys page opens one above its tiles.
- L71-84 `static add_row(page: VBoxContainer, caption: String, tooltip: String) -> HBoxContainer` — Adds one setting row and returns it, so the caller puts its control in the column. The caption keeps the pointer (MOUSE_FILTER_PASS) instead of ignoring it: the…
- L93-99 `static make_check(tooltip: String) -> CheckBox` — An on/off switch for a row's control column. The project theme has no checkbox icons of its own, and the built-in unchecked box is drawn in the panel's own near…
- L108-114 `static make_dropdown(tooltip: String) -> CanvasDropdown` — A dropdown sized to the control column and wearing the same chrome as the switches. It is `CanvasDropdown` rather than an `OptionButton` because the engine's ow…
- L119-124 `static style_dropdown(dropdown: CanvasDropdown) -> void` — The dropdown's chrome: the control box every other row uses, with the right margin widened so the arrow `CanvasDropdown` draws has room of its own and a long en…
- L129-140 `static make_stepper(row: HBoxContainer, tooltip: String, on_prev: Callable, on_next: Callable) -> HBoxContainer` — The `<` value `>` control every cyclic option uses, added to `row` and returned with its arrows at child 0 and 2 and its value label at child 1.
- L144-152 `static make_step_button(text: String, tooltip: String, handler: Callable) -> Button` — One arrow of a stepper.
- L156-163 `static make_readout(width: float) -> Label` — A right-aligned value label, the same shape the Sound page gives its readouts.
- L181-192 `static wrap_scrollable(page: Control, title: String) -> ScrollContainer` — Wraps a page so its rows scroll instead of being clipped when the window is shorter than they are. The UI-scale setting offers 150%, which on a 720p screen leav…
- L198-202 `static style_control(control: Control) -> void` — Gives a button-shaped control the panel's chrome, so it is the same surface as a keycap instead of a rounded widget from the built-in theme - and makes it a rea…
- L208-209 `static attach_focus_ring(control: Control) -> void` — Puts the window's focus ring on a control built outside this file - a slider, an icon button, the window's own footer - so every focusable thing in the window i…

Private:
- L214-221 `_make_value_label`
- L224-234 `_control_box`
- L237-244 `_control_fill`
- L247-252 `_control_edge`

Uses: CanvasDropdown, DebugMenuPopup, HotkeysTabView
Used by: Scenes/HUD/AccessibilityTabView.gd, Scenes/HUD/CanvasDropdown.gd, Scenes/HUD/DisplayRevertDialog.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SoundTabView.gd
Loads: —

