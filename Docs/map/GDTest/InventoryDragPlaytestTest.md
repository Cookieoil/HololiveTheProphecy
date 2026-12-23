<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryDragPlaytestTest.gd` — `class_name InventoryDragPlaytestTest` extends `GdUnitTestSuite`

`317` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the bag's drag gestures through real input: a piece lifted off the grid hangs where the hand picked it up, the grid keeps the landing cell lit while the p…

Sections: Constants · Private Variables · Lifecycle Methods · Tests · Private Methods

Constants:
- L12 `SCENE_PATH: String`
- L13 `SEED: int = 424246`
- L14 `MAX_WAIT_FRAMES: int = 900`
- L15 `SETTLE_FRAMES: int = 24`
- L17 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L19 `CONSENT_PATH: String = "user://_bag_drag_consent.json"` — Throwaway settings files, so a gate run never overwrites a real answer.
- L20 `AUDIO_PATH: String = "user://_bag_drag_audio.json"`
- L21 `HOTKEY_PATH: String = "user://_bag_drag_hotkeys.json"`
- L22 `CONTROLLER_PATH: String = "user://_bag_drag_controller.json"`
- L23 `LANGUAGE_PATH: String = "user://_bag_drag_language.json"`
- L24 `DISPLAY_DIR: String = "user://_bag_drag_display"`

State:
- L28 `_scene: BattleScene`
- L29 `_driver: UiInteractionDriver`

Public API:
- L33-35 `before_test() -> void`
- L38-45 `after_test() -> void`
- L52-111 `test_a_piece_lifted_by_its_far_tile_hangs_there_and_lands_on_the_highlighted_cells() -> void` — An L-shaped piece picked up by a tile away from its first cell does not jump its corner under the pointer: the piece hangs where the hand grabbed it, the grid g…
- L117-140 `test_hovering_the_gap_between_cells_keeps_the_landing_cell_lit() -> void` — The three pixels between two cells are still part of the grid: a held piece crossing a gap keeps the landing cell lit instead of flickering off, so the highligh…
- L147-196 `test_a_piece_dragged_past_the_grids_edge_reads_refused() -> void` — A piece pulled past the top-left edge by a tile other than its corner reads refused instead of losing its landing: the highlight marks the cells of it that are…
- L202-228 `test_cancelling_a_hold_restores_the_lifted_item_to_the_grid() -> void` — Cancelling a hold with Escape puts the lifted piece back on the grid whole: the tile the player picked up is solid and reachable again, instead of staying the f…

Private:
- L233-252 `_open`
- L255-259 `_dismiss_consent`
- L262-270 `_click`
- L273-276 `_bag_button`
- L279-283 `_clear_bag`
- L286-291 `_show_bag`
- L294-296 `_frames`
- L299-304 `_wait_for_player_action`
- L307-315 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, InventoryBinding, InventoryGridCanvas, InventoryPopup, PlacedItem, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

