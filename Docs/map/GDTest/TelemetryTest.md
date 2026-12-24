<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TelemetryTest.gd` — `class_name TelemetryTest` extends `GdUnitTestSuite`

`721` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L129-130 `before() -> void`
- L133-137 `after() -> void`
- L251-285 `test_a_full_battle_records_run_wave_turn_and_decision_events() -> void`
- L290-309 `test_the_run_records_the_flags_that_were_on() -> void` — A staged flag has to reach the report, or the experiment cannot be read at all: the run records the flags that were ON, and nothing else.
- L314-352 `test_a_merge_during_playback_records_its_own_decision_and_leaves_the_play_alone() -> void` — A merge made while a play was still playing opens its own decision window: the merge lands as a decision of its own, and the play that was on screen keeps the s…
- L355-415 `test_a_play_decision_carries_its_alternatives_and_outcome() -> void`
- L418-437 `test_a_merge_decision_names_the_result_card() -> void`
- L442-456 `test_a_debug_command_taints_the_run() -> void`
- L463-498 `test_turn_ended_records_strategy_and_enemy_damage() -> void` — Every turn records what the player did (skills / Ultimates / merges / converts) and the damage the enemy dealt back, attributed to the enemy *and* its skill.
- L503-528 `test_an_abandoned_run_is_flagged_and_closed_once() -> void`
- L533-549 `test_leaving_the_tree_mid_battle_abandons_the_run() -> void` — Leaving the tree while the battle is still running (a restart or a quit) closes the run instead of losing it.
- L558-578 `test_http_batch_sink_promotes_only_after_close() -> void` — A finished run is promoted from the local spool into the upload outbox only when it is closed, so the uploader can never list a half-written battle, never uploa…
- L585-592 `test_uploader_is_inert_without_an_endpoint() -> void` — With no endpoint configured the uploader must be completely inert: a local-only build never opens a socket. The overrides are made authoritative so "no endpoint…
- L600-619 `test_the_run_seed_reproduces_shuffle_and_rolls() -> void` — A run must be reproducible from its seed: the same seed has to give the same deck order and the same rolls, which is what makes a telemetry outlier replayable.
- L623-635 `test_the_seed_is_recorded_on_the_run() -> void` — The seed is recorded on the run, so a designer can reload any flagged battle.
- L639-652 `test_the_run_number_increments_per_battle() -> void` — How many battles this player has started, so reports can slice new from veteran.
- L657-675 `test_turn_totals_split_damage_by_direction() -> void` — Turn totals must split by direction, so a report never has to guess which side a "hp_lost" belongs to.
- L680-703 `test_a_defeat_records_what_killed_the_run() -> void` — A defeat must name the enemy and skill that killed the last ally: the single most useful stat for finding an overtuned encounter.
- L707-718 `test_a_victory_has_no_killed_by() -> void` — A victory has nothing that killed the run, so killed_by stays empty.

Private:
- L140-147 `_remove_tree`
- L150-162 `_nuke_skill`
- L165-175 `_ally_data`
- L178-188 `_enemy_data`
- L191-196 `_events_of`
- L199-203 `_first_decision`
- L206-211 `_turn_ended`
- L214-226 `_prepare`
- L229-233 `_waves`
- L236-246 `_config`

Uses: Card, DiceRoller, EffectBlock, EnemyIntent, GameManager, GameState, GameUI, HttpBatchSink, JsonlFileSink, SkillData, SkillEffect, TelemetryConsent, TelemetryConsentPopup, TelemetryManager, TelemetrySchema, TelemetrySink, TelemetryUploader, Unit, UnitData
Used by: —
Loads: —

