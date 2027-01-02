<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/SkillData.gd` — `class_name SkillData` extends `Resource`

`72` lines · [back to the map](../../CODEBASE_MAP.md)

> Defines one skill slot (Skill 1 or Skill 2) on a unit Holds arrays of effects for unmerged and merged resolution
- L6-10 `enum MergedMode` = AND_MERGED_FIRST, then base effects AND_BASE_FIRST, then merged effects (for "that target" follow-ups) OR

Exports:
- L14 `skill_id: String = ""` — Stable id from skills.json (e.g. "striker_1", "buff_ult"). Unlike skill_name it never changes when a skill is renamed, so telemetry can key on it.
- L15 `skill_name: String = ""`
- L16 `description: String = ""`
- L17 `merged_description: String = ""`
- L18 `merged_mode: MergedMode = MergedMode.AND_MERGED_FIRST`
- L19 `base_effects: Array[SkillEffect] = []`
- L20 `merged_effects: Array[SkillEffect] = []`
- L24 `condition_threshold: int = 0` — For enemy skills: merged_effects trigger when dice value >= this. Leave at 0 for ally skills (uses card merge state instead).
- L29 `camera_preset: String = ""` — A camera move from Core/Stage/CameraChoreography.gd, for a skill that deserves its own shot. Empty - the shipped default - lets the choreography infer one from…

State:
- L31 `base_categories: PackedStringArray = []`
- L32 `merged_categories: PackedStringArray = []`

Public API:
- L42-56 `get_active_effects(is_merged: bool) -> Array[SkillEffect]` — The effects that fire for this skill in the given merge state, in resolution order. The turn loop, the keyword glossary and the damage preview all read this one…
- L60-71 `get_active_categories(is_merged: bool) -> PackedStringArray` — Helper: Returns the active categories based on current merge status. Handles whether 'or' replaces base categories or if 'and' combines them.

Private:
- L34-37 `_init`

Uses: SkillEffect
Used by: Core/DataLoader.gd, Core/EnemyIntent.gd, Core/GameUI.gd, Core/Hooks/HookEvent.gd, Core/Stage/CameraChoreography.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, Core/UnitData.gd, Data/gameDatabase.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CameraChoreographyTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/HookPipelineTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/KitProseFormatterTest.gd, GDTest/MoxieOrbHoverTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryFoundationTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, Managers/GameManager.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleUnit/UnitUI.gd, Skills/KeywordGlossary.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/validate_gameData.gd
Loads: —

