<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HotkeysTabView.gd` — `class_name HotkeysTabView` extends `VBoxContainer`

`408` lines · [back to the map](../../../CODEBASE_MAP.md)

> The Hotkeys page of the options window: one keycap per action, with a quick-cast toggle underneath every slot that can cast or play something. View-only, like e…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L18 `binding_change_requested(action_id: String, keycode: Key)` — A keycap was pressed and the next key should become this action's binding.
- L20 `quick_cast_change_requested(action_id: String, enabled: bool)` — One slot's quick-cast toggle was flipped.
- L22 `quick_cast_all_requested(enabled: bool)` — "Quick Cast All" / "Normal Cast All" was pressed.
- L24 `indicator_change_requested(enabled: bool)` — "Quick Cast With Indicator" was toggled.
- L26 `switch_on_press_change_requested(enabled: bool)` — "Switch selected card on press" was toggled.

Constants:
- L31 `CORNER_RADIUS: int = 0` — Square corners (0 px): the page and the debug palette's chrome are one surface.
- L32 `KEYCAP_SIZE: Vector2 = Vector2(54.0, 40.0)`
- L33 `BOLT_SIZE: Vector2 = Vector2(54.0, 18.0)`
- L34 `TILE_SEPARATION: int = 6`
- L35 `ROW_SEPARATION: int = 6`
- L36 `BULK_BUTTON_SIZE: Vector2 = Vector2(0.0, 26.0)`
- L37 `KEYCAP_BORDER_WIDTH: int = 2`
- L38 `KEYCAP_FONT_SIZE: int = 15`
- L39 `CAPTION_FONT_SIZE: int = 10`
- L40 `SECTION_FONT_SIZE: int = 12`
- L41 `TITLE_FONT_SIZE: int = 13`
- L42 `BUTTON_STATES: Array[String]`
- L44 `KEYCAP_BG: Color = Color(0.11, 0.14, 0.20, 1.0)`
- L45 `KEYCAP_BORDER: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L46 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L47 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L48 `CAPTION_COLOR: Color = Color(0.58, 0.66, 0.78)`
- L49 `CAPTURE_COLOR: Color = Color(1.0, 0.75, 0.38)`
- L51 `QUICK_CAST_ON_COLOR: Color = Color(0.45, 0.95, 1.0)` — A lit quick-cast bolt is bright cyan; an off one reads as inert slate.
- L52 `QUICK_CAST_OFF_COLOR: Color = Color(0.40, 0.46, 0.58)`
- L54 `PRIMARY_TITLE: String = "Primary Hotkeys"`
- L56 `TAB_TITLE: String = "Hotkeys"` — The tab title, and the node name the TabContainer shows as the tab label.
- L57 `OPTIONS_TITLE: String = "Quick Cast Options"`
- L58 `QUICK_CAST_ALL_TEXT: String = "Quick Cast All"`
- L59 `NORMAL_CAST_ALL_TEXT: String = "Normal Cast All"`
- L60 `INDICATOR_TEXT: String = "Quick Cast With Indicator"`
- L61 `SWITCH_ON_PRESS_TEXT: String`
- L62 `CAPTURE_GLYPH: String = "…"`
- L64 `BOLT_TOOLTIP: String` — Hover text for a quick-cast bolt. `%s` is the state the press would switch to.
- L66 `OPTION_HINTS: Dictionary = {` — One line of why per option checkbox, keyed by its own label.
- L70 `CAPTURE_PROMPT: String`
- L71 `RESERVED_PROMPT: String`
- L74 `QUICK_CAST_ICON: Texture2D` — Placeholder art for the quick-cast bolt, the same stand-in the mute buttons use.

State:
- L79 `keycap_buttons: Dictionary = {}` — Keycap buttons, keyed by action id. Exposed so a test can click a real one.
- L81 `quick_cast_buttons: Dictionary = {}` — Quick-cast toggles, keyed by action id (only the cast/play slots have one).
- L82 `quick_cast_all_button: Button`
- L83 `normal_cast_all_button: Button`
- L84 `indicator_check: CheckBox`
- L85 `switch_card_check: CheckBox`
- L86 `capture_label: Label`
- L90 `_source: HotkeySettings`
- L91 `_capturing_action: String = ""`
- L92 `_hint_override: String = ""`
- L95 `_syncing: bool = false`

Public API:
- L115-119 `refresh(settings: HotkeySettings) -> void` — Pushes a snapshot (HotkeySettings) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L123-124 `is_capturing() -> bool` — True while the page is waiting for the player to press a key.
- L128-129 `capturing_action() -> String` — The action a capture is currently bound to, or `""` when none is.
- L134-141 `cancel_capture() -> void` — Drops a capture without applying anything, so a key press outside the page is never swallowed.
- L145-150 `keycap_for(action_id: String) -> Button` — The keycap button for one action, or null when the id is unknown.
- L154-159 `quick_cast_for(action_id: String) -> Button` — The quick-cast toggle for one action, or null when it has none.

Private:
- L99-102 `_init`
- L105-109 `_notification`
- L163-179 `_build_layout`
- L182-191 `_build_bulk_row`
- L194-202 `_build_group`
- L205-228 `_build_tile`
- L231-246 `_build_bolt`
- L249-260 `_apply_keycap_style`
- L263-269 `_make_bulk_button`
- L272-277 `_make_check`
- L280-284 `_make_spacer`
- L287-293 `_make_label`
- L296-306 `_render`
- L309-319 `_render_keycap`
- L322-329 `_render_bolt`
- L332-339 `_render_capture_label`
- L342-345 `_begin_capture`
- L350-377 `_input`
- L380-384 `_on_keycap_pressed`
- L387-390 `_on_quick_cast_toggled`
- L393-394 `_on_quick_cast_all_pressed`
- L397-400 `_on_indicator_toggled`
- L403-406 `_on_switch_on_press_toggled`

Uses: DebugMenuPopup, HotkeySettings
Used by: GDTest/BattleScenePlaytestTest.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

