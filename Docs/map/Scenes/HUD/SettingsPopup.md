<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`697` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L23 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L25 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L27 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L29 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L31 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L34 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L36 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L38 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L40 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L42 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L44 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L47 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L49 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L51 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L53 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L57 `PANEL_WIDTH: float = 560.0`
- L58 `PANEL_HEIGHT: float = 520.0`
- L59 `PADDING: int = 12`
- L61 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L63 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L64 `ROW_SEPARATION: int = 8`
- L65 `SLIDER_MIN_WIDTH: float = 260.0`
- L66 `READOUT_WIDTH: float = 34.0`
- L67 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L68 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L70 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L71 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L72 `BUTTON_STATES: Array[String]`
- L75 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L78 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L79 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L80 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L81 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L82 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L83 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L85 `TITLE_TEXT: String = "≡ SETTINGS"`
- L86 `RESTORE_TEXT: String = "Restore Defaults"`
- L87 `APPLY_TEXT: String = "Apply"`
- L88 `CANCEL_TEXT: String = "Cancel"`
- L89 `SOUND_TAB_TITLE: String = "Sound"`
- L90 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L91 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L94 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L95 `UNMUTE_ICON: Texture2D`

State:
- L101 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L102 `mute_buttons: Dictionary = {}`
- L103 `readouts: Dictionary = {}`
- L105 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L106 `mute_unfocused_box: CheckBox`
- L107 `apply_button: Button`
- L108 `cancel_button: Button`
- L109 `restore_button: Button`
- L110 `close_button: Button`
- L113 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L116 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L119 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L123 `_tabs: TabContainer`
- L124 `_dragging: bool = false`
- L127 `_syncing: bool = false`
- L130 `_dirty: bool = false`

Public API:
- L151-155 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L160-163 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L168-171 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L176-179 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L183-184 `is_open() -> bool` — True while the window is on screen.
- L188-189 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L193-198 `accept() -> void` — Keeps the changes and closes.
- L202-207 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L212-219 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L223-226 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L134-143 `_init`
- L231-239 `_seat_centered`
- L245-257 `_move_by`
- L260-270 `_apply_chrome`
- L273-287 `_build_layout`
- L290-319 `_build_header`
- L322-343 `_build_sound_tab`
- L349-398 `_build_channel_row`
- L401-408 `_build_hotkeys_tab`
- L411-416 `_build_controller_tab`
- L419-439 `_build_footer`
- L442-447 `_make_tab`
- L450-456 `_make_label`
- L459-464 `_make_check`
- L467-472 `_bus_title`
- L475-480 `_slider_for`
- L483-488 `_mute_button_for`
- L491-503 `_apply_volumes`
- L506-521 `_apply_mutes`
- L524-529 `_apply_readout`
- L532-541 `_style_mute_button`
- L546-550 `_set_dirty`
- L555-569 `_style_apply_button`
- L572-581 `_percent_of`
- L584-594 `_truthy`
- L599-605 `_on_slider_changed`
- L608-613 `_on_mute_toggled`
- L616-620 `_on_mute_all_toggled`
- L623-627 `_on_mute_unfocused_toggled`
- L630-632 `_on_restore_pressed`
- L635-636 `_on_apply_pressed`
- L639-640 `_on_cancel_pressed`
- L643-644 `_on_close_pressed`
- L647-649 `_on_hotkey_bound`
- L652-654 `_on_hotkey_quick_cast_toggled`
- L657-659 `_on_hotkey_quick_cast_all`
- L662-664 `_on_hotkey_indicator_toggled`
- L667-669 `_on_hotkey_switch_on_press_toggled`
- L672-674 `_on_controller_enabled_toggled`
- L677-679 `_on_controller_bound`
- L682-683 `_on_steam_configurator_requested`
- L688-695 `_on_header_gui_input`

Uses: AudioSettings, ControllerSettings, ControllerTabView, DebugMenuPopup, HotkeySettings, HotkeysTabView
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

