<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CanvasDropdownPlaytestTest.gd` — `class_name CanvasDropdownPlaytestTest` extends `GdUnitTestSuite`

`216` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the drop-down that is drawn on the board instead of inside an embedded popup. `OptionButton` puts its list in a `PopupMenu` - a `Window` with a render tar…

Constants:
- L16 `SCENE_PATH: String`
- L17 `SEED: int = 424242`
- L18 `MAX_WAIT_FRAMES: int = 900`
- L19 `SETTLE_FRAMES: int = 24`
- L20 `CONSENT_PATH: String = "user://_dropdown_consent.json"`
- L21 `AUDIO_PATH: String = "user://_dropdown_audio.json"`
- L22 `HOTKEY_PATH: String = "user://_dropdown_hotkeys.json"`
- L23 `DISPLAY_DIR: String = "user://_dropdown_display"`
- L24 `TIME_SCALE: float = 8.0`

State:
- L26 `_scene: BattleScene`
- L27 `_driver: UiInteractionDriver`

Public API:
- L30-32 `before_test() -> void`
- L35-42 `after_test() -> void`
- L47-75 `test_the_list_opens_on_the_board_and_a_click_chooses_an_entry() -> void` — The list is drawn on the board's canvas, so the engine never builds a popup window for it - and the entry the pointer lands on really is the entry that was chos…
- L80-101 `test_escape_and_a_click_outside_dismiss_the_list_without_choosing() -> void` — The list is a menu while it is open: Escape and a click anywhere else both put it away, and the page behind is left exactly as it was.
- L106-122 `test_the_keyboard_walks_the_list_and_accept_takes_the_entry() -> void` — A pad or a keyboard reaches the list without a pointer: the arrows walk the highlight and the accept key takes the entry the highlight is on.

Private:
- L128-132 `_engine_popups`
- L135-145 `_open_aspect_dropdown`
- L148-166 `_open`
- L169-173 `_dismiss_consent`
- L178-184 `_open_options`
- L187-189 `_frames`
- L192-197 `_wait_for_player_action`
- L200-203 `_tab_container`
- L206-214 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, CanvasDropdown, GameState, GraphicsSettings, GraphicsTabView, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

