<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryModalPlaytestTest.gd` — `class_name InventoryModalPlaytestTest` extends `GdUnitTestSuite`

`233` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the bag window's modal contract through real input: the board's own hotkeys stay inert while the window is up, no control in it can take the keyboard, and…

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
- L81-103 `test_combat_hotkeys_do_not_fire_while_the_bag_is_open() -> void` — The bag is a window the player is reading, so the board's own keys must not act behind it: an End Turn or a card key spent there answers a board the window is c…
- L109-129 `test_a_bag_change_that_removes_the_held_piece_releases_the_hand() -> void` — A bag that changes from under an open window - a debug grant, a wave rebuild - can take the piece the player is carrying with it, and the hand has to be let go:…

Private:
- L134-153 `_open`
- L156-160 `_dismiss_consent`
- L163-171 `_click`
- L174-177 `_bag_button`
- L180-184 `_clear_bag`
- L187-192 `_show_bag`
- L195-197 `_frames`
- L199-204 `_focusable_controls`
- L207-211 `_names_of`
- L214-219 `_wait_for_player_action`
- L222-230 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, HudTooltipOverlay, InventoryBinding, InventoryPopup, InventoryStashView, PlacedItem, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

