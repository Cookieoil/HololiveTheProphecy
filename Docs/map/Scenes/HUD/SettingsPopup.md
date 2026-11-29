<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`534` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L19 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L21 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L23 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L25 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L27 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L29 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L31 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L35 `PANEL_WIDTH: float = 560.0`
- L36 `PANEL_HEIGHT: float = 470.0`
- L37 `PADDING: int = 12`
- L39 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L41 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L42 `ROW_SEPARATION: int = 8`
- L43 `SLIDER_MIN_WIDTH: float = 260.0`
- L44 `READOUT_WIDTH: float = 34.0`
- L45 `MUTE_BUTTON_SIZE: Vector2 = Vector2(62.0, 22.0)`
- L46 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L49 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L50 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L51 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L52 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L53 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L54 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L56 `TITLE_TEXT: String = "≡ SETTINGS"`
- L57 `RESTORE_TEXT: String = "Restore Defaults"`
- L58 `OKAY_TEXT: String = "Okay"`
- L59 `CANCEL_TEXT: String = "Cancel"`
- L60 `MUTE_BUTTON_TEXT: String = "Mute"`
- L61 `MUTED_BUTTON_TEXT: String = "Muted"`
- L62 `SOUND_TAB_TITLE: String = "Sound"`
- L63 `SOUND_SECTION_TEXT: String = "Sound"`
- L64 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L65 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`

State:
- L71 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L72 `mute_buttons: Dictionary = {}`
- L73 `readouts: Dictionary = {}`
- L75 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L76 `mute_unfocused_box: CheckBox`
- L77 `okay_button: Button`
- L78 `cancel_button: Button`
- L79 `restore_button: Button`
- L80 `close_button: Button`
- L84 `_header: HBoxContainer`
- L85 `_tabs: TabContainer`
- L86 `_dragging: bool = false`
- L89 `_syncing: bool = false`

Public API:
- L110-114 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L118-120 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix.
- L124-125 `is_open() -> bool` — True while the window is on screen.
- L129-133 `accept() -> void` — Keeps the changes and closes.
- L137-141 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L146-153 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L157-160 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L93-102 `_init`
- L165-173 `_seat_centered`
- L179-189 `_move_by`
- L192-202 `_apply_chrome`
- L205-217 `_build_layout`
- L220-249 `_build_header`
- L252-274 `_build_sound_tab`
- L280-324 `_build_channel_row`
- L327-347 `_build_footer`
- L350-355 `_make_tab`
- L358-364 `_make_label`
- L367-368 `_make_section`
- L371-376 `_make_check`
- L379-384 `_bus_title`
- L387-392 `_slider_for`
- L395-400 `_mute_button_for`
- L403-415 `_apply_volumes`
- L418-433 `_apply_mutes`
- L436-441 `_apply_readout`
- L444-450 `_style_mute_button`
- L453-462 `_percent_of`
- L465-475 `_truthy`
- L480-485 `_on_slider_changed`
- L488-492 `_on_mute_toggled`
- L495-498 `_on_mute_all_toggled`
- L501-504 `_on_mute_unfocused_toggled`
- L507-508 `_on_restore_pressed`
- L511-512 `_on_okay_pressed`
- L515-516 `_on_cancel_pressed`
- L519-520 `_on_close_pressed`
- L525-532 `_on_header_gui_input`

Uses: AudioSettings, DebugMenuPopup
Used by: GDTest/AudioSystemTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

