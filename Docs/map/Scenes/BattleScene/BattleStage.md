<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleStage.gd` — `class_name BattleStage` extends `Node`

`442` lines · [back to the map](../../../CODEBASE_MAP.md)

> The multi-plane backdrop behind the battle: a far sky, the town that recedes behind the unit row, a near row of houses and foreground dressing that slides past…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L22 `FLAG_NAME: String = "battle_parallax_stage"` — Staged feature flag that bounds the stage (Core/FeatureFlags.gd).
- L25 `BACK_LAYER: int = 0` — Above the scene's flat backdrop (-1) and below the unit row (1): still inside the Environment's `background_canvas_max_layer`, so the far planes take the glow.
- L27 `FORE_LAYER: int = 1` — Over the unit row (1) and under the HUD (2). See the class note on tree order.
- L28 `ATMOSPHERE_SHADER: Shader`
- L29 `SKY_TEXTURE: Texture2D`
- L30 `TOWN_TEXTURE: Texture2D`
- L31 `HOUSES_TEXTURE: Texture2D`
- L32 `LAMP_TEXTURE: Texture2D`
- L33 `BARREL_TEXTURE: Texture2D`
- L36 `SKILL_CUT_ZOOM: float = 1.08` — A player's own action: a short lean toward the unit that acted, held just long enough to read as a camera move and not as a glitch.
- L37 `SKILL_CUT_RISE: float = 0.18`
- L38 `SKILL_CUT_HOLD: float = 0.14`
- L39 `SKILL_CUT_FALL: float = 0.28`
- L41 `ULTIMATE_CUT_ZOOM: float = 1.24` — An Ultimate: the signature beat. Deeper, slower to arrive, and dimmed at the corners.
- L42 `ULTIMATE_CUT_RISE: float = 0.24`
- L43 `ULTIMATE_CUT_HOLD: float = 0.40`
- L44 `ULTIMATE_CUT_FALL: float = 0.44`
- L46 `MIST_SCROLL: float = 1.0` — The mist's own speed, in shader-seconds per real second. Frozen for reduced motion.

State:
- L51 `rig: BattleCameraRig = BattleCameraRig.new()` — The camera arithmetic. Exposed so a test can drive a cut without a running battle.
- L53 `theme: StageTheme` — The planes this stage was built from.
- L57 `_overlay: CanvasLayer`
- L58 `_back_layer: CanvasLayer`
- L59 `_fore_layer: CanvasLayer`
- L60 `_mist: ColorRect`
- L61 `_vignette: ColorRect`
- L62 `_mist_material: ShaderMaterial`
- L63 `_vignette_material: ShaderMaterial`
- L65 `_planes: Array[Dictionary] = []`
- L66 `_viewport: Vector2 = Vector2(1280.0, 720.0)`
- L67 `_drift: float = 0.0`
- L68 `_built: bool = false`
- L69 `_active: bool = false`
- L70 `_root_viewport: Viewport`

Public API:
- L79-89 `setup(root: Node, overlay: CanvasLayer, p_theme: StageTheme = null) -> void` — Builds the stage under `root` and hands it the unit row's canvas. Called once, from BattleScene._ready(), after the row exists and after every other overlay so…
- L118-119 `is_active() -> bool` — Whether the stage is drawing this run's planes. Off leaves the scene's flat backdrop in charge, exactly as it shipped.
- L126-135 `set_active(active: bool) -> void` — Turns the stage on or off for a run. Idempotent, so the scene can call it on every state change without rebuilding anything. Turning it off resets the rig first…
- L141-147 `rebuild() -> void` — Re-measures the viewport and rebuilds every plane. Connected to the viewport's own `size_changed`, so a letterbox or a display change never leaves a plane short…
- L153-154 `focus_unit(unit_ui: Control) -> void` — Leans the camera toward a unit that is about to act. Skipped while a cut is already in flight, so a chained enemy turn cannot restart the same move twice.
- L160-164 `focus_ultimate(unit_ui: Control) -> void` — The deeper, slower cut an Ultimate earns. It takes over from a skill cut still falling back, because the Ultimate is the beat the player is meant to watch.
- L170-173 `impact(strength: float) -> void` — Shakes the picture for a landed hit. `strength` is 0..1; trauma accumulates, so a flurry of hits reads as one long shake rather than as a burst of separate ones…
- L178-180 `settle_now() -> void` — Drops every camera move at once. Called the moment the board becomes aimable, so a player is never aiming at a unit that is still sliding.
- L186-189 `lean_toward_enemies(active: bool) -> void` — Leans the planes toward the enemy row while its phase plays, and releases them for the player's own. Planes only: the board never moves, so this cannot cost a c…
- L193-194 `cut_focus() -> Vector2` — The point a running cut is aimed at, in viewport pixels.
- L198-199 `viewport_size() -> Vector2` — The viewport the planes are measured against.
- L205-206 `plane_count() -> int` — How many plane groups are currently mounted, one per `StageTheme.layers` entry that has art. Exposed so a test can prove a rebuild replaced the planes rather th…
- L217-239 `static sample_gothic_theme() -> StageTheme` — The sample theme: a CC0 gothic town by Luis Zuno (ansimuz), split into the planes the parallax needs. Attribution and the source URL live in `CREDITS.txt` besid…

Private:
- L93-97 `_exit_tree`
- L100-111 `_process`
- L244-254 `_make_layer`
- L257-266 `_make_front_layer`
- L269-273 `_current_viewport`
- L276-299 `_build`
- L303-306 `_set_layers_visible`
- L311-325 `_rebuild_planes`
- L328-361 `_add_plane`
- L362-372 `_clear_built`
- L375-393 `_make_atmosphere`
- L398-417 `_apply_camera`
- L422-441 `_start_cut`

Uses: AccessibilityProfile, BattleCameraRig, StageLayerDef, StageTheme
Used by: GDTest/BattleStagePlaytestTest.gd, Scenes/BattleScene/StageBinding.gd
Loads: res://Shaders/StageAtmosphere.gdshader, res://Scenes/BattleScene/Assets/Stages/SampleGothic/sky.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/town-silhouette.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/near-houses.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-lamp.png, res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-barrel.png

