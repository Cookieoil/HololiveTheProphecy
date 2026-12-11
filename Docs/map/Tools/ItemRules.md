<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`686` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L83-107 `_check_item_effect`
- L110-117 `_check_effect_keys`
- L122-140 `_check_sockets`
- L144-165 `_check_stone_effect`
- L168-200 `_check_stone_block`
- L206-222 `_check_empower`
- L227-235 `_check_twist`
- L238-246 `_check_echo_block`
- L251-273 `_check_payload_block`
- L276-284 `_check_side`
- L287-300 `_check_trigger`
- L303-311 `_check_chance`
- L314-324 `_check_positive_count`
- L329-348 `_check_payload`
- L351-356 `_check_whole_key`
- L361-365 `_is_whole`
- L368-375 `_require_text`
- L380-390 `_check_description`
- L393-404 `_check_tier`
- L407-415 `_check_cost`
- L418-429 `_check_scope`
- L432-457 `_check_shape`
- L460-477 `_check_shape_row`
- L480-499 `_check_modifiers`
- L502-523 `_check_amount`
- L526-541 `_check_recipes`
- L544-553 `_check_recipe_tier`
- L556-562 `_check_cycles`
- L565-582 `_reaches`
- L585-595 `_recipe_ids`
- L601-620 `_check_bag`
- L623-647 `_check_grant_list`
- L650-660 `_check_dimension`
- L663-674 `_starting_cells`
- L677-679 `_capacity`
- L682-684 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys, StoneEffect, Unit
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

