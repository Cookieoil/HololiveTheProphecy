<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleStagePlaytestTest.gd` — `class_name BattleStagePlaytestTest` extends `GdUnitTestSuite`

`237` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the two things the multi-plane backdrop must never cost a player (Scenes/BattleScene/BattleStage.gd): a click, and a hit box that has slid away from where…

Sections: Constants · Private Variables · Harness · The board stays clickable · A cut lands before the board is aimable · The flag

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents are the same everywhere.
- L19 `SETTLE_FRAMES: int = 24`
- L20 `MAX_WAIT_FRAMES: int = 1800`
- L22 `TIME_SCALE: float = 4.0` — Fast-forward for the intro and the deal; the cut curve is measured on the real clock.
- L23 `SCRATCH_DIR: String = "user://battle_stage_playtest"`
- L25 `CUT_RISE_FRAMES: int = 5` — Frames that land inside a skill cut's rise at 60 fps with the clock left alone.
- L27 `CUT_DONE_FRAMES: int = 90` — Comfortably longer than the longest cut the stage can be asked for.

State:
- L31 `_scene: BattleScene = null`
- L32 `_driver: UiInteractionDriver = null`

Public API:
- L37-40 `before_test() -> void`
- L43-47 `after_test() -> void`
- L132-153 `test_the_stage_never_takes_a_click_meant_for_the_board() -> void` — The whole point of drawing the planes as Node2D: a foreground silhouette over the board must not be a hit target. Every reachable control is asked directly, so…
- L159-165 `test_the_foreground_draws_over_the_board_and_under_the_hud() -> void` — The foreground planes have to draw over the units and still under the HUD. Both are ties on canvas layer 1 and 2, so the picture is decided by tree order - the…
- L173-193 `test_a_cut_leaves_the_board_where_the_player_last_saw_it() -> void` — A skill cut moves the layer the units live in. The contract is that it always lands: the picture is back to the identity and the same unit is still reachable at…
- L198-208 `test_reduced_motion_leaves_the_picture_still() -> void` — Reduced motion is a promise, not a preference: the stage must answer it with a still picture and no cut at all, so a player who asked for calm never sees the bo…
- L216-221 `test_a_rebuild_replaces_the_planes_instead_of_stacking_them() -> void` — A resize re-measures the planes and rebuilds them. It must replace them, not stack a second copy of every layer: a display change would otherwise double the tow…
- L226-235 `test_the_flag_off_leaves_the_flat_backdrop_and_the_board_neutral() -> void` — Off for a run means the flat backdrop the scene shipped with, and a board that is not touched at all - the control path has to be byte for byte what it was.

Private:
- L50-60 `_remove_tree`
- L63-65 `_frames`
- L70-93 `_open`
- L96-100 `_dismiss_consent`
- L103-108 `_wait_for_player_action`
- L111-115 `_first_enemy_ui`
- L118-119 `_stage`
- L122-123 `_overlay`
- L126-127 `_is_identity`

Uses: AccessibilityProfile, BattleScene, BattleStage, RunSaveBinding, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

