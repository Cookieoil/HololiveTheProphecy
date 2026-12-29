<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`772` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Its shell - the panel, the header, the tab strip and the footer - is `Scenes/HUD/SettingsPopup.tscn…

Sections: Signals · Constants · Public Variables · Private Variables · Onready Variables · Lifecycle Methods · Public Methods · Private Methods · (+1 more)

Signals:
- L20 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L22 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L24 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L26 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L28 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L31 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L33 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L35 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L37 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L39 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L41 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L44 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L46 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L48 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L51 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L54 `language_changed(locale: String)` — The General page's language selector changed. `locale` is a locale id from LanguageSettings.ALL_LOCALES.
- L57 `battle_speed_changed(speed: float)` — The General page's Battle Speed gauge moved. `speed` is one of GameplaySettings.SPEEDS.
- L59 `tooltip_delay_changed(delay: float)` — The General page's Tooltip Delay gauge moved. `delay` is one of TooltipSettings.DELAYS.
- L61 `minimal_tooltips_toggled(enabled: bool)` — The General page's Minimal Tooltips switch was flipped.
- L64 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L66 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L68 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L72 `PANEL_WIDTH: float = 560.0`
- L77 `PANEL_HEIGHT: float = 560.0` — Tall enough for the tallest page's fold - the General page's four groups and the Hotkeys page's card bolts - after the interface moved to a face whose line box…
- L79 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L81 `PADDING: int = 12` — The panel's content margin, which `_content_width` adds to the border on both sides.
- L83 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L85 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L86 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L87 `BUTTON_STATES: Array[String]`

Onready:
- L131 `_column: VBoxContainer`
- L132 `_tabs: TabContainer`
- L133 `_footer: HBoxContainer`
- L134 `_dropdown_host: Control`

State:
- L92 `apply_button: Button` — The four header/footer buttons.
- L93 `cancel_button: Button`
- L94 `restore_button: Button`
- L95 `close_button: Button`
- L98 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L101 `general_view: GeneralTabView` — The General page, exposed so a test can open the real selector and read the sample words back.
- L104 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L107 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L110 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L113 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L116 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L120 `description_label: Label` — The one-line strip under the tabs that echoes the hovered or focused setting, so the options window does not open a floating slab over the rows on every hover.…
- L124 `_dragging: bool = false`
- L125 `_dirty: bool = false`
- L126 `_tab_ring: bool = false`
- L127 `_tooltip_comfort: bool = true`

Public API:
- L169-172 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L177-180 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L185-188 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L198-204 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L209-212 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L216-219 `refresh_general(settings: LanguageSettings) -> void` — Pushes a LanguageSettings into the General page without emitting any change signal.
- L224-227 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes a GameplaySettings into the General page's Gameplay group without emitting any change signal.
- L232-235 `set_gameplay_group_visible(shown: bool) -> void` — Shows or hides the General page's Gameplay group. The page's two halves ship behind their own staged flags, so one can be off while the other is on.
- L239-242 `set_language_group_visible(shown: bool) -> void` — Shows or hides the General page's language half.
- L247-255 `set_tooltips_group_visible(shown: bool) -> void` — Shows or hides the General page's Tooltips group. A staged flag that is off leaves the page's other groups where they were.
- L260-263 `refresh_tooltip(settings: TooltipSettings) -> void` — Pushes a TooltipSettings into the General page's Tooltips group without emitting any change signal.
- L268-270 `set_display_pages_visible(shown: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L276-282 `set_general_tab_visible(shown: bool) -> void` — Hides or shows the General page. A staged flag that is off for this run leaves the options window reading as it shipped, and the window moves off a hidden page…
- L291-298 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline. The window is fitted to the s…
- L302-303 `is_open() -> bool` — True while the window is on screen.
- L307-308 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L312-318 `accept() -> void` — Keeps the changes and closes.
- L322-328 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L333-340 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L344-347 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L357-366 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…
- L597-600 `show_description(text: String) -> void` — Shows `text` in the strip under the tabs. A hover over a settings row writes here instead of opening a slab beside the row it describes.
- L604-605 `clear_description() -> void` — Empties the strip. Called when the pointer leaves the tab area or the page changes.

Private:
- L139-144 `_ready`
- L147-161 `_input`
- L371-379 `_seat_centered`
- L382-395 `_fit_to_viewport`
- L398-402 `_content_width`
- L405-408 `_settle_on_screen`
- L411-413 `_focus_and_settle`
- L416-428 `_move_by`
- L431-442 `_wire_layout`
- L445-457 `_bind_scene_nodes`
- L460-465 `_connect_layout`
- L468-472 `_attach_dropdowns`
- L475-478 `_tab_strip`
- L481-485 `_is_navigation_event`
- L488-492 `_attach_tab_ring`
- L495-498 `_current_page`
- L501-508 `_shift_tab`
- L511-515 `_first_visible_tab`
- L518-530 `_first_focusable`
- L533-539 `_release_focus`
- L542-548 `_build_general_tab`
- L551-557 `_build_sound_tab`
- L560-563 `_build_graphics_tab`
- L566-569 `_build_accessibility_tab`
- L572-579 `_build_hotkeys_tab`
- L582-587 `_build_controller_tab`
- L590-592 `_mount_page`
- L609-612 `_adopt_row_help`
- L615-621 `_set_page_hidden`
- L624-628 `_set_dirty`
- L631-645 `_style_apply_button`
- L652-654 `_on_sound_volume_changed`
- L657-659 `_on_sound_mute_toggled`
- L662-664 `_on_sound_mute_all_toggled`
- L667-669 `_on_sound_mute_unfocused_toggled`
- L672-674 `_on_restore_pressed`
- L677-678 `_on_apply_pressed`
- L681-682 `_on_cancel_pressed`
- L685-686 `_on_close_pressed`
- L689-691 `_on_hotkey_bound`
- L694-696 `_on_hotkey_quick_cast_toggled`
- L699-701 `_on_hotkey_quick_cast_all`
- L704-706 `_on_hotkey_indicator_toggled`
- L709-711 `_on_hotkey_switch_on_press_toggled`
- L714-716 `_on_controller_enabled_toggled`
- L719-721 `_on_controller_bound`
- L724-725 `_on_steam_configurator_requested`
- L728-730 `_on_graphics_changed`
- L733-735 `_on_accessibility_changed`
- L738-740 `_on_language_changed`
- L743-745 `_on_battle_speed_changed`
- L748-750 `_on_tooltip_delay_changed`
- L753-754 `_on_tab_changed`
- L757-759 `_on_minimal_tooltips_toggled`
- L763-770 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, CanvasDropdown, ControllerSettings, ControllerTabView, GameplaySettings, GeneralTabView, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, LanguageSettings, SettingsRowChrome, SoundTabView, TooltipSettings
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsPopupStyleTest.gd, GDTest/SettingsRowStyleTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd
Loads: —

