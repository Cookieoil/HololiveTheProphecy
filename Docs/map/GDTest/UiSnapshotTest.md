<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiSnapshotTest.gd` — `class_name UiSnapshotTest` extends `GdUnitTestSuite`

`83` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the seams the UI snapshot pipeline (Tools/snapshot_runner.tscn) relies on: a fixed seed must reproduce the deal, and the overlay must expose a bounded, ca…

Constants:
- L7 `SCENE_PATH: String`
- L9 `MAX_BOARD_FRAMES: int = 900` — Enough frames for the seeded board to deal and reach the player-action phase.
- L10 `SEED_PINNED: int = 1337`
- L14 `GENERAL_DIR: String = "user://_ui_snapshot_general"` — The General page's two records, pointed at a folder this suite never creates: the loader reads a missing file as the shipped defaults, which is what a battle-bo…

Public API:
- L56-65 `test_fixed_seed_reproduces_the_dealt_hand() -> void`
- L68-82 `test_ultimate_callout_seam_is_bounded_and_exposes_the_tooltip() -> void`

Private:
- L17-30 `_mount`
- L33-40 `_wait_for_board`
- L43-47 `_hand_signature`
- L50-53 `_release`

Uses: BattleScene, Card
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

