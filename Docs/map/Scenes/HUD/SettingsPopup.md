<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`703` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L42 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L44 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L46 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L48 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L50 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L53 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L55 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L57 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L59 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L61 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L63 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L66 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L68 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L70 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L73 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L76 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L78 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L80 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L84 `PANEL_WIDTH: float = 560.0`
- L85 `PANEL_HEIGHT: float = 520.0`
- L87 `VIEWPORT_MARGIN: float = 16.0` — Screen space the panel keeps clear on every edge when the screen is smaller than it is.
- L88 `PADDING: int = 12`
- L90 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L92 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L93 `ROW_SEPARATION: int = 8`
- L94 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L96 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L97 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L98 `BUTTON_STATES: Array[String]`
- L101 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L102 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L103 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L105 `TITLE_TEXT: String = "≡ SETTINGS"`
- L106 `RESTORE_TEXT: String = "Restore Defaults"`
- L107 `APPLY_TEXT: String = "Apply"`
- L108 `CANCEL_TEXT: String = "Cancel"`

State:
- L113 `apply_button: Button` — The four header/footer buttons.
- L114 `cancel_button: Button`
- L115 `restore_button: Button`
- L116 `close_button: Button`
- L119 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L122 `sound_view: SoundTabView` — The Sound page, exposed so a test can drive a real slider, click a real mute button or read a readout back.
- L125 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L128 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L131 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L134 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L138 `_tabs: TabContainer`
- L139 `_dragging: bool = false`
- L142 `_dirty: bool = false`

Public API:
- L185-188 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L193-196 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L201-204 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L214-220 `refresh_graphics(settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0, embedded: bool = false, msaa_supported: bool = true) -> void` — Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary one into the Graphics page without emitting any change signal. `prima…
- L225-228 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L233-235 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L240-246 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L250-251 `is_open() -> bool` — True while the window is on screen.
- L255-256 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L260-266 `accept() -> void` — Keeps the changes and closes.
- L270-276 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L281-288 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L292-295 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L305-314 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L146-155 `_init`
- L158-162 `_ready`
- L165-177 `_input`
- L319-327 `_seat_centered`
- L330-341 `_fit_to_viewport`
- L347-359 `_move_by`
- L362-372 `_apply_chrome`
- L375-378 `_tab_strip`
- L381-384 `_current_page`
- L387-394 `_shift_tab`
- L397-409 `_first_focusable`
- L412-418 `_release_focus`
- L421-441 `_build_layout`
- L444-477 `_build_header`
- L480-486 `_build_sound_tab`
- L489-492 `_build_graphics_tab`
- L495-498 `_build_accessibility_tab`
- L501-508 `_build_hotkeys_tab`
- L511-516 `_build_controller_tab`
- L519-539 `_build_footer`
- L542-548 `_set_page_hidden`
- L553-557 `_set_dirty`
- L562-576 `_style_apply_button`
- L579-588 `_percent_of`
- L591-601 `_truthy`
- L606-608 `_on_sound_volume_changed`
- L611-613 `_on_sound_mute_toggled`
- L616-618 `_on_sound_mute_all_toggled`
- L621-623 `_on_sound_mute_unfocused_toggled`
- L626-628 `_on_restore_pressed`
- L631-632 `_on_apply_pressed`
- L635-636 `_on_cancel_pressed`
- L639-640 `_on_close_pressed`
- L643-645 `_on_hotkey_bound`
- L648-650 `_on_hotkey_quick_cast_toggled`
- L653-655 `_on_hotkey_quick_cast_all`
- L658-660 `_on_hotkey_indicator_toggled`
- L663-665 `_on_hotkey_switch_on_press_toggled`
- L668-670 `_on_controller_enabled_toggled`
- L673-675 `_on_controller_bound`
- L678-679 `_on_steam_configurator_requested`
- L682-684 `_on_graphics_changed`
- L687-689 `_on_accessibility_changed`
- L694-701 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, ControllerSettings, ControllerTabView, DebugMenuPopup, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, SettingsRowChrome, SoundTabView
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

