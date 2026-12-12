<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleStage.gd` — `class_name BattleStage` extends `Node`

`612` lines · [back to the map](../../../CODEBASE_MAP.md)

> The multi-plane backdrop behind the battle: a far sky, the town that recedes behind the unit row, a near row of houses and foreground dressing that slides past…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L23 `shot_finished` — Emitted on the frame the picture comes to rest after a shot or a hit's shake, so a caller can hand the board back knowing nothing is sliding under the pointer.

Constants:
- L28 `FLAG_NAME: String = "battle_parallax_stage"` — Staged feature flag that bounds the stage (Core/FeatureFlags.gd).
- L31 `BACK_LAYER: int = 0` — Above the scene's flat backdrop (-1) and below the unit row (1): still inside the Environment's `background_canvas_max_layer`, so the far planes take the glow.
- L33 `FORE_LAYER: int = 1` — Over the unit row (1) and under the HUD (2). See the class note on tree order.
- L34 `ATMOSPHERE_SHADER: Shader`
- L35 `SKY_TEXTURE: Texture2D`
- L36 `TOWN_TEXTURE: Texture2D`
- L37 `HOUSES_TEXTURE: Texture2D`
- L38 `LAMP_TEXTURE: Texture2D`
- L39 `BARREL_TEXTURE: Texture2D`
- L42 `ENEMY_ROW_NAME: String = "EnemiesRow"` — The row names inside the unit overlay, so a cue can frame a whole side without the scene having to hand a container down.
- L43 `ALLY_ROW_NAME: String = "AlliesRow"`
- L47 `FALLBACK_ANIM_SECONDS: float = 0.6` — Seconds a cue is stretched over when the caster has no Spine portrait to measure, so a shot still has a length. Both match the cuts the stage shipped with, so t…
- L48 `ULTIMATE_FALLBACK_ANIM_SECONDS: float = 1.08`
- L50 `MIST_SCROLL: float = 1.0` — The mist's own speed, in shader-seconds per real second. Frozen for reduced motion.

State:
- L55 `rig: BattleCameraRig = BattleCameraRig.new()` — The camera arithmetic. Exposed so a test can drive a cut without a running battle.
- L57 `theme: StageTheme` — The planes this stage was built from.
- L61 `_overlay: CanvasLayer`
- L62 `_back_layer: CanvasLayer`
- L63 `_fore_layer: CanvasLayer`
- L64 `_mist: ColorRect`
- L65 `_vignette: ColorRect`
- L66 `_letterbox: ColorRect`
- L67 `_letterbox_copy: BackBufferCopy`
- L68 `_mist_material: ShaderMaterial`
- L69 `_vignette_material: ShaderMaterial`
- L70 `_letterbox_material: ShaderMaterial`
- L72 `_planes: Array[Dictionary] = []`
- L73 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L74 `_drift: float = 0.0`
- L75 `_built: bool = false`
- L76 `_active: bool = false`
- L77 `_root_viewport: Viewport`
- L78 `_was_moving: bool = false`

Public API:
- L87-97 `setup(root: Node, overlay: CanvasLayer, p_theme: StageTheme = null) -> void` — Builds the stage under `root` and hands it the unit row's canvas. Called once, from BattleScene._ready(), after the row exists and after every other overlay so…
- L130-131 `is_active() -> bool` — Whether the stage is drawing this run's planes. Off leaves the scene's flat backdrop in charge, exactly as it shipped.
- L138-150 `set_active(active: bool) -> void` — Turns the stage on or off for a run. Idempotent, so the scene can call it on every state change without rebuilding anything. Turning it off resets the rig first…
- L156-162 `rebuild() -> void` — Re-measures the viewport and rebuilds every plane. Connected to the viewport's own `size_changed`, so a letterbox or a display change never leaves a plane short…
- L173-198 `play_skill_cue(caster: Control, targets: Array[Control], preset: StringName, anim_duration: float) -> void` — Plays the camera move a skill earns. The preset's zones are resolved against the board and its shares against `anim_duration`, so the shot ends inside the anima…
- L204-206 `focus_unit(unit_ui: Control) -> void` — A cut toward one unit, for a caller that has no skill to describe it with. Prefer `play_skill_cue()`: it frames what the skill landed on and sizes the move to t…
- L211-213 `focus_ultimate(unit_ui: Control) -> void` — The deeper, dimmed cut an Ultimate earns, for a caller that has only the caster.
- L219-222 `impact(strength: float) -> void` — Shakes the picture for a landed hit. `strength` is 0..1; trauma accumulates, so a flurry of hits reads as one long shake rather than as a burst of separate ones…
- L230-240 `impact_for(source: Unit, target: Unit, strength: float) -> void` — Punches the picture for a hit that just landed, thrown away from whoever dealt it, so the recoil travels the way the blow did. `impact()` is the version for a c…
- L246-248 `settle_now() -> void` — Drops every camera move at once, without a transition. A teleport, so it is for a reset or a cutscene taking the screen - a board about to become aimable calls…
- L254-261 `release_to_neutral(duration: float) -> void` — Eases the picture home from wherever it is and drains the shake by the same clock, so the frame the board becomes aimable is also the frame nothing is sliding u…
- L265-266 `is_moving() -> bool` — Whether the picture is still moving.
- L270-271 `is_cutting() -> bool` — Whether a shot is still playing.
- L275-276 `shot_time_left() -> float` — Seconds until the picture comes to rest, 0 when it already has.
- L282-285 `lean_toward_enemies(active: bool) -> void` — Leans the planes toward the enemy row while its phase plays, and releases them for the player's own. Planes only: the board never moves, so this cannot cost a c…
- L289-290 `cut_focus() -> Vector2` — The point a running cut is aimed at, in viewport pixels.
- L294-295 `viewport_size() -> Vector2` — The viewport the planes are measured against.
- L301-312 `unit_control(unit: Unit) -> Control` — The card drawn for `unit`, or null when the board no longer draws it. The stage owns the rows, so this is where a unit model becomes a rect the camera can frame…
- L318-319 `plane_count() -> int` — How many plane groups are currently mounted, one per `StageTheme.layers` entry that has art. Exposed so a test can prove a rebuild replaced the planes rather th…
- L330-352 `static sample_gothic_theme() -> StageTheme` — The sample theme: a CC0 gothic town by Luis Zuno (ansimuz), split into the planes the parallax needs. Attribution and the source URL live in `CREDITS.txt` besid…

Private:
- L101-105 `_exit_tree`
- L108-123 `_process`
- L357-367 `_make_layer`
- L370-379 `_make_front_layer`
- L382-386 `_current_viewport`
- L389-422 `_build`
- L426-429 `_set_layers_visible`
- L434-448 `_rebuild_planes`
- L451-484 `_add_plane`
- L485-497 `_clear_built`
- L500-525 `_make_atmosphere`
- L529-557 `_apply_camera`
- L560-571 `_zone_point`
- L574-580 `_focus_of`
- L583-585 `_is_ally`
- L588-601 `_target_point`
- L604-611 `_row_point`

Uses: AccessibilityProfile, BattleCameraRig, CameraChoreography, CameraCue, CameraKeyframe, StageLayerDef, StageTheme, Unit, UnitUI
Used by: GDTest/BattleStagePlaytestTest.gd, Scenes/BattleScene/StageBinding.gd
Loads: res://Shaders/StageAtmosphere.gdshader, res://Scenes/BattleScene/Assets/Stages/SampleGothic/sky.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/town-silhouette.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/near-houses.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-lamp.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-barrel.png

