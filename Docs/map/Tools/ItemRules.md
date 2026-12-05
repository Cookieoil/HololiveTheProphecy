<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`484` lines · [back to the map](../../CODEBASE_MAP.md)

> The data gate's inventory chapter: the rules `res://Data/json/items.json` and the bag `config.json` declares have to follow. It returns its diagnostics instead…

Sections: Constants · Public Methods · Private Methods

Constants:
- L17 `ITEM_TEXT_KEYS: PackedStringArray = [` — Keys an item entry carries besides its modifier vocabulary.
- L23 `WHOLE_NUMBER_EPSILON: float = 0.0001` — Tolerance for a whole-number check. A JSON number arrives as a float, so 2.0000001 is a typo worth reporting while 2.0 is not.
- L25 `SHAPE_CHARS: PackedStringArray = [ItemShape.FILLED, ItemShape.EMPTY]` — The only characters an authored shape row may hold.

Public API:
- L33-41 `static check(definitions: Dictionary, config: Dictionary) -> Dictionary` — Checks every definition, the recipes between them and the bag a run starts with.

Private:
- L45-66 `_check_entry`
- L72-88 `_check_sockets`
- L93-113 `_check_stone_effect`
- L116-132 `_check_stone_block`
- L135-141 `_check_block_modifiers`
- L144-153 `_check_block_status`
- L156-161 `_check_whole_key`
- L166-170 `_is_whole`
- L173-180 `_require_text`
- L183-194 `_check_tier`
- L197-205 `_check_cost`
- L208-219 `_check_scope`
- L222-247 `_check_shape`
- L250-267 `_check_shape_row`
- L272-291 `_check_modifiers`
- L294-315 `_check_amount`
- L320-335 `_check_recipes`
- L338-347 `_check_recipe_tier`
- L352-358 `_check_cycles`
- L361-378 `_reaches`
- L381-391 `_recipe_ids`
- L398-417 `_check_bag`
- L421-445 `_check_grant_list`
- L448-458 `_check_dimension`
- L461-472 `_starting_cells`
- L475-477 `_capacity`
- L480-482 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys, StoneEffect, Unit
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

