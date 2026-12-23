<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ControllerTabView.gd` — `class_name ControllerTabView` extends `VBoxContainer`

`440` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Controller page of the options window: the on/off switch, whatever Steam is doing to the pad, and one chip per action. View-only, like every other panel her…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L17 `controller_enabled_requested(enabled: bool)` — The enable switch was flipped.
- L19 `binding_change_requested(action_id: String, button: JoyButton)` — A chip was pressed and the next pad button should become this action's binding.
- L21 `steam_configurator_requested` — \"Configure in Steam\" was pressed.

Constants:
- L26 `TAB_TITLE: String = "Controller"` — The tab title, and the node name the TabContainer shows as the tab label.
- L27 `ENABLE_TEXT: String = "Enable Controller"`
- L28 `STEAM_TITLE: String = "Steam Input"`
- L29 `STEAM_BUTTON_TEXT: String = "Configure in Steam"`
- L30 `STEAM_OVERLAY_HINT: String`
- L31 `BATTLE_GROUP_TITLE: String = "Battle Actions"`
- L32 `CURSOR_GROUP_TITLE: String = "Cursor"`
- L33 `CAPTURE_GLYPH: String = "…"`
- L34 `CAPTURE_PROMPT: String`
- L35 `RESERVED_PROMPT: String`
- L36 `LOCKED_PROMPT: String`
- L37 `DISABLED_PROMPT: String`
- L40 `CHIP_SIZE: Vector2 = HotkeysTabView.KEYCAP_SIZE` — Chrome, borrowed from the Hotkeys page so the two pages are provably one surface.
- L41 `CHIP_BORDER_WIDTH: int = HotkeysTabView.KEYCAP_BORDER_WIDTH`
- L42 `CHIP_FONT_SIZE: int = HotkeysTabView.KEYCAP_FONT_SIZE`
- L43 `CAPTION_FONT_SIZE: int = HotkeysTabView.CAPTION_FONT_SIZE`
- L44 `TILE_SEPARATION: int = HotkeysTabView.TILE_SEPARATION`
- L45 `ROW_SEPARATION: int = HotkeysTabView.ROW_SEPARATION`
- L46 `CORNER_RADIUS: int = HotkeysTabView.CORNER_RADIUS`
- L47 `BUTTON_STATES: Array[String]`
- L48 `CAPTION_COLOR: Color = HotkeysTabView.CAPTION_COLOR`
- L49 `CAPTURE_COLOR: Color = HotkeysTabView.CAPTURE_COLOR`
- L50 `CHIP_BG: Color = HotkeysTabView.KEYCAP_BG`
- L51 `CHIP_HOVER_BG: Color = HotkeysTabView.KEYCAP_HOVER_BG`
- L52 `CHIP_PRESSED_BG: Color = HotkeysTabView.KEYCAP_PRESSED_BG`
- L53 `CHIP_BORDER: Color = HotkeysTabView.KEYCAP_BORDER`
- L54 `CHIP_ACTIVE_BORDER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER`
- L56 `LOCKED_BG: Color = Color(0.09, 0.10, 0.13, 1.0)` — A locked page reads as inert slate rather than as a broken set of buttons.
- L57 `LOCKED_BORDER: Color = Color(0.24, 0.27, 0.32, 0.9)`
- L58 `LOCKED_TEXT: Color = Color(0.44, 0.49, 0.56)`
- L59 `STEAM_ON_COLOR: Color = Color(0.45, 0.95, 1.0)`
- L60 `STEAM_OFF_COLOR: Color = Color(0.58, 0.66, 0.78)`
- L61 `STEAM_ON_BG: Color = Color(0.08, 0.20, 0.27, 1.0)`
- L62 `STEAM_ON_BORDER: Color = Color(0.45, 0.95, 1.0)`
- L63 `STEAM_OFF_BG: Color = Color(0.11, 0.14, 0.20, 1.0)`
- L64 `STEAM_OFF_BORDER: Color = Color(0.34, 0.42, 0.54, 0.9)`
- L65 `STATUS_FONT_SIZE: int = 11`

State:
- L70 `binding_buttons: Dictionary = {}` — Chips, keyed by action id. Exposed so a test can click a real one.
- L71 `enabled_check: CheckBox`
- L72 `steam_status_label: Label`
- L73 `steam_button: Button`
- L74 `capture_label: Label`
- L78 `_source: ControllerSettings`
- L79 `_steam: Dictionary = {}`
- L80 `_capturing_action: String = ""`
- L81 `_hint_override: String = ""`
- L83 `_syncing: bool = false`

Public API:
- L101-110 `refresh(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam status into the page without emitting any change signal, so a refresh from the scene is never mistaken for a player ed…
- L114-115 `is_capturing() -> bool` — True while the page is waiting for the player to press a pad button.
- L119-120 `capturing_action() -> String` — The action a capture is currently bound to, or `""` when none is.
- L125-132 `cancel_capture() -> void` — Drops a capture without applying anything, so a pad press outside the page is never swallowed.
- L136-141 `binding_for(action_id: String) -> Button` — The chip for one action, or null when the id is unknown.
- L145-146 `steam_active() -> bool` — True when Steam Input owns the layout, so the page is read-only.

Private:
- L87-90 `_init`
- L93-95 `_notification`
- L150-160 `_build_layout`
- L163-182 `_build_steam_row`
- L185-190 `_actions_of`
- L193-201 `_build_group`
- L204-223 `_build_tile`
- L226-239 `_apply_chip_style`
- L242-249 `_chip_fill`
- L252-257 `_chip_edge`
- L260-266 `_make_check`
- L269-275 `_make_label`
- L278-286 `_render`
- L289-303 `_render_chip`
- L306-307 `_lock_reason`
- L310-313 `_chip_tint`
- L316-325 `_render_steam`
- L328-337 `_style_steam_button`
- L340-346 `_reason`
- L349-356 `_render_capture_label`
- L359-362 `_begin_capture`
- L365-368 `_locked`
- L371-375 `_bool_of`
- L380-389 `_input`
- L392-406 `_handle_capture_key`
- L409-419 `_handle_capture_button`
- L422-428 `_on_chip_pressed`
- L431-434 `_on_enabled_toggled`
- L437-438 `_on_steam_pressed`

Uses: ControllerSettings, HotkeysTabView, HudOptionsChrome, SteamInputDetector
Used by: GDTest/BattleControllerPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/SnapshotRunner.gd
Loads: —

