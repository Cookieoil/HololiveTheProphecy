<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/StageBinding.gd` — `class_name StageBinding` extends `RefCounted`

`111` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the multi-plane battle backdrop for one battle: creates the stage, switches it on for the run's flag, and hands the camera the two moments worth a cut and…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L18 `IMPACT_FULL_DAMAGE: float = 12.0` — How much damage counts as a full-strength hit. Anything at or above this shakes the picture as hard as it goes; a graze still reads, because nothing lands at ze…
- L19 `IMPACT_MIN: float = 0.2`
- L21 `OVERLAY_PATH: String = "EntityOverlay"` — The canvas layer holding the unit rows, resolved from the scene root by `setup`.
- L22 `STAGE_NAME: String = "BattleStage"`

State:
- L28 `stage: BattleStage` — The stage this binding mounted. Null when the scene has no unit row to draw around, which a test can hit by mounting the binding on a bare node.

Public API:
- L36-45 `setup(root: Node) -> void` — Creates the stage under `root` and wires it to the events it answers. Called from BattleScene._ready() with the scene root, after every other overlay, so the st…
- L50-51 `is_active() -> bool` — Whether the stage is drawing this run's planes.
- L57-59 `apply_flag(state: GameState) -> void` — Switches the stage on or off for the run whose state this is. Presentation only, so it is decided from the same flag set the board uses and costs nothing when i…
- L64-68 `focus_unit(unit_ui: Control) -> void` — Leans the camera toward the unit that is about to act.
- L73-77 `focus_ultimate(unit_ui: Control) -> void` — The deeper cut an Ultimate earns.
- L81-83 `settle_now() -> void` — Lands the camera, so a board that is about to be aimable is drawn where it was authored.

Private:
- L91-94 `_lean_for`
- L100-102 `_on_damage_dealt`
- L108-110 `_on_stage_exiting`

Uses: BattleStage, FeatureFlags, GameState, Unit, UnitUI
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

