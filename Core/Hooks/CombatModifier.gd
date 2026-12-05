class_name CombatModifier
extends RefCounted
## Base class for anything that changes how a combat number resolves, or reacts to a combat
## event: a status, a unit passive, a turn buff, an inventory item, a card.
##
## Extend it, override the stages you care about, and the pipeline calls you. The effect code
## (`Skills/EffectBlock.gd`) and the turn machine (`Managers/GameManager.gd`) never learn a
## modifier's name, which is what stops the damage code from growing one branch per item.
##
## Two halves:
## - the *query* half (`modify_flat` / `modify_multiplier` / `modify_final`) changes a
##   number and must never mutate the board, so a tooltip preview can run it freely;
## - the *reactive* half (`on_hook`) observes an event that has already happened and writes
##   the lines it wants logged into `HookEvent.records`.
##
## Ordering is fixed rather than incidental: the layer first (a card's own effect before a
## status before an item), then `priority` for a deliberate tie-break, then the owner's board
## slot, then the order the pipeline collected them in. Two runs of the same seed therefore
## resolve the same number the same way.

#region Enums
## What a modifier is, for the log line and for the inventory window. It does not decide the
## resolution order - `layer()` does, and a subclass may override it.
enum SourceKind {
	STATUS,
	PASSIVE,
	TURN_BUFF,
	ITEM,
	CARD,
}
#endregion

#region Constants
## Resolution layers, lowest runs first.
const LAYER_CARD: int = 0
const LAYER_STATUS: int = 1
const LAYER_PASSIVE: int = 2
const LAYER_TURN_BUFF: int = 3
const LAYER_ITEM: int = 4
## The owner slot a run-level modifier sorts under: allies are 0-2, enemies 10-12.
const OWNERLESS_SLOT: int = 20
#endregion

#region Public Variables
## A stable name for the log and the trace - a status id, an item id, a card id. Never the
## display name, which localization rewrites.
var source_id: String = ""
var source_kind: int = SourceKind.PASSIVE
## The unit this modifier rides on, or null for one that belongs to the run.
var owner: Unit = null
## Deliberate tie-break inside one layer. Lower runs first; 0 unless a modifier says
## otherwise.
var priority: int = 0
## Position in the list the pipeline collected for one evaluation. It is the last sort key,
## which makes the order total: `Array.sort_custom` is not stable.
var order: int = 0
#endregion

#region Public Methods
## The resolution layer. Defaults to the passive band; a status adapter or an item says
## otherwise.
func layer() -> int:
	return LAYER_PASSIVE


## Where the owner sits on the board, so the order does not depend on which array a unit
## happens to live in.
func owner_slot() -> int:
	if owner == null:
		return OWNERLESS_SLOT
	return owner.slot_index + (0 if owner.is_ally else 10)


## The total order the pipeline sorts by.
func sorts_before(other: CombatModifier) -> bool:
	if layer() != other.layer():
		return layer() < other.layer()
	if priority != other.priority:
		return priority < other.priority
	if owner_slot() != other.owner_slot():
		return owner_slot() < other.owner_slot()
	return order < other.order


## Pass 1: add to or subtract from the number. Must not mutate the board.
func modify_flat(_query: ModifierQuery) -> void:
	pass


## Pass 2: scale the number. Must not mutate the board.
func modify_multiplier(_query: ModifierQuery) -> void:
	pass


## Pass 3: floor or cap the result. Must not mutate the board.
func modify_final(_query: ModifierQuery) -> void:
	pass


## The reactive half. Write log lines with `event.note()`; the caller prints them.
func on_hook(_event: HookEvent) -> void:
	pass
#endregion
