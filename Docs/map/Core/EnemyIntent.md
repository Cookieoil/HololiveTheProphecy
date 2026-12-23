<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/EnemyIntent.gd` — `class_name EnemyIntent` extends `RefCounted`

`58` lines · [back to the map](../../CODEBASE_MAP.md)

> Pre-rolled intent for one enemy this turn. Created when the turn's intents are rolled (`_begin_turn`), resolved during the enemy phase. The roll is resolved thr…

State:
- L11 `enemy: Unit`
- L12 `raw_dice_value: int          ## The unmodified roll`
- L13 `effective_value: int         ## After the modifiers applied`
- L14 `skill: SkillData             ## skill_1 or skill_2 based on odd/even`
- L15 `condition_met: bool          ## effective_value > = skill.condition_threshold`
- L18 `state: GameState = null` — The run this intent belongs to, so its roll can resolve through the modifier pipeline. Null is allowed: the arithmetic below is then the legacy one.

Public API:
- L26-29 `recalculate() -> void`
- L33-36 `moxie_gain() -> int` — The Moxie this roll will charge - the number a preview adds to the gauge and the turn loop adds to it, so "fills the gauge" and "fires the Ultimate" cannot disa…
- L38-42 `will_trigger_ultimate() -> bool`

Private:
- L20-24 `_init`
- L44-50 `_to_string`
- L52-57 `_modified`

Uses: GameState, ModifierQuery, SkillData, Unit
Used by: Core/GameUI.gd, Core/Save/RunCheckpoint.gd, Core/Save/RunSaveSerializer.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/HookPipelineTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/UnitInspectorPanel.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd
Loads: —

