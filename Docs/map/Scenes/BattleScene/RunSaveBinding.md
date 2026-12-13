<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/RunSaveBinding.gd` — `class_name RunSaveBinding` extends `RefCounted`

`160` lines · [back to the map](../../../CODEBASE_MAP.md)

> Offers a stored run at launch, and keeps the run checkpoint up to date while it is played. Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L21 `FLAG_NAME: String = "run_save_resume"` — Staged flag this whole path is bounded by (Data/json/features.json).
- L23 `LAUNCH_BUCKET: String = "launch"` — The bucket the launch-time gate resolves on. Constant on purpose - see the class doc.
- L26 `LAYER: int = 26` — Above the HUD, the tester palette and the options window; below the result cutscene (30) and the consent gate (35), neither of which can be open while this offe…
- L27 `PROMPT_NAME: String = "ResumeRunPrompt"`
- L30 `OFFER_PATH: String = "RunSaveLayer/ResumeRunPrompt"` — Where the offer lives under the scene root, so an input route can ask whether it is up without holding a reference to a binding that may already be gone.
- L32 `BALANCE_WARNING_KEY: String = "ui.resume_run.balance_moved"` — The balance note's locale key and its English source (`Data/Localization/ui_strings.json`).
- L33 `BALANCE_WARNING: String = \`

State:
- L39 `prompt: ResumeRunPrompt` — The offer, exposed so tooling can click it with real input.
- L40 `layer: CanvasLayer`
- L42 `checkpoint: RunCheckpoint = null` — The checkpoint the run writes through. Null until the flag has been resolved as on.
- L46 `_root: Node`
- L47 `_db: GameDatabase = null`
- L48 `_config: Dictionary = {}`

Public API:
- L60-88 `begin_run(root: Node, manager: GameManager, db: GameDatabase, ally_data: Array[UnitData], config: Dictionary) -> bool` — The launch seam: resume the stored run when there is one and the player wants it, otherwise start a fresh one. Awaited by the scene, so the battle always begins…
- L93-96 `static offer_is_open(root: Node) -> bool` — True while the launch-time offer is on screen. Static and resolved off the scene root, so every input route can hold the board still while the player has not an…

Private:
- L100-108 `_enabled`
- L111-117 `_definitions`
- L120-121 `_overrides`
- L124-129 `_config_value`
- L132-152 `_offer`
- L155-158 `_balance_moved`

Uses: FeatureFlags, GameDatabase, GameManager, GameUI, ResumeRunPrompt, RunCheckpoint, RunSaveSerializer, RunSaveStore, TranslationLoader, UnitData
Used by: GDTest/BattleStagePlaytestTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

