<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`871` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L60 `tooltip_delay_changed(delay: float)` — The General page's Tooltip Delay gauge moved. `delay` is one of TooltipSettings.DELAYS.
- L62 `minimal_tooltips_toggled(enabled: bool)` — The General page's Minimal Tooltips switch was flipped.
- L65 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L67 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L69 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L73 `PANEL_WIDTH: float = 560.0`
- L78 `PANEL_HEIGHT: float = 560.0` — Tall enough for the tallest page's fold - the General page's four groups and the Hotkeys page's card bolts - after the interface moved to a face whose line box…
- L80 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L81 `PADDING: int = 12`
- L83 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L85 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L86 `ROW_SEPARATION: int = 8`
- L87 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L91 `DROPDOWN_LAYER: int = 27` — The canvas layer a page's dropdown list is drawn on. Above this window (25) so a list is never cut off by the page that holds it, and below the result cutscene…
- L93 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L94 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L95 `BUTTON_STATES: Array[String]`
- L98 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L99 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L100 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L102 `TITLE_TEXT: String = "≡ SETTINGS"`
- L103 `RESTORE_TEXT: String = "Restore Defaults"`
- L104 `APPLY_TEXT: String = "Apply"`
- L105 `CANCEL_TEXT: String = "Cancel"`

State:
- L110 `apply_button: Button` — The four header/footer buttons.
- L111 `cancel_button: Button`
- L112 `restore_button: Button`
- L113 `close_button: Button`
- L116 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L119 `general_view: GeneralTabView` — The General page, exposed so a test can open the real selector and read the sample words back.
- L122 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L125 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L128 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L131 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L134 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L138 `description_label: Label` — The one-line strip under the tabs that echoes the hovered or focused setting, so the options window does not open a floating slab over the rows on every hover.…
- L142 `_tabs: TabContainer`
- L143 `_dragging: bool = false`
- L144 `_dropdown_layer: CanvasLayer`
- L145 `_dropdown_host: Control`
- L146 `_column: VBoxContainer`
- L147 `_dirty: bool = false`
- L148 `_tab_ring: bool = false`

Public API:
- L193-196 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L201-204 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L209-212 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L222-228 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L233-236 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L240-243 `refresh_general(settings: LanguageSettings) -> void` — Pushes a LanguageSettings into the General page without emitting any change signal.
- L248-251 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes a GameplaySettings into the General page's Gameplay group without emitting any change signal.
- L256-259 `set_gameplay_group_visible(shown: bool) -> void` — Shows or hides the General page's Gameplay group. The page's two halves ship behind their own staged flags, so one can be off while the other is on.
- L263-266 `set_language_group_visible(shown: bool) -> void` — Shows or hides the General page's language half.
- L271-274 `set_tooltips_group_visible(shown: bool) -> void` — Shows or hides the General page's Tooltips group. A staged flag that is off leaves the page's other groups where they were.
- L279-282 `refresh_tooltip(settings: TooltipSettings) -> void` — Pushes a TooltipSettings into the General page's Tooltips group without emitting any change signal.
- L287-289 `set_display_pages_visible(shown: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L295-301 `set_general_tab_visible(shown: bool) -> void` — Hides or shows the General page. A staged flag that is off for this run leaves the options window reading as it shipped, and the window moves off a hidden page…
- L310-317 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline. The window is fitted to the s…
- L321-322 `is_open() -> bool` — True while the window is on screen.
- L326-327 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L331-337 `accept() -> void` — Keeps the changes and closes.
- L341-347 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L352-359 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L363-366 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L376-385 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…
- L681-682 `show_description(text: String) -> void` — Shows `text` in the strip under the tabs. A hover over a settings row writes here instead of opening a slab beside the row it describes.
- L686-687 `clear_description() -> void` — Empties the strip. Called when the pointer leaves the tab area or the page changes.

Private:
- L152-161 `_init`
- L164-168 `_ready`
- L171-185 `_input`
- L390-398 `_seat_centered`
- L401-414 `_fit_to_viewport`
- L417-421 `_content_width`
- L424-427 `_settle_on_screen`
- L430-432 `_focus_and_settle`
- L435-447 `_move_by`
- L450-460 `_apply_chrome`
- L463-478 `_build_dropdown_host`
- L481-484 `_tab_strip`
- L487-491 `_is_navigation_event`
- L494-498 `_attach_tab_ring`
- L501-504 `_current_page`
- L507-514 `_shift_tab`
- L517-521 `_first_visible_tab`
- L524-536 `_first_focusable`
- L539-545 `_release_focus`
- L548-573 `_build_layout`
- L576-604 `_build_header`
- L607-613 `_build_general_tab`
- L616-622 `_build_sound_tab`
- L625-628 `_build_graphics_tab`
- L631-634 `_build_accessibility_tab`
- L637-644 `_build_hotkeys_tab`
- L647-652 `_build_controller_tab`
- L655-676 `_build_footer`
- L691-692 `_adopt_row_help`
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
- L846-848 `_on_battle_speed_changed`
- L851-853 `_on_tooltip_delay_changed`
- L856-858 `_on_minimal_tooltips_toggled`
- L862-869 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, CanvasDropdown, ControllerSettings, ControllerTabView, DebugMenuPopup, GameplaySettings, GeneralTabView, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, HudOptionsChrome, LanguageSettings, SettingsRowChrome, SoundTabView, TooltipSettings
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd
Loads: —

