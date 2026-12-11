<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`377` lines · [back to the map](../../CODEBASE_MAP.md)

> The data gate's inventory chapter: the rules `res://Data/json/items.json` and the bag `config.json` declares have to follow. It returns its diagnostics instead…

Sections: Constants · Public Methods · Private Methods

Constants:
- L17 `ITEM_TEXT_KEYS: PackedStringArray = [` — Keys an item entry carries besides its modifier vocabulary.
- L22 `WHOLE_NUMBER_EPSILON: float = 0.0001` — Tolerance for a whole-number check. A JSON number arrives as a float, so 2.0000001 is a typo worth reporting while 2.0 is not.
- L24 `SHAPE_CHARS: PackedStringArray = [ItemShape.FILLED, ItemShape.EMPTY]` — The only characters an authored shape row may hold.

Public API:
- L32-40 `static check(definitions: Dictionary, config: Dictionary) -> Dictionary` — Checks every definition, the recipes between them and the bag a run starts with.

Private:
- L44-63 `_check_entry`
- L66-73 `_require_text`
- L76-87 `_check_tier`
- L90-98 `_check_cost`
- L101-112 `_check_scope`
- L115-140 `_check_shape`
- L143-160 `_check_shape_row`
- L165-184 `_check_modifiers`
- L187-208 `_check_amount`
- L213-228 `_check_recipes`
- L231-240 `_check_recipe_tier`
- L245-251 `_check_cycles`
- L254-271 `_reaches`
- L274-284 `_recipe_ids`
- L291-310 `_check_bag`
- L314-338 `_check_grant_list`
- L341-351 `_check_dimension`
- L354-365 `_starting_cells`
- L368-370 `_capacity`
- L373-375 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

