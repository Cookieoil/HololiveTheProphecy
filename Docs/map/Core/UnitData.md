<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/UnitData.gd` — `class_name UnitData` extends `Resource`

`20` lines · [back to the map](../../CODEBASE_MAP.md)

> Template definition for a unit type.

Exports:
- L8 `unit_id: String = ""` — Stable id from allies.json / enemies.json (e.g. "striker", "boss_enemy"). Unlike display_name it is never localised or overridden by a wave, so telemetry and sa…
- L9 `display_name: String = ""`
- L10 `max_hp: int = 10`
- L11 `portrait: Texture2D = null`
- L12 `skill_1: SkillData = null`
- L13 `skill_2: SkillData = null`
- L14 `ultimate: SkillData = null`
- L15 `max_moxie: int = 20`
- L16 `is_enemy: bool = false`
- L19 `is_boss: bool = false` — A boss wears the gold rail and the elite bevel in `UnitHealthBar`. A wave can override its hp or name and keep the flag, which is why the frame reads this inste…

Uses: SkillData
Used by: Core/DataLoader.gd, Core/GameState.gd, Core/Save/RunSaveSerializer.gd, Core/Unit.gd, Data/gameDatabase.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DataLoaderTest.gd, GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineTest.gd, GDTest/ImpactPolicyTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/KitProseFormatterTest.gd, GDTest/MoxieOrbHoverTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SkillCameraTargetsTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/StatusCatalogTest.gd, GDTest/TelemetryConsentTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryFoundationTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudReadabilityTest.gd, Managers/GameManager.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/RunSaveBinding.gd, Tools/BattleSimulator.gd, Tools/validate_gameData.gd
Loads: —

