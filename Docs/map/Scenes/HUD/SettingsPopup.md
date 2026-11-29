<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`654` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L42 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L44 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L48 `PANEL_WIDTH: float = 560.0`
- L49 `PANEL_HEIGHT: float = 520.0`
- L50 `PADDING: int = 12`
- L52 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L54 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L55 `ROW_SEPARATION: int = 8`
- L56 `SLIDER_MIN_WIDTH: float = 260.0`
- L57 `READOUT_WIDTH: float = 34.0`
- L58 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L59 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L61 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L62 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L63 `BUTTON_STATES: Array[String]`
- L66 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L69 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L70 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L71 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L72 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L73 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L74 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L76 `TITLE_TEXT: String = "≡ SETTINGS"`
- L77 `RESTORE_TEXT: String = "Restore Defaults"`
- L78 `APPLY_TEXT: String = "Apply"`
- L79 `CANCEL_TEXT: String = "Cancel"`
- L80 `SOUND_TAB_TITLE: String = "Sound"`
- L81 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L82 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L85 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L86 `UNMUTE_ICON: Texture2D`

State:
- L92 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L93 `mute_buttons: Dictionary = {}`
- L94 `readouts: Dictionary = {}`
- L96 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L97 `mute_unfocused_box: CheckBox`
- L98 `apply_button: Button`
- L99 `cancel_button: Button`
- L100 `restore_button: Button`
- L101 `close_button: Button`
- L104 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L107 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L111 `_tabs: TabContainer`
- L112 `_dragging: bool = false`
- L115 `_syncing: bool = false`
- L118 `_dirty: bool = false`

Public API:
- L139-143 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L148-151 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L156-159 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L163-164 `is_open() -> bool` — True while the window is on screen.
- L168-169 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L173-178 `accept() -> void` — Keeps the changes and closes.
- L182-187 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L192-199 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L203-206 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L122-131 `_init`
- L211-219 `_seat_centered`
- L225-237 `_move_by`
- L240-250 `_apply_chrome`
- L253-266 `_build_layout`
- L269-298 `_build_header`
- L301-322 `_build_sound_tab`
- L328-377 `_build_channel_row`
- L380-387 `_build_hotkeys_tab`
- L390-410 `_build_footer`
- L413-418 `_make_tab`
- L421-427 `_make_label`
- L430-435 `_make_check`
- L438-443 `_bus_title`
- L446-451 `_slider_for`
- L454-459 `_mute_button_for`
- L462-474 `_apply_volumes`
- L477-492 `_apply_mutes`
- L495-500 `_apply_readout`
- L503-512 `_style_mute_button`
- L517-521 `_set_dirty`
- L526-540 `_style_apply_button`
- L543-552 `_percent_of`
- L555-565 `_truthy`
- L570-576 `_on_slider_changed`
- L579-584 `_on_mute_toggled`
- L587-591 `_on_mute_all_toggled`
- L594-598 `_on_mute_unfocused_toggled`
- L601-603 `_on_restore_pressed`
- L606-607 `_on_apply_pressed`
- L610-611 `_on_cancel_pressed`
- L614-615 `_on_close_pressed`
- L618-620 `_on_hotkey_bound`
- L623-625 `_on_hotkey_quick_cast_toggled`
- L628-630 `_on_hotkey_quick_cast_all`
- L633-635 `_on_hotkey_indicator_toggled`
- L638-640 `_on_hotkey_switch_on_press_toggled`
- L645-652 `_on_header_gui_input`

Uses: AudioSettings, DebugMenuPopup, HotkeySettings, HotkeysTabView
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

