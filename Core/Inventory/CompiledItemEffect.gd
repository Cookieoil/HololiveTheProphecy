class_name CompiledItemEffect
extends RefCounted
## One bag item folded into what it actually does: the numbers it adds to every combat query, and
## the triggers its socketed stones authored, in socket order.
##
## This is the seam the stone system is built on. A finished item is a *skeleton* - the numbers
## `items.json` gives it - and a stone is an *operator* on that skeleton rather than a replacement
## for it, so the same stone reads differently on every item and two stones read differently
## together than apart. Nothing in this file names an item or a stone, which is what keeps a new
## finished item and a new stone composing with every existing pair for free.
##
## Pure data: `Core/Inventory/StoneEffect.gd` compiles it, `Core/Inventory/StoneRunner.gd` executes
## it, and `Core/Inventory/StoneText.gd` writes the sentence the panel draws. No node, no signal.

#region Public Variables
## The always-on numbers, keyed by the vocabulary of `Core/Hooks/ModifierKeys.gd`.
var passive: Dictionary = {}
## What the item does when something happens, in the order the socket row built them. Each entry is
## `{id, trigger, chance, echo_chance, payloads}`; `StoneEffect` documents the vocabulary.
var effects: Array[Dictionary] = []
#endregion

#region Public Methods
## Adds `amount` to one always-on modifier, creating the key when it is new.
func add_modifier(key: String, amount: float) -> void:
	passive[key] = ModifierKeys.number(passive.get(key, 0.0)) + amount


## Grows every always-on number by `factor`. A support stone that says "stronger" lands here.
func scale_modifiers(factor: float) -> void:
	for raw_key: Variant in passive.keys():
		var key: String = str(raw_key)
		passive[key] = scaled(ModifierKeys.number(passive[key]), factor)


## Steps every always-on number by `amount`, each key keeping its own sign: an item's bonus grows and
## a negative the item carries deepens, so the stone never pulls a number toward zero.
func boost_modifiers(amount: float) -> void:
	if is_zero_approx(amount):
		return
	for raw_key: Variant in passive.keys():
		var key: String = str(raw_key)
		var value: float = ModifierKeys.number(passive[key])
		if is_zero_approx(value):
			continue
		passive[key] = value + (amount if value > 0.0 else -amount)


## True when the item changes nothing at all.
func is_empty() -> bool:
	return passive.is_empty() and effects.is_empty()


## `amount` grown by `factor` and rounded away from zero, so 3 turned by 1.5 is 5 rather than 4: an
## operator that promises a stronger item must never deliver a weaker number through rounding.
static func scaled(amount: float, factor: float) -> float:
	if is_zero_approx(amount):
		return 0.0
	var magnitude: float = ceil(absf(amount) * absf(factor))
	return magnitude if amount > 0.0 else -magnitude


## The payload dictionaries of one trigger entry. A caller that wants to change them in place gets
## the array itself rather than a copy, because the compiled effect is the only record of them.
static func payloads_of(effect: Dictionary) -> Array:
	var raw: Variant = effect.get(StoneEffect.KEY_PAYLOADS, null)
	if raw is Array:
		var list: Array = raw
		return list
	return []
#endregion
