<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TelemetryDecisionTest.gd` — `class_name TelemetryDecisionTest` extends `GdUnitTestSuite`

`179` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks Core/Telemetry/TelemetryDecision.gd directly. GDTest/TelemetryTest.gd covers the same shapes end to end through a real battle, but it can only assert the…

Sections: Fixtures · Offered · Chosen

Public API:
- L71-83 `test_offered_describes_the_hand_the_roster_and_the_plays() -> void`
- L86-94 `test_a_defeated_ally_is_reported_as_dead_not_living() -> void`
- L99-110 `test_a_defeated_enemy_is_not_a_threat() -> void` — A defeated enemy keeps its stale intent in the list until the turn rolls over, and a stale intent must not read as a live threat.
- L115-122 `test_a_card_that_costs_an_action_is_not_offered_with_no_actions_left() -> void` — A card that costs an action is not playable with none left, so it must not inflate the pick-rate denominator.
- L125-136 `test_legal_merge_pairs_name_the_value_the_merge_would_produce() -> void`
- L141-152 `test_chosen_play_tells_a_rejected_play_from_an_applied_one() -> void`
- L157-163 `test_chosen_merge_reports_a_rejected_merge_as_not_applied() -> void` — The recorder notes the forged card only when the merge actually happened, so an empty note is exactly "this merge was rejected".
- L166-177 `test_chosen_ultimate_requires_the_caster_to_have_spent_it() -> void`

Private:
- L11-15 `_skill`
- L18-28 `_unit`
- L31-42 `_state`
- L45-46 `_no_intents`
- L49-50 `_int_of`
- L53-58 `_bool_of`
- L61-66 `_array_of`

Uses: Card, EnemyIntent, GameState, SkillData, TelemetryDecision, TelemetrySchema, Unit, UnitData
Used by: —
Loads: —

