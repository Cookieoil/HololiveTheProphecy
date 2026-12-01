<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`786` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L95 `PANEL_HEIGHT: float = 536.0` — Tall enough for the tallest page's fold - the Hotkeys page's card bolts - after the interface moved to a face whose line box is taller than the engine's own. It…
- L97 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L98 `PADDING: int = 12`
- L100 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L102 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L103 `ROW_SEPARATION: int = 8`
- L104 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L108 `DROPDOWN_LAYER: int = 27` — The canvas layer a page's dropdown list is drawn on. Above this window (25) so a list is never cut off by the page that holds it, and below the result cutscene…
- L110 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L111 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L112 `BUTTON_STATES: Array[String]`
- L115 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L116 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L117 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L119 `TITLE_TEXT: String = "≡ SETTINGS"`
- L120 `RESTORE_TEXT: String = "Restore Defaults"`
- L121 `APPLY_TEXT: String = "Apply"`
- L122 `CANCEL_TEXT: String = "Cancel"`

State:
- L127 `apply_button: Button` — The four header/footer buttons.
- L128 `cancel_button: Button`
- L129 `restore_button: Button`
- L130 `close_button: Button`
- L133 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L136 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L139 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L142 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L145 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L148 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L152 `_tabs: TabContainer`
- L153 `_dragging: bool = false`
- L154 `_dropdown_layer: CanvasLayer`
- L155 `_dropdown_host: Control`
- L156 `_column: VBoxContainer`
- L159 `_dirty: bool = false`
- L162 `_tab_ring: bool = false`

Public API:
- L208-211 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L216-219 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L224-227 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L237-243 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L248-251 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L256-258 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L267-273 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline. The window is fitted to the s…
- L277-278 `is_open() -> bool` — True while the window is on screen.
- L282-283 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L287-293 `accept() -> void` — Keeps the changes and closes.
- L297-303 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L308-315 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L319-322 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L332-341 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L166-176 `_init`
- L179-183 `_ready`
- L186-200 `_input`
- L346-354 `_seat_centered`
- L357-370 `_fit_to_viewport`
- L373-377 `_content_width`
- L382-385 `_settle_on_screen`
- L388-390 `_focus_and_settle`
- L396-408 `_move_by`
- L411-421 `_apply_chrome`
- L426-441 `_build_dropdown_host`
- L444-447 `_tab_strip`
- L451-455 `_is_navigation_event`
- L458-462 `_attach_tab_ring`
- L465-468 `_current_page`
- L471-478 `_shift_tab`
- L481-493 `_first_focusable`
- L496-502 `_release_focus`
- L505-528 `_build_layout`
- L531-564 `_build_header`
- L567-573 `_build_sound_tab`
- L576-579 `_build_graphics_tab`
- L582-585 `_build_accessibility_tab`
- L588-595 `_build_hotkeys_tab`
- L598-603 `_build_controller_tab`
- L606-626 `_build_footer`
- L629-635 `_set_page_hidden`
- L638-642 `_set_dirty`
- L645-659 `_style_apply_button`
- L662-671 `_percent_of`
- L674-684 `_truthy`
- L689-691 `_on_sound_volume_changed`
- L694-696 `_on_sound_mute_toggled`
- L699-701 `_on_sound_mute_all_toggled`
- L704-706 `_on_sound_mute_unfocused_toggled`
- L709-711 `_on_restore_pressed`
- L714-715 `_on_apply_pressed`
- L718-719 `_on_cancel_pressed`
- L722-723 `_on_close_pressed`
- L726-728 `_on_hotkey_bound`
- L731-733 `_on_hotkey_quick_cast_toggled`
- L736-738 `_on_hotkey_quick_cast_all`
- L741-743 `_on_hotkey_indicator_toggled`
- L746-748 `_on_hotkey_switch_on_press_toggled`
- L751-753 `_on_controller_enabled_toggled`
- L756-758 `_on_controller_bound`
- L761-762 `_on_steam_configurator_requested`
- L765-767 `_on_graphics_changed`
- L770-772 `_on_accessibility_changed`
- L777-784 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, CanvasDropdown, ControllerSettings, ControllerTabView, DebugMenuPopup, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, HudOptionsChrome, SettingsRowChrome, SoundTabView
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

