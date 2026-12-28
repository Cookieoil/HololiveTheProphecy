<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleStage.gd` — `class_name BattleStage` extends `Node`

`666` lines · [back to the map](../../../CODEBASE_MAP.md)

> The multi-plane backdrop behind the battle: a far sky, the town that recedes behind the unit row, a near row of houses and foreground dressing that slides past…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L23 `shot_finished` — Emitted on the frame the picture comes to rest after a shot or a hit's shake, so a caller can hand the board back knowing nothing is sliding under the pointer.

Constants:
- L28 `FLAG_NAME: String = "battle_parallax_stage"` — Staged feature flag that bounds the stage (Core/FeatureFlags.gd).
- L32 `MOTION_FLAG_NAME: String = "battle_stage_motion"` — The flag that permits motion on an active stage: cuts, hit shake, turn lean and idle drift. Parked off leaves the planes drawn exactly where they were authored,…
- L35 `BACK_LAYER: int = UiLayers.STAGE_BACK` — Above the scene's flat backdrop (-1) and below the unit row (1): still inside the Environment's `background_canvas_max_layer`, so the far planes take the glow.
- L37 `FORE_LAYER: int = UiLayers.STAGE_FORE` — Over the unit row (1) and under the HUD (2). See the class note on tree order.
- L38 `ATMOSPHERE_SHADER: Shader`
- L39 `SKY_TEXTURE: Texture2D`
- L40 `TOWN_TEXTURE: Texture2D`
- L41 `HOUSES_TEXTURE: Texture2D`
- L42 `LAMP_TEXTURE: Texture2D`
- L43 `BARREL_TEXTURE: Texture2D`
- L46 `ENEMY_ROW_NAME: String = "EnemiesRow"` — The row names inside the unit overlay, so a cue can frame a whole side without the scene having to hand a container down.
- L47 `ALLY_ROW_NAME: String = "AlliesRow"`
- L52 `FALLBACK_ANIM_SECONDS: float = 0.5` — Seconds a cue is stretched over when the caster has no Spine portrait to measure, one per incantation rank plus the Ultimate. They mirror Scenes/BattleUnit/Spin…
- L53 `MERGED_FALLBACK_ANIM_SECONDS: float = 1.35`
- L54 `SIGNATURE_FALLBACK_ANIM_SECONDS: float = 1.95`
- L55 `ULTIMATE_FALLBACK_ANIM_SECONDS: float = 2.55`
- L57 `MIST_SCROLL: float = 1.0` — The mist's own speed, in shader-seconds per real second. Frozen for reduced motion.

State:
- L62 `rig: BattleCameraRig = BattleCameraRig.new()` — The camera arithmetic. Exposed so a test can drive a cut without a running battle.
- L65 `chrome: CinematicChrome = CinematicChrome.new()` — The chrome that steps back while the cinema frame is closed, bound by StageBinding - the half that knows which of the scene's own nodes are combat chrome.
- L67 `theme: StageTheme` — The planes this stage was built from.
- L71 `_overlay: CanvasLayer`
- L72 `_back_layer: CanvasLayer`
- L73 `_fore_layer: CanvasLayer`
- L74 `_mist: ColorRect`
- L75 `_vignette: ColorRect`
- L76 `_letterbox: ColorRect`
- L77 `_letterbox_copy: BackBufferCopy`
- L78 `_mist_material: ShaderMaterial`
- L79 `_vignette_material: ShaderMaterial`
- L80 `_letterbox_material: ShaderMaterial`
- L81 `_planes: Array[Dictionary] = []`
- L82 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L83 `_drift: float = 0.0`
- L84 `_built: bool = false`
- L85 `_active: bool = false`
- L86 `_motion_enabled: bool = true`
- L87 `_root_viewport: Viewport`
- L88 `_was_moving: bool = false`

Public API:
- L99-108 `setup(root: Node, overlay: CanvasLayer, p_theme: StageTheme = null) -> void` — Builds the stage under `root` and hands it the unit row's canvas. Called once, from BattleScene._ready(), after the row exists and after every other overlay so…
- L139-140 `is_active() -> bool` — Whether the stage is drawing this run's planes. Off leaves the scene's flat backdrop in charge, exactly as it shipped.
- L148-163 `set_active(active: bool) -> void` — Turns the stage on or off for a run. Idempotent, so the scene can call it on every state change without rebuilding anything. Turning it on is what builds the pl…
- L167-168 `is_motion_enabled() -> bool` — Whether the stage may move this run: off draws the planes where they were authored.
- L177-189 `set_motion_enabled(enabled: bool) -> void` — Allows or forbids motion on an active stage. Off parks it: the rig lands on its rest pose and the idle terms are zeroed, so the planes draw exactly where they w…
- L196-202 `rebuild() -> void` — Re-measures the viewport and rebuilds every plane. Connected to the viewport's own `size_changed`, so a letterbox or a display change never leaves a plane short…
- L213-241 `play_skill_cue(caster: Control, targets: Array[Control], preset: StringName, anim_duration: float) -> void` — Plays the camera move a skill earns. The preset's zones are resolved against the board and its shares against `anim_duration`, so the shot ends inside the anima…
- L247-251 `focus_unit(unit_ui: Control) -> void` — A cut toward one unit, for a caller that has no skill to describe it with. Prefer `play_skill_cue()`: it frames what the skill landed on and sizes the move to t…
- L256-258 `focus_ultimate(unit_ui: Control) -> void` — The deeper, dimmed cut an Ultimate earns, for a caller that has only the caster.
- L264-271 `static fallback_anim_seconds(rank: int) -> float` — The length a rig-less beat lasts at `rank`, which is what a shot is stretched over when there is no Spine portrait to measure. Mirrors SpinePortrait's own table…
- L277-280 `impact(strength: float) -> void` — Shakes the picture for a landed hit. `strength` is 0..1; trauma accumulates, so a flurry of hits reads as one long shake rather than as a burst of separate ones…
- L288-298 `impact_for(source: Unit, target: Unit, strength: float) -> void` — Punches the picture for a hit that just landed, thrown away from whoever dealt it, so the recoil travels the way the blow did. `impact()` is the version for a c…
- L305-309 `settle_now() -> void` — Drops every camera move at once, without a transition. A teleport, so it is for a reset or a cutscene taking the screen - a board about to become aimable calls…
- L315-322 `release_to_neutral(duration: float) -> void` — Eases the picture home from wherever it is and drains the shake by the same clock, so the frame the board becomes aimable is also the frame nothing is sliding u…
- L326-327 `is_moving() -> bool` — Whether the picture is still moving.
- L331-332 `is_cutting() -> bool` — Whether a shot is still playing.
- L336-337 `shot_time_left() -> float` — Seconds until the picture comes to rest, 0 when it already has.
- L343-346 `lean_toward_enemies(active: bool) -> void` — Leans the planes toward the enemy row while its phase plays, and releases them for the player's own. Planes only: the board never moves, so this cannot cost a c…
- L350-351 `cut_focus() -> Vector2` — The point a running cut is aimed at, in viewport pixels.
- L355-356 `viewport_size() -> Vector2` — The viewport the planes are measured against.
- L362-373 `unit_control(unit: Unit) -> Control` — The card drawn for `unit`, or null when the board no longer draws it. The stage owns the rows, so this is where a unit model becomes a rect the camera can frame…
- L379-380 `plane_count() -> int` — How many plane groups are currently mounted, one per `StageTheme.layers` entry that has art. Exposed so a test can prove a rebuild replaced the planes rather th…
- L391-412 `static sample_gothic_theme() -> StageTheme` — The sample theme: a CC0 gothic town by Luis Zuno (ansimuz), split into the planes the parallax needs. Attribution and the source URL live in `CREDITS.txt` besid…

Private:
- L111-115 `_exit_tree`
- L118-132 `_process`
- L417-426 `_make_layer`
- L429-436 `_make_front_layer`
- L439-443 `_current_viewport`
- L446-476 `_build`
- L479-482 `_set_layers_visible`
- L485-499 `_rebuild_planes`
- L502-533 `_add_plane`
- L534-547 `_clear_built`
- L550-575 `_make_atmosphere`
- L578-607 `_apply_camera`
- L610-621 `_zone_point`
- L624-627 `_focus_of`
- L630-634 `_body_center`
- L637-639 `_is_ally`
- L642-655 `_target_point`
- L658-665 `_row_point`

Uses: AccessibilityProfile, BattleCameraRig, BattleSpeedProfile, CameraChoreography, CameraCue, CameraKeyframe, CinematicChrome, StageLayerDef, StageTheme, UiLayers, Unit, UnitUI
Used by: GDTest/BattleStagePlaytestTest.gd, GDTest/CameraChoreographyTest.gd, GDTest/SpinePortraitFallbackTest.gd, Scenes/BattleScene/StageBinding.gd
Loads: res://Shaders/StageAtmosphere.gdshader, res://Scenes/BattleScene/Assets/Stages/SampleGothic/sky.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/town-silhouette.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/near-houses.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-lamp.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-barrel.png

