<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemRulesTest.gd` — `class_name ItemRulesTest` extends `GdUnitTestSuite`

`450` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks every rule the game-data gate enforces on `items.json` and on the bag `config.json` declares (Tools/ItemRules.gd): the shape an author draws, the recipe t…

Public API:
- L69-77 `test_the_shipped_catalogue_passes() -> void`
- L80-81 `test_an_unknown_tier_is_an_error() -> void`
- L84-88 `test_an_unknown_component_is_an_error() -> void`
- L91-96 `test_a_recipe_that_reaches_itself_is_an_error() -> void`
- L99-102 `test_a_component_must_not_declare_a_recipe() -> void`
- L105-108 `test_a_finished_item_needs_a_recipe() -> void`
- L111-114 `test_a_finished_item_needs_a_mechanic_of_its_own() -> void`
- L117-121 `test_a_fragment_may_not_declare_a_mechanic() -> void`
- L124-126 `test_a_fragment_may_not_offer_a_socket() -> void`
- L129-132 `test_a_mechanic_key_the_engine_never_reads_is_an_error() -> void`
- L135-136 `test_a_mechanic_must_name_its_beat() -> void`
- L139-142 `test_a_mechanic_must_name_a_beat_the_game_announces() -> void`
- L145-148 `test_a_mechanic_that_pays_out_needs_an_amount() -> void`
- L151-157 `test_a_mechanic_that_grows_needs_its_step_and_its_ceiling() -> void`
- L160-163 `test_a_mechanic_must_grow_a_number_that_exists() -> void`
- L166-169 `test_a_status_mechanic_must_name_a_shipped_status() -> void`
- L172-175 `test_a_mechanic_chance_outside_the_die_is_an_error() -> void`
- L178-181 `test_a_mechanic_must_pay_a_side_the_game_has() -> void`
- L184-185 `test_a_shape_row_may_only_hold_a_cell_or_a_gap() -> void`
- L188-189 `test_a_shape_that_covers_nothing_is_an_error() -> void`
- L192-195 `test_an_unknown_key_is_a_warning_not_a_silent_no_op() -> void`
- L198-201 `test_a_multiplier_of_zero_is_an_error() -> void`
- L204-207 `test_an_item_that_changes_nothing_is_an_error() -> void`
- L212-216 `test_a_mechanic_needs_the_line_that_describes_it() -> void` — A fragment's line is its stat row, so its prose may be empty - but an item that has a mechanic has to describe it, because that sentence is the only place the m…
- L219-221 `test_a_grant_naming_no_item_is_an_error() -> void`
- L224-226 `test_a_bag_size_outside_the_drawable_range_is_an_error() -> void`
- L232-245 `test_no_shipped_item_scales_a_stat() -> void` — Every number the inventory ships is additive. A multiplier on an item scales the stat instead of adding to it, and the window has no way to say "x1.10" that rea…
- L251-262 `test_every_shipped_item_has_its_own_name() -> void` — Two items with the same name are two items a player cannot tell apart on a card or a stash chip. The placeholder pass numbers them "item N", and this is what ke…
- L268-279 `test_every_shipped_finished_item_offers_the_full_socket_row() -> void` — The shipped catalogue has to use the full socket row: a finished item that offers fewer slots than `MAX_STONE_SLOTS` cannot be built into a three-stone combinat…
- L284-299 `test_every_shipped_finished_item_has_a_mechanic() -> void` — A completed item is bought for its mechanic, so the shipped catalogue has to give every one of them a mechanic. This is the rule that stops a "finished" item fr…
- L304-325 `test_no_shipped_stone_names_a_trigger() -> void` — The beat belongs to the item: no shipped stone names a `trigger`, because a stone that moved the mechanic onto a beat of its own would read as a second item in…
- L328-330 `test_a_stone_block_must_name_a_known_operator() -> void`
- L336-341 `test_a_support_slot_may_not_rewrite_the_mechanic() -> void` — The roles differ in kind: only the primary slot writes the payoff, so a support block that named a `twist` is refused - a socket that replaced the payoff from a…
- L346-350 `test_a_primary_slot_may_not_only_add_to_the_mechanic() -> void` — ...and the primary slot is the one that writes it, so a block that only adds (`ride`) is refused there: a twist that twists nothing is a slot a player paid for…
- L355-369 `test_no_stone_block_names_a_trigger() -> void` — The beat is the item's, so no operator may name one - a twist replaces the payoff, not the moment, and an operator that named a trigger would be a beat the host…
- L373-378 `test_a_twist_scale_must_grow_the_item() -> void` — A twist may lift the item's own numbers along with its payoff, but "bigger" has to mean bigger.
- L381-393 `test_an_empower_block_is_sized_by_the_key_its_role_uses() -> void`
- L396-398 `test_an_empower_block_must_state_its_size() -> void`
- L401-405 `test_a_ride_block_must_name_a_known_payload() -> void`
- L408-412 `test_a_ride_block_must_name_its_amount() -> void`
- L415-419 `test_a_ride_status_must_name_a_shipped_status() -> void`
- L422-424 `test_an_echo_block_must_name_the_chance_it_adds() -> void`
- L427-431 `test_an_echo_block_must_add_at_least_one_percent() -> void`
- L434-438 `test_only_a_stone_may_declare_an_operator_block() -> void`

Private:
- L8-18 `_entry`
- L21-31 `_finished`
- L34-39 `_stone`
- L42-43 `_with_shard`
- L46-47 `_effect`
- L50-51 `_errors`
- L54-55 `_warnings`
- L58-66 `_messages`
- L441-448 `_shipped`

Uses: DataLoader, ItemDefinition, ItemRules, ModifierKeys, StoneEffect
Used by: —
Loads: —

