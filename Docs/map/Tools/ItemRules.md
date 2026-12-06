<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`649` lines · [back to the map](../../CODEBASE_MAP.md)

> The data gate's inventory chapter: the rules `res://Data/json/items.json` and the bag `config.json` declares have to follow. It returns its diagnostics instead…

Sections: Constants · Public Methods · Private Methods

Constants:
- L17 `ITEM_TEXT_KEYS: PackedStringArray = [` — Keys an item entry carries besides its modifier vocabulary.
- L23 `ITEM_EFFECT_KEYS: PackedStringArray = [` — The keys an authored `item_effect` may hold. An unknown one is an error rather than a warning, because it would read as a mechanic while doing nothing.
- L30 `GROWTH_ACTIONS: PackedStringArray = [` — The actions that grow a number instead of paying one out, so they are sized by a `step` and a `cap` rather than by an `amount`.
- L35 `WHOLE_NUMBER_EPSILON: float = 0.0001` — Tolerance for a whole-number check. A JSON number arrives as a float, so 2.0000001 is a typo worth reporting while 2.0 is not.
- L37 `SHAPE_CHARS: PackedStringArray = [ItemShape.FILLED, ItemShape.EMPTY]` — The only characters an authored shape row may hold.

Public API:
- L45-53 `static check(definitions: Dictionary, config: Dictionary) -> Dictionary` — Checks every definition, the recipes between them and the bag a run starts with.

Private:
- L57-79 `_check_entry`
- L84-108 `_check_item_effect`
- L111-118 `_check_effect_keys`
- L124-142 `_check_sockets`
- L147-168 `_check_stone_effect`
- L171-190 `_check_stone_block`
- L196-212 `_check_empower`
- L215-223 `_check_echo_block`
- L228-250 `_check_payload_block`
- L253-261 `_check_side`
- L264-277 `_check_trigger`
- L280-288 `_check_chance`
- L291-301 `_check_positive_count`
- L306-325 `_check_payload`
- L328-333 `_check_whole_key`
- L338-342 `_is_whole`
- L345-352 `_require_text`
- L355-366 `_check_tier`
- L369-377 `_check_cost`
- L380-391 `_check_scope`
- L394-419 `_check_shape`
- L422-439 `_check_shape_row`
- L442-461 `_check_modifiers`
- L464-485 `_check_amount`
- L488-503 `_check_recipes`
- L506-515 `_check_recipe_tier`
- L518-524 `_check_cycles`
- L527-544 `_reaches`
- L547-557 `_recipe_ids`
- L564-583 `_check_bag`
- L586-610 `_check_grant_list`
- L613-623 `_check_dimension`
- L626-637 `_starting_cells`
- L640-642 `_capacity`
- L645-647 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys, StoneEffect, Unit
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

