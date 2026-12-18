<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/GameDataValidator.gd` — `class_name GameDataValidator` extends `RefCounted`

`884` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure schema and semantic rules for the game data in res://Data/json/. Split out of Tools/validate_gameData.gd, which had grown the rules, the file I/O, the CLI…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L18 `REQUIRED_EFFECT_KEYS: PackedStringArray` — Keys a typo would silently change: Core/DataLoader.gd falls back to a default for any missing key, so these four must always be present on an effect.
- L20 `UNIT_SKILL_SLOTS: PackedStringArray = ["skill_1", "skill_2", "ultimate"]`
- L21 `WAVE_KEYS: PackedStringArray = ["wave_index", "enemies"]`
- L22 `WAVE_ENEMY_KEYS: PackedStringArray`
- L25 `TARGETED_ACTIONS: PackedStringArray = [` — Actions that must resolve at least one unit target.
- L30 `VALUE_ACTIONS: PackedStringArray = [` — Actions that resolve a numeric amount (so a fixed_amount of 0 does nothing).
- L35 `CARD_ACTIONS: PackedStringArray` — Actions that consume card_count / card_select_mode / card_mod_type.
- L37 `N_TARGET_MODES: PackedStringArray` — Target modes that select N units and therefore need target_count >= 1.
- L39 `TARGET_CACHING_MODES: PackedStringArray = [` — Target modes that fill SkillContext.targets for later "cached" effects.
- L44 `CARD_CATEGORIES: PackedStringArray` — Card categories the UI has art for (see CardIconCatalog).
- L47 `SANITY_MAX_TARGET_COUNT: int = 10` — Obvious-typo guards.
- L48 `SANITY_MAX_CARD_VALUE: int = 99`
- L49 `SANITY_MAX_DICE_SIDES: int = 100`
- L50 `SANITY_MIN_HP: int = 1`

State:
- L56 `errors: PackedStringArray = PackedStringArray()` — Every problem the most recent `validate()` found.
- L59 `warnings: PackedStringArray = PackedStringArray()` — Every warning the most recent `validate()` found, de-duplicated so a repeated typo does not flood the log.
- L62 `skills: Dictionary = {}` — The bundle the most recent `validate()` read, so a caller can report its shape (the runner's CI summary and its loader consistency check) without re-reading the…
- L63 `allies: Dictionary = {}`
- L64 `enemies: Dictionary = {}`
- L65 `waves: Dictionary = {}`
- L66 `config: Dictionary = {}`
- L69 `items: Dictionary = {}` — Item definitions (items.json) as parsed, so a recipe and a starting grant can be checked against them.
- L74 `_actions: PackedStringArray = PackedStringArray()`
- L75 `_target_modes: PackedStringArray = PackedStringArray()`
- L76 `_value_sources: PackedStringArray = PackedStringArray()`
- L77 `_conditions: PackedStringArray = PackedStringArray()`
- L78 `_card_select_modes: PackedStringArray = PackedStringArray()`
- L79 `_card_mod_types: PackedStringArray = PackedStringArray()`
- L80 `_merged_modes: PackedStringArray = PackedStringArray()`
- L81 `_status_ids: PackedStringArray = PackedStringArray()`
- L82 `_wave_modes: PackedStringArray = PackedStringArray()`
- L84 `_effect_keys: PackedStringArray = PackedStringArray()`
- L85 `_skill_keys: PackedStringArray = PackedStringArray()`
- L86 `_unit_keys: PackedStringArray = PackedStringArray()`
- L88 `_skill_ids: Dictionary = {}`
- L89 `_ally_ids: Dictionary = {}`
- L90 `_enemy_ids: Dictionary = {}`
- L91 `_used_skill_ids: Dictionary = {}`
- L92 `_enemy_skill_ids: Dictionary = {}`
- L93 `_ally_skill_ids: Dictionary = {}`
- L94 `_skill_meta: Dictionary = {}`
- L96 `_id_pattern: RegEx = null`

Public API:
- L105-121 `validate(bundle: Dictionary) -> Dictionary` — Validates one already-parsed bundle and returns what it found. Starts from a clean slate, so a second call cannot accumulate the first call's diagnostics.
- L127-137 `reset() -> void` — Clears every diagnostic and every cross-file registry, so a run starts from a clean slate. The allowlists are re-collected as well, because they are what a rule…
- L142-143 `fail(message: String) -> void` — Records one problem. Public because the runner reports its own failures - a missing file, a workbook that will not parse, a DataLoader error - into the same lis…
- L147-149 `warn(message: String) -> void` — Records one warning, de-duplicated. Public for the same reason as `fail`.
- L153-168 `static type_name(value: Variant) -> String` — Describes a JSON value for a diagnostic: "number", "string", "object", ...
- L172-176 `static as_dict(value: Variant) -> Dictionary` — Reads a Dictionary out of a parsed JSON value, or {} when it is anything else.
- L180-184 `static as_array(value: Variant) -> Array` — Reads an Array out of a parsed JSON value, or [] when it is anything else.
- L227-239 `collect_allowlists() -> void` — Pulls every allowlist straight from the runtime so validation can never drift away away from what DataLoader, EffectBlock and Unit actually accept.

Private:
- L189-193 `_keys_of`
- L196-204 `_dict_int`
- L207-212 `_dict_bool`
- L215-216 `_dict_string`
- L219-222 `_is_snake_case_id`
- L242-247 `_warn_unknown_keys`
- L250-270 `_int_value`
- L273-280 `_int_field`
- L283-293 `_string_field`
- L296-304 `_bool_field`
- L307-319 `_enum_field`
- L322-332 `_array_field`
- L335-338 `_require_effect_keys`
- L342-358 `_validate_skills`
- L361-406 `_validate_skill`
- L409-417 `_validate_camera_preset`
- L420-436 `_validate_categories`
- L439-484 `_validate_effects`
- L487-512 `_validate_effect`
- L515-525 `_check_effect_enums`
- L528-539 `_check_effect_id`
- L542-567 `_check_effect_numbers`
- L570-581 `_check_effect_targeting`
- L584-592 `_check_effect_status`
- L595-604 `_check_effect_value_warnings`
- L607-615 `_record_effect_flow`
- L618-639 `_validate_units`
- L642-659 `_validate_unit_entry`
- L662-682 `_validate_unit_skills`
- L685-688 `_validate_unit_collisions`
- L691-702 `_validate_skill_usage`
- L705-733 `_validate_waves`
- L736-760 `_validate_wave_enemy`
- L763-786 `_validate_config`
- L789-821 `_validate_decklist`
- L824-843 `_validate_dice_progression`
- L846-874 `_validate_config_allies`
- L877-882 `_validate_items`

Uses: CameraChoreography, DataBuilder, DataLoader, GameState, ItemRules, Unit
Used by: GDTest/GameDataValidatorTest.gd, Tools/ItemRules.gd, Tools/validate_gameData.gd
Loads: —

