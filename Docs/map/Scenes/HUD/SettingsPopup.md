<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`897` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L94 `SLIDER_MIN_WIDTH: float = 260.0`
- L95 `READOUT_WIDTH: float = 34.0`
- L96 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L97 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L99 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L100 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L101 `BUTTON_STATES: Array[String]`
- L104 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L107 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L108 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L109 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L110 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L111 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L112 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L114 `TITLE_TEXT: String = "≡ SETTINGS"`
- L115 `RESTORE_TEXT: String = "Restore Defaults"`
- L116 `APPLY_TEXT: String = "Apply"`
- L117 `CANCEL_TEXT: String = "Cancel"`
- L118 `SOUND_TAB_TITLE: String = "Sound"`
- L119 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L120 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L123 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L124 `UNMUTE_ICON: Texture2D`

State:
- L130 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L131 `mute_buttons: Dictionary = {}`
- L132 `readouts: Dictionary = {}`
- L134 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L135 `mute_unfocused_box: CheckBox`
- L136 `apply_button: Button`
- L137 `cancel_button: Button`
- L138 `restore_button: Button`
- L139 `close_button: Button`
- L142 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L145 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L148 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L151 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L154 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L158 `_tabs: TabContainer`
- L159 `_dragging: bool = false`
- L162 `_syncing: bool = false`
- L165 `_dirty: bool = false`

Public API:
- L208-212 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L217-220 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L225-228 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L233-236 `refresh_graphics(settings: GraphicsSettings, monitor_count: int) -> void` — Pushes a GraphicsSettings and the monitor count into the Graphics page without emitting any change signal.
- L241-244 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L249-251 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L256-262 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L266-267 `is_open() -> bool` — True while the window is on screen.
- L271-272 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L276-282 `accept() -> void` — Keeps the changes and closes.
- L286-292 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L297-304 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L308-311 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.
- L321-330 `focus_first_control() -> Control` — Puts the keyboard on the page that is showing and returns the control that took it. Godot focuses nothing when a Control becomes visible, so a window opened wit…

Private:
- L169-178 `_init`
- L181-185 `_ready`
- L188-200 `_input`
- L335-343 `_seat_centered`
- L346-357 `_fit_to_viewport`
- L363-375 `_move_by`
- L378-388 `_apply_chrome`
- L391-394 `_tab_strip`
- L397-400 `_current_page`
- L403-410 `_shift_tab`
- L413-425 `_first_focusable`
- L428-434 `_release_focus`
- L437-457 `_build_layout`
- L460-489 `_build_header`
- L492-513 `_build_sound_tab`
- L519-568 `_build_channel_row`
- L571-574 `_build_graphics_tab`
- L577-580 `_build_accessibility_tab`
- L583-590 `_build_hotkeys_tab`
- L593-598 `_build_controller_tab`
- L601-621 `_build_footer`
- L624-630 `_set_page_hidden`
- L633-637 `_make_tab`
- L640-646 `_make_label`
- L649-654 `_make_check`
- L657-662 `_bus_title`
- L665-670 `_slider_for`
- L673-678 `_mute_button_for`
- L681-693 `_apply_volumes`
- L696-711 `_apply_mutes`
- L714-719 `_apply_readout`
- L722-731 `_style_mute_button`
- L736-740 `_set_dirty`
- L745-759 `_style_apply_button`
- L762-771 `_percent_of`
- L774-784 `_truthy`
- L789-795 `_on_slider_changed`
- L798-803 `_on_mute_toggled`
- L806-810 `_on_mute_all_toggled`
- L813-817 `_on_mute_unfocused_toggled`
- L820-822 `_on_restore_pressed`
- L825-826 `_on_apply_pressed`
- L829-830 `_on_cancel_pressed`
- L833-834 `_on_close_pressed`
- L837-839 `_on_hotkey_bound`
- L842-844 `_on_hotkey_quick_cast_toggled`
- L847-849 `_on_hotkey_quick_cast_all`
- L852-854 `_on_hotkey_indicator_toggled`
- L857-859 `_on_hotkey_switch_on_press_toggled`
- L862-864 `_on_controller_enabled_toggled`
- L867-869 `_on_controller_bound`
- L872-873 `_on_steam_configurator_requested`
- L876-878 `_on_graphics_changed`
- L881-883 `_on_accessibility_changed`
- L888-895 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, ControllerSettings, ControllerTabView, DebugMenuPopup, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView, SettingsRowChrome
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

