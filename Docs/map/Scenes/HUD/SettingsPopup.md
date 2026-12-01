<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`769` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L48 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L50 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L52 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L54 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L56 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L59 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L61 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L63 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L65 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L67 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L69 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L72 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L74 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L76 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L79 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L82 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L84 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L86 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L90 `PANEL_WIDTH: float = 560.0`
- L91 `PANEL_HEIGHT: float = 520.0`
- L93 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L94 `PADDING: int = 12`
- L96 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L98 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L99 `ROW_SEPARATION: int = 8`
- L100 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L104 `DROPDOWN_LAYER: int = 27` — The canvas layer a page's dropdown list is drawn on. Above this window (25) so a list is never cut off by the page that holds it, and below the result cutscene…
- L106 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L107 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L108 `BUTTON_STATES: Array[String]`
- L111 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L112 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L113 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L115 `TITLE_TEXT: String = "≡ SETTINGS"`
- L116 `RESTORE_TEXT: String = "Restore Defaults"`
- L117 `APPLY_TEXT: String = "Apply"`
- L118 `CANCEL_TEXT: String = "Cancel"`

State:
- L123 `apply_button: Button` — The four header/footer buttons.
- L124 `cancel_button: Button`
- L125 `restore_button: Button`
- L126 `close_button: Button`
- L129 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L132 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L135 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L138 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L141 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L144 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L148 `_tabs: TabContainer`
- L149 `_dragging: bool = false`
- L150 `_dropdown_layer: CanvasLayer`
- L151 `_dropdown_host: Control`
- L154 `_dirty: bool = false`
- L157 `_tab_ring: bool = false`

Public API:
- L203-206 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L211-214 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L219-222 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L232-238 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L243-246 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L251-253 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L258-264 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L268-269 `is_open() -> bool` — True while the window is on screen.
- L273-274 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L278-284 `accept() -> void` — Keeps the changes and closes.
- L288-294 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L299-306 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L310-313 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L323-332 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L161-171 `_init`
- L174-178 `_ready`
- L181-195 `_input`
- L337-345 `_seat_centered`
- L348-360 `_fit_to_viewport`
- L365-368 `_settle_on_screen`
- L371-373 `_focus_and_settle`
- L379-391 `_move_by`
- L394-404 `_apply_chrome`
- L409-424 `_build_dropdown_host`
- L427-430 `_tab_strip`
- L434-438 `_is_navigation_event`
- L441-445 `_attach_tab_ring`
- L448-451 `_current_page`
- L454-461 `_shift_tab`
- L464-476 `_first_focusable`
- L479-485 `_release_focus`
- L488-511 `_build_layout`
- L514-547 `_build_header`
- L550-556 `_build_sound_tab`
- L559-562 `_build_graphics_tab`
- L565-568 `_build_accessibility_tab`
- L571-578 `_build_hotkeys_tab`
- L581-586 `_build_controller_tab`
- L589-609 `_build_footer`
- L612-618 `_set_page_hidden`
- L621-625 `_set_dirty`
- L628-642 `_style_apply_button`
- L645-654 `_percent_of`
- L657-667 `_truthy`
- L672-674 `_on_sound_volume_changed`
- L677-679 `_on_sound_mute_toggled`
- L682-684 `_on_sound_mute_all_toggled`
- L687-689 `_on_sound_mute_unfocused_toggled`
- L692-694 `_on_restore_pressed`
- L697-698 `_on_apply_pressed`
- L701-702 `_on_cancel_pressed`
- L705-706 `_on_close_pressed`
- L709-711 `_on_hotkey_bound`
- L714-716 `_on_hotkey_quick_cast_toggled`
- L719-721 `_on_hotkey_quick_cast_all`
- L724-726 `_on_hotkey_indicator_toggled`
- L729-731 `_on_hotkey_switch_on_press_toggled`
- L734-736 `_on_controller_enabled_toggled`
- L739-741 `_on_controller_bound`
- L744-745 `_on_steam_configurator_requested`
- L748-750 `_on_graphics_changed`
- L753-755 `_on_accessibility_changed`
- L760-767 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, CanvasDropdown, ControllerSettings, ControllerTabView, DebugMenuPopup, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, HudOptionsChrome, SettingsRowChrome, SoundTabView
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

