<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryModalPlaytestTest.gd` — `class_name InventoryModalPlaytestTest` extends `GdUnitTestSuite`

`384` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the modal contract of the bag window and the pile viewer through real input: the board's own hotkeys, pad and board clicks stay inert while a modal is up,…

Sections: Constants · Private Variables · Lifecycle Methods · Tests · Private Methods

Constants:
- L13 `SCENE_PATH: String`
- L16 `SEED: int = 424245` — The guard suite's own seed, so both suites open the same board and a change in one is the only difference between their runs.
- L17 `MAX_WAIT_FRAMES: int = 900`
- L18 `SETTLE_FRAMES: int = 24`
- L20 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L23 `CONSENT_PATH: String = "user://_bag_modal_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer. Named apart from the guard suite's, so a run of both never has one suite deleting the ot…
- L24 `AUDIO_PATH: String = "user://_bag_modal_audio.json"`
- L25 `HOTKEY_PATH: String = "user://_bag_modal_hotkeys.json"`
- L26 `CONTROLLER_PATH: String = "user://_bag_modal_controller.json"`
- L27 `LANGUAGE_PATH: String = "user://_bag_modal_language.json"`
- L28 `DISPLAY_DIR: String = "user://_bag_modal_display"`

State:
- L32 `_scene: BattleScene`
- L33 `_driver: UiInteractionDriver`

Public API:
- L37-39 `before_test() -> void`
- L42-49 `after_test() -> void`
- L57-76 `test_no_control_in_the_bag_window_takes_keyboard_focus() -> void` — The window is modal and read on the keyboard, so nothing in it may take focus: a focused button eats the Space/Enter the board's own hotkeys read, and the bag's…
- L83-112 `test_combat_hotkeys_do_not_fire_while_the_bag_is_open() -> void` — The bag is a window the player is reading, so the board's own keys must not act behind it: an End Turn or a card key spent there answers a board the window is c…
- L118-140 `test_the_gamepad_does_not_fire_while_the_bag_is_open() -> void` — A pad routed through the same turn loop must be inert behind the bag too: the shoulder keys end the turn and convert, and Start raises the pause menu. The same…
- L146-180 `test_a_bag_change_that_removes_the_held_piece_releases_the_hand() -> void` — A bag that changes from under an open window - a debug grant, a wave rebuild - can take the piece the player is carrying and the host the viewer is locked on wi…
- L185-215 `test_the_pile_viewer_gates_the_board_like_the_bag_does() -> void` — The pile viewer is a modal over the same board: its only key is Escape, so the combat hotkeys and the pad must stay inert while the piles are up and go live onc…
- L221-256 `test_board_clicks_behind_the_pile_viewer_leave_the_pinned_callout_alone() -> void` — The pile viewer covers the board like the bag does, so a click or tap meant for it must not reach the ally-kit handler underneath: a callout pinned through the…

Private:
- L261-283 `_open`
- L286-290 `_dismiss_consent`
- L293-301 `_click`
- L304-307 `_bag_button`
- L310-313 `_deck_stat`
- L316-328 `_point_off_callout`
- L331-335 `_clear_bag`
- L338-343 `_show_bag`
- L346-348 `_frames`
- L350-355 `_focusable_controls`
- L358-362 `_names_of`
- L365-370 `_wait_for_player_action`
- L373-381 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, HotkeySettings, HudTooltipOverlay, InventoryBinding, InventoryPopup, InventoryStashView, PileViewerBinding, PileViewerPopup, PlacedItem, SkillTooltipPopup, TelemetryConsent, TooltipInspectionState, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

