<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DeterminismTest.gd` — `class_name DeterminismTest` extends `GdUnitTestSuite`

`405` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the property the whole telemetry story rests on: a battle is reproducible from its run seed. If it is not, "replay this seed to see the bug" is a lie, and…

Sections: Constants · Helpers · The same seed, the same battle · Invariants under a sweep · What the fingerprint has to describe · The generator itself · The audit

Constants:
- L22 `SEED: int = 20260101` — The seed every determinism check starts from.
- L24 `SWEEP_SEEDS: int = 24` — How many seeds the invariant sweep covers.
- L27 `SHIPPED_SEEDS: int = 12` — How many seeds the shipped-battle sweep covers: fewer, because these are real battles with real skills rather than a two-card fixture.
- L33 `GLOBAL_RNG_ALLOWED: Dictionary = {}` — Shipped scripts that may draw from the global RNG, and why. A *seeded* member call (`generator.randi_range(...)`) is not one of these: the audit looks for bare…
- L35 `GLOBAL_RNG_PATTERN: String` — A *bare* global-RNG call (not `rng.randi_range(...)`) or a built-in shuffle.
- L37 `NON_SHIPPED_DIRS: PackedStringArray = [` — Directories whose scripts never ship, so their randomness cannot affect a replay.

Public API:
- L188-201 `test_the_same_seed_replays_the_same_battle() -> void` — The core promise: the same seed and the same decisions produce the same battle. Both runs are fingerprinted at every decision, so a divergence is caught at the…
- L206-213 `test_a_different_seed_deals_a_different_battle() -> void` — Guards against the failure mode where the test above passes because nothing in the battle is random at all.
- L219-229 `test_a_recorded_plan_replays_against_a_fresh_board() -> void` — The seed alone is not enough: if any path reached for the global RNG, the decisions recorded from one run would not fit a fresh board. Replaying them is what pr…
- L237-249 `test_the_named_streams_flag_replays_the_shipped_battle() -> void` — The split-generator rollout must not cost the property above: with `named_rng_streams` forced on, the shipped battle still replays from its seed. The draws now…
- L256-259 `test_the_board_holds_its_invariants_across_many_seeds() -> void` — A sweep rather than a single battle, because an invariant that only breaks on one deck order is exactly the bug a single scripted run would miss.
- L267-270 `test_the_shipped_battle_holds_its_invariants_across_seeds() -> void` — The same invariants against the battle the game actually ships, not just the fixture: real skills draw cards, buff values and pick targets in ways a two-card de…
- L275-282 `test_a_swept_battle_is_a_real_battle() -> void` — The sweep is only meaningful if the runs are real: a battle that ended on turn one would satisfy every invariant above by never reaching the interesting states.
- L291-299 `test_a_status_shows_up_in_the_fingerprint() -> void` — The fingerprint is only worth comparing if it covers what a later decision depends on. A status that ticks at the end of the round changes the board as much as…
- L302-308 `test_a_pending_skill_bonus_shows_up_in_the_fingerprint() -> void`
- L313-323 `test_the_status_order_does_not_change_the_fingerprint() -> void` — The order two statuses arrived in is not part of the board, so the digest sorts them: two units holding the same badges must fingerprint the same either way.
- L329-333 `test_a_status_at_zero_stacks_is_a_broken_invariant() -> void` — A badge with nothing left on it is a leak, not a state: it would render, and tick, forever. `tick_round_end_statuses` erases a spent duration status, so 0 is un…
- L336-340 `test_a_negative_skill_bonus_is_a_broken_invariant() -> void`
- L345-349 `test_a_unit_without_statuses_reads_as_healthy() -> void` — The two checks above are only meaningful if the healthy case is quiet, and if a statusless unit says so rather than being assumed healthy.
- L354-368 `test_a_roll_is_reproducible_from_its_generator() -> void`
- L376-386 `test_no_shipped_script_reaches_for_the_global_rng() -> void` — The check that keeps this file honest over time: a new global-RNG call in shipped code would break replays without failing any other test, so it fails this one…
- L392-402 `test_every_rng_allowlist_entry_is_still_needed() -> void` — The allowlist is a decision, so it is checked rather than trusted: every entry must name a script that exists and really does use the global RNG. A stale entry…

Private:
- L45-57 `_damage_skill`
- L60-69 `_ally_data`
- L72-86 `_enemy_data`
- L89-93 `_waves`
- L96-105 `_config`
- L108-112 `_fixture_state`
- L115-119 `_simulator`
- L122-124 `_run`
- L130-147 `_sweep_seeds`
- L150-153 `_shipped_scripts`
- L156-167 `_collect_scripts`
- L170-180 `_rng_calls`

Uses: BattleSimulator, DiceRoller, EffectBlock, FeatureFlags, GameState, RunRng, SkillData, SkillEffect, Unit, UnitData
Used by: —
Loads: res://GDTest, res://Tools, res://addons, res://reports, res://Trash, res://bin, res://.godot, res://

