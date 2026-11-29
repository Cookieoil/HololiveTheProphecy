<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`592` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L45 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L46 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L48 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L49 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L50 `BUTTON_STATES: Array[String]`
- L53 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L56 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L57 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L58 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L59 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L60 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L61 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L63 `TITLE_TEXT: String = "≡ SETTINGS"`
- L64 `RESTORE_TEXT: String = "Restore Defaults"`
- L65 `APPLY_TEXT: String = "Apply"`
- L66 `CANCEL_TEXT: String = "Cancel"`
- L67 `SOUND_TAB_TITLE: String = "Sound"`
- L68 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L69 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L72 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L73 `UNMUTE_ICON: Texture2D`

State:
- L79 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L80 `mute_buttons: Dictionary = {}`
- L81 `readouts: Dictionary = {}`
- L83 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L84 `mute_unfocused_box: CheckBox`
- L85 `apply_button: Button`
- L86 `cancel_button: Button`
- L87 `restore_button: Button`
- L88 `close_button: Button`
- L92 `_header: HBoxContainer`
- L93 `_tabs: TabContainer`
- L94 `_dragging: bool = false`
- L97 `_syncing: bool = false`
- L100 `_dirty: bool = false`

Public API:
- L121-125 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L130-133 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L137-138 `is_open() -> bool` — True while the window is on screen.
- L142-143 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L147-152 `accept() -> void` — Keeps the changes and closes.
- L156-161 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L166-173 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L177-180 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L104-113 `_init`
- L185-193 `_seat_centered`
- L199-211 `_move_by`
- L214-224 `_apply_chrome`
- L227-239 `_build_layout`
- L242-271 `_build_header`
- L274-295 `_build_sound_tab`
- L301-350 `_build_channel_row`
- L353-373 `_build_footer`
- L376-381 `_make_tab`
- L384-390 `_make_label`
- L393-398 `_make_check`
- L401-406 `_bus_title`
- L409-414 `_slider_for`
- L417-422 `_mute_button_for`
- L425-437 `_apply_volumes`
- L440-455 `_apply_mutes`
- L458-463 `_apply_readout`
- L466-475 `_style_mute_button`
- L480-484 `_set_dirty`
- L489-503 `_style_apply_button`
- L506-515 `_percent_of`
- L518-528 `_truthy`
- L533-539 `_on_slider_changed`
- L542-547 `_on_mute_toggled`
- L550-554 `_on_mute_all_toggled`
- L557-561 `_on_mute_unfocused_toggled`
- L564-566 `_on_restore_pressed`
- L569-570 `_on_apply_pressed`
- L573-574 `_on_cancel_pressed`
- L577-578 `_on_close_pressed`
- L583-590 `_on_header_gui_input`

Uses: AudioSettings, DebugMenuPopup
Used by: GDTest/AudioSystemTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

