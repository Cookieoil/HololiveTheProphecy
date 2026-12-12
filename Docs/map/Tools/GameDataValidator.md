<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/GameDataValidator.gd` — `class_name GameDataValidator` extends `RefCounted`

`900` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L75 `_actions: PackedStringArray = PackedStringArray()`
- L76 `_target_modes: PackedStringArray = PackedStringArray()`
- L77 `_value_sources: PackedStringArray = PackedStringArray()`
- L78 `_conditions: PackedStringArray = PackedStringArray()`
- L79 `_card_select_modes: PackedStringArray = PackedStringArray()`
- L80 `_card_mod_types: PackedStringArray = PackedStringArray()`
- L81 `_merged_modes: PackedStringArray = PackedStringArray()`
- L82 `_status_ids: PackedStringArray = PackedStringArray()`
- L83 `_wave_modes: PackedStringArray = PackedStringArray()`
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
- L107-123 `validate(bundle: Dictionary) -> Dictionary` — Validates one already-parsed bundle and returns what it found. Starts from a clean slate, so a second call cannot accumulate the first call's diagnostics.
- L129-139 `reset() -> void` — Clears every diagnostic and every cross-file registry, so a run starts from a clean slate. The allowlists are re-collected as well, because they are what a rule…
- L144-145 `fail(message: String) -> void` — Records one problem. Public because the runner reports its own failures - a missing file, a workbook that will not parse, a DataLoader error - into the same lis…
- L149-151 `warn(message: String) -> void` — Records one warning, de-duplicated. Public for the same reason as `fail`.
- L155-170 `static type_name(value: Variant) -> String` — Describes a JSON value for a diagnostic: "number", "string", "object", ...
- L174-178 `static as_dict(value: Variant) -> Dictionary` — Reads a Dictionary out of a parsed JSON value, or {} when it is anything else.
- L182-186 `static as_array(value: Variant) -> Array` — Reads an Array out of a parsed JSON value, or [] when it is anything else.
- L229-241 `collect_allowlists() -> void` — Pulls every allowlist straight from the runtime so validation can never drift away away from what DataLoader, EffectBlock and Unit actually accept.

Private:
- L191-195 `_keys_of`
- L198-206 `_dict_int`
- L209-214 `_dict_bool`
- L217-218 `_dict_string`
- L221-224 `_is_snake_case_id`
- L244-249 `_warn_unknown_keys`
- L255-275 `_int_value`
- L278-285 `_int_field`
- L288-298 `_string_field`
- L301-309 `_bool_field`
- L314-326 `_enum_field`
- L329-339 `_array_field`
- L342-345 `_require_effect_keys`
- L349-365 `_validate_skills`
- L368-415 `_validate_skill`
- L418-426 `_validate_camera_preset`
- L429-445 `_validate_categories`
- L448-493 `_validate_effects`
- L496-521 `_validate_effect`
- L524-534 `_check_effect_enums`
- L537-548 `_check_effect_id`
- L552-577 `_check_effect_numbers`
- L580-591 `_check_effect_targeting`
- L594-602 `_check_effect_status`
- L605-614 `_check_effect_value_warnings`
- L617-625 `_record_effect_flow`
- L630-651 `_validate_units`
- L654-671 `_validate_unit_entry`
- L676-696 `_validate_unit_skills`
- L699-702 `_validate_unit_collisions`
- L705-716 `_validate_skill_usage`
- L719-747 `_validate_waves`
- L750-774 `_validate_wave_enemy`
- L777-800 `_validate_config`
- L803-835 `_validate_decklist`
- L838-857 `_validate_dice_progression`
- L860-888 `_validate_config_allies`
- L893-898 `_validate_items`

Uses: CameraChoreography, DataBuilder, DataLoader, GameState, ItemRules, Unit
Used by: GDTest/GameDataValidatorTest.gd, Tools/ItemRules.gd, Tools/validate_gameData.gd
Loads: —

