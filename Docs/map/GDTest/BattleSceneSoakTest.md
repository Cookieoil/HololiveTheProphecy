<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleSceneSoakTest.gd` — `class_name BattleSceneSoakTest` extends `GdUnitTestSuite`

`176` lines · [back to the map](../../CODEBASE_MAP.md)

> Mounts and frees the shipped battle scene repeatedly and proves teardown leaks no nodes or static memory. The pull request gate runs the default cycles; the nig…

Sections: Lifecycle Methods · Tests · Private Methods

Constants:
- L7 `SCENE_PATH: String`
- L8 `SEED: int = 424242`
- L9 `DEFAULT_CYCLES: int = 3`
- L10 `MAX_CYCLES: int = 40`
- L11 `CYCLES_ENV: String = "HOLO_SOAK_CYCLES"`
- L12 `MAX_WAIT_FRAMES: int = 900`
- L13 `CONSENT_WAIT_FRAMES: int = 24`
- L14 `SETTLE_FRAMES: int = 4`
- L15 `TEARDOWN_FRAMES: int = 2`
- L16 `MAX_ORPHAN_GROWTH: float = 0.0`
- L17 `MAX_NODE_GROWTH: float = 0.0`
- L18 `MAX_MEMORY_GROWTH_MB: float = 32.0`
- L19 `METRIC_KEYS: PackedStringArray`
- L20 `TIME_SCALE: float = 8.0`
- L21 `CONSENT_PATH: String = "user://_soak_consent.json"`
- L22 `AUDIO_PATH: String = "user://_soak_audio.json"`
- L23 `HOTKEY_PATH: String = "user://_soak_hotkeys.json"`
- L24 `DISPLAY_DIR: String = "user://_soak_display"`
- L25 `SAVE_PATH: String = "user://_soak_run_save.json"`

Public API:
- L28-31 `before_test() -> void`
- L34-41 `after_test() -> void`
- L46-59 `test_repeated_mount_and_free_leaves_no_orphan_nodes_or_memory_growth() -> void`

Private:
- L64-75 `_soak_cycles`
- L78-101 `_collect_problems`
- L104-122 `_mount_play_and_free`
- L125-137 `_dismiss_consent`
- L140-146 `_wait_for_player_action`
- L149-151 `_frames`
- L154-156 `_remove_file`
- L159-174 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, PlaytestMetrics, RunSaveStore, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

