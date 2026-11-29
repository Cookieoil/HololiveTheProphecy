<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Telemetry/TelemetryDecision.gd` — `class_name TelemetryDecision` extends `RefCounted`

`213` lines · [back to the map](../../../CODEBASE_MAP.md)

> Pure shapers for one recorded decision: what the player could have done (`offered`) and what they actually did (`chosen`). Split out of Managers/TelemetryManage…

Sections: Public Methods · Private Methods

Public API:
- L20-41 `static offered(state: GameState, intents: Array[EnemyIntent]) -> Dictionary` — Everything the player could have done at this instant: the full hand, every legal (ally, card) play, every legal merge pair, the ready Ultimates, the living ene…
- L47-72 `static playable_skill_options(state: GameState) -> Array` — Every (ally, card) play the player could legally make right now. This is the true denominator behind a skill pick rate: "striker_1 was playable on N decisions a…
- L77-98 `static legal_merge_pairs(state: GameState) -> Array` — Every pair in hand that could legally be merged, with the value the result would have. Capped at MAX_ROWS, so a wide hand cannot bloat the event.
- L104-118 `static chosen_play(action: Dictionary, state: GameState) -> Dictionary` — What one played card did: which card left the hand, which ally it went on and which skill that unlocked. `applied` is false when the play was rejected, which th…
- L123-131 `static chosen_merge(action: Dictionary, merge_result: Dictionary) -> Dictionary` — What one merge produced. `merge_result` is the recorder's note of the forged card, empty when the merge was rejected.
- L135-144 `static chosen_ultimate(action: Dictionary) -> Dictionary` — What one cast Ultimate did: which ally spent it and which skill it was.

Private:
- L149-170 `_ally_readiness`
- L174-180 `_card_keys`
- L183-189 `_playable_skill_ids`
- L192-211 `_intent_threat`

Uses: Card, EnemyIntent, GameState, SkillData, TelemetrySchema, Unit
Used by: GDTest/TelemetryDecisionTest.gd, Managers/TelemetryManager.gd
Loads: —

