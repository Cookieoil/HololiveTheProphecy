<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryViewportPlaytestTest.gd` — `class_name InventoryViewportPlaytestTest` extends `GdUnitTestSuite`

`316` lines · [back to the map](../../CODEBASE_MAP.md)

> Holds the bag window inside the logical viewport every accessibility UI scale leaves on a 720p screen: at 150% the screen is 853x480, so the bag has to shrink i…

Sections: Constants · Private Variables · Lifecycle Methods · Tests · Private Methods

Constants:
- L12 `SCENE_PATH: String`
- L13 `SEED: int = 424244`
- L14 `MAX_WAIT_FRAMES: int = 900`
- L15 `SETTLE_FRAMES: int = 24`
- L17 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L19 `SCALES: Array[float] = [1.15, 1.3, 1.5]` — Every UI scale the Accessibility page offers above the shipped 100%.
- L21 `CONSENT_PATH: String = "user://_bag_viewport_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L22 `AUDIO_PATH: String = "user://_bag_viewport_audio.json"`
- L23 `HOTKEY_PATH: String = "user://_bag_viewport_hotkeys.json"`
- L24 `CONTROLLER_PATH: String = "user://_bag_viewport_controller.json"`
- L25 `LANGUAGE_PATH: String = "user://_bag_viewport_language.json"`
- L26 `DISPLAY_DIR: String = "user://_bag_viewport_display"`

State:
- L30 `_scene: BattleScene`
- L31 `_driver: UiInteractionDriver`

Public API:
- L35-37 `before_test() -> void`
- L40-48 `after_test() -> void`
- L54-101 `test_the_bag_window_stays_on_screen_at_every_ui_scale() -> void` — Every offered UI scale keeps the window, the bag grid, the tray and the exits inside the viewport, with the controls a player needs reachable through the engine…
- L107-137 `test_a_long_translation_keeps_the_window_and_lock_button_on_screen() -> void` — A longer translation must not push the window wider than the screen: the item name trims to the row and the lock button keeps its own width, so the exits and th…
- L142-176 `test_a_long_holding_hint_keeps_the_window_on_screen_at_the_largest_scale() -> void` — The holding line is the header's tallest state, and the fit reserves exactly one line for it: a translated holding line must trim in place instead of wrapping t…
- L182-226 `test_the_socket_row_stays_reachable_at_the_largest_scale() -> void` — The socket row follows the description inside the item viewer's scroll: under a long effect line at the largest UI scale it scrolls below the fold, and scrubbin…

Private:
- L230-237 `_assert_reachable`
- L240-259 `_open`
- L262-266 `_dismiss_consent`
- L269-277 `_click`
- L280-283 `_bag_button`
- L286-290 `_clear_bag`
- L293-295 `_frames`
- L298-303 `_wait_for_player_action`
- L306-314 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, InventoryBinding, InventoryGridCanvas, InventoryItemVisuals, InventoryPopup, InventoryScreenFit, InventoryStashView, PlacedItem, StoneEffect, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

