<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryWindowPlaytestTest.gd` — `class_name InventoryWindowPlaytestTest` extends `GdUnitTestSuite`

`278` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the bag window's own furniture through real input: the eight-by-eight grid it now draws, the chip a stashed item is lifted as and the travel home when it…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods · Tests

Constants:
- L12 `SCENE_PATH: String`
- L14 `SEED: int = 424243` — A fixed seed, so the dealt hand is the same on every run.
- L15 `MAX_WAIT_FRAMES: int = 900`
- L16 `SETTLE_FRAMES: int = 24`
- L18 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L20 `CONSENT_PATH: String = "user://_bag_window_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L21 `AUDIO_PATH: String = "user://_bag_window_audio.json"`
- L22 `HOTKEY_PATH: String = "user://_bag_window_hotkeys.json"`
- L23 `CONTROLLER_PATH: String = "user://_bag_window_controller.json"`
- L24 `LANGUAGE_PATH: String = "user://_bag_window_language.json"`
- L25 `DISPLAY_DIR: String = "user://_bag_window_display"`
- L27 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"` — The board's own tooltip node, so a hover can be read back as the slab a player sees.

State:
- L31 `_scene: BattleScene`
- L32 `_driver: UiInteractionDriver`

Public API:
- L36-38 `before_test() -> void`
- L41-48 `after_test() -> void`
- L149-162 `test_the_shipped_bag_is_an_eight_by_eight_grid() -> void` — The shipped bag is the bigger grid: eight by eight is sixty-four cells, and the far corner is on screen and reachable, because a zone nobody can click is not a…
- L168-204 `test_a_stash_item_is_lifted_as_a_chip_and_turns_into_the_piece_outside_the_tray() -> void` — A stashed item is lifted as the chip it sits in, and only turns into the grid footprint once it leaves the tray. The tray keeps its own chip of that item dimmed…
- L209-231 `test_a_stash_item_let_go_over_the_tray_travels_back_to_its_chip() -> void` — A stashed item let go over the tray it came from has not moved: the piece travels back to its own chip instead of staying in the hand, and the bag is untouched…
- L236-276 `test_a_recipe_card_states_itself_in_the_item_header() -> void` — Hovering a recipe card states it in the header the item panel draws - the name, then the bare icons of the parts it eats - rather than a written-out "built from…

Private:
- L52-60 `_remove_tree`
- L63-85 `_open`
- L88-92 `_dismiss_consent`
- L95-97 `_frames`
- L100-105 `_wait_for_player_action`
- L109-117 `_click`
- L120-123 `_bag_button`
- L128-132 `_clear_bag`
- L137-142 `_show_bag`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, GridInventory, HudTooltipOverlay, InventoryBenchView, InventoryBinding, InventoryGridCanvas, InventoryPopup, PlacedItem, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

