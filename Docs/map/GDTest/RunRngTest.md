<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunRngTest.gd` — `class_name RunRngTest` extends `GdUnitTestSuite`

`160` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the named-stream split (Core/RunRng.gd): a purpose's stream advances only when that purpose draws, so an extra shuffle or a spawned tester card no longer…

Sections: Helpers · The derivation · The flag · What the split buys · The whole board

Constants:
- L11 `SEED: int = 20260101`

Public API:
- L40-48 `test_the_same_seed_and_stream_give_the_same_seed() -> void`
- L51-60 `test_every_stream_gets_its_own_seed() -> void`
- L63-67 `test_a_different_seed_moves_every_stream() -> void`
- L72-76 `test_the_flag_off_keeps_the_single_generator() -> void`
- L79-89 `test_the_flag_on_gives_each_stream_its_own_generator() -> void`
- L92-98 `test_a_new_seed_reseeds_every_stream() -> void`
- L103-110 `test_a_deck_shuffle_does_not_move_the_enemy_intent_stream() -> void`
- L113-119 `test_a_debug_spawn_does_not_move_the_enemy_intent_stream() -> void`
- L124-137 `test_the_single_generator_still_couples_the_draws() -> void` — The same two scenarios on the single generator. Both must diverge, or the cases above would pass on a build where the flag does nothing.
- L142-158 `test_the_same_seed_replays_the_shuffles_and_the_rolls() -> void`

Private:
- L15-24 `_state`
- L27-28 `_cards`
- L31-35 `_intent_rolls`

Uses: Card, DiceRoller, FeatureFlags, GameState, RunRng
Used by: —
Loads: —

