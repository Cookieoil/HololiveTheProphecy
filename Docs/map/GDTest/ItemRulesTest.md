<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemRulesTest.gd` — `class_name ItemRulesTest` extends `GdUnitTestSuite`

`115` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks every rule the game-data gate enforces on `items.json` and on the bag `config.json` declares (Tools/ItemRules.gd): the shape an author draws, the recipe t…

Public API:
- L39-47 `test_the_shipped_catalogue_passes() -> void`
- L50-51 `test_an_unknown_tier_is_an_error() -> void`
- L54-58 `test_an_unknown_component_is_an_error() -> void`
- L61-66 `test_a_recipe_that_reaches_itself_is_an_error() -> void`
- L69-72 `test_a_component_must_not_declare_a_recipe() -> void`
- L75-78 `test_a_finished_item_needs_a_recipe() -> void`
- L81-82 `test_a_shape_row_may_only_hold_a_cell_or_a_gap() -> void`
- L85-86 `test_a_shape_that_covers_nothing_is_an_error() -> void`
- L89-92 `test_an_unknown_key_is_a_warning_not_a_silent_no_op() -> void`
- L95-98 `test_a_multiplier_of_zero_is_an_error() -> void`
- L101-104 `test_an_item_that_changes_nothing_is_an_error() -> void`
- L107-109 `test_a_grant_naming_no_item_is_an_error() -> void`
- L112-114 `test_a_bag_size_outside_the_drawable_range_is_an_error() -> void`

Private:
- L7-17 `_entry`
- L20-21 `_errors`
- L24-25 `_warnings`
- L28-36 `_messages`

Uses: DataLoader, ItemRules
Used by: —
Loads: —

