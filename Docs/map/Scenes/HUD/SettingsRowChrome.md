<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsRowChrome.gd` — `class_name SettingsRowChrome` extends `RefCounted`

`287` lines · [back to the map](../../../CODEBASE_MAP.md)

> Shared row layout for the record-backed options pages. Graphics and Accessibility are two pages of one window, so a setting on either page has to be the same wi…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L19 `CONTROL_WIDTH: float = 190.0` — Every row's control column. One width for dropdowns, steppers and switches is what makes the right edge a single line instead of a ragged one.
- L21 `CHECK_SIZE: Vector2 = Vector2(22.0, 22.0)` — A switch tall enough to be a real pointer target beside a 12 px caption.
- L22 `STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)`
- L23 `STEP_SEPARATION: int = 4`
- L24 `READOUT_SEPARATION: int = 8`
- L25 `ROW_SEPARATION: int = 6`
- L27 `INACTIVE_ALPHA: float = 0.4` — How far a control that is waiting on another setting is dimmed.
- L28 `STEP_PREV_TEXT: String = "<"`
- L29 `STEP_NEXT_TEXT: String = ">"`
- L36 `SEGMENT_BAR_WIDTH: float = 232.0` — The gauge: a strip of mutually exclusive stops, one width each. Wider than a row's control column on purpose, because it is one control rather than five - five…
- L39 `SEGMENT_HEIGHT: float = 22.0` — Tall enough to match a switch beside a 12 px caption, so the gauge sits on the same line of the page as every other control rather than a few pixels taller than…
- L42 `SEGMENT_SEPARATION: int = 2` — A hairline between two stops. Wider and the strip reads as five buttons; none and the stop beside the lit one looks like part of it.
- L48 `SECTION_GAP: int = 4` — Vertical space above a heading that does not open the page. A VBoxContainer has one separation for every child, so the wider gap between groups is its own node…
- L50 `PAGE_SEPARATION: int = 4` — The gap between the bands, rows and switches on one options page.
- L54 `GRABBER_RADIUS: float = 6.5` — The slider handle. A disc drawn at full alpha, since the engine's own grabber art is semi-transparent and the panel showed through the one control the player is…
- L55 `GRABBER_COLOR: Color = UiPalette.READOUT_COLOR`
- L56 `GRABBER_HIGHLIGHT: Color = Color(1.0, 1.0, 1.0)`
- L57 `GRABBER_DISABLED: Color = Color(0.42, 0.47, 0.54)`
- L58 `GRABBER_RIM: Color = Color(0.05, 0.07, 0.10)`

State:
- L62 `_grabber_textures: Dictionary = {}`

Public API:
- L70-84 `static add_section(page: VBoxContainer, title: String) -> Label` — Opens a group under a highlighted heading band, the way the Hotkeys page opens one above its tiles. The band and its gap live here, so every page of the window…
- L92-105 `static add_row(page: VBoxContainer, caption: String, tooltip: String) -> HBoxContainer` — Adds one setting row and returns it, so the caller puts its control in the column. The caption keeps the pointer (MOUSE_FILTER_PASS) instead of ignoring it: the…
- L114-122 `static make_check(tooltip: String) -> CheckBox` — An on/off switch for a row's control column. The project theme has no checkbox icons of its own, and the built-in unchecked box is drawn in the panel's own near…
- L131-147 `static make_segment_bar(row: HBoxContainer, tooltip: String, labels: Array[String], on_selected: Callable) -> Array[Button]` — A row of mutually exclusive stops of one width each - the Battle Speed gauge. Every stop is on screen at once (a stepper would hide the in-between stops behind…
- L156-164 `static make_dropdown(tooltip: String) -> CanvasDropdown` — A dropdown sized to the control column and wearing the same chrome as the switches. It is `CanvasDropdown` rather than an `OptionButton` because the engine's ow…
- L169-180 `static make_stepper(row: HBoxContainer, tooltip: String, on_prev: Callable, on_next: Callable) -> HBoxContainer` — The `<` value `>` control every cyclic option uses, added to `row` and returned with its arrows at child 0 and 2 and its value label at child 1.
- L184-193 `static make_step_button(text: String, tooltip: String, handler: Callable) -> Button` — One arrow of a stepper.
- L197-203 `static make_readout(width: float) -> Label` — A right-aligned value label, the same shape the Sound page gives its readouts.
- L207-212 `static make_gap() -> Control` — The gap that separates one group from the group above it.
- L216-217 `static node_suffix(title: String) -> String` — A stable node suffix for a heading, so tooling can name the group a row sits in.
- L222-225 `static style_slider(slider: HSlider) -> void` — Swaps a slider's grabber for a fully opaque disc, and pairs it with a hover and a disabled disc drawn by the same routine so the handle keeps one size as the po…
- L230-250 `static grabber_texture(color: Color) -> ImageTexture` — A filled disc for a slider handle, cached so every slider in the window shares one upload per tone. The edge is anti-aliased and the interior is fully opaque.
- L256-257 `static attach_focus_ring(control: Control) -> void` — Puts the window's focus ring on a control built outside this file - a slider, the window's own footer - so every focusable thing in the window is reachable and…

Private:
- L262-276 `_make_segment_stop`
- L279-285 `_make_value_label`

Uses: CanvasDropdown, HotkeysTabView, UiPalette
Used by: GDTest/SettingsChromePlaytestTest.gd, Scenes/HUD/AccessibilityTabView.gd, Scenes/HUD/ControllerTabView.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/HotkeysTabView.gd, Scenes/HUD/SoundTabView.gd
Loads: —

