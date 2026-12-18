<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`666` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L82-106 `_check_item_effect`
- L109-116 `_check_effect_keys`
- L119-137 `_check_sockets`
- L140-161 `_check_stone_effect`
- L164-196 `_check_stone_block`
- L199-215 `_check_empower`
- L218-226 `_check_twist`
- L229-237 `_check_echo_block`
- L240-262 `_check_payload_block`
- L265-273 `_check_side`
- L276-289 `_check_trigger`
- L292-300 `_check_chance`
- L303-313 `_check_positive_count`
- L316-335 `_check_payload`
- L338-343 `_check_whole_key`
- L346-350 `_is_whole`
- L353-360 `_require_text`
- L363-373 `_check_description`
- L376-387 `_check_tier`
- L390-398 `_check_cost`
- L401-412 `_check_scope`
- L415-440 `_check_shape`
- L443-460 `_check_shape_row`
- L463-482 `_check_modifiers`
- L485-506 `_check_amount`
- L509-524 `_check_recipes`
- L527-536 `_check_recipe_tier`
- L539-545 `_check_cycles`
- L548-565 `_reaches`
- L568-578 `_recipe_ids`
- L581-600 `_check_bag`
- L603-627 `_check_grant_list`
- L630-640 `_check_dimension`
- L643-654 `_starting_cells`
- L657-659 `_capacity`
- L662-664 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys, StoneEffect, Unit
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

