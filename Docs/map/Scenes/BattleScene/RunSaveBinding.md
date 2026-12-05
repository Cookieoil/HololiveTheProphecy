<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/RunSaveBinding.gd` — `class_name RunSaveBinding` extends `RefCounted`

`144` lines · [back to the map](../../../CODEBASE_MAP.md)

> Offers a stored run at launch, and keeps the run checkpoint up to date while it is played. Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L21 `FLAG_NAME: String = "run_save_resume"` — Staged flag this whole path is bounded by (Data/json/features.json).
- L23 `LAUNCH_BUCKET: String = "launch"` — The bucket the launch-time gate resolves on. Constant on purpose - see the class doc.
- L26 `LAYER: int = 26` — Above the HUD, the tester palette and the options window; below the result cutscene (30) and the consent gate (35), neither of which can be open while this offe…
- L27 `PROMPT_NAME: String = "ResumeRunPrompt"`
- L28 `OFFER_TEMPLATE: String`
- L29 `BALANCE_WARNING: String = \`

State:
- L35 `prompt: ResumeRunPrompt` — The offer, exposed so tooling can click it with real input.
- L36 `layer: CanvasLayer`
- L38 `checkpoint: RunCheckpoint = null` — The checkpoint the run writes through. Null until the flag has been resolved as on.
- L42 `_root: Node`
- L43 `_db: GameDatabase = null`
- L44 `_config: Dictionary = {}`

Public API:
- L56-82 `begin_run(root: Node, manager: GameManager, db: GameDatabase, ally_data: Array[UnitData], config: Dictionary) -> void` — The launch seam: resume the stored run when there is one and the player wants it, otherwise start a fresh one. Awaited by the scene, so the battle always begins…

Private:
- L86-94 `_enabled`
- L97-103 `_definitions`
- L106-107 `_overrides`
- L110-115 `_config_value`
- L118-136 `_offer`
- L139-142 `_balance_moved`

Uses: FeatureFlags, GameDatabase, GameManager, GameUI, ResumeRunPrompt, RunCheckpoint, RunSaveSerializer, RunSaveStore, UnitData
Used by: GDTest/RunSaveResumePlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

