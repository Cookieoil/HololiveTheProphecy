<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TelemetryTest.gd` — `class_name TelemetryTest` extends `GdUnitTestSuite`

`695` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the gameplay recorder end to end: a real battle through GameManager must produce run / wave / turn / decision / run-ended events, every decision must carr…

Sections: Helpers · Run events · Tester tools taint the run · Turn strategy and enemy attribution · Abandoned runs · Stage 2 upload plumbing · Seeds, run numbers, direction, defeat cause
- L15 `class MemorySink extends TelemetrySink` (members are not indexed)
- L33 `class ScriptedUI extends GameUI` (members are not indexed)

Constants:
- L8 `TEMP_ROOT: String = "user://telemetry_test"`
- L10 `SEED: int = 12345` — Fixed run seed for the scripted battles, so every assertion is reproducible.

State:
- L11 `_temp_dir: String = ""`

Public API:
- L119-120 `before() -> void`
- L123-128 `after() -> void`
- L245-282 `test_a_full_battle_records_run_wave_turn_and_decision_events() -> void`
- L287-306 `test_the_run_records_the_flags_that_were_on() -> void` — A staged flag has to reach the report, or the experiment cannot be read at all: the run records the flags that were ON, and nothing else.
- L309-375 `test_a_play_decision_carries_its_alternatives_and_outcome() -> void`
- L378-397 `test_a_merge_decision_names_the_result_card() -> void`
- L402-416 `test_a_debug_command_taints_the_run() -> void`
- L423-465 `test_turn_ended_records_strategy_and_enemy_damage() -> void` — Every turn records what the player did (skills / Ultimates / merges / converts) and the damage the enemy dealt back, attributed to the enemy *and* its skill.
- L470-496 `test_an_abandoned_run_is_flagged_and_closed_once() -> void`
- L501-517 `test_leaving_the_tree_mid_battle_abandons_the_run() -> void` — Leaving the tree while the battle is still running (a restart or a quit) closes the run instead of losing it.
- L526-548 `test_http_batch_sink_promotes_only_after_close() -> void` — A finished run is promoted from the local spool into the upload outbox only when it is closed, so the uploader can never list a half-written battle, never uploa…
- L555-562 `test_uploader_is_inert_without_an_endpoint() -> void` — With no endpoint configured the uploader must be completely inert: a local-only build never opens a socket. The overrides are made authoritative so "no endpoint…
- L570-589 `test_the_run_seed_reproduces_shuffle_and_rolls() -> void` — A run must be reproducible from its seed: the same seed has to give the same deck order and the same rolls, which is what makes a telemetry outlier replayable.
- L593-605 `test_the_seed_is_recorded_on_the_run() -> void` — The seed is recorded on the run, so a designer can reload any flagged battle.
- L609-624 `test_the_run_number_increments_per_battle() -> void` — How many battles this player has started, so reports can slice new from veteran.
- L629-649 `test_turn_totals_split_damage_by_direction() -> void` — Turn totals must split by direction, so a report never has to guess which side a "hp_lost" belongs to.
- L654-677 `test_a_defeat_records_what_killed_the_run() -> void` — A defeat must name the enemy and skill that killed the last ally: the single most useful stat for finding an overtuned encounter.
- L681-692 `test_a_victory_has_no_killed_by() -> void` — A victory has nothing that killed the run, so killed_by stays empty.

Private:
- L131-138 `_remove_tree`
- L141-153 `_nuke_skill`
- L156-166 `_ally_data`
- L169-181 `_enemy_data`
- L184-189 `_events_of`
- L192-196 `_first_decision`
- L199-204 `_turn_ended`
- L207-219 `_prepare`
- L222-226 `_waves`
- L229-240 `_config`

Uses: Card, DiceRoller, EffectBlock, EnemyIntent, GameManager, GameState, GameUI, HttpBatchSink, JsonlFileSink, SkillData, SkillEffect, TelemetryConsent, TelemetryConsentPopup, TelemetryManager, TelemetrySchema, TelemetrySink, TelemetryUploader, Unit, UnitData
Used by: —
Loads: —

