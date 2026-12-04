<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/EnemyIntent.gd` — `class_name EnemyIntent` extends `RefCounted`

`35` lines · [back to the map](../../CODEBASE_MAP.md)

> Pre-rolled intent for one enemy this turn. Created at step 1 of the turn loop, resolved at step 7.

State:
- L6 `enemy: Unit`
- L7 `raw_dice_value: int          ## The unmodified roll`
- L8 `effective_value: int         ## After value_modifier applied`
- L9 `skill: SkillData             ## skill_1 or skill_2 based on odd/even`
- L10 `condition_met: bool          ## effective_value > = skill.condition_threshold`

Public API:
- L17-20 `recalculate() -> void`
- L22-26 `will_trigger_ultimate() -> bool`

Private:
- L12-15 `_init`
- L28-34 `_to_string`

Uses: SkillData, Unit
Used by: Core/GameUI.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/CombatDamagePreviewTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/DamagePreviewBinding.gd, Skills/CombatDamagePreview.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd
Loads: —

