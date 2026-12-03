<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunRngTest.gd` — `class_name RunRngTest` extends `GdUnitTestSuite`

`225` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the named-stream split (Core/RunRng.gd): a purpose's stream advances only when that purpose draws, so an extra shuffle or a spawned tester card no longer…

Sections: Helpers · The derivation · The flag · What the split buys · The whole board · The audit

Constants:
- L12 `SEED: int = 20260101`
- L15 `SINGLE_GENERATOR_ALLOWED: PackedStringArray = ["Core/GameState.gd", "Core/RunRng.gd"]` — Files allowed to name the single generator: the one that owns it and the one that derives streams from a seed.
- L17 `SINGLE_GENERATOR_PATTERN: String = "\\.rng\\b"` — A bare `.rng` (not `.rng_for`): a draw that still shares the one generator.
- L19 `NON_SHIPPED_DIRS: PackedStringArray = [` — Directories whose scripts never ship, so a draw there cannot affect a player's run.

Public API:
- L72-80 `test_the_same_seed_and_stream_give_the_same_seed() -> void`
- L83-92 `test_every_stream_gets_its_own_seed() -> void`
- L95-99 `test_a_different_seed_moves_every_stream() -> void`
- L104-108 `test_the_flag_off_keeps_the_single_generator() -> void`
- L111-121 `test_the_flag_on_gives_each_stream_its_own_generator() -> void`
- L124-130 `test_a_new_seed_reseeds_every_stream() -> void`
- L135-142 `test_a_deck_shuffle_does_not_move_the_enemy_intent_stream() -> void`
- L145-151 `test_a_debug_spawn_does_not_move_the_enemy_intent_stream() -> void`
- L156-169 `test_the_single_generator_still_couples_the_draws() -> void` — The same two scenarios on the single generator. Both must diverge, or the cases above would pass on a build where the flag does nothing.
- L174-190 `test_the_same_seed_replays_the_shuffles_and_the_rolls() -> void`
- L199-223 `test_only_gamestate_touches_the_single_generator() -> void` — A draw site that reaches for `state.rng` directly quietly re-couples the streams, and the cases above would not notice: they only cover the sites they call. So…

Private:
- L26-35 `_state`
- L38-39 `_cards`
- L42-46 `_intent_rolls`
- L49-52 `_shipped_sources`
- L55-67 `_collect_scripts`

Uses: Card, DiceRoller, FeatureFlags, GameState, RunRng
Used by: —
Loads: res://GDTest, res://Tools, res://addons, res://reports, res://Trash, res://bin, res://.godot, res://

