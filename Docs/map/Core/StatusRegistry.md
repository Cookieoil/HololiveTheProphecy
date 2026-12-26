<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/StatusRegistry.gd` — `class_name StatusRegistry` extends `RefCounted`

`177` lines · [back to the map](../../CODEBASE_MAP.md)

> The mechanical definition of every status, read from res://Data/json/statuses.json. `statuses.json` is the single source of truth for what a status *does*: `is_…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `STATUSES_PATH: String = "res://Data/json/statuses.json"`
- L16 `COUNT_MODE_DURATION: String = "duration"` — The count modes a status definition may declare.
- L17 `COUNT_MODE_STACKS: String = "stacks"`
- L18 `DEFAULT_COUNT_MODE: String = COUNT_MODE_STACKS`
- L19 `COUNT_MODES: PackedStringArray = [COUNT_MODE_DURATION, COUNT_MODE_STACKS]`
- L21 `TICK_NONE: String = "none"` — What a status does at the end of a round. `none` only counts down.
- L22 `TICK_HEAL: String = "heal"`
- L23 `TICK_DAMAGE: String = "damage"`
- L25 `TICK_SCALE_FLAT: String = "flat"` — How a tick's amount scales: once per round, or once per stack held.
- L26 `TICK_SCALE_PER_STACK: String = "per_stack"`
- L28 `TICK_KINDS: PackedStringArray = [TICK_NONE, TICK_HEAL, TICK_DAMAGE]` — Every value `tick_kind` and `tick_scale` may take, so a test can hold the table to it.
- L29 `TICK_SCALES: PackedStringArray = [TICK_SCALE_FLAT, TICK_SCALE_PER_STACK]`

State:
- L33 `_defs: Dictionary = {}`
- L34 `_loaded: bool = false`

Public API:
- L39-41 `static all_defs() -> Dictionary` — Every status definition, keyed by status id.
- L45-51 `static get_def(status_id: String) -> Dictionary` — The definition for one status id, or `{}` when the file does not name it.
- L55-57 `static has_status(status_id: String) -> bool` — True when `statuses.json` names `status_id`.
- L61-72 `static get_def_int(status_id: String, key: String, fallback: int) -> int` — One integer field of a status definition, or `fallback` when it is absent or not a number.
- L76-84 `static get_def_bool(status_id: String, key: String, fallback: bool) -> bool` — One boolean field of a status definition, or `fallback` when it is absent or not a bool.
- L88-92 `static get_def_string(status_id: String, key: String, fallback: String) -> String` — One string field of a status definition, or `fallback` when it is absent.
- L96-98 `static set_defs(defs: Dictionary) -> void` — Replaces the cache with `defs`, so a suite can drive a fixture without a file on disk.
- L102-104 `static reset() -> void` — Drops the cache, so the next read re-reads `statuses.json`.
- L109-142 `static validate(defs: Dictionary) -> PackedStringArray` — Every problem a `statuses.json` bundle has, so a malformed entry is a data error rather than a silent no-op at round end.

Private:
- L146-153 `_as_int`
- L156-160 `_ensure_loaded`
- L163-175 `_read_statuses`

Uses: —
Used by: Core/Hooks/StatusModifierAdapter.gd, Core/Unit.gd, GDTest/KeywordGlossaryTest.gd, GDTest/StatusCatalogTest.gd, GDTest/StatusRegistryTest.gd, GDTest/UnitHudReadabilityTest.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Skills/KeywordGlossary.gd, Tools/GameDataValidator.gd, Tools/ItemRules.gd
Loads: res://Data/json/statuses.json

