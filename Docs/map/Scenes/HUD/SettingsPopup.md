<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SettingsPopup.gd` — `class_name SettingsPopup` extends `PanelContainer`

`786` lines · [back to the map](../../../CODEBASE_MAP.md)

> The options window, opened from the top bar's Settings icon. Built in code and drawn in the debug palette's chrome - the same background, border, corner and pad…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L25 `volume_changed(bus: String, linear: float)` — A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
- L27 `bus_mute_toggled(bus: String, muted: bool)` — A channel's mute button was toggled.
- L29 `mute_all_toggled(muted: bool)` — "Disable All Sound" was toggled.
- L31 `mute_unfocused_toggled(muted: bool)` — "Mute When Unfocused" was toggled.
- L33 `restore_defaults_requested` — "Restore Defaults" was pressed.
- L36 `hotkey_bound(action_id: String, keycode: Key)` — A keycap was pressed on the Hotkeys page and the next key should become that action's binding. KEY_NONE means the player asked to unbind it.
- L38 `hotkey_quick_cast_toggled(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L40 `hotkey_quick_cast_all(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L42 `hotkey_indicator_toggled(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L44 `hotkey_switch_on_press_toggled(enabled: bool)` — "Switch selected card upon pressing another slot" was toggled.
- L46 `controller_enabled_toggled(enabled: bool)` — The Controller page's enable switch was flipped.
- L49 `controller_bound(action_id: String, button: JoyButton)` — A Controller page chip was pressed and the next pad button should become that action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
- L51 `steam_configurator_requested` — The Controller page asked Steam to open its own Controller Configurator.
- L53 `graphics_changed(snapshot: Dictionary)` — A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
- L55 `graphics_reset_requested` — The Graphics page's own "Reset to Default" was pressed.
- L58 `accessibility_changed(snapshot: Dictionary)` — An Accessibility page control changed. The payload is a fresh AccessibilitySettings.to_dict().
- L60 `accessibility_reset_requested` — The Accessibility page's own "Reset to Default" was pressed.
- L63 `opened` — The window just became visible. DisplayOptionBinding snapshots its two records here so Cancel can put them back, and repaints both pages from the live engine.
- L65 `accepted` — "Okay" (or the close button) was pressed: keep the changes.
- L67 `cancelled` — "Cancel" was pressed: put the mix back the way it was when the window opened.

Constants:
- L71 `PANEL_WIDTH: float = 560.0`
- L72 `PANEL_HEIGHT: float = 520.0`
- L73 `PADDING: int = 12`
- L75 `CORNER_RADIUS: int = 0` — Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
- L77 `BORDER_WIDTH: int = 2` — Accent border width, shared with the debug palette and the hover tooltip slab.
- L78 `ROW_SEPARATION: int = 8`
- L79 `SLIDER_MIN_WIDTH: float = 260.0`
- L80 `READOUT_WIDTH: float = 34.0`
- L81 `MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)`
- L82 `FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)`
- L84 `APPLY_OUTLINE_WIDTH: int = 1` — The thin outline the Apply button wears while the mix has unsaved changes.
- L85 `APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)`
- L86 `BUTTON_STATES: Array[String]`
- L89 `ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)` — Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the top-bar icons give.
- L92 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — Palette lifted from the debug palette, so the two panels are provably one chrome.
- L93 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L94 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L95 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L96 `READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR`
- L97 `MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)`
- L99 `TITLE_TEXT: String = "≡ SETTINGS"`
- L100 `RESTORE_TEXT: String = "Restore Defaults"`
- L101 `APPLY_TEXT: String = "Apply"`
- L102 `CANCEL_TEXT: String = "Cancel"`
- L103 `SOUND_TAB_TITLE: String = "Sound"`
- L104 `MUTE_ALL_TEXT: String = "Disable All Sound"`
- L105 `MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"`
- L108 `MUTE_ICON: Texture2D` — Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute / unmute icons are drawn. Swapping them is a one-line change here.
- L109 `UNMUTE_ICON: Texture2D`

State:
- L115 `sliders: Dictionary = {}` — Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of reaching into private state.
- L116 `mute_buttons: Dictionary = {}`
- L117 `readouts: Dictionary = {}`
- L119 `mute_all_box: CheckBox` — The two global switches and the four header/footer buttons.
- L120 `mute_unfocused_box: CheckBox`
- L121 `apply_button: Button`
- L122 `cancel_button: Button`
- L123 `restore_button: Button`
- L124 `close_button: Button`
- L127 `header: HBoxContainer` — The header bar, which doubles as the drag handle: exposed so tooling can move the window with a real pointer drag instead of poking its offsets.
- L130 `hotkeys_view: HotkeysTabView` — The Hotkeys page, exposed so tooling can click a real keycap and so a test can read a keycap's label back.
- L133 `controller_view: ControllerTabView` — The Controller page, exposed so a test can click a real chip, read its label back and check the Steam banner without reaching into private state.
- L136 `graphics_view: GraphicsTabView` — The Graphics page, exposed so a test can click a real stepper arrow and read its value label back.
- L139 `accessibility_view: AccessibilityTabView` — The Accessibility page, exposed so a test can click a real checkbox and read the colour-blind value back.
- L143 `_tabs: TabContainer`
- L144 `_dragging: bool = false`
- L147 `_syncing: bool = false`
- L150 `_dirty: bool = false`

Public API:
- L171-175 `refresh(snapshot: Dictionary) -> void` — Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit…
- L180-183 `refresh_hotkeys(settings: HotkeySettings) -> void` — Pushes a HotkeySettings into the Hotkeys page without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L188-191 `refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam Input status into the Controller page without emitting any change signal.
- L196-199 `refresh_graphics(settings: GraphicsSettings, monitor_count: int) -> void` — Pushes a GraphicsSettings and the monitor count into the Graphics page without emitting any change signal.
- L204-207 `refresh_accessibility(settings: AccessibilitySettings) -> void` — Pushes an AccessibilitySettings into the Accessibility page without emitting any change signal.
- L212-214 `set_display_pages_visible(is_visible: bool) -> void` — Hides or shows the Graphics and Accessibility pages. A staged flag that is off for this run leaves the options window exactly as it shipped, without the two new…
- L219-223 `open_with(snapshot: Dictionary) -> void` — Shows the window with a snapshot of the current mix. Nothing has been changed yet, so the Apply button starts without its outline.
- L227-228 `is_open() -> bool` — True while the window is on screen.
- L232-233 `is_dirty() -> bool` — True while the mix holds changes the player has not saved yet.
- L237-242 `accept() -> void` — Keeps the changes and closes.
- L246-251 `cancel() -> void` — Puts the mix back the way it was when the window opened, and closes.
- L256-263 `show_tab(title: String) -> bool` — Selects a tab by its title. Tooling seam: the UI snapshot runner captures each tab, and a tester can jump straight to one.
- L267-270 `current_tab_title() -> String` — The title of the tab on screen, so a test can prove which page is showing.

Private:
- L154-163 `_init`
- L275-283 `_seat_centered`
- L289-301 `_move_by`
- L304-314 `_apply_chrome`
- L317-333 `_build_layout`
- L336-365 `_build_header`
- L368-389 `_build_sound_tab`
- L395-444 `_build_channel_row`
- L447-451 `_build_graphics_tab`
- L454-458 `_build_accessibility_tab`
- L461-468 `_build_hotkeys_tab`
- L471-476 `_build_controller_tab`
- L479-499 `_build_footer`
- L502-508 `_set_page_hidden`
- L511-516 `_make_tab`
- L519-525 `_make_label`
- L528-533 `_make_check`
- L536-541 `_bus_title`
- L544-549 `_slider_for`
- L552-557 `_mute_button_for`
- L560-572 `_apply_volumes`
- L575-590 `_apply_mutes`
- L593-598 `_apply_readout`
- L601-610 `_style_mute_button`
- L615-619 `_set_dirty`
- L624-638 `_style_apply_button`
- L641-650 `_percent_of`
- L653-663 `_truthy`
- L668-674 `_on_slider_changed`
- L677-682 `_on_mute_toggled`
- L685-689 `_on_mute_all_toggled`
- L692-696 `_on_mute_unfocused_toggled`
- L699-701 `_on_restore_pressed`
- L704-705 `_on_apply_pressed`
- L708-709 `_on_cancel_pressed`
- L712-713 `_on_close_pressed`
- L716-718 `_on_hotkey_bound`
- L721-723 `_on_hotkey_quick_cast_toggled`
- L726-728 `_on_hotkey_quick_cast_all`
- L731-733 `_on_hotkey_indicator_toggled`
- L736-738 `_on_hotkey_switch_on_press_toggled`
- L741-743 `_on_controller_enabled_toggled`
- L746-748 `_on_controller_bound`
- L751-752 `_on_steam_configurator_requested`
- L755-757 `_on_graphics_changed`
- L760-762 `_on_graphics_reset_requested`
- L765-767 `_on_accessibility_changed`
- L770-772 `_on_accessibility_reset_requested`
- L777-784 `_on_header_gui_input`

Uses: AccessibilitySettings, AccessibilityTabView, AudioSettings, ControllerSettings, ControllerTabView, DebugMenuPopup, GraphicsSettings, GraphicsTabView, HotkeySettings, HotkeysTabView
Used by: GDTest/AudioSystemTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: res://Scenes/BattleScene/Assets/icon.svg, res://Scenes/BattleScene/Assets/icon2.png

