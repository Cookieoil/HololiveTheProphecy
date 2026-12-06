<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`684` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L168-196 `_check_stone_block`
- L202-218 `_check_empower`
- L223-233 `_check_twist`
- L236-244 `_check_echo_block`
- L249-271 `_check_payload_block`
- L274-282 `_check_side`
- L285-298 `_check_trigger`
- L301-309 `_check_chance`
- L312-322 `_check_positive_count`
- L327-346 `_check_payload`
- L349-354 `_check_whole_key`
- L359-363 `_is_whole`
- L366-373 `_require_text`
- L378-388 `_check_description`
- L391-402 `_check_tier`
- L405-413 `_check_cost`
- L416-427 `_check_scope`
- L430-455 `_check_shape`
- L458-475 `_check_shape_row`
- L478-497 `_check_modifiers`
- L500-521 `_check_amount`
- L524-539 `_check_recipes`
- L542-551 `_check_recipe_tier`
- L554-560 `_check_cycles`
- L563-580 `_reaches`
- L583-593 `_recipe_ids`
- L599-618 `_check_bag`
- L621-645 `_check_grant_list`
- L648-658 `_check_dimension`
- L661-672 `_starting_cells`
- L675-677 `_capacity`
- L680-682 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys, StoneEffect, Unit
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

