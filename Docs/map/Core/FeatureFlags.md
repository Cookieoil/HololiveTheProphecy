<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/FeatureFlags.gd` — `class_name FeatureFlags` extends `RefCounted`

`254` lines · [back to the map](../../CODEBASE_MAP.md)

> Registry and deterministic evaluator for staged feature flags. A flag lives in `res://Data/json/features.json` and is switched on for a *share* of runs, not for…

Sections: Constants · Public Methods · Private Methods

Constants:
- L21 `KEY_FLAGS: String = "flags"`
- L22 `KEY_ENABLED: String = "enabled"`
- L23 `KEY_ROLLOUT: String = "rollout_percent"`
- L24 `KEY_DESCRIPTION: String = "description"`
- L26 `BUCKETS: int = 100` — Rollout buckets. `rollout_percent` is the number of buckets that have it on.
- L28 `DEFAULT_ROLLOUT: int = 100` — A flag with no `rollout_percent` is fully rolled out once `enabled` is true.
- L30 `SOURCE_OVERRIDE: String = "override"` — Where a flag's value came from, for the report and any future debug panel.
- L31 `SOURCE_OFF: String = "off"`
- L32 `SOURCE_ROLLOUT: String = "rollout"`
- L33 `SOURCE_UNKNOWN: String = "unknown"`
- L37 `FNV_OFFSET: int = 2166136261` — FNV-1a, 32-bit: the engine's String hash is not promised stable across versions, and an experiment assignment silently moving between releases would invalidate…
- L38 `FNV_PRIME: int = 16777619`
- L39 `UINT32_MASK: int = 4294967295`
- L40 `NAME_PATTERN: String = "^[a-z][a-z0-9_]*$"`
- L44 `ALLOWED_ROOT_KEYS: Array[String] = [KEY_FLAGS]` — Keys the registry reads, and nothing else. An unknown key is a typo: with a permissive parser `"rollout_pct": 5` would silently read as `rollout_percent` unset,…
- L45 `ALLOWED_ENTRY_KEYS: Array[String]`

Public API:
- L52-87 `static normalize(root: Variant) -> Dictionary` — Normalises the parsed features.json root into `{flags, errors}` where `flags` is `{name: {enabled, rollout_percent, description}}`. Problems are collected inste…
- L92-93 `static bucket_for(rollout_key: String, flag_name: String) -> int` — The bucket (0 .. BUCKETS-1) a flag falls in for this run key. Deterministic on every platform and engine version, which is what makes a rollout reproducible.
- L98-119 `static resolve(flag_name: String, definitions: Dictionary, overrides: Dictionary, rollout_key: String) -> Dictionary` — How one flag resolves for this run: `{enabled, source, rollout_percent}`. `source` is one of SOURCE_OVERRIDE / SOURCE_OFF / SOURCE_ROLLOUT / SOURCE_UNKNOWN.
- L125-133 `static evaluate(definitions: Dictionary, overrides: Dictionary, rollout_key: String) -> Dictionary` — The flags this run has on, as `{name: true}` in name order. Only the active ones are listed: the report is asking which runs saw the experiment, not which flags…
- L137-138 `static is_active(flags: Dictionary, flag_name: String) -> bool` — True when a run's evaluated flag set has this flag on.

Private:
- L142-179 `_normalize_entry`
- L182-186 `_is_valid_name`
- L195-222 `_read_rollout`
- L225-230 `_fnv1a`
- L233-244 `_to_int`
- L247-251 `_to_bool`

Uses: —
Used by: Core/DataLoader.gd, Core/GameState.gd, GDTest/DeterminismTest.gd, GDTest/FeatureFlagsTest.gd, GDTest/GameplaySettingsTest.gd, GDTest/RunRngTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/HUD/DamagePreviewBinding.gd, Skills/SkillPreviewFormatter.gd
Loads: —

