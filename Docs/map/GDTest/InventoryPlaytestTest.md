<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryPlaytestTest.gd` — `class_name InventoryPlaytestTest` extends `GdUnitTestSuite`

`182` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route through the shared bag: mount the shipped scene, put a few components in the bag, then open it with a real click on the Bag button,…

Constants:
- L11 `SCENE_PATH: String`
- L13 `SEED: int = 424243` — A fixed seed, so the dealt hand is the same on every run.
- L14 `MAX_WAIT_FRAMES: int = 900`
- L15 `SETTLE_FRAMES: int = 24`
- L17 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L19 `CONSENT_PATH: String = "user://_bag_playtest_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L20 `AUDIO_PATH: String = "user://_bag_playtest_audio.json"`
- L21 `HOTKEY_PATH: String = "user://_bag_playtest_hotkeys.json"`
- L22 `CONTROLLER_PATH: String = "user://_bag_playtest_controller.json"`
- L23 `LANGUAGE_PATH: String = "user://_bag_playtest_language.json"`
- L24 `DISPLAY_DIR: String = "user://_bag_playtest_display"`

State:
- L26 `_scene: BattleScene`
- L27 `_driver: UiInteractionDriver`

Public API:
- L30-32 `before_test() -> void`
- L35-42 `after_test() -> void`
- L121-133 `test_the_bag_button_opens_the_window_and_escape_closes_it() -> void` — The Bag button opens the window, and Escape closes it again without leaking the press to the board behind it.
- L138-142 `test_the_button_is_absent_when_the_flag_is_off() -> void` — With the staged flag off the button is not on the bar at all, so a run that is not in the experiment cannot open a bag it does not have.
- L147-163 `test_an_item_can_be_picked_up_and_moved_to_another_cell() -> void` — A placed item is picked up with a click and put down on another cell with a second click, and the run's numbers follow it - the bag is the only thing that chang…
- L168-181 `test_a_recipe_is_crafted_from_the_bench() -> void` — Two components and a banner are enough to craft a warblade, and the button that does it is a real button in a real list.

Private:
- L45-53 `_remove_tree`
- L56-78 `_open`
- L81-85 `_dismiss_consent`
- L88-90 `_frames`
- L93-98 `_wait_for_player_action`
- L102-110 `_click`
- L113-116 `_bag_button`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, InventoryBinding, InventoryPopup, PlacedItem, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

