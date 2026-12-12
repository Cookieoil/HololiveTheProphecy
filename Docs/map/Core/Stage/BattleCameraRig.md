<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/BattleCameraRig.gd` — `class_name BattleCameraRig` extends `RefCounted`

`505` lines · [back to the map](../../../CODEBASE_MAP.md)

> The camera behind the multi-plane battle stage: one resting pose, a short list of poses a shot travels through, and the per-depth transform each plane asks for.…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L23 `MAX_TRAVEL: float = 560.0` — The largest distance the camera can ever be from neutral, in viewport pixels. A plane is sized against this so a cut toward a corner unit never runs out of art…
- L28 `DEPTH_ZOOM_SLOPE: float = 0.75` — How a plane's magnification follows its depth. A camera zoom is a dolly here: the far planes gain almost nothing and the foreground gains the most, which is wha…
- L29 `DEPTH_ZOOM_BIAS: float = 0.25`
- L30 `DEPTH_ZOOM_MIN: float = 0.25`
- L31 `DEPTH_ZOOM_MAX: float = 1.5`
- L33 `IDLE_SWAY_PIXELS: float = 5.0` — The idle breathing: how far the far plane wanders, and how slowly.
- L34 `IDLE_SWAY_RATE_X: float = 0.19`
- L35 `IDLE_SWAY_RATE_Y: float = 0.13`
- L36 `IDLE_SWAY_VERTICAL_RATIO: float = 0.55`
- L41 `TURN_LEAN: Vector2 = Vector2(0.0, 18.0)` — How far the planes lean toward the enemy row while its phase plays, and how fast they close that distance. Small on purpose: this is the stage breathing with th…
- L42 `TURN_LEAN_FOLLOW: float = 2.2`
- L46 `SHAKE_PIXELS: float = 10.0` — A hit's punch: how far the picture jitters away at full trauma, how fast that jitter changes direction, and how quickly trauma bleeds away. Trauma is squared be…
- L47 `SHAKE_FREQUENCY: float = 30.0`
- L48 `TRAUMA_DECAY: float = 2.6`
- L52 `IMPACT_KICK_PIXELS: float = 8.0` — The recoil a hit throws along the line the blow travelled: how far, the rate it swings back at, and how fast that swing dies. A kick is what makes a hit read as…
- L53 `IMPACT_KICK_RATE: float = 58.0`
- L54 `IMPACT_KICK_DECAY: float = 15.0`
- L57 `MAX_IMPACT_PIXELS: float` — The most a single hit may move the picture, so a frame is never unreadable. Jitter is a figure on both axes, hence the diagonal.
- L60 `SHAKE_ROTATION: float = 0.012` — How far a hit rocks and magnifies the picture. Both tiny: they exist to make a punch tactile rather than to be noticed.
- L61 `SHAKE_ZOOM: float = 0.009`
- L66 `ARRIVE_LEAD: float = 1.55` — How front-weighted an ARRIVE beat is. Above 1.0 the move covers most of its distance early and then eases for the rest of the beat, which is the shape a camera…

State:
- L72 `sway_pixels: float = IDLE_SWAY_PIXELS` — Pixels the idle drift may wander. Zero freezes the background for a player who asked for reduced motion.
- L74 `turn_lean_range: Vector2 = TURN_LEAN` — The lean the enemy phase produces. Zero disables it for a player who asked for calm.
- L78 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L79 `_elapsed: float = 0.0`
- L80 `_lean_active: bool = false`
- L81 `_turn_smooth: Vector2 = Vector2.ZERO`
- L82 `_shake_trauma: float = 0.0`
- L84 `_kick: Vector2 = Vector2.ZERO`
- L85 `_kick_clock: float = 0.0`
- L86 `_kick_decay: float = IMPACT_KICK_DECAY`
- L88 `_hit_seed: float = 0.0`
- L89 `_shake_drain: float = TRAUMA_DECAY`
- L91 `_pose_offset: Vector2 = Vector2.ZERO`
- L92 `_pose_zoom: float = 1.0`
- L93 `_pose_vignette: float = 0.0`
- L94 `_pose_letterbox: float = 0.0`
- L95 `_shot_keys: Array[CameraKeyframe] = []`
- L96 `_shot_index: int = 0`
- L97 `_shot_clock: float = 0.0`
- L98 `_shot_from_offset: Vector2 = Vector2.ZERO`
- L99 `_shot_from_zoom: float = 1.0`
- L100 `_shot_from_vignette: float = 0.0`
- L101 `_shot_from_letterbox: float = 0.0`
- L102 `_shot_aim: Vector2 = Vector2.ZERO`

Public API:
- L108-109 `setup(viewport: Vector2) -> void` — Binds the rig to the viewport its numbers are measured in.
- L116-117 `set_viewport(viewport: Vector2) -> void` — Moves the rig to a new viewport, keeping the resting pose. Called when the window or the letterbox changes, so a shot still lands on the right point.
- L121-122 `centre() -> Vector2` — The middle of the viewport, which every transform here is measured from.
- L126-135 `advance(delta: float) -> void` — Advances the clock by one frame: the shot in flight, the trauma bleed and the turn lean.
- L143-154 `play_shot(keys: Array[CameraKeyframe], aim: Vector2) -> void` — Starts a shot: a short list of poses, played in order from wherever the picture is now. A running shot is not stopped first, it is *read*: the current pose beco…
- L161-175 `cut_to(focus: Vector2, target_zoom: float, rise: float, hold: float, fall: float, letterbox: float = 1.0) -> void` — A one-beat shot toward `focus`: rise, hold, and ease home. Kept alongside `play_shot()` for a caller that has a point and a zoom rather than a whole script.
- L183-197 `release_to_neutral(duration: float) -> void` — Eases the picture home from wherever it is, drains the shake and opens the cinema bars by the same clock so all of it arrives at rest together. This is what a b…
- L204-210 `impact(strength: float, direction: Vector2 = Vector2.ZERO) -> void` — Adds a hit's punch, thrown along the line the blow travelled. Trauma accumulates and is capped at 1.0, so a flurry of hits reads as one long shake rather than a…
- L216-223 `settle_now() -> void` — Drops every camera move a unit can feel at once - the shot and the shake - and releases the turn lean. A teleport, so it is for a reset or a cutscene, never for…
- L227-230 `reset() -> void` — Puts the resting state (and the clock) back, for a fresh run on the same rig.
- L236-237 `lean_toward_enemies(active: bool) -> void` — Leans the planes toward the enemy row while its phase plays, and releases them when the player's own phase begins. The board itself never moves: only the planes…
- L241-242 `is_cutting() -> bool` — Whether a shot is still playing.
- L247-248 `is_moving() -> bool` — Whether anything a player can see is still moving: a shot, a shake or a recoil. This is what a caller waits for before it hands the board back.
- L253-261 `shot_time_left() -> float` — Seconds until the picture comes to rest, 0 when it already has. What a caller waits for before it hands the board back.
- L266-267 `focus_amount() -> float` — How far the corners are darkened, 0 at rest and 1 at the deepest beat. The stage dims by this, so the vignette and the zoom arrive together.
- L272-273 `letterbox_amount() -> float` — How far the cinema bars are closed over the picture, 0 at rest and 1 at the deepest beat. The stage draws them, so the frame arrives with the cut and is gone wh…
- L278-282 `shake_rotation() -> float` — How far a hit has rocked the picture, in radians. Zero at rest, so a board a player aims at is never tilted.
- L286-287 `zoom() -> float` — The camera's magnification, 1.0 at rest.
- L291-292 `camera_offset() -> Vector2` — How far the background planes have moved from neutral, drift included.
- L296-299 `plane_offset(layer: StageLayerDef) -> Vector2` — How far one plane has moved: the whole camera move, weighted by how near it is.
- L303-309 `plane_zoom(layer: StageLayerDef) -> float` — How much one plane is magnified on top of its authored scale.
- L314-317 `unit_transform() -> Transform2D` — The transform the unit row's Control layer wears. Exactly the identity while the board is at rest, which is what keeps every hit box where the player last saw i…
- L322-323 `cut_focus() -> Vector2` — The point the shot in flight is aimed at, so a caller can check the picture is centred on the unit it asked for.

Private:
- L329-353 `_advance_shot`
- L356-362 `_blend_into`
- L365-369 `_land_on`
- L372-378 `_step_key`
- L381-385 `_capture_pose`
- L388-392 `_rest_pose`
- L395-398 `_clear_shot`
- L402-403 `_pose_toward`
- L406-408 `_is_at_rest`
- L413-417 `_shape`
- L420-421 `_smootherstep`
- L427-435 `_advance_lean`
- L439-446 `_drift_offset`
- L450-451 `_picture_offset`
- L456-463 `_shake_offset`
- L466-470 `_shake_zoom`
- L473-474 `_shake_phase`
- L477-482 `_bleed_kick`
- L485-488 `_kick_line`
- L493-497 `_noise_signed`
- L500-501 `_hash_signed`

Uses: CameraCue, CameraKeyframe, StageLayerDef
Used by: GDTest/BattleStagePlaytestTest.gd, GDTest/StageCameraRigTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

