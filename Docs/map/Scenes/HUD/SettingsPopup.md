<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`594` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L91 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L95 `_tabs: TabContainer`
- L96 `_dragging: bool = false`
- L99 `_syncing: bool = false`
- L102 `_dirty: bool = false`

Public API:
- L123-127 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L132-135 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L139-140 `is_open() -> bool` — True while the window is on screen.
- L144-145 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L149-154 `accept() -> void` — Keeps the changes and closes.
- L158-163 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L168-175 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L179-182 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L106-115 `_init`
- L187-195 `_seat_centered`
- L201-213 `_move_by`
- L216-226 `_apply_chrome`
- L229-241 `_build_layout`
- L244-273 `_build_header`
- L276-297 `_build_sound_tab`
- L303-352 `_build_channel_row`
- L355-375 `_build_footer`
- L378-383 `_make_tab`
- L386-392 `_make_label`
- L395-400 `_make_check`
- L403-408 `_bus_title`
- L411-416 `_slider_for`
- L419-424 `_mute_button_for`
- L427-439 `_apply_volumes`
- L442-457 `_apply_mutes`
- L460-465 `_apply_readout`
- L468-477 `_style_mute_button`
- L482-486 `_set_dirty`
- L491-505 `_style_apply_button`
- L508-517 `_percent_of`
- L520-530 `_truthy`
- L535-541 `_on_slider_changed`
- L544-549 `_on_mute_toggled`
- L552-556 `_on_mute_all_toggled`
- L559-563 `_on_mute_unfocused_toggled`
- L566-568 `_on_restore_pressed`
- L571-572 `_on_apply_pressed`
- L575-576 `_on_cancel_pressed`
- L579-580 `_on_close_pressed`
- L585-592 `_on_header_gui_input`

Uses: AudioSettings, DebugMenuPopup
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

