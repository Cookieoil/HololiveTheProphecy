<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillEffect.gd` — `class_name SkillEffect` extends `Resource`

`17` lines · [back to the map](../../CODEBASE_MAP.md)

> Abstract base for all skill effect components. Subclasses override execute(). The GameManager always calls: await effect.execute(ctx). Note: This base shouldn't…

Public API:
- L10-12 `execute(_ctx: SkillContext) -> void`
- L15-16 `get_description() -> String` — Auto-description for inspectat	ion/debug

Uses: SkillContext
Used by: GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/CombatDamagePreviewTest.gd, GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/DeterminismTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHealthBarTest.gd, Managers/GameManager.gd, Skills/CombatDamagePreview.gd, Skills/EffectBlock.gd, Skills/KeywordGlossary.gd, Skills/SkillData.gd, Skills/SkillPreviewFormatter.gd
Loads: —

