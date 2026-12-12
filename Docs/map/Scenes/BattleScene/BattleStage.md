<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleStage.gd` — `class_name BattleStage` extends `Node`

`559` lines · [back to the map](../../../CODEBASE_MAP.md)

> The multi-plane backdrop behind the battle: a far sky, the town that recedes behind the unit row, a near row of houses and foreground dressing that slides past…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L23 `shot_finished` — Emitted on the frame the picture comes to rest after a shot, so a caller can hand the board back knowing nothing is sliding under the pointer.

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
- L66 `_mist_material: ShaderMaterial`
- L67 `_vignette_material: ShaderMaterial`
- L69 `_planes: Array[Dictionary] = []`
- L70 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L71 `_drift: float = 0.0`
- L72 `_built: bool = false`
- L73 `_active: bool = false`
- L74 `_root_viewport: Viewport`
- L75 `_was_cutting: bool = false`

Public API:
- L84-94 `setup(root: Node, overlay: CanvasLayer, p_theme: StageTheme = null) -> void` — Builds the stage under `root` and hands it the unit row's canvas. Called once, from BattleScene._ready(), after the row exists and after every other overlay so…
- L128-129 `is_active() -> bool` — Whether the stage is drawing this run's planes. Off leaves the scene's flat backdrop in charge, exactly as it shipped.
- L136-148 `set_active(active: bool) -> void` — Turns the stage on or off for a run. Idempotent, so the scene can call it on every state change without rebuilding anything. Turning it off resets the rig first…
- L154-160 `rebuild() -> void` — Re-measures the viewport and rebuilds every plane. Connected to the viewport's own `size_changed`, so a letterbox or a display change never leaves a plane short…
- L171-195 `play_skill_cue(caster: Control, targets: Array[Control], preset: StringName, anim_duration: float) -> void` — Plays the camera move a skill earns. The preset's zones are resolved against the board and its shares against `anim_duration`, so the shot ends inside the anima…
- L201-203 `focus_unit(unit_ui: Control) -> void` — A cut toward one unit, for a caller that has no skill to describe it with. Prefer `play_skill_cue()`: it frames what the skill landed on and sizes the move to t…
- L208-210 `focus_ultimate(unit_ui: Control) -> void` — The deeper, dimmed cut an Ultimate earns, for a caller that has only the caster.
- L216-219 `impact(strength: float) -> void` — Shakes the picture for a landed hit. `strength` is 0..1; trauma accumulates, so a flurry of hits reads as one long shake rather than as a burst of separate ones…
- L225-227 `settle_now() -> void` — Drops every camera move at once, without a transition. A teleport, so it is for a reset or a cutscene taking the screen - a board about to become aimable calls…
- L233-240 `release_to_neutral(duration: float) -> void` — Eases the picture home from wherever it is and drains the shake by the same clock, so the frame the board becomes aimable is also the frame nothing is sliding u…
- L244-245 `is_cutting() -> bool` — Whether the picture is still moving.
- L249-250 `shot_time_left() -> float` — Seconds until the picture comes to rest, 0 when it already has.
- L256-259 `lean_toward_enemies(active: bool) -> void` — Leans the planes toward the enemy row while its phase plays, and releases them for the player's own. Planes only: the board never moves, so this cannot cost a c…
- L263-264 `cut_focus() -> Vector2` — The point a running cut is aimed at, in viewport pixels.
- L268-269 `viewport_size() -> Vector2` — The viewport the planes are measured against.
- L275-286 `unit_control(unit: Unit) -> Control` — The card drawn for `unit`, or null when the board no longer draws it. The stage owns the rows, so this is where a unit model becomes a rect the camera can frame…
- L292-293 `plane_count() -> int` — How many plane groups are currently mounted, one per `StageTheme.layers` entry that has art. Exposed so a test can prove a rebuild replaced the planes rather th…
- L304-326 `static sample_gothic_theme() -> StageTheme` — The sample theme: a CC0 gothic town by Luis Zuno (ansimuz), split into the planes the parallax needs. Attribution and the source URL live in `CREDITS.txt` besid…

Private:
- L98-102 `_exit_tree`
- L105-121 `_process`
- L331-341 `_make_layer`
- L344-353 `_make_front_layer`
- L356-360 `_current_viewport`
- L363-386 `_build`
- L390-393 `_set_layers_visible`
- L398-412 `_rebuild_planes`
- L415-448 `_add_plane`
- L449-459 `_clear_built`
- L462-480 `_make_atmosphere`
- L485-504 `_apply_camera`
- L507-518 `_zone_point`
- L521-527 `_focus_of`
- L530-532 `_is_ally`
- L535-548 `_target_point`
- L551-558 `_row_point`

Uses: AccessibilityProfile, BattleCameraRig, CameraChoreography, CameraCue, CameraKeyframe, StageLayerDef, StageTheme, Unit, UnitUI
Used by: GDTest/BattleStagePlaytestTest.gd, Scenes/BattleScene/StageBinding.gd
Loads: res://Shaders/StageAtmosphere.gdshader, res://Scenes/BattleScene/Assets/Stages/SampleGothic/sky.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/town-silhouette.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/near-houses.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-lamp.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-barrel.png

