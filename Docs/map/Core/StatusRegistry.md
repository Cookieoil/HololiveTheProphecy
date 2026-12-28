<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/StatusRegistry.gd` — `class_name StatusRegistry` extends `RefCounted`

`243` lines · [back to the map](../../CODEBASE_MAP.md)

> The mechanical definition of every status, read from res://Data/json/statuses.json. `statuses.json` is the single source of truth for what a status *does*: `is_…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L16 `STATUSES_PATH: String = "res://Data/json/statuses.json"`
- L18 `COUNT_MODE_DURATION: String = "duration"` — The count modes a status definition may declare.
- L19 `COUNT_MODE_STACKS: String = "stacks"`
- L20 `DEFAULT_COUNT_MODE: String = COUNT_MODE_STACKS`
- L21 `COUNT_MODES: PackedStringArray = [COUNT_MODE_DURATION, COUNT_MODE_STACKS]`
- L23 `TICK_NONE: String = "none"` — What a status does at the end of a round. `none` only counts down.
- L24 `TICK_HEAL: String = "heal"`
- L25 `TICK_DAMAGE: String = "damage"`
- L27 `TICK_SCALE_FLAT: String = "flat"` — How a tick's amount scales: once per round, or once per stack held.
- L28 `TICK_SCALE_PER_STACK: String = "per_stack"`
- L30 `TICK_KINDS: PackedStringArray = [TICK_NONE, TICK_HEAL, TICK_DAMAGE]` — Every value `tick_kind` and `tick_scale` may take, so a test can hold the table to it.
- L31 `TICK_SCALES: PackedStringArray = [TICK_SCALE_FLAT, TICK_SCALE_PER_STACK]`
- L33 `SCHEMA_KEYS: PackedStringArray = [` — The keys this schema owns; a definition may also declare any `ModifierKeys.keys()` entry.

State:
- L39 `_defs: Dictionary = {}`
- L40 `_loaded: bool = false`

Public API:
- L45-47 `static all_defs() -> Dictionary` — Every status definition, keyed by status id.
- L51-57 `static get_def(status_id: String) -> Dictionary` — The definition for one status id, or `{}` when the file does not name it.
- L61-63 `static has_status(status_id: String) -> bool` — True when `statuses.json` names `status_id`.
- L67-78 `static get_def_int(status_id: String, key: String, fallback: int) -> int` — One integer field of a status definition, or `fallback` when it is absent or not a number.
- L82-90 `static get_def_bool(status_id: String, key: String, fallback: bool) -> bool` — One boolean field of a status definition, or `fallback` when it is absent or not a bool.
- L94-98 `static get_def_string(status_id: String, key: String, fallback: String) -> String` — One string field of a status definition, or `fallback` when it is absent.
- L103-105 `static set_defs(defs: Dictionary) -> void` — Replaces the cache with `defs`, so a suite can drive a fixture without a file on disk and `DataLoader` can seed the registry from what it stored on the database…
- L111-121 `static load_from(path: String) -> bool` — Reads `path` and caches its definitions, so the shipped file and a fixture share one reader. Returns false - leaving the cache untouched - when the file cannot…
- L126-128 `static reset() -> void` — Drops the cache, so the next read re-reads `statuses.json`. The dictionary is replaced, not cleared: `all_defs()` hands it out, and a caller holding it keeps it…
- L133-148 `static validate(defs: Dictionary) -> PackedStringArray` — Every problem a `statuses.json` bundle has, so a malformed entry is a data error rather than a silent no-op at round end.

Private:
- L153-154 `_normalize_id`
- L157-163 `_unknown_key_problems`
- L166-194 `_definition_problems`
- L198-208 `_positive_whole`
- L211-216 `_allowed_keys`
- L219-222 `_ensure_loaded`
- L226-241 `_read_file`

Uses: ModifierKeys
Used by: Core/DataLoader.gd, Core/Hooks/StatusModifierAdapter.gd, Core/Unit.gd, GDTest/DataLoaderTest.gd, GDTest/GameDataValidatorTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/StatusCatalogTest.gd, GDTest/StatusRegistryTest.gd, GDTest/UnitHudReadabilityTest.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Skills/KeywordGlossary.gd, Tools/GameDataValidator.gd, Tools/ItemRules.gd
Loads: res://Data/json/statuses.json

