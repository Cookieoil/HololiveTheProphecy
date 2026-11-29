<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`869` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L36 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L38 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L40 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L42 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L44 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L47 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L49 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L51 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L53 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L55 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L57 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L60 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L62 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L64 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L67 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L70 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L72 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L74 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L78 `PANEL_WIDTH: float = 560.0`
- L79 `PANEL_HEIGHT: float = 520.0`
- L80 `PADDING: int = 12`
- L82 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L84 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L85 `ROW_SEPARATION: int = 8`
- L86 `SLIDER_MIN_WIDTH: float = 260.0`
- L87 `READOUT_WIDTH: float = 34.0`
- L88 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L89 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L91 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L92 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L93 `BUTTON_STATES: Array[String]`
- L96 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L99 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L100 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L101 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L102 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L103 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L104 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L106 `TITLE_TEXT: String = "≡ SETTINGS"`
- L107 `RESTORE_TEXT: String = "Restore Defaults"`
- L108 `APPLY_TEXT: String = "Apply"`
- L109 `CANCEL_TEXT: String = "Cancel"`
- L110 `SOUND_TAB_TITLE: String = "Sound"`
- L111 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L112 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L115 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L116 `UNMUTE_ICON: Texture2D`

State:
- L122 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L123 `mute_buttons: Dictionary = {}`
- L124 `readouts: Dictionary = {}`
- L126 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L127 `mute_unfocused_box: CheckBox`
- L128 `apply_button: Button`
- L129 `cancel_button: Button`
- L130 `restore_button: Button`
- L131 `close_button: Button`
- L134 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L137 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L140 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L143 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L146 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L150 `_tabs: TabContainer`
- L151 `_dragging: bool = false`
- L154 `_syncing: bool = false`
- L157 `_dirty: bool = false`

Public API:
- L193-197 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L202-205 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L210-213 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L218-221 `refresh_graphics(settings: GraphicsSettings, monitor_count: int) -> void` — Pushes a GraphicsSettings and the monitor count into the Graphics page without emitting any change signal.
- L226-229 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L234-236 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L241-246 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L250-251 `is_open() -> bool` — True while the window is on screen.
- L255-256 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L260-266 `accept() -> void` — Keeps the changes and closes.
- L270-276 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L281-288 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L292-295 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L305-314 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L161-170 `_init`
- L173-185 `_input`
- L319-327 `_seat_centered`
- L333-345 `_move_by`
- L348-358 `_apply_chrome`
- L361-364 `_tab_strip`
- L367-370 `_current_page`
- L373-380 `_shift_tab`
- L383-395 `_first_focusable`
- L398-404 `_release_focus`
- L407-427 `_build_layout`
- L430-459 `_build_header`
- L462-483 `_build_sound_tab`
- L489-538 `_build_channel_row`
- L541-544 `_build_graphics_tab`
- L547-550 `_build_accessibility_tab`
- L553-560 `_build_hotkeys_tab`
- L563-568 `_build_controller_tab`
- L571-592 `_build_footer`
- L595-601 `_set_page_hidden`
- L604-609 `_make_tab`
- L612-618 `_make_label`
- L621-626 `_make_check`
- L629-634 `_bus_title`
- L637-642 `_slider_for`
- L645-650 `_mute_button_for`
- L653-665 `_apply_volumes`
- L668-683 `_apply_mutes`
- L686-691 `_apply_readout`
- L694-703 `_style_mute_button`
- L708-712 `_set_dirty`
- L717-731 `_style_apply_button`
- L734-743 `_percent_of`
- L746-756 `_truthy`
- L761-767 `_on_slider_changed`
- L770-775 `_on_mute_toggled`
- L778-782 `_on_mute_all_toggled`
- L785-789 `_on_mute_unfocused_toggled`
- L792-794 `_on_restore_pressed`
- L797-798 `_on_apply_pressed`
- L801-802 `_on_cancel_pressed`
- L805-806 `_on_close_pressed`
- L809-811 `_on_hotkey_bound`
- L814-816 `_on_hotkey_quick_cast_toggled`
- L819-821 `_on_hotkey_quick_cast_all`
- L824-826 `_on_hotkey_indicator_toggled`
- L829-831 `_on_hotkey_switch_on_press_toggled`
- L834-836 `_on_controller_enabled_toggled`
- L839-841 `_on_controller_bound`
- L844-845 `_on_steam_configurator_requested`
- L848-850 `_on_graphics_changed`
- L853-855 `_on_accessibility_changed`
- L860-867 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, ControllerSettings, ControllerTabView, DebugMenuPopup, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, SettingsRowChrome
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

