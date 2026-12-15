<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryModalPlaytestTest.gd` — `class_name InventoryModalPlaytestTest` extends `GdUnitTestSuite`

`323` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the modal contract of the bag window and the pile viewer through real input: the board's own hotkeys and pad stay inert while a modal is up, no control in…

Sections: Constants · Private Variables · Lifecycle Methods · Tests · Private Methods

Constants:
- L12 `SCENE_PATH: String`
- L15 `SEED: int = 424245` — The guard suite's own seed, so both suites open the same board and a change in one is the only difference between their runs.
- L16 `MAX_WAIT_FRAMES: int = 900`
- L17 `SETTLE_FRAMES: int = 24`
- L19 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L22 `CONSENT_PATH: String = "user://_bag_modal_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer. Named apart from the guard suite's, so a run of both never has one suite deleting the ot…
- L23 `AUDIO_PATH: String = "user://_bag_modal_audio.json"`
- L24 `HOTKEY_PATH: String = "user://_bag_modal_hotkeys.json"`
- L25 `CONTROLLER_PATH: String = "user://_bag_modal_controller.json"`
- L26 `LANGUAGE_PATH: String = "user://_bag_modal_language.json"`
- L27 `DISPLAY_DIR: String = "user://_bag_modal_display"`

State:
- L31 `_scene: BattleScene`
- L32 `_driver: UiInteractionDriver`

Public API:
- L36-38 `before_test() -> void`
- L41-48 `after_test() -> void`
- L56-75 `test_no_control_in_the_bag_window_takes_keyboard_focus() -> void` — The window is modal and read on the keyboard, so nothing in it may take focus: a focused button eats the Space/Enter the board's own hotkeys read, and the bag's…
- L82-111 `test_combat_hotkeys_do_not_fire_while_the_bag_is_open() -> void` — The bag is a window the player is reading, so the board's own keys must not act behind it: an End Turn or a card key spent there answers a board the window is c…
- L117-139 `test_the_gamepad_does_not_fire_while_the_bag_is_open() -> void` — A pad routed through the same turn loop must be inert behind the bag too: the shoulder keys end the turn and convert, and Start raises the pause menu. The same…
- L145-179 `test_a_bag_change_that_removes_the_held_piece_releases_the_hand() -> void` — A bag that changes from under an open window - a debug grant, a wave rebuild - can take the piece the player is carrying and the host the viewer is locked on wi…
- L184-216 `test_the_pile_viewer_gates_the_board_like_the_bag_does() -> void` — The pile viewer is a modal over the same board: its only key is Escape, so the combat hotkeys and the pad must stay inert while the piles are up and go live onc…

Private:
- L221-243 `_open`
- L246-250 `_dismiss_consent`
- L253-261 `_click`
- L264-267 `_bag_button`
- L270-274 `_clear_bag`
- L277-282 `_show_bag`
- L285-287 `_frames`
- L289-294 `_focusable_controls`
- L297-301 `_names_of`
- L304-309 `_wait_for_player_action`
- L312-320 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, HotkeySettings, HudTooltipOverlay, InventoryBinding, InventoryPopup, InventoryStashView, PileViewerBinding, PileViewerPopup, PlacedItem, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

