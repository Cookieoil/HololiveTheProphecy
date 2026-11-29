<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HotkeysTabView.gd` — `class_name HotkeysTabView` extends `VBoxContainer`

`475` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L35 `BOLT_SIZE: Vector2 = Vector2(54.0, 24.0)` — The quick-cast chip under a keycap: the keycap's own width, and tall enough to be a real 24 px pointer target instead of a glyph with no hit box.
- L36 `TILE_SEPARATION: int = 6`
- L37 `ROW_SEPARATION: int = 6`
- L38 `BULK_BUTTON_SIZE: Vector2 = Vector2(0.0, 26.0)`
- L39 `KEYCAP_BORDER_WIDTH: int = 2`
- L40 `BOLT_BORDER_WIDTH: int = 1`
- L41 `KEYCAP_FONT_SIZE: int = 15`
- L42 `CAPTION_FONT_SIZE: int = 10`
- L43 `SECTION_FONT_SIZE: int = 12`
- L44 `TITLE_FONT_SIZE: int = 13`
- L45 `BUTTON_STATES: Array[String]`
- L48 `BOLT_STATES: Array[String]` — A toggle button draws `pressed` while it is on and `hover_pressed` while it is on *and* hovered, so both need a style or the lit chip loses its hover.
- L50 `KEYCAP_BG: Color = Color(0.11, 0.14, 0.20, 1.0)`
- L51 `KEYCAP_HOVER_BG: Color = Color(0.16, 0.21, 0.29, 1.0)`
- L52 `KEYCAP_PRESSED_BG: Color = Color(0.09, 0.13, 0.19, 1.0)`
- L53 `KEYCAP_BORDER: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L54 `KEYCAP_ACTIVE_BORDER: Color = Color(0.62, 0.88, 1.0)`
- L55 `BOLT_BG: Color = Color(0.07, 0.09, 0.13, 1.0)`
- L56 `BOLT_HOVER_BG: Color = Color(0.12, 0.17, 0.23, 1.0)`
- L57 `BOLT_ON_BG: Color = Color(0.10, 0.26, 0.34, 1.0)`
- L58 `BOLT_BORDER: Color = Color(0.26, 0.42, 0.54, 0.9)`
- L59 `BOLT_HOVER_BORDER: Color = Color(0.45, 0.70, 0.88)`
- L60 `BOLT_ON_BORDER: Color = Color(0.45, 0.95, 1.0)`
- L61 `TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR`
- L62 `SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR`
- L63 `CAPTION_COLOR: Color = Color(0.58, 0.66, 0.78)`
- L64 `CAPTURE_COLOR: Color = Color(1.0, 0.75, 0.38)`
- L66 `QUICK_CAST_ON_COLOR: Color = Color(0.45, 0.95, 1.0)` — A lit quick-cast chip is bright cyan; an off one reads as inert slate.
- L67 `QUICK_CAST_OFF_COLOR: Color = Color(0.46, 0.55, 0.66)`
- L68 `QUICK_CAST_OFF_HOVER_COLOR: Color = Color(0.66, 0.78, 0.90)`
- L70 `PRIMARY_TITLE: String = "Primary Hotkeys"`
- L72 `TAB_TITLE: String = "Hotkeys"` — The tab title, and the node name the TabContainer shows as the tab label.
- L73 `OPTIONS_TITLE: String = "Quick Cast Options"`
- L74 `QUICK_CAST_ALL_TEXT: String = "Quick Cast All"`
- L75 `NORMAL_CAST_ALL_TEXT: String = "Normal Cast All"`
- L76 `INDICATOR_TEXT: String = "Quick Cast With Indicator"`
- L77 `SWITCH_ON_PRESS_TEXT: String`
- L78 `CAPTURE_GLYPH: String = "…"`
- L80 `BOLT_TOOLTIP: String` — Hover text for a quick-cast bolt. `%s` is the state the press would switch to.
- L82 `OPTION_HINTS: Dictionary = {` — One line of why per option checkbox, keyed by its own label.
- L86 `CAPTURE_PROMPT: String`
- L87 `RESERVED_PROMPT: String`
- L90 `QUICK_CAST_ICON: Texture2D` — Placeholder art for the quick-cast bolt, the same stand-in the mute buttons use.

State:
- L95 `keycap_buttons: Dictionary = {}` — Keycap buttons, keyed by action id. Exposed so a test can click a real one.
- L97 `quick_cast_buttons: Dictionary = {}` — Quick-cast toggles, keyed by action id (only the cast/play slots have one).
- L98 `quick_cast_all_button: Button`
- L99 `normal_cast_all_button: Button`
- L100 `indicator_check: CheckBox`
- L101 `switch_card_check: CheckBox`
- L102 `capture_label: Label`
- L106 `_source: HotkeySettings`
- L107 `_capturing_action: String = ""`
- L108 `_hint_override: String = ""`
- L111 `_syncing: bool = false`

Public API:
- L131-135 `refresh(settings: HotkeySettings) -> void` — Pushes a snapshot (HotkeySettings) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L139-140 `is_capturing() -> bool` — True while the page is waiting for the player to press a key.
- L144-145 `capturing_action() -> String` — The action a capture is currently bound to, or `""` when none is.
- L150-157 `cancel_capture() -> void` — Drops a capture without applying anything, so a key press outside the page is never swallowed.
- L161-166 `keycap_for(action_id: String) -> Button` — The keycap button for one action, or null when the id is unknown.
- L170-175 `quick_cast_for(action_id: String) -> Button` — The quick-cast toggle for one action, or null when it has none.

Private:
- L115-118 `_init`
- L121-125 `_notification`
- L179-195 `_build_layout`
- L198-207 `_build_bulk_row`
- L210-218 `_build_group`
- L221-244 `_build_tile`
- L247-263 `_build_bolt`
- L266-283 `_apply_bolt_style`
- L286-291 `_bolt_fill`
- L294-299 `_bolt_edge`
- L302-314 `_apply_keycap_style`
- L317-322 `_keycap_fill`
- L325-328 `_keycap_edge`
- L331-337 `_make_bulk_button`
- L340-345 `_make_check`
- L348-352 `_make_spacer`
- L355-361 `_make_label`
- L364-374 `_render`
- L377-387 `_render_keycap`
- L390-396 `_render_bolt`
- L399-406 `_render_capture_label`
- L409-412 `_begin_capture`
- L417-444 `_input`
- L447-451 `_on_keycap_pressed`
- L454-457 `_on_quick_cast_toggled`
- L460-461 `_on_quick_cast_all_pressed`
- L464-467 `_on_indicator_toggled`
- L470-473 `_on_switch_on_press_toggled`

Uses: DebugMenuPopup, HotkeySettings
Used by: GDTest/BattleScenePlaytestTest.gd, Scenes/HUD/ControllerTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

