<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HotkeysTabView.gd` — `class_name HotkeysTabView` extends `VBoxContainer`

`524` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L43 `BUTTON_STATES: Array[String]`
- L46 `BOLT_STATES: Array[String]` — A toggle button draws `pressed` while it is on and `hover_pressed` while it is on *and* hovered, so both need a style or the lit chip loses its hover.
- L48 `KEYCAP_BG: Color = UiPalette.KEYCAP_BG`
- L49 `KEYCAP_HOVER_BG: Color = UiPalette.KEYCAP_HOVER_BG`
- L50 `KEYCAP_PRESSED_BG: Color = UiPalette.KEYCAP_PRESSED_BG`
- L51 `KEYCAP_BORDER: Color = UiPalette.KEYCAP_BORDER`
- L52 `KEYCAP_ACTIVE_BORDER: Color = UiPalette.KEYCAP_ACTIVE_BORDER`
- L53 `BOLT_BG: Color = Color(0.07, 0.09, 0.13, 1.0)`
- L54 `BOLT_HOVER_BG: Color = Color(0.12, 0.17, 0.23, 1.0)`
- L55 `BOLT_ON_BG: Color = UiPalette.BOLT_ON_BG`
- L56 `BOLT_BORDER: Color = Color(0.26, 0.42, 0.54, 0.9)`
- L57 `BOLT_HOVER_BORDER: Color = Color(0.45, 0.70, 0.88)`
- L58 `BOLT_ON_BORDER: Color = UiPalette.BOLT_ON_BORDER`
- L65 `FOCUS_BORDER: Color = KEYCAP_ACTIVE_BORDER` — The ring a focused control draws, in the tone a hovered keycap already uses. It lives on this page because this is where the window's control chrome and its lit…
- L66 `FOCUS_BORDER_WIDTH: int = 2`
- L67 `CAPTION_COLOR: Color = UiPalette.CAPTION_COLOR`
- L68 `CAPTURE_COLOR: Color = UiPalette.CAPTURE_COLOR`
- L70 `QUICK_CAST_ON_COLOR: Color = UiPalette.QUICK_CAST_ON_COLOR` — A lit quick-cast chip is bright cyan; an off one reads as inert slate.
- L71 `QUICK_CAST_OFF_COLOR: Color = Color(0.46, 0.55, 0.66)`
- L72 `QUICK_CAST_OFF_HOVER_COLOR: Color = Color(0.66, 0.78, 0.90)`
- L75 `TAB_TITLE: String = "Hotkeys"` — The tab title, and the node name the TabContainer shows as the tab label.
- L76 `ALLY_GROUP_TITLE: String = "Allies & Ultimates"`
- L77 `TURN_GROUP_TITLE: String = "Turn Actions"`
- L78 `CARD_GROUP_TITLE: String = "Hand Cards"`
- L79 `OPTIONS_TITLE: String = "Quick Cast Options"`
- L80 `QUICK_CAST_ALL_TEXT: String = "Quick Cast All"`
- L81 `NORMAL_CAST_ALL_TEXT: String = "Normal Cast All"`
- L82 `INDICATOR_TEXT: String = "Quick Cast With Indicator"`
- L83 `SWITCH_ON_PRESS_TEXT: String`
- L84 `CAPTURE_GLYPH: String = "…"`
- L86 `BOLT_TOOLTIP: String` — Hover text for a quick-cast bolt. `%s` is the state the press would switch to.
- L89 `TURN_BOLT_TOOLTIP: String` — Hover text for a turn action's bolt. Those keys have no target to pick, so the flag is stored with the slot rather than promising a second press it will never t…
- L91 `OPTION_HINTS: Dictionary = {` — One line of why per option button, keyed by its own label.
- L97 `CAPTURE_PROMPT: String`
- L98 `RESERVED_PROMPT: String`
- L101 `QUICK_CAST_ICON: Texture2D` — Placeholder art for the quick-cast bolt, the same stand-in the mute buttons use.

State:
- L106 `keycap_buttons: Dictionary = {}` — Keycap buttons, keyed by action id. Exposed so a test can click a real one.
- L108 `quick_cast_buttons: Dictionary = {}` — Quick-cast toggles, keyed by action id (only the cast/play slots have one).
- L109 `quick_cast_all_button: Button`
- L110 `normal_cast_all_button: Button`
- L111 `indicator_check: CheckBox`
- L112 `switch_card_check: CheckBox`
- L113 `capture_label: Label`
- L117 `_source: HotkeySettings`
- L118 `_capturing_action: String = ""`
- L119 `_hint_override: String = ""`
- L121 `_syncing: bool = false`

Public API:
- L139-143 `refresh(settings: HotkeySettings) -> void` — Pushes a snapshot (HotkeySettings) into the widgets without emitting any change signal, so a refresh from the scene is never mistaken for a player edit.
- L147-148 `is_capturing() -> bool` — True while the page is waiting for the player to press a key.
- L152-153 `capturing_action() -> String` — The action a capture is currently bound to, or `""` when none is.
- L158-165 `cancel_capture() -> void` — Drops a capture without applying anything, so a key press outside the page is never swallowed.
- L169-174 `keycap_for(action_id: String) -> Button` — The keycap button for one action, or null when the id is unknown.
- L178-183 `quick_cast_for(action_id: String) -> Button` — The quick-cast toggle for one action, or null when it has none.
- L188-195 `static make_focus_box() -> StyleBoxFlat` — The square ring a focused control draws, drawn on top of its own state box and outside its edge, so the control keeps its hit box and its fill and only gains an…
- L201-207 `static attach_focus_ring(control: Control) -> void` — Makes one control reachable with a keyboard and a pad, and gives it the cue that shows where they are: the ring stylebox for a button-shaped control, and an out…

Private:
- L125-128 `_init`
- L131-133 `_notification`
- L211-226 `_build_layout`
- L229-238 `_build_bulk_row`
- L241-249 `_build_group`
- L252-274 `_build_tile`
- L277-290 `_build_bolt`
- L293-297 `_bolt_tooltip`
- L300-318 `_apply_bolt_style`
- L321-326 `_bolt_fill`
- L329-334 `_bolt_edge`
- L337-350 `_apply_keycap_style`
- L353-358 `_keycap_fill`
- L361-364 `_keycap_edge`
- L367-378 `_mark_slider_focus`
- L381-387 `_make_bulk_button`
- L390-395 `_make_check`
- L398-402 `_make_spacer`
- L405-411 `_make_label`
- L414-424 `_render`
- L427-437 `_render_keycap`
- L440-446 `_render_bolt`
- L449-456 `_render_capture_label`
- L459-462 `_begin_capture`
- L467-493 `_input`
- L496-500 `_on_keycap_pressed`
- L503-506 `_on_quick_cast_toggled`
- L509-510 `_on_quick_cast_all_pressed`
- L513-516 `_on_indicator_toggled`
- L519-522 `_on_switch_on_press_toggled`

Uses: HotkeySettings, SettingsRowChrome, UiPalette
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/ConvertButtonTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsPopupStyleTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/UiTokensTest.gd, Scenes/HUD/ControllerTabView.gd, Scenes/HUD/SettingsPopup.gd, Scenes/HUD/SettingsRowChrome.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: res://Scenes/BattleScene/Assets/icon2.png

