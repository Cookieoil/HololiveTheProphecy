<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsRowChrome.gd` — `class_name SettingsRowChrome` extends `RefCounted`

`386` lines · [back to the map](../../../CODEBASE_MAP.md)

> Shared row chrome for the record-backed options pages. Graphics and Accessibility are two pages of one window, so a setting on either page has to be the same wi…

Sections: Constants · Public Methods · Private Methods

Constants:
- L20 `CONTROL_WIDTH: float = 190.0` — Every row's control column. One width for dropdowns, steppers and switches is what makes the right edge a single line instead of a ragged one.
- L21 `CAPTION_SIZE: int = 12`
- L22 `VALUE_SIZE: int = 12`
- L24 `CHECK_SIZE: Vector2 = Vector2(22.0, 22.0)` — A switch tall enough to be a real pointer target beside a 12 px caption.
- L25 `STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)`
- L26 `STEP_SEPARATION: int = 4`
- L27 `READOUT_SEPARATION: int = 8`
- L28 `ROW_SEPARATION: int = 6`
- L29 `CORNER_RADIUS: int = 0`
- L30 `BORDER_WIDTH: int = 1`
- L31 `CONTROL_STATES: Array[String]`
- L33 `CONTROL_BG: Color = HotkeysTabView.KEYCAP_BG`
- L34 `CONTROL_HOVER_BG: Color = HotkeysTabView.KEYCAP_HOVER_BG`
- L35 `CONTROL_PRESSED_BG: Color = HotkeysTabView.KEYCAP_PRESSED_BG`
- L36 `CONTROL_BORDER: Color = HotkeysTabView.KEYCAP_BORDER`
- L37 `CONTROL_ACTIVE_BORDER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER`
- L39 `CONTROL_DISABLED_BG: Color = Color(0.09, 0.10, 0.13, 1.0)` — An option the current choice has taken out of play reads as inert, not as broken.
- L40 `CONTROL_DISABLED_BORDER: Color = Color(0.24, 0.27, 0.32, 0.9)`
- L41 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L42 `CAPTION_COLOR: Color = HotkeysTabView.CAPTION_COLOR`
- L43 `VALUE_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L45 `INACTIVE_ALPHA: float = 0.4` — How far a control that is waiting on another setting is dimmed.
- L46 `STEP_PREV_TEXT: String = "<"`
- L47 `STEP_NEXT_TEXT: String = ">"`
- L50 `ARROW_INSET: float = 16.0` — Room a dropdown keeps on its right for the arrow it draws, so a long entry elides before the arrow instead of running underneath it.
- L53 `DESCRIPTION_HEIGHT: float = 18.0` — Height kept for the description strip under the tabs, so the footer never jumps as the strip fills and empties on hover.
- L56 `DESCRIPTION_FONT_SIZE: int = 12` — Read at the caption size, not smaller: the strip is the only place a row's help appears, so it has to be as legible as the row it explains rather than a footnot…
- L57 `DESCRIPTION_COLOR: Color = Color(0.80, 0.86, 0.94, 1.0)`
- L64 `SEGMENT_BAR_WIDTH: float = 232.0` — The gauge: a strip of mutually exclusive stops, one width each. Wider than a row's control column on purpose, because it is one control rather than five - five…
- L67 `SEGMENT_HEIGHT: float = 22.0` — Tall enough to match a switch beside a 12 px caption, so the gauge sits on the same line of the page as every other control rather than a few pixels taller than…
- L70 `SEGMENT_SEPARATION: int = 2` — A hairline between two stops. Wider and the strip reads as five buttons; none and the stop beside the lit one looks like part of it.
- L71 `SEGMENT_FONT_SIZE: int = 12`
- L74 `SEGMENT_ON_BG: Color = HotkeysTabView.BOLT_ON_BG` — A lit stop borrows the quick-cast chip's own "this toggle is on" tone, so a speed the player picked reads as the same kind of lit chip they already met on the H…
- L75 `SEGMENT_ON_BORDER: Color = HotkeysTabView.BOLT_ON_BORDER`
- L76 `SEGMENT_ON_COLOR: Color = HotkeysTabView.QUICK_CAST_ON_COLOR`

