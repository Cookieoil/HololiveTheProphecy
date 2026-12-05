<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`490` lines · [back to the map](../../CODEBASE_MAP.md)

> The data gate's inventory chapter: the rules `res://Data/json/items.json` and the bag `config.json` declares have to follow. It returns its diagnostics instead…

Sections: Constants · Public Methods · Private Methods

Constants:
- L17 `ITEM_TEXT_KEYS: PackedStringArray = [` — Keys an item entry carries besides its modifier vocabulary.
- L23 `WHOLE_NUMBER_EPSILON: float = 0.0001` — Tolerance for a whole-number check. A JSON number arrives as a float, so 2.0000001 is a typo worth reporting while 2.0 is not.
- L25 `SHAPE_CHARS: PackedStringArray = [ItemShape.FILLED, ItemShape.EMPTY]` — The only characters an authored shape row may hold.

Public API:
- L33-41 `static check(definitions: Dictionary, config: Dictionary) -> Dictionary` — Checks every definition, the recipes between them and the bag a run starts with.

Private:
- L45-67 `_check_entry`
- L70-77 `_require_text`
- L80-91 `_check_tier`
- L94-102 `_check_cost`
- L105-116 `_check_scope`
- L121-133 `_check_stone_slots`
- L138-165 `_check_proc`
- L170-197 `_check_stone_effect`
- L200-209 `_warn_unknown_keys`
- L212-217 `_check_percent`
- L220-225 `_check_whole`
- L228-253 `_check_shape`
- L256-273 `_check_shape_row`
- L278-297 `_check_modifiers`
- L300-321 `_check_amount`
- L326-341 `_check_recipes`
- L344-353 `_check_recipe_tier`
- L358-364 `_check_cycles`
- L367-384 `_reaches`
- L387-397 `_recipe_ids`
- L404-423 `_check_bag`
- L427-451 `_check_grant_list`
- L454-464 `_check_dimension`
- L467-478 `_starting_cells`
- L481-483 `_capacity`
- L486-488 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemProcResolver, ItemShape, ModifierKeys
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

