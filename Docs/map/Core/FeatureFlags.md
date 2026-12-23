<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/FeatureFlags.gd` — `class_name FeatureFlags` extends `RefCounted`

`334` lines · [back to the map](../../CODEBASE_MAP.md)

> Registry and deterministic evaluator for staged feature flags. A flag lives in `res://Data/json/features.json` and is switched on for a *share* of runs, not for…

Sections: Constants · Public Methods · Private Methods

Constants:
- L25 `KEY_FLAGS: String = "flags"`
- L26 `KEY_ENABLED: String = "enabled"`
- L27 `KEY_ROLLOUT: String = "rollout_percent"`
- L28 `KEY_DESCRIPTION: String = "description"`
- L31 `KEY_CANARY: String = "canary"` — Why this flag is staged on a share of runs instead of every one. A share below 100 has to say it in the entry itself; a flag at 100 that still carries the note…
- L33 `BUCKETS: int = 100` — Rollout buckets. `rollout_percent` is the number of buckets that have it on.
- L35 `DEFAULT_ROLLOUT: int = 100` — A flag ships to every run unless its entry declares a `canary` reason.
- L37 `SOURCE_OVERRIDE: String = "override"` — Where a flag's value came from, for the report and any future debug panel.
- L38 `SOURCE_OFF: String = "off"`
- L39 `SOURCE_ROLLOUT: String = "rollout"`
- L40 `SOURCE_UNKNOWN: String = "unknown"`
- L44 `FNV_OFFSET: int = 2166136261` — FNV-1a, 32-bit: the engine's String hash is not promised stable across versions, and an experiment assignment silently moving between releases would invalidate…
- L45 `FNV_PRIME: int = 16777619`
- L46 `UINT32_MASK: int = 4294967295`
- L47 `NAME_PATTERN: String = "^[a-z][a-z0-9_]*$"`
- L51 `ALLOWED_ROOT_KEYS: Array[String] = [KEY_FLAGS]` — Keys the registry reads, and nothing else. An unknown key is a typo: with a permissive parser `"rollout_pct": 5` would silently read as `rollout_percent` unset,…
- L52 `ALLOWED_ENTRY_KEYS: Array[String]`

Public API:
- L59-94 `static normalize(root: Variant) -> Dictionary` — Normalises the parsed features.json root into `{flags, errors}` where `flags` is `{name: {enabled, rollout_percent, description}}`. Problems are collected inste…
- L99-100 `static bucket_for(rollout_key: String, flag_name: String) -> int` — The bucket (0 .. BUCKETS-1) a flag falls in for this run key. Deterministic on every platform and engine version, which is what makes a rollout reproducible.
- L105-126 `static resolve(flag_name: String, definitions: Dictionary, overrides: Dictionary, rollout_key: String) -> Dictionary` — How one flag resolves for this run: `{enabled, source, rollout_percent}`. `source` is one of SOURCE_OVERRIDE / SOURCE_OFF / SOURCE_ROLLOUT / SOURCE_UNKNOWN.
- L132-140 `static evaluate(definitions: Dictionary, overrides: Dictionary, rollout_key: String) -> Dictionary` — The flags this run has on, as `{name: true}` in name order. Only the active ones are listed: the report is asking which runs saw the experiment, not which flags…
- L144-145 `static is_active(flags: Dictionary, flag_name: String) -> bool` — True when a run's evaluated flag set has this flag on.
- L154-163 `static is_switched_off(definitions: Dictionary, flag_name: String) -> bool` — True when the registry switches this flag off for every run alike - the `enabled` kill switch is off, or the rollout is 0 - so only an explicit override could t…

Private:
- L167-185 `_normalize_entry`
- L188-195 `_report_unknown_keys`
- L198-206 `_read_enabled`
- L209-224 `_read_description`
- L227-243 `_read_canary`
- L247-265 `_check_rollout_reason`
- L268-272 `_is_valid_name`
- L275-302 `_read_rollout`
- L305-310 `_fnv1a`
- L313-324 `_to_int`
- L327-331 `_to_bool`

Uses: —
Used by: Core/DataLoader.gd, Core/GameState.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/DeterminismTest.gd, GDTest/FeatureFlagsTest.gd, GDTest/GameplaySettingsTest.gd, GDTest/RunRngTest.gd, Managers/TelemetryUploader.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleScene/HudIntroFade.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/UnitInspectorPanel.gd, Skills/SkillPreviewFormatter.gd, Tools/PlaytestFlags.gd
Loads: —

