<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`862` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L49 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L51 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L53 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L55 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L57 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L60 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L62 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L64 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L66 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L68 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L70 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L73 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L75 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L77 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L80 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L83 `language_changed(locale: String)` — The General page's language selector changed. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
- L85 `fast_mode_changed(enabled: bool)` — The General page's Fast Mode switch was flipped.
- L88 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L90 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L92 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L96 `PANEL_WIDTH: float = 560.0`
- L101 `PANEL_HEIGHT: float = 536.0` — Tall enough for the tallest page's fold - the Hotkeys page's card bolts - after the interface moved to a face whose line box is taller than the engine's own. It…
- L103 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L104 `PADDING: int = 12`
- L106 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L108 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L109 `ROW_SEPARATION: int = 8`
- L110 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L114 `DROPDOWN_LAYER: int = 27` — The canvas layer a page's dropdown list is drawn on. Above this window (25) so a list is never cut off by the page that holds it, and below the result cutscene…
- L116 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L117 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L118 `BUTTON_STATES: Array[String]`
- L121 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L122 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L123 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L125 `TITLE_TEXT: String = "≡ SETTINGS"`
- L126 `RESTORE_TEXT: String = "Restore Defaults"`
- L127 `APPLY_TEXT: String = "Apply"`
- L128 `CANCEL_TEXT: String = "Cancel"`

State:
- L133 `apply_button: Button` — The four header/footer buttons.
- L134 `cancel_button: Button`
- L135 `restore_button: Button`
- L136 `close_button: Button`
- L139 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L142 `general_view: GeneralTabView` — The General page, exposed so a test can open the real selector and read the sample words back.
- L145 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L148 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L151 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L154 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L157 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L161 `_tabs: TabContainer`
- L162 `_dragging: bool = false`
- L163 `_dropdown_layer: CanvasLayer`
- L164 `_dropdown_host: Control`
- L165 `_column: VBoxContainer`
- L168 `_dirty: bool = false`
- L171 `_tab_ring: bool = false`

Public API:
- L217-220 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L225-228 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L233-236 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L246-252 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L257-260 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L264-267 `refresh_general(settings: LanguageSettings) -> void` — Pushes a LanguageSettings into the General page without emitting any change signal.
- L272-275 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes a GameplaySettings into the General page's Gameplay group without emitting any change signal.
- L280-283 `set_gameplay_group_visible(is_visible: bool) -> void` — Shows or hides the General page's Gameplay group. The page's two halves ship behind their own staged flags, so one can be off while the other is on.
- L287-290 `set_language_group_visible(is_visible: bool) -> void` — Shows or hides the General page's language half.
- L295-297 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L303-309 `set_general_tab_visible(is_visible: bool) -> void` — Hides or shows the General page. A staged flag that is off for this run leaves the options window reading as it shipped, and the window moves off a hidden page…
- L318-324 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline. The window is fitted to the s…
- L328-329 `is_open() -> bool` — True while the window is on screen.
- L333-334 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L338-344 `accept() -> void` — Keeps the changes and closes.
- L348-354 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L359-366 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L370-373 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L383-392 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L175-185 `_init`
- L188-192 `_ready`
- L195-209 `_input`
- L397-405 `_seat_centered`
- L408-421 `_fit_to_viewport`
- L424-428 `_content_width`
- L433-436 `_settle_on_screen`
- L439-441 `_focus_and_settle`
- L447-459 `_move_by`
- L462-472 `_apply_chrome`
- L477-492 `_build_dropdown_host`
- L495-498 `_tab_strip`
- L502-506 `_is_navigation_event`
- L509-513 `_attach_tab_ring`
- L516-519 `_current_page`
- L522-529 `_shift_tab`
- L532-536 `_first_visible_tab`
- L539-551 `_first_focusable`
- L554-560 `_release_focus`
- L563-587 `_build_layout`
- L590-623 `_build_header`
- L626-630 `_build_general_tab`
- L633-639 `_build_sound_tab`
- L642-645 `_build_graphics_tab`
- L648-651 `_build_accessibility_tab`
- L654-661 `_build_hotkeys_tab`
- L664-669 `_build_controller_tab`
- L672-692 `_build_footer`
- L695-701 `_set_page_hidden`
- L704-708 `_set_dirty`
- L711-725 `_style_apply_button`
- L728-737 `_percent_of`
- L740-750 `_truthy`
- L755-757 `_on_sound_volume_changed`
- L760-762 `_on_sound_mute_toggled`
- L765-767 `_on_sound_mute_all_toggled`
- L770-772 `_on_sound_mute_unfocused_toggled`
- L775-777 `_on_restore_pressed`
- L780-781 `_on_apply_pressed`
- L784-785 `_on_cancel_pressed`
- L788-789 `_on_close_pressed`
- L792-794 `_on_hotkey_bound`
- L797-799 `_on_hotkey_quick_cast_toggled`
- L802-804 `_on_hotkey_quick_cast_all`
- L807-809 `_on_hotkey_indicator_toggled`
- L812-814 `_on_hotkey_switch_on_press_toggled`
- L817-819 `_on_controller_enabled_toggled`
- L822-824 `_on_controller_bound`
- L827-828 `_on_steam_configurator_requested`
- L831-833 `_on_graphics_changed`
- L836-838 `_on_accessibility_changed`
- L841-843 `_on_language_changed`
- L846-848 `_on_fast_mode_changed`
- L853-860 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, CanvasDropdown, ControllerSettings, ControllerTabView, DebugMenuPopup, GameplaySettings, GeneralTabView, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, HudOptionsChrome, LanguageSettings, SettingsRowChrome, SoundTabView
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd
Loads: —

