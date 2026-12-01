<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`831` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L86 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L88 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L90 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L94 `PANEL_WIDTH: float = 560.0`
- L99 `PANEL_HEIGHT: float = 536.0` — Tall enough for the tallest page's fold - the Hotkeys page's card bolts - after the interface moved to a face whose line box is taller than the engine's own. It…
- L101 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L102 `PADDING: int = 12`
- L104 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L106 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L107 `ROW_SEPARATION: int = 8`
- L108 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L112 `DROPDOWN_LAYER: int = 27` — The canvas layer a page's dropdown list is drawn on. Above this window (25) so a list is never cut off by the page that holds it, and below the result cutscene…
- L114 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L115 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L116 `BUTTON_STATES: Array[String]`
- L119 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L120 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L121 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L123 `TITLE_TEXT: String = "≡ SETTINGS"`
- L124 `RESTORE_TEXT: String = "Restore Defaults"`
- L125 `APPLY_TEXT: String = "Apply"`
- L126 `CANCEL_TEXT: String = "Cancel"`

State:
- L131 `apply_button: Button` — The four header/footer buttons.
- L132 `cancel_button: Button`
- L133 `restore_button: Button`
- L134 `close_button: Button`
- L137 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L140 `general_view: GeneralTabView` — The General page, exposed so a test can open the real selector and read the sample words back.
- L143 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L146 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L149 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L152 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L155 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L159 `_tabs: TabContainer`
- L160 `_dragging: bool = false`
- L161 `_dropdown_layer: CanvasLayer`
- L162 `_dropdown_host: Control`
- L163 `_column: VBoxContainer`
- L166 `_dirty: bool = false`
- L169 `_tab_ring: bool = false`

Public API:
- L215-218 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L223-226 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L231-234 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L244-250 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L255-258 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L262-265 `refresh_general(settings: LanguageSettings) -> void` — Pushes a LanguageSettings into the General page without emitting any change signal.
- L270-272 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L278-284 `set_general_tab_visible(is_visible: bool) -> void` — Hides or shows the General page. A staged flag that is off for this run leaves the options window reading as it shipped, and the window moves off a hidden page…
- L293-299 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline. The window is fitted to the s…
- L303-304 `is_open() -> bool` — True while the window is on screen.
- L308-309 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L313-319 `accept() -> void` — Keeps the changes and closes.
- L323-329 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L334-341 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L345-348 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L358-367 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L173-183 `_init`
- L186-190 `_ready`
- L193-207 `_input`
- L372-380 `_seat_centered`
- L383-396 `_fit_to_viewport`
- L399-403 `_content_width`
- L408-411 `_settle_on_screen`
- L414-416 `_focus_and_settle`
- L422-434 `_move_by`
- L437-447 `_apply_chrome`
- L452-467 `_build_dropdown_host`
- L470-473 `_tab_strip`
- L477-481 `_is_navigation_event`
- L484-488 `_attach_tab_ring`
- L491-494 `_current_page`
- L497-504 `_shift_tab`
- L507-511 `_first_visible_tab`
- L514-526 `_first_focusable`
- L529-535 `_release_focus`
- L538-562 `_build_layout`
- L565-598 `_build_header`
- L601-604 `_build_general_tab`
- L607-613 `_build_sound_tab`
- L616-619 `_build_graphics_tab`
- L622-625 `_build_accessibility_tab`
- L628-635 `_build_hotkeys_tab`
- L638-643 `_build_controller_tab`
- L646-666 `_build_footer`
- L669-675 `_set_page_hidden`
- L678-682 `_set_dirty`
- L685-699 `_style_apply_button`
- L702-711 `_percent_of`
- L714-724 `_truthy`
- L729-731 `_on_sound_volume_changed`
- L734-736 `_on_sound_mute_toggled`
- L739-741 `_on_sound_mute_all_toggled`
- L744-746 `_on_sound_mute_unfocused_toggled`
- L749-751 `_on_restore_pressed`
- L754-755 `_on_apply_pressed`
- L758-759 `_on_cancel_pressed`
- L762-763 `_on_close_pressed`
- L766-768 `_on_hotkey_bound`
- L771-773 `_on_hotkey_quick_cast_toggled`
- L776-778 `_on_hotkey_quick_cast_all`
- L781-783 `_on_hotkey_indicator_toggled`
- L786-788 `_on_hotkey_switch_on_press_toggled`
- L791-793 `_on_controller_enabled_toggled`
- L796-798 `_on_controller_bound`
- L801-802 `_on_steam_configurator_requested`
- L805-807 `_on_graphics_changed`
- L810-812 `_on_accessibility_changed`
- L815-817 `_on_language_changed`
- L822-829 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, CanvasDropdown, ControllerSettings, ControllerTabView, DebugMenuPopup, GeneralTabView, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, HudOptionsChrome, LanguageSettings, SettingsRowChrome, SoundTabView
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd
Loads: —

