<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ControllerTabView.gd` — `class_name ControllerTabView` extends `VBoxContainer`

`464` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Controller page of the options window: the on/off switch, whatever Steam is doing to the pad, and one chip per action. View-only, like every other panel her…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L17 `controller_enabled_requested(enabled: bool)` — The enable switch was flipped.
- L19 `binding_change_requested(action_id: String, button: JoyButton)` — A chip was pressed and the next pad button should become this action's binding.
- L21 `steam_configurator_requested` — \"Configure in Steam\" was pressed.

Constants:
- L26 `TAB_TITLE: String = "Controller"` — The tab title, and the node name the TabContainer shows as the tab label.
- L27 `ENABLE_TEXT: String = "Enable Controller"`
- L29 `GAMEPAD_TITLE: String = "Gamepad"` — The page's own heading, so the switch below is not repeating a title.
- L30 `STEAM_TITLE: String = "Steam Input"`
- L31 `STEAM_BUTTON_TEXT: String = "Configure in Steam"`
- L32 `STEAM_OVERLAY_HINT: String`
- L33 `BATTLE_GROUP_TITLE: String = "Battle Actions"`
- L34 `CURSOR_GROUP_TITLE: String = "Cursor"`
- L35 `CAPTURE_GLYPH: String = "…"`
- L36 `CAPTURE_PROMPT: String`
- L37 `RESERVED_PROMPT: String`
- L38 `LOCKED_PROMPT: String`
- L39 `DISABLED_PROMPT: String`
- L42 `CHIP_SIZE: Vector2 = HotkeysTabView.KEYCAP_SIZE` — Chrome, borrowed from the Hotkeys page so the two pages are provably one surface.
- L43 `CHIP_BORDER_WIDTH: int = HotkeysTabView.KEYCAP_BORDER_WIDTH`
- L44 `CHIP_FONT_SIZE: int = HotkeysTabView.KEYCAP_FONT_SIZE`
- L45 `CAPTION_FONT_SIZE: int = HotkeysTabView.CAPTION_FONT_SIZE`
- L46 `SECTION_FONT_SIZE: int = HotkeysTabView.SECTION_FONT_SIZE`
- L47 `TITLE_FONT_SIZE: int = HotkeysTabView.TITLE_FONT_SIZE`
- L48 `TILE_SEPARATION: int = HotkeysTabView.TILE_SEPARATION`
- L49 `ROW_SEPARATION: int = HotkeysTabView.ROW_SEPARATION`
- L50 `CORNER_RADIUS: int = HotkeysTabView.CORNER_RADIUS`
- L51 `BUTTON_STATES: Array[String]`
- L52 `TITLE_COLOR: Color = HotkeysTabView.TITLE_COLOR`
- L53 `SECTION_COLOR: Color = HotkeysTabView.SECTION_COLOR`
- L54 `CAPTION_COLOR: Color = HotkeysTabView.CAPTION_COLOR`
- L55 `CAPTURE_COLOR: Color = HotkeysTabView.CAPTURE_COLOR`
- L56 `CHIP_BG: Color = HotkeysTabView.KEYCAP_BG`
- L57 `CHIP_HOVER_BG: Color = HotkeysTabView.KEYCAP_HOVER_BG`
- L58 `CHIP_PRESSED_BG: Color = HotkeysTabView.KEYCAP_PRESSED_BG`
- L59 `CHIP_BORDER: Color = HotkeysTabView.KEYCAP_BORDER`
- L60 `CHIP_ACTIVE_BORDER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER`
- L62 `LOCKED_BG: Color = Color(0.09, 0.10, 0.13, 1.0)` — A locked page reads as inert slate rather than as a broken set of buttons.
- L63 `LOCKED_BORDER: Color = Color(0.24, 0.27, 0.32, 0.9)`
- L64 `LOCKED_TEXT: Color = Color(0.44, 0.49, 0.56)`
- L65 `STEAM_ON_COLOR: Color = Color(0.45, 0.95, 1.0)`
- L66 `STEAM_OFF_COLOR: Color = Color(0.58, 0.66, 0.78)`
- L67 `STEAM_ON_BG: Color = Color(0.08, 0.20, 0.27, 1.0)`
- L68 `STEAM_ON_BORDER: Color = Color(0.45, 0.95, 1.0)`
- L69 `STEAM_OFF_BG: Color = Color(0.11, 0.14, 0.20, 1.0)`
- L70 `STEAM_OFF_BORDER: Color = Color(0.34, 0.42, 0.54, 0.9)`
- L71 `STATUS_FONT_SIZE: int = 11`

State:
- L76 `binding_buttons: Dictionary = {}` — Chips, keyed by action id. Exposed so a test can click a real one.
- L77 `enabled_check: CheckBox`
- L78 `steam_status_label: Label`
- L79 `steam_button: Button`
- L80 `capture_label: Label`
- L84 `_source: ControllerSettings`
- L85 `_steam: Dictionary = {}`
- L86 `_capturing_action: String = ""`
- L87 `_hint_override: String = ""`
- L90 `_syncing: bool = false`

Public API:
- L110-120 `refresh(settings: ControllerSettings, steam_status: Dictionary) -> void` — Pushes a ControllerSettings and the Steam status into the page without emitting any change signal, so a refresh from the scene is never mistaken for a player ed…
- L124-125 `is_capturing() -> bool` — True while the page is waiting for the player to press a pad button.
- L129-130 `capturing_action() -> String` — The action a capture is currently bound to, or `""` when none is.
- L135-142 `cancel_capture() -> void` — Drops a capture without applying anything, so a pad press outside the page is never swallowed.
- L146-151 `binding_for(action_id: String) -> Button` — The chip for one action, or null when the id is unknown.
- L155-156 `steam_active() -> bool` — True when Steam Input owns the layout, so the page is read-only.

Private:
- L94-97 `_init`
- L100-104 `_notification`
- L160-171 `_build_layout`
- L176-200 `_build_steam_row`
- L203-208 `_actions_of`
- L211-219 `_build_group`
- L222-241 `_build_tile`
- L244-257 `_apply_chip_style`
- L260-267 `_chip_fill`
- L270-275 `_chip_edge`
- L278-284 `_make_check`
- L287-293 `_make_label`
- L296-304 `_render`
- L307-321 `_render_chip`
- L327-328 `_lock_reason`
- L333-336 `_chip_tint`
- L339-348 `_render_steam`
- L351-360 `_style_steam_button`
- L363-369 `_reason`
- L372-379 `_render_capture_label`
- L382-385 `_begin_capture`
- L388-391 `_locked`
- L394-398 `_bool_of`
- L403-412 `_input`
- L415-429 `_handle_capture_key`
- L432-443 `_handle_capture_button`
- L446-452 `_on_chip_pressed`
- L455-458 `_on_enabled_toggled`
- L461-462 `_on_steam_pressed`

Uses: ControllerSettings, HotkeysTabView, SteamInputDetector
Used by: GDTest/BattleControllerPlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/SnapshotRunner.gd
Loads: —

