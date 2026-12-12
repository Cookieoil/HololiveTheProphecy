<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`821` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome, so the two surfaces read as one HUD. View-on…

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
- L49 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L52 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L55 `language_changed(locale: String)` — The General page's language selector changed. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
- L58 `battle_speed_changed(speed: float)` — The General page's Battle Speed gauge moved. `speed` is one of GameplaySettings.SPEEDS.
- L61 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L63 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L65 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L69 `PANEL_WIDTH: float = 560.0`
- L74 `PANEL_HEIGHT: float = 536.0` — Tall enough for the tallest page's fold - the Hotkeys page's card bolts - after the interface moved to a face whose line box is taller than the engine's own. It…
- L76 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L77 `PADDING: int = 12`
- L79 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L81 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L82 `ROW_SEPARATION: int = 8`
- L83 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L87 `DROPDOWN_LAYER: int = 27` — The canvas layer a page's dropdown list is drawn on. Above this window (25) so a list is never cut off by the page that holds it, and below the result cutscene…
- L89 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L90 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L91 `BUTTON_STATES: Array[String]`
- L94 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L95 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L96 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L98 `TITLE_TEXT: String = "≡ SETTINGS"`
- L99 `RESTORE_TEXT: String = "Restore Defaults"`
- L100 `APPLY_TEXT: String = "Apply"`
- L101 `CANCEL_TEXT: String = "Cancel"`

State:
- L106 `apply_button: Button` — The four header/footer buttons.
- L107 `cancel_button: Button`
- L108 `restore_button: Button`
- L109 `close_button: Button`
- L112 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L115 `general_view: GeneralTabView` — The General page, exposed so a test can open the real selector and read the sample words back.
- L118 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L121 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L124 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L127 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L130 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L134 `_tabs: TabContainer`
- L135 `_dragging: bool = false`
- L136 `_dropdown_layer: CanvasLayer`
- L137 `_dropdown_host: Control`
- L138 `_column: VBoxContainer`
- L139 `_dirty: bool = false`
- L140 `_tab_ring: bool = false`

Public API:
- L186-189 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L194-197 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L202-205 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L215-221 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L226-229 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L233-236 `refresh_general(settings: LanguageSettings) -> void` — Pushes a LanguageSettings into the General page without emitting any change signal.
- L241-244 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes a GameplaySettings into the General page's Gameplay group without emitting any change signal.
- L249-252 `set_gameplay_group_visible(shown: bool) -> void` — Shows or hides the General page's Gameplay group. The page's two halves ship behind their own staged flags, so one can be off while the other is on.
- L256-259 `set_language_group_visible(shown: bool) -> void` — Shows or hides the General page's language half.
- L264-266 `set_display_pages_visible(shown: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L272-278 `set_general_tab_visible(shown: bool) -> void` — Hides or shows the General page. A staged flag that is off for this run leaves the options window reading as it shipped, and the window moves off a hidden page…
- L287-293 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline. The window is fitted to the s…
- L297-298 `is_open() -> bool` — True while the window is on screen.
- L302-303 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L307-313 `accept() -> void` — Keeps the changes and closes.
- L317-323 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L328-335 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L339-342 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L352-361 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L144-154 `_init`
- L157-161 `_ready`
- L164-178 `_input`
- L366-374 `_seat_centered`
- L377-390 `_fit_to_viewport`
- L393-397 `_content_width`
- L400-403 `_settle_on_screen`
- L406-408 `_focus_and_settle`
- L411-423 `_move_by`
- L426-436 `_apply_chrome`
- L439-454 `_build_dropdown_host`
- L457-460 `_tab_strip`
- L463-467 `_is_navigation_event`
- L470-474 `_attach_tab_ring`
- L477-480 `_current_page`
- L483-490 `_shift_tab`
- L493-497 `_first_visible_tab`
- L500-512 `_first_focusable`
- L515-521 `_release_focus`
- L524-548 `_build_layout`
- L551-582 `_build_header`
- L585-589 `_build_general_tab`
- L592-598 `_build_sound_tab`
- L601-604 `_build_graphics_tab`
- L607-610 `_build_accessibility_tab`
- L613-620 `_build_hotkeys_tab`
- L623-628 `_build_controller_tab`
- L631-651 `_build_footer`
- L654-660 `_set_page_hidden`
- L663-667 `_set_dirty`
- L670-684 `_style_apply_button`
- L687-696 `_percent_of`
- L699-709 `_truthy`
- L714-716 `_on_sound_volume_changed`
- L719-721 `_on_sound_mute_toggled`
- L724-726 `_on_sound_mute_all_toggled`
- L729-731 `_on_sound_mute_unfocused_toggled`
- L734-736 `_on_restore_pressed`
- L739-740 `_on_apply_pressed`
- L743-744 `_on_cancel_pressed`
- L747-748 `_on_close_pressed`
- L751-753 `_on_hotkey_bound`
- L756-758 `_on_hotkey_quick_cast_toggled`
- L761-763 `_on_hotkey_quick_cast_all`
- L766-768 `_on_hotkey_indicator_toggled`
- L771-773 `_on_hotkey_switch_on_press_toggled`
- L776-778 `_on_controller_enabled_toggled`
- L781-783 `_on_controller_bound`
- L786-787 `_on_steam_configurator_requested`
- L790-792 `_on_graphics_changed`
- L795-797 `_on_accessibility_changed`
- L800-802 `_on_language_changed`
- L805-807 `_on_battle_speed_changed`
- L812-819 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, CanvasDropdown, ControllerSettings, ControllerTabView, DebugMenuPopup, GameplaySettings, GeneralTabView, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, HudOptionsChrome, LanguageSettings, SettingsRowChrome, SoundTabView
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd
Loads: —

