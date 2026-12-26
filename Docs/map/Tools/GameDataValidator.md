<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/GameDataValidator.gd` — `class_name GameDataValidator` extends `RefCounted`

`896` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L71 `statuses: Dictionary = {}` — Status definitions (statuses.json) as parsed, so each entry's shape can be checked.
- L76 `_actions: PackedStringArray = PackedStringArray()`
- L77 `_target_modes: PackedStringArray = PackedStringArray()`
- L78 `_value_sources: PackedStringArray = PackedStringArray()`
- L79 `_conditions: PackedStringArray = PackedStringArray()`
- L80 `_card_select_modes: PackedStringArray = PackedStringArray()`
- L81 `_card_mod_types: PackedStringArray = PackedStringArray()`
- L82 `_merged_modes: PackedStringArray = PackedStringArray()`
- L83 `_status_ids: PackedStringArray = PackedStringArray()`
- L84 `_wave_modes: PackedStringArray = PackedStringArray()`
- L86 `_effect_keys: PackedStringArray = PackedStringArray()`
- L87 `_skill_keys: PackedStringArray = PackedStringArray()`
- L88 `_unit_keys: PackedStringArray = PackedStringArray()`
- L90 `_skill_ids: Dictionary = {}`
- L91 `_ally_ids: Dictionary = {}`
- L92 `_enemy_ids: Dictionary = {}`
- L93 `_used_skill_ids: Dictionary = {}`
- L94 `_enemy_skill_ids: Dictionary = {}`
- L95 `_ally_skill_ids: Dictionary = {}`
- L96 `_skill_meta: Dictionary = {}`
- L98 `_id_pattern: RegEx = null`

Public API:
- L107-125 `validate(bundle: Dictionary) -> Dictionary` — Validates one already-parsed bundle and returns what it found. Starts from a clean slate, so a second call cannot accumulate the first call's diagnostics.
- L131-141 `reset() -> void` — Clears every diagnostic and every cross-file registry, so a run starts from a clean slate. The allowlists are re-collected as well, because they are what a rule…
- L146-147 `fail(message: String) -> void` — Records one problem. Public because the runner reports its own failures - a missing file, a workbook that will not parse, a DataLoader error - into the same lis…
- L151-153 `warn(message: String) -> void` — Records one warning, de-duplicated. Public for the same reason as `fail`.
- L157-172 `static type_name(value: Variant) -> String` — Describes a JSON value for a diagnostic: "number", "string", "object", ...
- L176-180 `static as_dict(value: Variant) -> Dictionary` — Reads a Dictionary out of a parsed JSON value, or {} when it is anything else.
- L184-188 `static as_array(value: Variant) -> Array` — Reads an Array out of a parsed JSON value, or [] when it is anything else.
- L231-243 `collect_allowlists() -> void` — Pulls every allowlist straight from the runtime so validation can never drift away away from what DataLoader, EffectBlock and Unit actually accept.

Private:
- L193-197 `_keys_of`
- L200-208 `_dict_int`
- L211-216 `_dict_bool`
- L219-220 `_dict_string`
- L223-226 `_is_snake_case_id`
- L246-251 `_warn_unknown_keys`
- L254-274 `_int_value`
- L277-284 `_int_field`
- L287-297 `_string_field`
- L300-308 `_bool_field`
- L311-323 `_enum_field`
- L326-336 `_array_field`
- L339-342 `_require_effect_keys`
- L346-362 `_validate_skills`
- L365-410 `_validate_skill`
- L413-421 `_validate_camera_preset`
- L424-440 `_validate_categories`
- L443-488 `_validate_effects`
- L491-516 `_validate_effect`
- L519-529 `_check_effect_enums`
- L532-543 `_check_effect_id`
- L546-571 `_check_effect_numbers`
- L574-585 `_check_effect_targeting`
- L588-596 `_check_effect_status`
- L599-608 `_check_effect_value_warnings`
- L611-619 `_record_effect_flow`
- L622-643 `_validate_units`
- L646-665 `_validate_unit_entry`
- L668-688 `_validate_unit_skills`
- L691-694 `_validate_unit_collisions`
- L697-708 `_validate_skill_usage`
- L711-739 `_validate_waves`
- L742-766 `_validate_wave_enemy`
- L769-792 `_validate_config`
- L795-827 `_validate_decklist`
- L830-849 `_validate_dice_progression`
- L852-880 `_validate_config_allies`
- L883-888 `_validate_items`
- L892-894 `_validate_statuses`

Uses: CameraChoreography, DataBuilder, DataLoader, GameState, ItemRules, StatusRegistry
Used by: GDTest/GameDataValidatorTest.gd, Tools/ItemRules.gd, Tools/validate_gameData.gd
Loads: —

