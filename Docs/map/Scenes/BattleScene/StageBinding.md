<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/StageBinding.gd` — `class_name StageBinding` extends `RefCounted`

`248` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the multi-plane battle backdrop for one battle: creates the stage, switches it on for the run's flag, and hands the camera the two moments worth a cut and…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L20 `CHROME_PATHS: PackedStringArray = [` — The scene's combat chrome, in the order the stage steps it back while the cinema frame is closed: the top bar, the card hand, the debug button and the Moxie rai…
- L28 `OVERLAY_PATH: String = "EntityOverlay"` — The canvas layer holding the unit rows, resolved from the scene root by `setup`.
- L29 `STAGE_NAME: String = "BattleStage"`
- L33 `RELEASE_SECONDS: float = 0.45` — Seconds the camera is given to come home before the board is handed back to the player. Long enough that the return is watched rather than merely survived - a d…

State:
- L39 `stage: BattleStage` — The stage this binding mounted. Null when the scene has no unit row to draw around, which a test can hit by mounting the binding on a bare node.

Public API:
- L47-57 `setup(root: Node) -> void` — Creates the stage under `root` and wires it to the events it answers. Called from BattleScene._ready() with the scene root, after every other overlay, so the st…
- L62-63 `is_active() -> bool` — Whether the stage is drawing this run's planes.
- L69-71 `apply_flag(state: GameState) -> void` — Switches the stage on or off for the run whose state this is. Presentation only, so it is decided from the same flag set the board uses and costs nothing when i…
- L76-80 `focus_unit(unit_ui: Control) -> void` — Leans the camera toward the unit that is about to act.
- L85-89 `focus_ultimate(unit_ui: Control) -> void` — The deeper cut an Ultimate earns.
- L100-113 `play_skill_cue(caster: Control, units: Array[Unit], skill: SkillData, is_merged: bool, skill_index: int, rank: int) -> void` — Plays the camera move a skill earns: the shot the choreography names for it, framed on the caster and on what the skill landed on, and sized to the animation th…
- L120-132 `play_skill_ultimate(caster: Control, units: Array[Unit], skill: SkillData) -> void` — The deeper, dimmed shot an Ultimate earns, sized to the animation it plays.
- L138-140 `release_to_neutral(duration: float = RELEASE_SECONDS) -> void` — Eases the picture home instead of teleporting it. The board is handed to the player only after this, so the first frame they may aim at is also the frame nothin…
- L146-154 `release_and_wait(duration: float = RELEASE_SECONDS) -> void` — Eases the picture home and returns when it is drawn exactly where it was authored, which is the frame a player may aim at it. Returns at once when nothing was m…
- L158-159 `is_cutting() -> bool` — Whether the picture is still moving.
- L166-168 `set_cinematic_chrome(enabled: bool) -> void` — Hands the chrome back to the screen's next owner or lets it fade with the frame again. The result cutscene steps the rails off stage on its own tween, so the st…
- L175-177 `release_for_result(duration: float = RELEASE_SECONDS) -> void` — The end of a battle: eases the picture home and hands the chrome back, because the result cutscene is about to fade the rails on its own tween. The board is nev…
- L182-184 `settle_now() -> void` — Lands the camera on this frame. A teleport: for a reset or a cutscene, never for a board that is about to be aimable - that asks `release_to_neutral()`.

Private:
- L190-197 `_resolve_chrome`
- L202-210 `_controls`
- L215-219 `_portrait`
- L226-229 `_lean_for`
- L236-239 `_on_damage_dealt`
- L245-247 `_on_stage_exiting`

Uses: BattleStage, CameraChoreography, FeatureFlags, GameState, ImpactPolicy, SkillData, SpinePortrait, Unit, UnitUI
Used by: GDTest/BattleStagePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