Public API:
- L83-84 `static add_section(page: VBoxContainer, title: String) -> Label` — Opens a group under a highlighted heading band, the way the Hotkeys page opens one above its tiles. The band and its gap live in HudOptionsChrome, so every page…
- L92-106 `static add_row(page: VBoxContainer, caption: String, tooltip: String) -> HBoxContainer` — Adds one setting row and returns it, so the caller puts its control in the column. The caption keeps the pointer (MOUSE_FILTER_PASS) instead of ignoring it: the…
- L115-121 `static make_check(tooltip: String) -> CheckBox` — An on/off switch for a row's control column. The project theme has no checkbox icons of its own, and the built-in unchecked box is drawn in the panel's own near…
- L130-146 `static make_segment_bar(row: HBoxContainer, tooltip: String, labels: Array[String], on_selected: Callable) -> Array[Button]` — A row of mutually exclusive stops of one width each - the Battle Speed gauge. Every stop is on screen at once (a stepper would hide the in-between stops behind…
- L155-161 `static make_dropdown(tooltip: String) -> CanvasDropdown` — A dropdown sized to the control column and wearing the same chrome as the switches. It is `CanvasDropdown` rather than an `OptionButton` because the engine's ow…
- L166-171 `static style_dropdown(dropdown: CanvasDropdown) -> void` — The dropdown's chrome: the control box every other row uses, with the right margin widened so the arrow `CanvasDropdown` draws has room of its own and a long en…
- L176-187 `static make_stepper(row: HBoxContainer, tooltip: String, on_prev: Callable, on_next: Callable) -> HBoxContainer` — The `<` value `>` control every cyclic option uses, added to `row` and returned with its arrows at child 0 and 2 and its value label at child 1.
- L191-199 `static make_step_button(text: String, tooltip: String, handler: Callable) -> Button` — One arrow of a stepper.
- L203-210 `static make_readout(width: float) -> Label` — A right-aligned value label, the same shape the Sound page gives its readouts.
- L217-228 `static wrap_scrollable(page: Control, title: String) -> ScrollContainer` — Wraps a page so its rows scroll instead of clipping when the window is short (150% UI scale on 720p leaves a viewport shorter than the options window, drawing r…
- L234-238 `static style_control(control: Control) -> void` — Gives a button-shaped control the panel's chrome, so it is the same surface as a keycap instead of a rounded widget from the built-in theme - and makes it a rea…
- L244-245 `static attach_focus_ring(control: Control) -> void` — Puts the window's focus ring on a control built outside this file - a slider, an icon button, the window's own footer - so every focusable thing in the window i…
- L251-264 `static make_description_strip() -> Label` — The one-line strip the options window shows the hovered or focused setting's help in. Drawn once by the window and filled by the page's own controls, so a hover…
- L268-275 `static show_description(strip: Label, payload: String) -> void` — Shows `payload`'s body - the line after its title - in the strip.
- L279-282 `static clear_description(strip: Label) -> void` — Empties the strip.
- L287-303 `static adopt_help(root: Node, strip: Label) -> void` — Routes every help-carrying control under `root` into the strip instead of a floating slab, so the pointer never opens a box over the row it is describing.

Private:
- L309-323 `_make_segment_stop`
- L326-335 `_style_segment`
- L338-343 `_segment_box`
- L346-353 `_make_value_label`
- L356-366 `_control_box`
- L369-376 `_control_fill`
- L379-384 `_control_edge`

Uses: CanvasDropdown, DebugMenuPopup, HotkeysTabView, HudOptionsChrome, HudTooltipOverlay
Used by: GDTest/ConvertButtonTest.gd, Scenes/HUD/AccessibilityTabView.gd, Scenes/HUD/CanvasDropdown.gd, Scenes/HUD/ConvertButton.gd, Scenes/HUD/DisplayRevertDialog.gd, Scenes/HUD/EndTurnButton.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/PauseMenuOverlay.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SoundTabView.gd
Loads: —

