<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`695` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L21 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L23 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L25 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L27 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L29 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L32 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L34 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L36 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L38 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L40 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L42 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L45 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L47 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L49 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L51 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L55 `PANEL_WIDTH: float = 560.0`
- L56 `PANEL_HEIGHT: float = 520.0`
- L57 `PADDING: int = 12`
- L59 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L61 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L62 `ROW_SEPARATION: int = 8`
- L63 `SLIDER_MIN_WIDTH: float = 260.0`
- L64 `READOUT_WIDTH: float = 34.0`
- L65 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L66 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L68 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L69 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L70 `BUTTON_STATES: Array[String]`
- L73 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L76 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L77 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L78 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L79 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L80 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L81 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L83 `TITLE_TEXT: String = "≡ SETTINGS"`
- L84 `RESTORE_TEXT: String = "Restore Defaults"`
- L85 `APPLY_TEXT: String = "Apply"`
- L86 `CANCEL_TEXT: String = "Cancel"`
- L87 `SOUND_TAB_TITLE: String = "Sound"`
- L88 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L89 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L92 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L93 `UNMUTE_ICON: Texture2D`

State:
- L99 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L100 `mute_buttons: Dictionary = {}`
- L101 `readouts: Dictionary = {}`
- L103 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L104 `mute_unfocused_box: CheckBox`
- L105 `apply_button: Button`
- L106 `cancel_button: Button`
- L107 `restore_button: Button`
- L108 `close_button: Button`
- L111 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L114 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L117 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L121 `_tabs: TabContainer`
- L122 `_dragging: bool = false`
- L125 `_syncing: bool = false`
- L128 `_dirty: bool = false`

Public API:
- L149-153 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L158-161 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L166-169 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L174-177 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L181-182 `is_open() -> bool` — True while the window is on screen.
- L186-187 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L191-196 `accept() -> void` — Keeps the changes and closes.
- L200-205 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L210-217 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L221-224 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L132-141 `_init`
- L229-237 `_seat_centered`
- L243-255 `_move_by`
- L258-268 `_apply_chrome`
- L271-285 `_build_layout`
- L288-317 `_build_header`
- L320-341 `_build_sound_tab`
- L347-396 `_build_channel_row`
- L399-406 `_build_hotkeys_tab`
- L409-414 `_build_controller_tab`
- L417-437 `_build_footer`
- L440-445 `_make_tab`
- L448-454 `_make_label`
- L457-462 `_make_check`
- L465-470 `_bus_title`
- L473-478 `_slider_for`
- L481-486 `_mute_button_for`
- L489-501 `_apply_volumes`
- L504-519 `_apply_mutes`
- L522-527 `_apply_readout`
- L530-539 `_style_mute_button`
- L544-548 `_set_dirty`
- L553-567 `_style_apply_button`
- L570-579 `_percent_of`
- L582-592 `_truthy`
- L597-603 `_on_slider_changed`
- L606-611 `_on_mute_toggled`
- L614-618 `_on_mute_all_toggled`
- L621-625 `_on_mute_unfocused_toggled`
- L628-630 `_on_restore_pressed`
- L633-634 `_on_apply_pressed`
- L637-638 `_on_cancel_pressed`
- L641-642 `_on_close_pressed`
- L645-647 `_on_hotkey_bound`
- L650-652 `_on_hotkey_quick_cast_toggled`
- L655-657 `_on_hotkey_quick_cast_all`
- L660-662 `_on_hotkey_indicator_toggled`
- L665-667 `_on_hotkey_switch_on_press_toggled`
- L670-672 `_on_controller_enabled_toggled`
- L675-677 `_on_controller_bound`
- L680-681 `_on_steam_configurator_requested`
- L686-693 `_on_header_gui_input`

Uses: AudioSettings, ControllerSettings, ControllerTabView, DebugMenuPopup, HotkeySettings, HotkeysTabView
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

