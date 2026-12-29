<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsRowChrome.gd` — `class_name SettingsRowChrome` extends `RefCounted`

`361` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L32 `DESCRIPTION_HEIGHT: float = 18.0` — Height kept for the description strip under the tabs, so the footer never jumps as the strip fills and empties on hover.
- L35 `DESCRIPTION_FONT_SIZE: int = 12` — Read at the caption size, not smaller: the strip is the only place a row's help appears, so it has to be as legible as the row it explains rather than a footnot…
- L36 `DESCRIPTION_COLOR: Color = Color(0.80, 0.86, 0.94, 1.0)`
- L43 `SEGMENT_BAR_WIDTH: float = 232.0` — The gauge: a strip of mutually exclusive stops, one width each. Wider than a row's control column on purpose, because it is one control rather than five - five…
- L46 `SEGMENT_HEIGHT: float = 22.0` — Tall enough to match a switch beside a 12 px caption, so the gauge sits on the same line of the page as every other control rather than a few pixels taller than…
- L49 `SEGMENT_SEPARATION: int = 2` — A hairline between two stops. Wider and the strip reads as five buttons; none and the stop beside the lit one looks like part of it.
- L55 `SECTION_GAP: int = 4` — Vertical space above a heading that does not open the page. A VBoxContainer has one separation for every child, so the wider gap between groups is its own node…
- L57 `PAGE_SEPARATION: int = 4` — The gap between the bands, rows and switches on one options page.
- L61 `GRABBER_RADIUS: float = 6.5` — The slider handle. A disc drawn at full alpha, since the engine's own grabber art is semi-transparent and the panel showed through the one control the player is…
- L62 `GRABBER_COLOR: Color = UiPalette.READOUT_COLOR`
- L63 `GRABBER_HIGHLIGHT: Color = Color(1.0, 1.0, 1.0)`
- L64 `GRABBER_DISABLED: Color = Color(0.42, 0.47, 0.54)`
- L65 `GRABBER_RIM: Color = Color(0.05, 0.07, 0.10)`

State:
- L69 `_grabber_textures: Dictionary = {}`

Public API:
- L77-91 `static add_section(page: VBoxContainer, title: String) -> Label` — Opens a group under a highlighted heading band, the way the Hotkeys page opens one above its tiles. The band and its gap live here, so every page of the window…
- L99-112 `static add_row(page: VBoxContainer, caption: String, tooltip: String) -> HBoxContainer` — Adds one setting row and returns it, so the caller puts its control in the column. The caption keeps the pointer (MOUSE_FILTER_PASS) instead of ignoring it: the…
- L121-129 `static make_check(tooltip: String) -> CheckBox` — An on/off switch for a row's control column. The project theme has no checkbox icons of its own, and the built-in unchecked box is drawn in the panel's own near…
- L138-154 `static make_segment_bar(row: HBoxContainer, tooltip: String, labels: Array[String], on_selected: Callable) -> Array[Button]` — A row of mutually exclusive stops of one width each - the Battle Speed gauge. Every stop is on screen at once (a stepper would hide the in-between stops behind…
- L163-171 `static make_dropdown(tooltip: String) -> CanvasDropdown` — A dropdown sized to the control column and wearing the same chrome as the switches. It is `CanvasDropdown` rather than an `OptionButton` because the engine's ow…
- L176-187 `static make_stepper(row: HBoxContainer, tooltip: String, on_prev: Callable, on_next: Callable) -> HBoxContainer` — The `<` value `>` control every cyclic option uses, added to `row` and returned with its arrows at child 0 and 2 and its value label at child 1.
- L191-200 `static make_step_button(text: String, tooltip: String, handler: Callable) -> Button` — One arrow of a stepper.
- L204-210 `static make_readout(width: float) -> Label` — A right-aligned value label, the same shape the Sound page gives its readouts.
- L214-219 `static make_gap() -> Control` — The gap that separates one group from the group above it.
- L223-224 `static node_suffix(title: String) -> String` — A stable node suffix for a heading, so tooling can name the group a row sits in.
- L229-232 `static style_slider(slider: HSlider) -> void` — Swaps a slider's grabber for a fully opaque disc, and pairs it with a hover and a disabled disc drawn by the same routine so the handle keeps one size as the po…
- L237-257 `static grabber_texture(color: Color) -> ImageTexture` — A filled disc for a slider handle, cached so every slider in the window shares one upload per tone. The edge is anti-aliased and the interior is fully opaque.
- L263-264 `static attach_focus_ring(control: Control) -> void` — Puts the window's focus ring on a control built outside this file - a slider, the window's own footer - so every focusable thing in the window is reachable and…
- L270-283 `static make_description_strip() -> Label` — The one-line strip the options window shows the hovered or focused setting's help in. Drawn once by the window and filled by the page's own controls, so a hover…
- L287-294 `static show_description(strip: Label, payload: String) -> void` — Shows `payload`'s body - the line after its title - in the strip.
- L298-301 `static clear_description(strip: Label) -> void` — Empties the strip.
- L307-319 `static adopt_help(root: Node, strip: Label, on_show: Callable = Callable()) -> void` — Routes every help-carrying control under `root` into the strip instead of a floating slab, so the pointer never opens a box over the row it is describing. A val…

Private:
- L324-333 `_help_for`
- L336-350 `_make_segment_stop`
- L353-359 `_make_value_label`

Uses: CanvasDropdown, HotkeysTabView, HudTooltipOverlay, UiPalette
Used by: GDTest/SettingsChromePlaytestTest.gd, Scenes/HUD/AccessibilityTabView.gd, Scenes/HUD/ControllerTabView.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/GraphicsTabView.gd, Scenes/HUD/HotkeysTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SoundTabView.gd
Loads: —

