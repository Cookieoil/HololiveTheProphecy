class_name HookEvent
extends RefCounted
## Something that just happened, on its way to every modifier that wants to react to it.
##
## The payload is one object with the fields a combat event can carry, rather than one class
## per event: a modifier compares `hook_id` with the constants below and reads only the
## fields that id documents. That keeps a new event to one constant and one call site.
##
## Observers write the lines they want the player to read with `note()`. The caller prints
## them, so `Core/` never talks to the UI and a headless battle prints nothing.
##
## Deliberately not an `EventBus` signal: these observers must run in a fixed order and their
## output must come back to the caller, and a fire-and-forget signal offers neither.

#region Constants
## The start of a player decision phase: intents rolled, hand drawn, turn budgets reset.
const TURN_START: StringName = &"turn_start"
## A card's skill finished resolving. `card` and `source` are set.
const CARD_PLAYED: StringName = &"card_played"
## Two cards became one. `card` is the result.
const CARD_MERGED: StringName = &"card_merged"
## An Ultimate finished resolving. `source` and `skill` are set.
const ULTIMATE_CAST: StringName = &"ultimate_cast"
## The player stopped acting, before their played cards are discarded.
const PLAYER_PHASE_END: StringName = &"player_phase_end"
## Statuses ticked. Observers run after the tick, so they never own it.
const ROUND_END: StringName = &"round_end"
## A wave spawned. `amount` is the wave index.
const WAVE_START: StringName = &"wave_start"
## A unit died. `target` is the unit, `source` whatever killed it (may be itself or null).
const UNIT_DIED: StringName = &"unit_died"
## A damage hit landed. `source` is the attacker, `target` whoever took it, `amount` the damage the
## effect asked for, and `single_target` says the hit was the whole of one single-target attack.
## An item's proc reacts to this, which is why it is announced per hit rather than per skill.
const ATTACK_HIT: StringName = &"attack_hit"
#endregion

#region Public Variables
var hook_id: StringName = &""
var state: GameState = null
var source: Unit = null
var target: Unit = null
var card: Card = null
var skill: SkillData = null
var amount: int = 0
## Set on `ATTACK_HIT`: true when the hit was aimed at exactly one unit, which is the only shape an
## item proc is authored for.
var single_target: bool = false
## What the observers wrote, in the order they wrote it: `{"source": String, "text": String}`.
var records: Array[Dictionary] = []
#endregion

#region Lifecycle Methods
func _init(p_hook_id: StringName = &"", p_state: GameState = null) -> void:
	hook_id = p_hook_id
	state = p_state
#endregion

#region Public Methods
## Turn start: intents rolled, hand drawn, budgets reset. `amount` is the turn number.
static func on_turn_start(state: GameState, turn_number: int) -> HookEvent:
	var event: HookEvent = HookEvent.new(TURN_START, state)
	event.amount = turn_number
	return event


## A card's skill finished resolving, so "after you play a card" means after this.
static func on_card_played(state: GameState, card: Card, caster: Unit) -> HookEvent:
	var event: HookEvent = HookEvent.new(CARD_PLAYED, state)
	event.card = card
	event.source = caster
	return event


## Two cards became one. `merged` is the card that survives.
static func on_card_merged(state: GameState, merged: Card) -> HookEvent:
	var event: HookEvent = HookEvent.new(CARD_MERGED, state)
	event.card = merged
	return event


## An Ultimate finished resolving.
static func on_ultimate_cast(state: GameState, ultimate: SkillData, caster: Unit) -> HookEvent:
	var event: HookEvent = HookEvent.new(ULTIMATE_CAST, state)
	event.skill = ultimate
	event.source = caster
	return event


## The player phase is over, before the played cards are discarded.
static func on_player_phase_end(state: GameState) -> HookEvent:
	return HookEvent.new(PLAYER_PHASE_END, state)


## Every status ticked. This runs after the tick rather than owning it, so a status keeps
## ticking the way it always has and an item merely observes.
static func on_round_end(state: GameState, turn_number: int = 0) -> HookEvent:
	var event: HookEvent = HookEvent.new(ROUND_END, state)
	event.amount = turn_number
	return event


## A wave spawned. `wave_index` is 0-based.
static func on_wave_start(state: GameState, wave_index: int) -> HookEvent:
	var event: HookEvent = HookEvent.new(WAVE_START, state)
	event.amount = wave_index
	return event


## A unit died. `source` is whatever dealt the blow; null when nothing owned it.
static func on_unit_died(state: GameState, unit: Unit, source: Unit = null) -> HookEvent:
	var event: HookEvent = HookEvent.new(UNIT_DIED, state)
	event.target = unit
	event.source = source
	return event


## One damage hit landed. `damage` is the amount the effect asked for, before the target's own
## mitigation, and `single_target` marks the hits an item proc may react to.
static func on_attack_hit(
	state: GameState, target: Unit, caster: Unit, damage: int, single_target: bool
) -> HookEvent:
	var event: HookEvent = HookEvent.new(ATTACK_HIT, state)
	event.source = caster
	event.target = target
	event.amount = damage
	event.single_target = single_target
	return event


## Records one line for the caller to print. `source_id` names the modifier that wrote it,
## so a log can say which item paid out.
func note(source_id: String, text: String) -> void:
	if text.strip_edges().is_empty():
		return
	records.append({"source": source_id, "text": text})
#endregion
