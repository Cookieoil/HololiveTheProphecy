<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/BattleCameraRig.gd` — `class_name BattleCameraRig` extends `RefCounted`

`389` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L46 `SHAKE_PIXELS: float = 11.0` — A hit's punch: the shake amplitude at full trauma, its frequency, and how fast trauma bleeds away. Trauma is squared before it is applied, so a hard hit snaps a…
- L47 `SHAKE_FREQUENCY: float = 26.0`
- L48 `TRAUMA_DECAY: float = 1.9`

State:
- L54 `sway_pixels: float = IDLE_SWAY_PIXELS` — Pixels the idle drift may wander. Zero freezes the background for a player who asked for reduced motion.
- L56 `turn_lean_range: Vector2 = TURN_LEAN` — The lean the enemy phase produces. Zero disables it for a player who asked for calm.
- L60 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L61 `_elapsed: float = 0.0`
- L62 `_lean_active: bool = false`
- L63 `_turn_smooth: Vector2 = Vector2.ZERO`
- L64 `_shake_trauma: float = 0.0`
- L67 `_shake_drain: float = TRAUMA_DECAY`
- L69 `_pose_offset: Vector2 = Vector2.ZERO`
- L70 `_pose_zoom: float = 1.0`
- L71 `_pose_vignette: float = 0.0`
- L72 `_shot_keys: Array[CameraKeyframe] = []`
- L73 `_shot_index: int = 0`
- L74 `_shot_clock: float = 0.0`
- L75 `_shot_from_offset: Vector2 = Vector2.ZERO`
- L76 `_shot_from_zoom: float = 1.0`
- L77 `_shot_from_vignette: float = 0.0`
- L78 `_shot_aim: Vector2 = Vector2.ZERO`

Public API:
- L84-85 `setup(viewport: Vector2) -> void` — Binds the rig to the viewport its numbers are measured in.
- L92-93 `set_viewport(viewport: Vector2) -> void` — Moves the rig to a new viewport, keeping the resting pose. Called when the window or the letterbox changes, so a shot still lands on the right point.
- L97-98 `centre() -> Vector2` — The middle of the viewport, which every transform here is measured from.
- L102-109 `advance(delta: float) -> void` — Advances the clock by one frame: the shot in flight, the trauma bleed and the turn lean.
- L117-128 `play_shot(keys: Array[CameraKeyframe], aim: Vector2) -> void` — Starts a shot: a short list of poses, played in order from wherever the picture is now. A running shot is not stopped first, it is *read*: the current pose beco…
- L134-145 `cut_to(focus: Vector2, target_zoom: float, rise: float, hold: float, fall: float) -> void` — A one-beat shot toward `focus`: rise, hold, and ease home. Kept alongside `play_shot()` for a caller that has a point and a zoom rather than a whole script.
- L152-164 `release_to_neutral(duration: float) -> void` — Eases the picture home from wherever it is, draining the shake by the same clock so the two arrive at rest together. This is what a board that is about to be ai…
- L169-170 `impact(strength: float) -> void` — Adds a shake. Trauma accumulates and is capped at 1.0, so a flurry of hits reads as one long shake rather than as a seizure.
- L176-181 `settle_now() -> void` — Drops every camera move a unit can feel at once - the shot and the shake - and releases the turn lean. A teleport, so it is for a reset or a cutscene, never for…
- L185-188 `reset() -> void` — Puts the resting state (and the clock) back, for a fresh run on the same rig.
- L194-195 `lean_toward_enemies(active: bool) -> void` — Leans the planes toward the enemy row while its phase plays, and releases them when the player's own phase begins. The board itself never moves: only the planes…
- L199-200 `is_cutting() -> bool` — Whether a shot is still playing.
- L205-213 `shot_time_left() -> float` — Seconds until the picture comes to rest, 0 when it already has. What a caller waits for before it hands the board back.
- L218-219 `focus_amount() -> float` — How far the corners are darkened, 0 at rest and 1 at the deepest beat. The stage dims by this, so the vignette and the zoom arrive together.
- L223-224 `zoom() -> float` — The camera's magnification, 1.0 at rest.
- L228-229 `camera_offset() -> Vector2` — How far the background planes have moved from neutral, drift included.
- L233-236 `plane_offset(layer: StageLayerDef) -> Vector2` — How far one plane has moved: the whole camera move, weighted by how near it is.
- L240-246 `plane_zoom(layer: StageLayerDef) -> float` — How much one plane is magnified on top of its authored scale.
- L251-254 `unit_transform() -> Transform2D` — The transform the unit row's Control layer wears. Exactly the identity while the board is at rest, which is what keeps every hit box where the player last saw i…
- L259-260 `cut_focus() -> Vector2` — The point the shot in flight is aimed at, so a caller can check the picture is centred on the unit it asked for.

Private:
- L267-291 `_advance_shot`
- L294-299 `_blend_into`
- L302-305 `_land_on`
- L308-314 `_step_key`
- L317-320 `_capture_pose`
- L323-326 `_rest_pose`
- L329-332 `_clear_shot`
- L336-337 `_pose_toward`
- L342-347 `_shape`
- L354-362 `_advance_lean`
- L366-373 `_drift_offset`
- L379-385 `_picture_offset`

Uses: CameraCue, CameraKeyframe, StageLayerDef
Used by: GDTest/BattleStagePlaytestTest.gd, GDTest/StageCameraRigTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

