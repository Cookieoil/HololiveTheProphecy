class_name ModifierQuery
extends RefCounted
## One combat number on its way through the modifier pipeline.
##
## `HookPipeline.evaluate()` fills it in three passes - flat additions, then multipliers,
## then floors and caps - and `resolve()` produces the number the effect applies. Reading
## the board is all this does: nothing here mutates anything, which is what lets the tooltip
## preview resolve the very same number the skill will, so a preview can never disagree
## with the hit it describes.
##
## A modifier answers a kind by comparing `kind` with the constants below, so a new kind is
## one constant plus the call sites that ask for it - never a changed signature on
## `CombatModifier`.

#region Constants
## What the number is for.
const DAMAGE: StringName = &"damage"
const TRUE_DAMAGE: StringName = &"true_damage"
const SHIELD: StringName = &"shield"
const HEAL: StringName = &"heal"
const CARD_VALUE: StringName = &"card_value"
const DICE_VALUE: StringName = &"dice_value"
const MOXIE: StringName = &"moxie"
const DRAW_COUNT: StringName = &"draw_count"
## The stage a trace entry was recorded in, in pipeline order.
const STAGE_FLAT: String = "flat"
const STAGE_MULTIPLIER: String = "multiplier"
const STAGE_FLOOR: String = "floor"
const STAGE_CAP: String = "cap"
#endregion

#region Public Variables
var kind: StringName
## The board the number is being resolved against, and who is on each end of it. A modifier
## decides whether it applies by comparing these with its own owner.
var state: GameState = null
var source: Unit = null
var target: Unit = null
var card: Card = null
## The number the effect asked for, before anything modified it.
var base_value: int = 0
var flat_bonus: int = 0
var multiplier: float = 1.0
var floor_value: int = 0
## -1 means "no cap", because 0 is a legitimate cap (damage cannot be reduced below it).
var cap_value: int = -1
## What every modifier turned the number into, once `resolve()` ran.
var final_value: int = 0
## What each modifier did, in the order it happened: `{"source": String, "stage": String,
## "value": float}`. The pipeline's own explanation of a number, for a test to assert on.
var trace: Array[Dictionary] = []
#endregion

#region Lifecycle Methods
func _init(p_kind: StringName, p_base_value: int, p_state: GameState = null) -> void:
	kind = p_kind
	base_value = p_base_value
	state = p_state
	floor_value = default_floor(p_kind)
#endregion

#region Public Methods
## The floor a kind resolves to even when nothing modified it: a card's value and a die
## roll are never 0 in this game, so a modifier can lower one without zeroing it.
static func default_floor(kind_name: StringName) -> int:
	if kind_name == CARD_VALUE or kind_name == DICE_VALUE:
		return 1
	return 0


## Pass 1: a flat addition or subtraction.
func add_flat(source_id: String, amount: int) -> void:
	if amount == 0:
		return
	flat_bonus += amount
	trace.append({"source": source_id, "stage": STAGE_FLAT, "value": float(amount)})


## Pass 2: a ratio. Two modifiers stack by multiplying, so 1.5 then 0.75 is 1.125.
func add_multiplier(source_id: String, factor: float) -> void:
	if is_equal_approx(factor, 1.0):
		return
	multiplier *= factor
	trace.append({"source": source_id, "stage": STAGE_MULTIPLIER, "value": factor})


## Pass 3: raise the floor the result may not go under.
func apply_floor(source_id: String, value: int) -> void:
	if value <= floor_value:
		return
	floor_value = value
	trace.append({"source": source_id, "stage": STAGE_FLOOR, "value": float(value)})


## Pass 3: lower the ceiling the result may not go over.
func apply_cap(source_id: String, value: int) -> void:
	if value < 0:
		return
	if cap_value >= 0 and cap_value <= value:
		return
	cap_value = value
	trace.append({"source": source_id, "stage": STAGE_CAP, "value": float(value)})


## The number the effect should use. Rounding is explicit and rounds down, so a fractional
## multiplier on odd damage cannot drift by a point between platforms.
func resolve() -> int:
	var scaled: float = float(base_value + flat_bonus) * multiplier
	var value: int = maxi(floor_value, floori(scaled))
	if cap_value >= 0:
		value = mini(cap_value, value)
	final_value = value
	return final_value


## True when something actually changed the number - what a preview colours and a test
## asserts on, without having to know which modifier did it.
func changed() -> bool:
	return final_value != base_value
#endregion
