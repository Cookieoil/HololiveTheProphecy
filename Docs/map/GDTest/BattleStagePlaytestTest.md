<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleStagePlaytestTest.gd` — `class_name BattleStagePlaytestTest` extends `GdUnitTestSuite`

`654` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the two things the multi-plane backdrop must never cost a player (Scenes/BattleScene/BattleStage.gd): a click, and a hit box that has slid away from where…

Sections: Constants · Private Variables · Harness · The board stays clickable · The foreground frames the picture instead of covering it · A cut lands before the board is aimable · The chrome steps back for the frame · The lean follows whose turn it is · (+3 more)

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents are the same everywhere.
- L19 `SETTLE_FRAMES: int = 24`
- L20 `MAX_WAIT_FRAMES: int = 1800`
- L22 `TIME_SCALE: float = 4.0` — Fast-forward for the intro and the deal; the cut curve is measured on the real clock.
- L23 `SCRATCH_DIR: String = "user://battle_stage_playtest"`
- L26 `CUT_RISE_FRAMES: int = 5` — Frames that land inside a skill cut's rise, for the cases that only need "some frames have passed" (a stage that did not move has nothing to wait for).
- L29 `LEAN_SETTLE_SECONDS: float = 0.9` — Game seconds a turn lean needs to reach its target or bleed off: the planes close at 2.2 per second, so this leaves about a seventh of the distance.
- L31 `STAGE_FORE_NAME: String = "StageFore"` — The canvas layer the stage mounts its near planes on (`BattleStage._build`).
- L35 `MAX_TURN_ZOOM_STEP: float = 0.06` — The largest magnification change one frame of a whole turn may carry. Zoom is the channel a teleport shows up in however far the camera is travelling, which is…
- L39 `AIM_SLACK: float = 8.0` — How far a cue's aim may sit from the portrait of the unit it names, in pixels. The measure is the portrait's own middle, so anything larger is a shot framed on…

State:
- L43 `_scene: BattleScene = null`
- L44 `_driver: UiInteractionDriver = null`

Public API:
- L49-52 `before_test() -> void`
- L55-60 `after_test() -> void`
- L202-220 `test_the_stage_never_takes_a_click_meant_for_the_board() -> void` — The whole point of drawing the planes as Node2D: a foreground silhouette over the board must not be a hit target. Every reachable control is asked directly, so…
- L226-232 `test_the_foreground_draws_over_the_board_and_under_the_hud() -> void` — The foreground planes have to draw over the units and still under the HUD. Both are ties on canvas layer 1 and 2, so the picture is decided by tree order - the…
- L240-254 `test_no_foreground_prop_covers_a_unit() -> void` — The near plane is drawn over the units, so every pixel of it is a pixel taken from a character. A prop whose rect lands on a unit hides the portrait (and the in…
- L260-272 `test_a_foreground_plane_is_one_prop_not_a_tiled_row() -> void` — A foreground entry is one prop, never a row of them. Left at its default copy count a plane tiles to cover the worst-case camera travel, which for a lamp-sized…
- L280-297 `test_a_cut_leaves_the_board_where_the_player_last_saw_it() -> void` — A skill cut moves the layer the units live in. The contract is that it always lands: the picture is back to the identity and the same unit is still reachable at…
- L303-328 `test_the_cinema_frame_closes_during_a_cut_and_is_gone_after() -> void` — The cinema frame is a Control mounted over the board, so it has to prove three things: it closes while the shot is in flight, it costs no click while it does, a…
- L336-359 `test_a_shot_started_mid_cut_still_aims_at_the_unit_it_names() -> void` — A shot that starts while another is still flying has to aim at the unit it was handed. The aim is read back in the board's authored space, which is the space a…
- L369-400 `test_a_rigless_ally_cast_still_closes_the_frame() -> void` — The regression no camera-only test could see: an ally's own skill closed no frame at all. A unit with no Spine rig returned from its cast on the frame it began,…
- L407-428 `test_a_plain_ally_cast_leaves_the_frame_open_and_the_board_still() -> void` — The other half of the tier, and the reason the cut stopped wearing thin: the card a player throws three of a turn has to leave the picture alone. A plain cast k…
- L435-460 `test_the_chrome_steps_back_while_the_frame_is_closed() -> void` — The reason the cinema frame read as a cut nobody could see on most skills: the top bar and the card hand draw over the bars at full alpha. The chrome stepping o…
- L465-478 `test_the_scene_hands_the_chrome_back_for_the_result() -> void` — The result cutscene steps the rails off stage on its own tween, so the scene hands the chrome back before that starts: two authors on one alpha is a stutter, no…
- L483-491 `test_only_combat_chrome_is_ever_faded() -> void` — The message log is what tells the player what the skill did, and no modal may ever be taken by a shot: the fade list is combat chrome and nothing else.
- L497-509 `test_reduced_motion_leaves_the_picture_still() -> void` — Reduced motion is a promise, not a preference: the stage must answer it with a still picture and no cut at all, so a player who asked for calm never sees the bo…
- L517-545 `test_an_enemy_action_leans_the_planes_and_leaves_the_board_still() -> void` — The lean replaced the cursor-driven parallax, so the two things that made that one tiring have to hold here: the planes move with the turn, and nothing the play…
- L553-558 `test_a_rebuild_replaces_the_planes_instead_of_stacking_them() -> void` — A resize re-measures the planes and rebuilds them. It must replace them, not stack a second copy of every layer: a display change would otherwise double the tow…
- L563-572 `test_the_flag_off_leaves_the_flat_backdrop_and_the_board_neutral() -> void` — Off for a run means the flat backdrop the scene shipped with, and a board that is not touched at all - the control path has to be byte for byte what it was.
- L578-590 `test_an_off_stage_builds_no_plane_and_is_never_ticked() -> void` — A parked stage has to cost nothing: no plane is built at all, and a resize that arrives while it is off builds none. Neither is visible to a player, so only a r…
- L599-608 `test_the_stage_unsubscribes_from_the_bus_when_the_scene_leaves() -> void` — The bus is an autoload and the stage is not. A scene that leaves the tree with its hit listener still wired keeps the binding alive on the bus and calls into a…
- L618-652 `test_a_whole_enemy_phase_never_teleports_the_picture() -> void` — The blind spot the suite had: every case inspected one cut in isolation, and none of them played a turn. A turn is where the snapping actually happened - the en…

Private:
- L63-73 `_remove_tree`
- L76-78 `_frames`
- L81-85 `_wait_for_frame`
- L88-92 `_settle`
- L95-99 `_wait_game_seconds`
- L102-125 `_open`
- L128-132 `_dismiss_consent`
- L135-140 `_wait_for_player_action`
- L143-147 `_first_enemy_ui`
- L150-154 `_first_ally_ui`
- L157-158 `_stage`
- L161-162 `_overlay`
- L165-166 `_is_identity`
- L169-175 `_sprite_rect`
- L178-184 `_unit_controls`
- L187-193 `_first_fore_sprite`

Uses: AccessibilityProfile, BattleCameraRig, BattleScene, BattleStage, CameraChoreography, DataLoader, RunSaveBinding, SkillData, StageBinding, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

