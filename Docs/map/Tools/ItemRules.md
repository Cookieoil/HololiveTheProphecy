<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`595` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L93-114 `_check_stone_effect`
- L117-143 `_check_stone_block`
- L146-153 `_check_trigger`
- L156-164 `_check_chance`
- L167-176 `_check_growth_block`
- L179-186 `_check_convert_block`
- L189-196 `_check_attach_block`
- L199-211 `_check_echo_block`
- L216-235 `_check_payload`
- L238-252 `_check_extra`
- L255-264 `_check_optional_positive`
- L267-272 `_check_whole_key`
- L277-281 `_is_whole`
- L284-291 `_require_text`
- L294-305 `_check_tier`
- L308-316 `_check_cost`
- L319-330 `_check_scope`
- L333-358 `_check_shape`
- L361-378 `_check_shape_row`
- L383-402 `_check_modifiers`
- L405-426 `_check_amount`
- L431-446 `_check_recipes`
- L449-458 `_check_recipe_tier`
- L463-469 `_check_cycles`
- L472-489 `_reaches`
- L492-502 `_recipe_ids`
- L509-528 `_check_bag`
- L532-556 `_check_grant_list`
- L559-569 `_check_dimension`
- L572-583 `_starting_cells`
- L586-588 `_capacity`
- L591-593 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys, StoneEffect, Unit
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

