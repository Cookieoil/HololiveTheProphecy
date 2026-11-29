<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`770` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L25 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L27 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L29 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L31 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L33 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L36 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L38 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L40 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L42 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L44 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L46 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L49 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L51 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L53 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L56 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L59 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L61 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L63 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L67 `PANEL_WIDTH: float = 560.0`
- L68 `PANEL_HEIGHT: float = 520.0`
- L69 `PADDING: int = 12`
- L71 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L73 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L74 `ROW_SEPARATION: int = 8`
- L75 `SLIDER_MIN_WIDTH: float = 260.0`
- L76 `READOUT_WIDTH: float = 34.0`
- L77 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L78 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L80 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L81 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L82 `BUTTON_STATES: Array[String]`
- L85 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L88 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L89 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L90 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L91 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L92 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L93 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L95 `TITLE_TEXT: String = "≡ SETTINGS"`
- L96 `RESTORE_TEXT: String = "Restore Defaults"`
- L97 `APPLY_TEXT: String = "Apply"`
- L98 `CANCEL_TEXT: String = "Cancel"`
- L99 `SOUND_TAB_TITLE: String = "Sound"`
- L100 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L101 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L104 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L105 `UNMUTE_ICON: Texture2D`

State:
- L111 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L112 `mute_buttons: Dictionary = {}`
- L113 `readouts: Dictionary = {}`
- L115 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L116 `mute_unfocused_box: CheckBox`
- L117 `apply_button: Button`
- L118 `cancel_button: Button`
- L119 `restore_button: Button`
- L120 `close_button: Button`
- L123 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L126 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L129 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L132 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L135 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L139 `_tabs: TabContainer`
- L140 `_dragging: bool = false`
- L143 `_syncing: bool = false`
- L146 `_dirty: bool = false`

Public API:
- L167-171 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L176-179 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L184-187 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L192-195 `refresh_graphics(settings: GraphicsSettings, monitor_count: int) -> void` — Pushes a GraphicsSettings and the monitor count into the Graphics page without emitting any change signal.
- L200-203 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L208-210 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L215-219 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L223-224 `is_open() -> bool` — True while the window is on screen.
- L228-229 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L233-238 `accept() -> void` — Keeps the changes and closes.
- L242-247 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L252-259 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L263-266 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L150-159 `_init`
- L271-279 `_seat_centered`
- L285-297 `_move_by`
- L300-310 `_apply_chrome`
- L313-329 `_build_layout`
- L332-361 `_build_header`
- L364-385 `_build_sound_tab`
- L391-440 `_build_channel_row`
- L443-446 `_build_graphics_tab`
- L449-452 `_build_accessibility_tab`
- L455-462 `_build_hotkeys_tab`
- L465-470 `_build_controller_tab`
- L473-493 `_build_footer`
- L496-502 `_set_page_hidden`
- L505-510 `_make_tab`
- L513-519 `_make_label`
- L522-527 `_make_check`
- L530-535 `_bus_title`
- L538-543 `_slider_for`
- L546-551 `_mute_button_for`
- L554-566 `_apply_volumes`
- L569-584 `_apply_mutes`
- L587-592 `_apply_readout`
- L595-604 `_style_mute_button`
- L609-613 `_set_dirty`
- L618-632 `_style_apply_button`
- L635-644 `_percent_of`
- L647-657 `_truthy`
- L662-668 `_on_slider_changed`
- L671-676 `_on_mute_toggled`
- L679-683 `_on_mute_all_toggled`
- L686-690 `_on_mute_unfocused_toggled`
- L693-695 `_on_restore_pressed`
- L698-699 `_on_apply_pressed`
- L702-703 `_on_cancel_pressed`
- L706-707 `_on_close_pressed`
- L710-712 `_on_hotkey_bound`
- L715-717 `_on_hotkey_quick_cast_toggled`
- L720-722 `_on_hotkey_quick_cast_all`
- L725-727 `_on_hotkey_indicator_toggled`
- L730-732 `_on_hotkey_switch_on_press_toggled`
- L735-737 `_on_controller_enabled_toggled`
- L740-742 `_on_controller_bound`
- L745-746 `_on_steam_configurator_requested`
- L749-751 `_on_graphics_changed`
- L754-756 `_on_accessibility_changed`
- L761-768 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, ControllerSettings, ControllerTabView, DebugMenuPopup, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

