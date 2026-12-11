<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/BattleCameraRig.gd` — `class_name BattleCameraRig` extends `RefCounted`

`295` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L39 `POINTER_RANGE: Vector2 = Vector2(18.0, 8.0)` — How far a pointer at the very edge of the screen turns the camera, and how quickly the camera catches up with it. Small on purpose: this is a lean, not a whip-p…
- L40 `POINTER_FOLLOW: float = 3.4`
- L44 `POINTER_EDGE_ZONE: float = 0.15` — How wide the band at each edge of the screen is, as a fraction of that axis. The middle is a dead zone the pointer has to leave before the picture moves at all,…
- L48 `SHAKE_PIXELS: float = 11.0` — A hit's punch: the shake amplitude at full trauma, its frequency, and how fast trauma bleeds away. Trauma is squared before it is applied, so a hard hit snaps a…
- L49 `SHAKE_FREQUENCY: float = 26.0`
- L50 `TRAUMA_DECAY: float = 1.9`

State:
- L56 `sway_pixels: float = IDLE_SWAY_PIXELS` — Pixels the idle drift may wander. Zero freezes the background for a player who asked for reduced motion.
- L58 `pointer_range: Vector2 = POINTER_RANGE` — The lean a pointer at the screen edge produces. Zero disables the look entirely.
- L60 `pointer_edge_zone: float = POINTER_EDGE_ZONE` — How wide the edge band is, as a fraction of the screen; everything inside it is dead.
- L64 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L65 `_elapsed: float = 0.0`
- L66 `_pointer: Vector2 = Vector2.ZERO`
- L67 `_pointer_seen: bool = false`
- L68 `_pointer_smooth: Vector2 = Vector2.ZERO`
- L69 `_shake_trauma: float = 0.0`
- L70 `_cut_running: bool = false`
- L71 `_cut_elapsed: float = 0.0`
- L72 `_cut_amount: float = 0.0`
- L73 `_cut_travel: Vector2 = Vector2.ZERO`
- L74 `_cut_zoom: float = 1.0`
- L75 `_cut_rise: float = 0.0`
- L76 `_cut_hold: float = 0.0`
- L77 `_cut_fall: float = 0.0`

Public API:
- L83-84 `setup(viewport: Vector2) -> void` — Binds the rig to the viewport its numbers are measured in.
- L91-92 `set_viewport(viewport: Vector2) -> void` — Moves the rig to a new viewport, keeping the resting state. Called when the window or the letterbox changes, so a cut still lands on the right point.
- L96-97 `centre() -> Vector2` — The middle of the viewport, which every transform here is measured from.
- L101-108 `advance(delta: float) -> void` — Advances the clock by one frame: the cut curve, the trauma bleed and the pointer lean.
- L115-123 `cut_to(focus: Vector2, target_zoom: float, rise: float, hold: float, fall: float) -> void` — Starts a zoom cut that brings `focus` to the middle of the screen, holds it, and eases back. The three durations are already profile-scaled by the caller: this…
- L128-129 `impact(strength: float) -> void` — Adds a shake. Trauma accumulates and is capped at 1.0, so a flurry of hits reads as one long shake rather than as a seizure.
- L135-140 `settle_now() -> void` — Drops every camera move at once and leaves the picture where it was designed to sit. Called the moment the board becomes aimable again: a player must never be a…
- L144-148 `reset() -> void` — Puts the resting state (and the clock) back, for a fresh run on the same rig.
- L152-154 `set_pointer(position: Vector2) -> void` — Reports where the pointer is, in viewport pixels, turning the camera toward it.
- L158-159 `clear_pointer() -> void` — Forgets the pointer, so the lean eases back to the middle.
- L163-164 `is_cutting() -> bool` — Whether a cut is still rising, holding or falling back.
- L169-170 `focus_amount() -> float` — How far through its curve the cut is, 0 at rest and 1 at the deepest point. The stage dims the corners by this, so the vignette and the zoom arrive together.
- L174-175 `zoom() -> float` — The camera's magnification, 1.0 at rest.
- L179-180 `camera_offset() -> Vector2` — How far the background planes have moved from neutral, drift included.
- L184-187 `plane_offset(layer: StageLayerDef) -> Vector2` — How far one plane has moved: the whole camera move, weighted by how near it is.
- L191-197 `plane_zoom(layer: StageLayerDef) -> float` — How much one plane is magnified on top of its authored scale.
- L202-205 `unit_transform() -> Transform2D` — The transform the unit row's Control layer wears. Exactly the identity while the board is at rest, which is what keeps every hit box where the player last saw i…
- L210-211 `cut_focus() -> Vector2` — The point a running cut is aimed at, so a caller can check the cut is centred on the unit it asked for.

Private:
- L214-223 `_advance_cut`
- L228-236 `_cut_strength`
- L240-242 `_ease`
- L246-253 `_drift_offset`
- L259-268 `_picture_offset`
- L274-282 `_pointer_target`
- L288-294 `_edge_axis`

Uses: StageLayerDef
Used by: GDTest/StageCameraRigTest.gd, Scenes/BattleScene/BattleStage.gd
Loads: —

