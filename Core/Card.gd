class_name Card
extends RefCounted
## One card in a deck. An instance is created and destroyed as cards merge, and a
## merge consumes two cards and produces one, so the total shrinks by one.

# Ids are reused after a reset, so an id identifies a card only within one deck build.
static var _next_id: int = 0

var id: int = -1
var base_value: int
var current_value: int
var is_merged: bool = false
var is_double_merged: bool = false

## The original cards that were merged to produce this one.
var constituents: Array[Card] = []

## Cleared when the card is discarded; both are folded into the effective value.
var value_buff: int = 0
var value_debuff: int = 0

## Restarts the id counter, so a freshly built deck numbers its cards from card#0.
static func reset_id_counter() -> void:
	_next_id = 0


## A human-readable suffix for this card's merge state.
func get_suffix() -> String:
	if is_double_merged:
		return " DMV"
	elif is_merged:
		return " MV"
	return " V"
	
## The value as a coloured BBCode string with this card's merge suffix.
func format_value(value: int) -> String:
	return ColorUtils.colorize(str(value) + get_suffix(), ColorUtils.COLOR_CARD)

func _init(value: int = 2) -> void:
	base_value = value
	current_value = value
	id = _next_id
	_next_id += 1

## Recursively unpacks this card into the original unmerged cards it was built from.
func decompose() -> Array[Card]:
	if constituents.is_empty():
		reset_to_base()
		return [self]

	var base_cards: Array[Card] = []
	for child in constituents:
		base_cards.append_array(child.decompose())
	return base_cards


## Restores this card to its pristine starting state (unmerged, original value).
func reset_to_base() -> void:
	clear_temp_buffs()
	current_value = base_value
	is_merged = false
	is_double_merged = false
	constituents.clear()
	
## The value the game actually plays with, buffs and debuffs included, floored at 1.
func get_effective_value() -> int:
	return maxi(1, current_value + value_buff - value_debuff)


## True when the effective value is odd: the skill the card plays depends on it.
func is_odd() -> bool:
	return get_effective_value() % 2 == 1


## False for a double-merged card: playing it is free.
func costs_action() -> bool:
	return not is_double_merged


## Drops the buff and debuff, e.g. when the card is discarded.
func clear_temp_buffs() -> void:
	value_buff = 0
	value_debuff = 0


func _to_string() -> String:
	var parts: PackedStringArray = []

	parts.append("Card#%d(%d" % [id, current_value])
	if value_buff != 0:
		parts.append("+%d" % value_buff)
	elif value_debuff != 0:
		parts.append("-%d" % value_debuff)
	parts.append(")")

	if is_double_merged:
		parts.append("[DM]")
	elif is_merged:
		parts.append("[M]")
	return "".join(parts)
	
