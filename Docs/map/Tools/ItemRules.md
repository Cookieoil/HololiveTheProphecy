<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/ItemRules.gd` — `class_name ItemRules` extends `RefCounted`

`674` lines · [back to the map](../../CODEBASE_MAP.md)

> The data gate's inventory chapter: the rules `res://Data/json/items.json` and the bag `config.json` declares have to follow. It returns its diagnostics instead…

Sections: Constants · Public Methods · Private Methods

Constants:
- L17 `ITEM_TEXT_KEYS: PackedStringArray = [` — Keys an item entry carries besides its modifier vocabulary.
- L23 `ITEM_EFFECT_KEYS: PackedStringArray = [` — The keys an authored `item_effect` may hold. An unknown one is an error rather than a warning, because it would read as a mechanic while doing nothing.
- L30 `GROWTH_ACTIONS: PackedStringArray = [` — The actions that grow a number instead of paying one out, so they are sized by a `step` and a `cap` rather than by an `amount`.
- L35 `WHOLE_NUMBER_EPSILON: float = 0.0001` — Tolerance for a whole-number check. A JSON number arrives as a float, so 2.0000001 is a typo worth reporting while 2.0 is not.
- L37 `SHAPE_CHARS: PackedStringArray = [ItemShape.FILLED, ItemShape.EMPTY]` — The only characters an authored shape row may hold.
- L40 `LEGACY_EMPOWER_PERCENT: String = "percent"` — The key a support empower block was sized by before it became a flat `amount`; named so an old block fails with the replacement spelled out instead of only "mis…

Public API:
- L48-56 `static check(definitions: Dictionary, config: Dictionary) -> Dictionary` — Checks every definition, the recipes between them and the bag a run starts with.

Private:
- L60-82 `_check_entry`
- L85-109 `_check_item_effect`
- L112-119 `_check_effect_keys`
- L122-140 `_check_sockets`
- L143-164 `_check_stone_effect`
- L167-199 `_check_stone_block`
- L202-223 `_check_empower`
- L226-234 `_check_twist`
- L237-245 `_check_echo_block`
- L248-270 `_check_payload_block`
- L273-281 `_check_side`
- L284-297 `_check_trigger`
- L300-308 `_check_chance`
- L311-321 `_check_positive_count`
- L324-343 `_check_payload`
- L346-351 `_check_whole_key`
- L354-358 `_is_whole`
- L361-368 `_require_text`
- L371-381 `_check_description`
- L384-395 `_check_tier`
- L398-406 `_check_cost`
- L409-420 `_check_scope`
- L423-448 `_check_shape`
- L451-468 `_check_shape_row`
- L471-490 `_check_modifiers`
- L493-514 `_check_amount`
- L517-532 `_check_recipes`
- L535-544 `_check_recipe_tier`
- L547-553 `_check_cycles`
- L556-573 `_reaches`
- L576-586 `_recipe_ids`
- L589-608 `_check_bag`
- L611-635 `_check_grant_list`
- L638-648 `_check_dimension`
- L651-662 `_starting_cells`
- L665-667 `_capacity`
- L670-672 `_dimension`

Uses: GameDataValidator, GridInventory, ItemDefinition, ItemShape, ModifierKeys, StatusRegistry, StoneEffect
Used by: GDTest/ItemRulesTest.gd, Tools/GameDataValidator.gd
Loads: —

