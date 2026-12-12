<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/BattleCameraRig.gd` — `class_name BattleCameraRig` extends `RefCounted`

`267` lines · [back to the map](../../../CODEBASE_MAP.md)

> The camera behind the multi-plane battle stage: one neutral resting state, one cinematic zoom cut, and the per-depth transforms each plane asks for. The whole i…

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
- L39 `TURN_LEAN: Vector2 = Vector2(0.0, 18.0)` — How far the planes lean toward the enemy row while its phase plays, and how quickly they arrive. Small on purpose: this is the stage breathing with the turn, no…
- L40 `TURN_LEAN_FOLLOW: float = 2.2`
- L44 `SHAKE_PIXELS: float = 11.0` — A hit's punch: the shake amplitude at full trauma, its frequency, and how fast trauma bleeds away. Trauma is squared before it is applied, so a hard hit snaps a…
- L45 `SHAKE_FREQUENCY: float = 26.0`
- L46 `TRAUMA_DECAY: float = 1.9`

State:
- L52 `sway_pixels: float = IDLE_SWAY_PIXELS` — Pixels the idle drift may wander. Zero freezes the background for a player who asked for reduced motion.
- L54 `turn_lean_range: Vector2 = TURN_LEAN` — The lean the enemy phase produces. Zero disables it for a player who asked for calm.
- L58 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L59 `_elapsed: float = 0.0`
- L60 `_lean_active: bool = false`
- L61 `_turn_smooth: Vector2 = Vector2.ZERO`
- L62 `_shake_trauma: float = 0.0`
- L63 `_cut_running: bool = false`
- L64 `_cut_elapsed: float = 0.0`
- L65 `_cut_amount: float = 0.0`
- L66 `_cut_travel: Vector2 = Vector2.ZERO`
- L67 `_cut_zoom: float = 1.0`
- L68 `_cut_rise: float = 0.0`
- L69 `_cut_hold: float = 0.0`
- L70 `_cut_fall: float = 0.0`

Public API:
- L76-77 `setup(viewport: Vector2) -> void` — Binds the rig to the viewport its numbers are measured in.
- L84-85 `set_viewport(viewport: Vector2) -> void` — Moves the rig to a new viewport, keeping the resting state. Called when the window or the letterbox changes, so a cut still lands on the right point.
- L89-90 `centre() -> Vector2` — The middle of the viewport, which every transform here is measured from.
- L94-99 `advance(delta: float) -> void` — Advances the clock by one frame: the cut curve, the trauma bleed and the turn lean.
- L106-114 `cut_to(focus: Vector2, target_zoom: float, rise: float, hold: float, fall: float) -> void` — Starts a zoom cut that brings `focus` to the middle of the screen, holds it, and eases back. The three durations are already profile-scaled by the caller: this…
- L119-120 `impact(strength: float) -> void` — Adds a shake. Trauma accumulates and is capped at 1.0, so a flurry of hits reads as one long shake rather than as a seizure.
- L126-131 `settle_now() -> void` — Drops every camera move a unit can feel at once - the cut and the shake - and releases the turn lean, which then eases home. Called the moment the board becomes…
- L135-138 `reset() -> void` — Puts the resting state (and the clock) back, for a fresh run on the same rig.
- L144-145 `lean_toward_enemies(active: bool) -> void` — Leans the planes toward the enemy row while its phase plays, and releases them when the player's own phase begins. The board itself never moves: only the planes…
- L149-150 `is_cutting() -> bool` — Whether a cut is still rising, holding or falling back.
- L155-156 `focus_amount() -> float` — How far through its curve the cut is, 0 at rest and 1 at the deepest point. The stage dims the corners by this, so the vignette and the zoom arrive together.
- L160-161 `zoom() -> float` — The camera's magnification, 1.0 at rest.
- L165-166 `camera_offset() -> Vector2` — How far the background planes have moved from neutral, drift included.
- L170-173 `plane_offset(layer: StageLayerDef) -> Vector2` — How far one plane has moved: the whole camera move, weighted by how near it is.
- L177-183 `plane_zoom(layer: StageLayerDef) -> float` — How much one plane is magnified on top of its authored scale.
- L188-191 `unit_transform() -> Transform2D` — The transform the unit row's Control layer wears. Exactly the identity while the board is at rest, which is what keeps every hit box where the player last saw i…
- L196-197 `cut_focus() -> Vector2` — The point a running cut is aimed at, so a caller can check the cut is centred on the unit it asked for.

Private:
- L200-209 `_advance_cut`
- L214-222 `_cut_strength`
- L226-228 `_ease`
- L235-240 `_advance_lean`
- L244-251 `_drift_offset`
- L257-266 `_picture_offset`

Uses: StageLayerDef
Used by: GDTest/BattleStagePlaytestTest.gd, GDTest/StageCameraRigTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

