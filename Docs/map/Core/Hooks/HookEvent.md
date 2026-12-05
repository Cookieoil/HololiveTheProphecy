<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/HookEvent.gd` — `class_name HookEvent` extends `RefCounted`

`118` lines · [back to the map](../../../CODEBASE_MAP.md)

> Something that just happened, on its way to every modifier that wants to react to it. The payload is one object with the fields a combat event can carry, rather…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods

Constants:
- L17 `TURN_START: StringName = &"turn_start"` — The start of a player decision phase: intents rolled, hand drawn, turn budgets reset.
- L19 `CARD_PLAYED: StringName = &"card_played"` — A card's skill finished resolving. `card` and `source` are set.
- L21 `CARD_MERGED: StringName = &"card_merged"` — Two cards became one. `card` is the result.
- L23 `ULTIMATE_CAST: StringName = &"ultimate_cast"` — An Ultimate finished resolving. `source` and `skill` are set.
- L25 `PLAYER_PHASE_END: StringName = &"player_phase_end"` — The player stopped acting, before their played cards are discarded.
- L27 `ROUND_END: StringName = &"round_end"` — Statuses ticked. Observers run after the tick, so they never own it.
- L29 `WAVE_START: StringName = &"wave_start"` — A wave spawned. `amount` is the wave index.
- L31 `UNIT_DIED: StringName = &"unit_died"` — A unit died. `target` is the unit, `source` whatever killed it (may be itself or null).

State:
- L35 `hook_id: StringName = &""`
- L36 `state: GameState = null`
- L37 `source: Unit = null`
- L38 `target: Unit = null`
- L39 `card: Card = null`
- L40 `skill: SkillData = null`
- L41 `amount: int = 0`
- L43 `records: Array[Dictionary] = []` — What the observers wrote, in the order they wrote it: `{"source": String, "text": String}`.

Public API:
- L54-57 `static on_turn_start(state: GameState, turn_number: int) -> HookEvent` — Turn start: intents rolled, hand drawn, budgets reset. `amount` is the turn number.
- L61-65 `static on_card_played(state: GameState, card: Card, caster: Unit) -> HookEvent` — A card's skill finished resolving, so "after you play a card" means after this.
- L69-72 `static on_card_merged(state: GameState, merged: Card) -> HookEvent` — Two cards became one. `merged` is the card that survives.
- L76-80 `static on_ultimate_cast(state: GameState, ultimate: SkillData, caster: Unit) -> HookEvent` — An Ultimate finished resolving.
- L84-85 `static on_player_phase_end(state: GameState) -> HookEvent` — The player phase is over, before the played cards are discarded.
- L90-93 `static on_round_end(state: GameState, turn_number: int = 0) -> HookEvent` — Every status ticked. This runs after the tick rather than owning it, so a status keeps ticking the way it always has and a relic merely observes.
- L97-100 `static on_wave_start(state: GameState, wave_index: int) -> HookEvent` — A wave spawned. `wave_index` is 0-based.
- L104-108 `static on_unit_died(state: GameState, unit: Unit, source: Unit = null) -> HookEvent` — A unit died. `source` is whatever dealt the blow; null when nothing owned it.
- L113-116 `note(source_id: String, text: String) -> void` — Records one line for the caller to print. `source_id` names the modifier that wrote it, so a log can say which relic paid out.

Private:
- L47-49 `_init`

Uses: Card, GameState, SkillData, Unit
Used by: Core/GameState.gd, Core/Hooks/CombatModifier.gd, Core/Hooks/HookPipeline.gd, GDTest/HookPipelineTest.gd, Managers/GameManager.gd, Skills/EffectBlock.gd, Skills/SkillContext.gd
Loads: —

