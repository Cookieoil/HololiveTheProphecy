<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`721` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L60 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L62 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L64 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L68 `PANEL_WIDTH: float = 560.0`
- L73 `PANEL_HEIGHT: float = 536.0` — Tall enough for the tallest page's fold - the Hotkeys page's card bolts - after the interface moved to a face whose line box is taller than the engine's own. It…
- L75 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L77 `PADDING: int = 12` — The panel's content margin, which `_content_width` adds to the border on both sides.
- L79 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L81 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L82 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L83 `BUTTON_STATES: Array[String]`

Onready:
- L122 `_column: VBoxContainer`
- L123 `_tabs: TabContainer`
- L124 `_dropdown_host: Control`

State:
- L88 `apply_button: Button` — The four header/footer buttons.
- L89 `cancel_button: Button`
- L90 `restore_button: Button`
- L91 `close_button: Button`
- L94 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L97 `general_view: GeneralTabView` — The General page, exposed so a test can open the real selector and read the sample words back.
- L100 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L103 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L106 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L109 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L112 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L116 `_dragging: bool = false`
- L117 `_dirty: bool = false`
- L118 `_tab_ring: bool = false`

Public API:
- L159-162 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L167-170 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L175-178 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L188-194 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L199-202 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L206-209 `refresh_general(settings: LanguageSettings) -> void` — Pushes a LanguageSettings into the General page without emitting any change signal.
- L214-217 `refresh_gameplay(settings: GameplaySettings) -> void` — Pushes a GameplaySettings into the General page's Gameplay group without emitting any change signal.
- L222-225 `set_gameplay_group_visible(shown: bool) -> void` — Shows or hides the General page's Gameplay group. The page's two halves ship behind their own staged flags, so one can be off while the other is on.
- L229-232 `set_language_group_visible(shown: bool) -> void` — Shows or hides the General page's language half.
- L237-239 `set_display_pages_visible(shown: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L245-251 `set_general_tab_visible(shown: bool) -> void` — Hides or shows the General page. A staged flag that is off for this run leaves the options window reading as it shipped, and the window moves off a hidden page…
- L260-266 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline. The window is fitted to the s…
- L270-271 `is_open() -> bool` — True while the window is on screen.
- L275-276 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L280-286 `accept() -> void` — Keeps the changes and closes.
- L290-296 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L301-308 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L312-315 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L325-334 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L129-134 `_ready`
- L137-151 `_input`
- L339-347 `_seat_centered`
- L350-363 `_fit_to_viewport`
- L366-370 `_content_width`
- L373-376 `_settle_on_screen`
- L379-381 `_focus_and_settle`
- L384-396 `_move_by`
- L399-408 `_wire_layout`
- L411-419 `_bind_scene_nodes`
- L422-427 `_connect_layout`
- L430-434 `_attach_dropdowns`
- L437-440 `_tab_strip`
- L443-447 `_is_navigation_event`
- L450-454 `_attach_tab_ring`
- L457-460 `_current_page`
- L463-470 `_shift_tab`
- L473-477 `_first_visible_tab`
- L480-492 `_first_focusable`
- L495-501 `_release_focus`
- L504-508 `_build_general_tab`
- L511-517 `_build_sound_tab`
- L520-523 `_build_graphics_tab`
- L526-529 `_build_accessibility_tab`
- L532-539 `_build_hotkeys_tab`
- L542-547 `_build_controller_tab`
- L550-552 `_mount_page`
- L555-561 `_set_page_hidden`
- L564-568 `_set_dirty`
- L571-585 `_style_apply_button`
- L588-597 `_percent_of`
- L600-610 `_truthy`
- L615-617 `_on_sound_volume_changed`
- L620-622 `_on_sound_mute_toggled`
- L625-627 `_on_sound_mute_all_toggled`
- L630-632 `_on_sound_mute_unfocused_toggled`
- L635-637 `_on_restore_pressed`
- L640-641 `_on_apply_pressed`
- L644-645 `_on_cancel_pressed`
- L648-649 `_on_close_pressed`
- L652-654 `_on_hotkey_bound`
- L657-659 `_on_hotkey_quick_cast_toggled`
- L662-664 `_on_hotkey_quick_cast_all`
- L667-669 `_on_hotkey_indicator_toggled`
- L672-674 `_on_hotkey_switch_on_press_toggled`
- L677-679 `_on_controller_enabled_toggled`
- L682-684 `_on_controller_bound`
- L687-688 `_on_steam_configurator_requested`
- L691-693 `_on_graphics_changed`
- L696-698 `_on_accessibility_changed`
- L701-703 `_on_language_changed`
- L706-708 `_on_battle_speed_changed`
- L712-719 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, CanvasDropdown, ControllerSettings, ControllerTabView, GameplaySettings, GeneralTabView, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, LanguageSettings, SoundTabView
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsPopupStyleTest.gd, GDTest/SettingsRowStyleTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd
Loads: —

