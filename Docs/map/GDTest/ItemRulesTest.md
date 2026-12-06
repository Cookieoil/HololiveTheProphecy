<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemRulesTest.gd` — `class_name ItemRulesTest` extends `GdUnitTestSuite`

`402` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks every rule the game-data gate enforces on `items.json` and on the bag `config.json` declares (Tools/ItemRules.gd): the shape an author draws, the recipe t…

Public API:
- L71-79 `test_the_shipped_catalogue_passes() -> void`
- L82-83 `test_an_unknown_tier_is_an_error() -> void`
- L86-90 `test_an_unknown_component_is_an_error() -> void`
- L93-98 `test_a_recipe_that_reaches_itself_is_an_error() -> void`
- L101-104 `test_a_component_must_not_declare_a_recipe() -> void`
- L107-110 `test_a_finished_item_needs_a_recipe() -> void`
- L113-116 `test_a_finished_item_needs_a_mechanic_of_its_own() -> void`
- L119-123 `test_a_fragment_may_not_declare_a_mechanic() -> void`
- L126-128 `test_a_fragment_may_not_offer_a_socket() -> void`
- L131-134 `test_a_mechanic_key_the_engine_never_reads_is_an_error() -> void`
- L137-138 `test_a_mechanic_must_name_its_beat() -> void`
- L141-144 `test_a_mechanic_must_name_a_beat_the_game_announces() -> void`
- L147-150 `test_a_mechanic_that_pays_out_needs_an_amount() -> void`
- L153-159 `test_a_mechanic_that_grows_needs_its_step_and_its_ceiling() -> void`
- L162-165 `test_a_mechanic_must_grow_a_number_that_exists() -> void`
- L168-171 `test_a_status_mechanic_must_name_a_shipped_status() -> void`
- L174-177 `test_a_mechanic_chance_outside_the_die_is_an_error() -> void`
- L180-183 `test_a_mechanic_must_pay_a_side_the_game_has() -> void`
- L186-187 `test_a_shape_row_may_only_hold_a_cell_or_a_gap() -> void`
- L190-191 `test_a_shape_that_covers_nothing_is_an_error() -> void`
- L194-197 `test_an_unknown_key_is_a_warning_not_a_silent_no_op() -> void`
- L200-203 `test_a_multiplier_of_zero_is_an_error() -> void`
- L206-209 `test_an_item_that_changes_nothing_is_an_error() -> void`
- L212-214 `test_a_grant_naming_no_item_is_an_error() -> void`
- L217-219 `test_a_bag_size_outside_the_drawable_range_is_an_error() -> void`
- L225-238 `test_no_shipped_item_scales_a_stat() -> void` — Every number the inventory ships is additive. A multiplier on an item scales the stat instead of adding to it, and the window has no way to say "x1.10" that rea…
- L244-255 `test_every_shipped_item_has_its_own_name() -> void` — Two items with the same name are two items a player cannot tell apart on a card or a stash chip. The placeholder pass numbers them "item N", and this is what ke…
- L261-272 `test_every_shipped_finished_item_offers_the_full_socket_row() -> void` — The shipped catalogue has to use the full socket row: a finished item that offers fewer slots than `MAX_STONE_SLOTS` cannot be built into a three-stone combinat…
- L277-292 `test_every_shipped_finished_item_has_a_mechanic() -> void` — A completed item is bought for its mechanic, so the shipped catalogue has to give every one of them a mechanic. This is the rule that stops a "finished" item fr…
- L297-318 `test_no_shipped_stone_owns_a_trigger() -> void` — A stone never owns a trigger: every one of them rides the beat its host already reacts to, which is what keeps a socket reading as a change to the item rather t…
- L321-323 `test_a_stone_block_must_name_a_known_operator() -> void`
- L328-333 `test_a_stone_may_not_move_the_mechanic_to_another_beat() -> void` — A stone rewrites the mechanic its item already has, so it may not move it to another beat: the item's own `item_effect` owns the trigger, and a stone that named…
- L336-344 `test_an_empower_block_is_sized_by_the_key_its_role_uses() -> void`
- L347-349 `test_an_empower_block_must_state_its_size() -> void`
- L352-356 `test_a_ride_block_must_name_a_known_payload() -> void`
- L359-363 `test_a_ride_block_must_name_its_amount() -> void`
- L366-370 `test_a_ride_status_must_name_a_shipped_status() -> void`
- L373-375 `test_an_echo_block_must_name_the_chance_it_adds() -> void`
- L378-382 `test_an_echo_block_must_add_at_least_one_percent() -> void`
- L385-389 `test_only_a_stone_may_declare_an_operator_block() -> void`

Private:
- L8-18 `_entry`
- L21-31 `_finished`
- L34-39 `_stone`
- L44-45 `_with_shard`
- L48-49 `_effect`
- L52-53 `_errors`
- L56-57 `_warnings`
- L60-68 `_messages`
- L393-400 `_shipped`

Uses: DataLoader, ItemDefinition, ItemRules, ModifierKeys, StoneEffect
Used by: —
Loads: —

