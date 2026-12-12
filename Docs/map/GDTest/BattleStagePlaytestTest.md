<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleStagePlaytestTest.gd` — `class_name BattleStagePlaytestTest` extends `GdUnitTestSuite`

`559` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the two things the multi-plane backdrop must never cost a player (Scenes/BattleScene/BattleStage.gd): a click, and a hit box that has slid away from where…

Sections: Constants · Private Variables · Harness · The board stays clickable · The foreground frames the picture instead of covering it · A cut lands before the board is aimable · The chrome steps back for the frame · The lean follows whose turn it is · (+3 more)

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents are the same everywhere.
- L19 `SETTLE_FRAMES: int = 24`
- L20 `MAX_WAIT_FRAMES: int = 1800`
- L22 `TIME_SCALE: float = 4.0` — Fast-forward for the intro and the deal; the cut curve is measured on the real clock.
- L23 `SCRATCH_DIR: String = "user://battle_stage_playtest"`
- L25 `CUT_RISE_FRAMES: int = 5` — Frames that land inside a skill cut's rise at 60 fps with the clock left alone.
- L27 `CUT_DONE_FRAMES: int = 90` — Comfortably longer than the longest cut the stage can be asked for.
- L29 `STAGE_FORE_NAME: String = "StageFore"` — The canvas layer the stage mounts its near planes on (`BattleStage._build`).
- L33 `MAX_TURN_ZOOM_STEP: float = 0.06` — The largest magnification change one frame of a whole turn may carry. Zoom is the channel a teleport shows up in however far the camera is travelling, which is…

State:
- L37 `_scene: BattleScene = null`
- L38 `_driver: UiInteractionDriver = null`

Public API:
- L43-46 `before_test() -> void`
- L49-54 `after_test() -> void`
- L176-197 `test_the_stage_never_takes_a_click_meant_for_the_board() -> void` — The whole point of drawing the planes as Node2D: a foreground silhouette over the board must not be a hit target. Every reachable control is asked directly, so…
- L203-209 `test_the_foreground_draws_over_the_board_and_under_the_hud() -> void` — The foreground planes have to draw over the units and still under the HUD. Both are ties on canvas layer 1 and 2, so the picture is decided by tree order - the…
- L217-231 `test_no_foreground_prop_covers_a_unit() -> void` — The near plane is drawn over the units, so every pixel of it is a pixel taken from a character. A prop whose rect lands on a unit hides the portrait (and the in…
- L237-250 `test_a_foreground_plane_is_one_prop_not_a_tiled_row() -> void` — A foreground entry is one prop, never a row of them. Left at its default copy count a plane tiles to cover the worst-case camera travel, which for a lamp-sized…
- L258-278 `test_a_cut_leaves_the_board_where_the_player_last_saw_it() -> void` — A skill cut moves the layer the units live in. The contract is that it always lands: the picture is back to the identity and the same unit is still reachable at…
- L284-310 `test_the_cinema_frame_closes_during_a_cut_and_is_gone_after() -> void` — The cinema frame is a Control mounted over the board, so it has to prove three things: it closes while the shot is in flight, it costs no click while it does, a…
- L319-348 `test_an_ally_skill_without_a_rig_still_closes_the_frame() -> void` — The regression no camera-only test could see: an ally's own skill closed no frame at all. A unit with no Spine rig returned from its cast on the frame it began,…
- L355-380 `test_the_chrome_steps_back_while_the_frame_is_closed() -> void` — The reason the cinema frame read as a cut nobody could see on most skills: the top bar and the card hand draw over the bars at full alpha. The chrome stepping o…
- L385-398 `test_the_scene_hands_the_chrome_back_for_the_result() -> void` — The result cutscene steps the rails off stage on its own tween, so the scene hands the chrome back before that starts: two authors on one alpha is a stutter, no…
- L403-411 `test_only_combat_chrome_is_ever_faded() -> void` — The message log is what tells the player what the skill did, and no modal may ever be taken by a shot: the fade list is combat chrome and nothing else.
- L417-430 `test_reduced_motion_leaves_the_picture_still() -> void` — Reduced motion is a promise, not a preference: the stage must answer it with a still picture and no cut at all, so a player who asked for calm never sees the bo…
- L438-468 `test_an_enemy_action_leans_the_planes_and_leaves_the_board_still() -> void` — The lean replaced the cursor-driven parallax, so the two things that made that one tiring have to hold here: the planes move with the turn, and nothing the play…
- L476-481 `test_a_rebuild_replaces_the_planes_instead_of_stacking_them() -> void` — A resize re-measures the planes and rebuilds them. It must replace them, not stack a second copy of every layer: a display change would otherwise double the tow…
- L486-495 `test_the_flag_off_leaves_the_flat_backdrop_and_the_board_neutral() -> void` — Off for a run means the flat backdrop the scene shipped with, and a board that is not touched at all - the control path has to be byte for byte what it was.
- L503-514 `test_the_stage_unsubscribes_from_the_bus_when_the_scene_leaves() -> void` — The bus is an autoload and the stage is not. A scene that leaves the tree with its hit listener still wired keeps the binding alive on the bus and calls into a…
- L523-557 `test_a_whole_enemy_phase_never_teleports_the_picture() -> void` — The blind spot the suite had: every case inspected one cut in isolation, and none of them played a turn. A turn is where the snapping actually happened - the en…

Private:
- L57-67 `_remove_tree`
- L70-72 `_frames`
- L75-79 `_wait_for_frame`
- L84-107 `_open`
- L110-114 `_dismiss_consent`
- L117-122 `_wait_for_player_action`
- L125-129 `_first_enemy_ui`
- L132-136 `_first_ally_ui`
- L139-140 `_stage`
- L143-144 `_overlay`
- L147-148 `_is_identity`
- L153-159 `_sprite_rect`
- L162-168 `_unit_controls`

Uses: AccessibilityProfile, BattleCameraRig, BattleScene, BattleStage, DataLoader, RunSaveBinding, SkillData, StageBinding, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

