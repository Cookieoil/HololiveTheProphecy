<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/StageBinding.gd` — `class_name StageBinding` extends `RefCounted`

`207` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the multi-plane battle backdrop for one battle: creates the stage, switches it on for the run's flag, and hands the camera the two moments worth a cut and…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L18 `IMPACT_FULL_DAMAGE: float = 12.0` — How much damage counts as a full-strength hit. Anything at or above this shakes the picture as hard as it goes; a graze still reads, because nothing lands at ze…
- L19 `IMPACT_MIN: float = 0.2`
- L21 `OVERLAY_PATH: String = "EntityOverlay"` — The canvas layer holding the unit rows, resolved from the scene root by `setup`.
- L22 `STAGE_NAME: String = "BattleStage"`
- L26 `RELEASE_SECONDS: float = 0.3` — Seconds the camera is given to come home before the board is handed back to the player. Long enough that the return is watched rather than merely survived, and…

State:
- L32 `stage: BattleStage` — The stage this binding mounted. Null when the scene has no unit row to draw around, which a test can hit by mounting the binding on a bare node.

Public API:
- L40-49 `setup(root: Node) -> void` — Creates the stage under `root` and wires it to the events it answers. Called from BattleScene._ready() with the scene root, after every other overlay, so the st…
- L54-55 `is_active() -> bool` — Whether the stage is drawing this run's planes.
- L61-63 `apply_flag(state: GameState) -> void` — Switches the stage on or off for the run whose state this is. Presentation only, so it is decided from the same flag set the board uses and costs nothing when i…
- L68-72 `focus_unit(unit_ui: Control) -> void` — Leans the camera toward the unit that is about to act.
- L77-81 `focus_ultimate(unit_ui: Control) -> void` — The deeper cut an Ultimate earns.
- L92-105 `play_skill_cue(caster: Control, units: Array[Unit], skill: SkillData, is_merged: bool, skill_index: int, rank: int) -> void` — Plays the camera move a skill earns: the shot the choreography names for it, framed on the caster and on what the skill landed on, and sized to the animation th…
- L112-121 `play_skill_ultimate(caster: Control, units: Array[Unit], skill: SkillData) -> void` — The deeper, dimmed shot an Ultimate earns, sized to the animation it plays.
- L127-129 `release_to_neutral(duration: float = RELEASE_SECONDS) -> void` — Eases the picture home instead of teleporting it. The board is handed to the player only after this, so the first frame they may aim at is also the frame nothin…
- L135-143 `release_and_wait(duration: float = RELEASE_SECONDS) -> void` — Eases the picture home and returns when it is drawn exactly where it was authored, which is the frame a player may aim at it. Returns at once when nothing was m…
- L147-148 `is_cutting() -> bool` — Whether the picture is still moving.
- L153-155 `settle_now() -> void` — Lands the camera on this frame. A teleport: for a reset or a cutscene, never for a board that is about to be aimable - that asks `release_to_neutral()`.

Private:
- L161-169 `_controls`
- L174-178 `_portrait`
- L185-188 `_lean_for`
- L194-198 `_on_damage_dealt`
- L204-206 `_on_stage_exiting`

Uses: BattleStage, CameraChoreography, FeatureFlags, GameState, SkillData, SpinePortrait, Unit, UnitUI
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

