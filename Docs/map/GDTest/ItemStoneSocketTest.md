<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemStoneSocketTest.gd` — `class_name ItemStoneSocketTest` extends `GdUnitTestSuite`

`259` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the stone socket system: what one stone does in an item's first slot and what it does in the second, the rule that a status stone there *replaces* the ite…

Sections: Constants · Fixtures · The resolver · Sharpening and coverage · Socketing moves the stone

Constants:
- L13 `SEED: int = 8888`

Public API:
- L129-135 `test_an_unsocketed_item_rolls_its_own_proc() -> void` — An item nobody has touched rolls the proc it authored, and says so in one sentence.
- L140-149 `test_a_status_stone_in_the_first_slot_replaces_the_damage() -> void` — A status stone in the first slot is the primary one: it replaces the item's damage outright, which is the trade the player is making - less raw damage, a status…
- L154-165 `test_a_second_status_stone_adds_without_overriding_the_first() -> void` — The second slot only adds: the primary stone's status keeps its amount and the second one appends, which is what lets one finished item carry two stones without…
- L172-184 `test_a_basic_stone_sharpens_the_proc_in_either_slot() -> void` — A basic stone sharpens the proc instead of replacing it: the first slot is worth more than the second, and a luck stone in the first slot widens the chance the…
- L188-193 `test_a_stone_gives_a_proc_to_an_item_that_had_none() -> void` — An item with no proc of its own still procs once a stone is in it, so a socket is never dead.
- L196-202 `test_the_chance_never_goes_past_one_hundred() -> void`
- L208-227 `test_socketing_takes_the_stone_off_the_grid_and_unsocketing_parks_it() -> void` — A placed stone grants its own numbers; socketed it stops granting them and starts changing the item instead, and a stone handed back goes to the stash where it…
- L232-241 `test_a_refused_socket_never_loses_the_stone() -> void` — A socket that does not exist, or a hand holding something that is not a stone, is refused and nothing leaves the bag.
- L246-254 `test_crafting_hands_the_socketed_stones_back_to_the_stash() -> void` — A consumed component hands its stones back instead of eating them: a recipe names components, and a stone the player paid for is not one.

Private:
- L19-80 `_catalogue`
- L84-99 `_run`
- L102-109 `_unit`
- L112-118 `_stones`
- L121-122 `_def`

Uses: GameState, HookPipeline, InventoryLoadout, ItemDefinition, ItemProcResolver, ModifierKeys, ModifierQuery, PlacedItem, Unit, UnitData
Used by: —
Loads: —

