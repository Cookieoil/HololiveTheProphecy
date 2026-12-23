<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Data/gameDatabase.gd` — `class_name GameDatabase` extends `Resource`

`40` lines · [back to the map](../../CODEBASE_MAP.md)

> Skill definitions keyed by skill_id (effects embedded).

Exports:
- L5 `skills: Dictionary = {}`
- L7 `allies: Dictionary = {}` — Ally unit templates keyed by unit_id (from allies.json).
- L9 `enemies: Dictionary = {}` — Enemy unit templates keyed by unit_id (from enemies.json).
- L11 `units: Dictionary = {}` — Union of allies and enemies, kept for unit lookups by id.
- L12 `waves: Array = []`
- L13 `config: Dictionary = {}`
- L17 `items: Dictionary = {}` — Item definitions from items.json, keyed by item id: `{id: {display_name, description, tier, cost, shape, recipe, scope, <ModifierKeys key>}}`. Read by `Core/Hoo…
- L22 `flags: Dictionary = {}` — Staged feature flags from features.json, keyed by flag name: `{name: {enabled, rollout_percent, description, canary}}` (see Core/FeatureFlags.gd). Deliberately…
- L26 `balance_hash: String = ""` — Deterministic SHA-256 of the six JSON data files, computed when the database is loaded. Two builds with different balance numbers get different hashes, so telem…

Public API:
- L28-32 `get_unit(id: String) -> UnitData` — Returns the unit template for an id, or null when unknown.
- L35-39 `get_skill(id: String) -> SkillData` — Returns the skill definition for an id, or null when unknown.

Uses: SkillData, UnitData
Used by: Core/DataLoader.gd, Core/Save/RunSaveSerializer.gd, GDTest/CameraChoreographyTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/TelemetryFoundationTest.gd, GDTest/UnitHealthBarTest.gd, Managers/GameManager.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/RunSaveBinding.gd, Tools/BattleSimulator.gd, Tools/validate_gameData.gd
Loads: —

