class_name HookPipeline
extends RefCounted
## The one place a combat number is modified and a combat event is observed.
##
## Relics, passives, turn buffs and statuses reach combat through this pipeline instead of
## through a branch in the skill effect or the turn machine. `evaluate()` runs the pure query
## half (damage, shield, heal, card and dice value, Moxie, draw count) and `dispatch()` runs
## the reactive half.
##
## The modifier list is composed from the board on every call rather than cached, so it can
## never go stale: a status applied mid-skill is seen by the next block, and a dead unit's
## modifier is gone by the next decision, with no attach/detach bookkeeping to forget.
##
## With nothing to modify, `evaluate()` returns the base value unchanged. That is what makes
## the pipeline safe to run on every hit rather than behind a branch at each call site, and it
## is the property the parity suite pins.
##
## Deliberately not the EventBus: these observers must run in a fixed order and hand their
## output back to the caller, and a fire-and-forget signal offers neither (see
## `.agents/adr/0005-event-bus-decoupling.md`).

#region Constants
## The staged flag that switches the pipeline on for a run. Off is the legacy arithmetic, so
## flipping it off is a rollback rather than a rewrite.
const FLAG: String = "hook_pipeline"
## How deep a chain of hooks may nest before it stops. A modifier that reacts to an event it
## caused would otherwise loop for ever; the cap turns that into a bounded, replayable run.
const MAX_DEPTH: int = 8
#endregion

#region Private Variables
var _depth: int = 0
#endregion

#region Public Methods
## Every modifier currently in force, in resolution order: the run-level ones first, then
## each living unit's own, sorted by layer, priority, board slot and finally collection order.
func modifiers_for(state: GameState) -> Array[CombatModifier]:
	var list: Array[CombatModifier] = []
	if state == null:
		return list
	list.append_array(state.modifiers)
	_collect(state.allies, list)
	_collect(state.enemies, list)
	for index: int in list.size():
		list[index].order = index
	list.sort_custom(_sorts_before)
	return list


## Runs one number through the three passes and returns what the effect should use.
func evaluate(query: ModifierQuery) -> int:
	if query == null:
		return 0
	var modifiers: Array[CombatModifier] = modifiers_for(query.state)
	for modifier: CombatModifier in modifiers:
		modifier.modify_flat(query)
	for modifier: CombatModifier in modifiers:
		modifier.modify_multiplier(query)
	for modifier: CombatModifier in modifiers:
		modifier.modify_final(query)
	return query.resolve()


## Runs one lifecycle hook and returns the lines its observers wrote.
##
## The observer list is built before the first call and iterated as it stands, so a modifier
## that removes itself - or kills the unit it rides on - mid-dispatch cannot disturb the run
## it is being notified about.
func dispatch(event: HookEvent) -> Array[Dictionary]:
	if event == null:
		return []
	if _depth >= MAX_DEPTH:
		return event.records
	_depth += 1
	var modifiers: Array[CombatModifier] = modifiers_for(event.state)
	for modifier: CombatModifier in modifiers:
		modifier.on_hook(event)
	_depth -= 1
	return event.records
#endregion

#region Private Methods
func _collect(units: Array[Unit], list: Array[CombatModifier]) -> void:
	for unit: Unit in units:
		if unit.is_dead:
			continue
		if unit.value_modifier != 0:
			list.append(UnitValueModifier.new(unit))
		if not unit.statuses.is_empty():
			list.append(StatusModifierAdapter.new(unit))


func _sorts_before(a: CombatModifier, b: CombatModifier) -> bool:
	return a.sorts_before(b)
#endregion
