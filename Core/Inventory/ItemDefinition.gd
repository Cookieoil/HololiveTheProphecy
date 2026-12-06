class_name ItemDefinition
extends RefCounted
## One entry of `res://Data/json/items.json`: what an item is called and looks like on its card,
## which cells it takes, what it is built from, which combat numbers it changes and what it does
## when something happens on the board.
##
## Two kinds of entry live here, and the difference is the difference between a fragment and a
## completed item in a game like Teamfight Tactics:
## - a *fragment* (`component`, `stone`) is a stat stick. It changes numbers and offers no socket,
##   because the last thing a build wants is two sockets to think about on a purchase.
## - a *completed item* (`finished`) carries its components' numbers **and** one real mechanic of
##   its own (`item_effect`): a trigger, a chance and a payoff, which is the thing a player picks
##   it for. It also offers the sockets a stone can twist that mechanic through.
##
## A definition declares its numbers in the shared vocabulary of `Core/Hooks/ModifierKeys.gd`,
## the same one a status uses, so "takes 25% less damage" means one thing to a designer no matter
## what carries it. `scope` says whose exchange those numbers touch: `allies` (the squad the
## player owns) or `enemies`.
##
## Crafting is League of Legends' shape rather than Slay the Spire's: a finished item names the
## components its recipe consumes, and because a finished item is bigger than the parts it eats,
## the crafting decision and the packing decision are the same decision.

#region Constants
## A fragment that is bought or granted and can be eaten by a recipe. Stats only, no socket.
const TIER_COMPONENT: String = "component"
## A completed item built out of fragments. It declares a recipe, a real `item_effect` and at
## least one stone slot.
const TIER_FINISHED: String = "finished"
## A one-cell stone: it adds its own numbers like any other fragment, and never declares a recipe
## or a socket. A stone is also the only tier that declares a `stone_effect`, which is how it
## rewrites the mechanic of the completed item it is socketed into.
const TIER_STONE: String = "stone"
const TIERS: PackedStringArray = [TIER_COMPONENT, TIER_FINISHED, TIER_STONE]
## The side of the exchange an item speaks to.
const SCOPE_ALLIES: String = "allies"
const SCOPE_ENEMIES: String = "enemies"
const SCOPES: PackedStringArray = [SCOPE_ALLIES, SCOPE_ENEMIES]
## How many stones an item can hold. Slot 0 is the primary slot - the stone there twists the
## item's own mechanic at full strength - and every later slot compounds on it at the stone's
## secondary strength.
const KEY_STONE_SLOTS: String = "stone_slots"
const KEY_STONE_EFFECT: String = "stone_effect"
const KEY_STONE_PRIMARY: String = "primary"
const KEY_STONE_SECONDARY: String = "secondary"
## The mechanic a completed item has of its own, which is what a stone then rewrites.
const KEY_ITEM_EFFECT: String = "item_effect"
## The widest a socket row may get, so a typo cannot draw a strip of slots nobody can fill.
const MAX_STONE_SLOTS: int = 3
#endregion

#region Public Variables
## The id its recipe and a grant name it by.
var item_id: String = ""
## The name the card draws. English source; localization rewrites it.
var display_name: String = ""
## The prose under the name. English source; localization rewrites it.
var description: String = ""
## `TIER_COMPONENT` or `TIER_FINISHED`.
var tier: String = TIER_COMPONENT
## What a shop charges for it, in gold. Never read by combat.
var cost: int = 0
## The cells it covers. Always valid; a missing `shape` is one cell.
var shape: ItemShape = ItemShape.from_rect(1, 1)
## The component ids this item consumes, empty for a component.
var recipe: PackedStringArray = PackedStringArray()
## `SCOPE_ALLIES` (the default) or `SCOPE_ENEMIES`.
var scope: String = SCOPE_ALLIES
## The combat numbers it changes, keyed by `ModifierKeys` vocabulary.
var modifiers: Dictionary = {}
## How many stones it can hold. A finished item always offers at least one; a stone and a loose
## component offer none.
var stone_slots: int = 0
## The mechanic this item has of its own: `{trigger, action, amount/step, cap, side, ...}`, one
## authored block in the vocabulary of `Core/Inventory/StoneEffect.gd`. Declared by a finished item
## and by nothing else, because it *is* what a finished item buys over its components.
var item_effect: Dictionary = {}
## What the stone does once socketed: `{"primary": {...}, "secondary": {...}}`, each block a
## `StoneEffect` operator. Empty for everything that is not a stone.
var stone_effect: Dictionary = {}
#endregion

#region Public Methods
## Every key an item may declare: the shared modifier vocabulary minus `scale_per_stack`, which
## only a status can use because only a status has stacks to count.
static func modifier_keys() -> PackedStringArray:
	var keys: PackedStringArray = PackedStringArray()
	for key: String in ModifierKeys.keys():
		if key == ModifierKeys.KEY_SCALE_PER_STACK:
			continue
		keys.append(key)
	return keys


## True when `key` is one of the modifier keys an item may declare.
static func is_modifier_key(key: String) -> bool:
	return modifier_keys().has(key)


## Builds a definition from one parsed `items.json` entry. A malformed entry yields a definition
## whose numbers are neutral rather than an exception, because the data gate is what refuses it -
## the runtime only has to stay playable.
static func from_data(id: String, entry: Dictionary) -> ItemDefinition:
	var definition: ItemDefinition = ItemDefinition.new()
	definition.item_id = id
	definition.display_name = str(entry.get("display_name", id))
	definition.description = str(entry.get("description", ""))
	definition.tier = str(entry.get("tier", TIER_COMPONENT)).strip_edges().to_lower()
	definition.cost = maxi(0, ModifierKeys.count(entry.get("cost", 0)))
	definition.shape = _shape_of(entry)
	definition.recipe = _recipe_of(entry)
	definition.scope = str(entry.get("scope", SCOPE_ALLIES)).strip_edges().to_lower()
	definition.modifiers = _modifiers_of(entry)
	definition.stone_slots = clampi(ModifierKeys.count(entry.get(KEY_STONE_SLOTS, 0)), 0, MAX_STONE_SLOTS)
	definition.item_effect = _block_of(entry, KEY_ITEM_EFFECT)
	definition.stone_effect = _stone_effect_of(entry)
	return definition


## A number from a parsed JSON value. JSON gives a number as a float and a hand edit may leave a
## string, so both are accepted.
static func value_of(value: Variant) -> float:
	return ModifierKeys.number(value)


## The definition `item_id` names in `definitions`, or null when there is none. A dictionary lookup
## hands back a `Variant`, and `as` on one is an unsafe cast the project refuses, so every lookup
## goes through here.
static func find(definitions: Dictionary, item_id: String) -> ItemDefinition:
	var raw: Variant = definitions.get(item_id, null)
	if raw is ItemDefinition:
		var definition: ItemDefinition = raw
		return definition
	return null


## True when the item changes at least one combat number.
func has_modifiers() -> bool:
	return not modifiers.is_empty()


## True when the item is a stone rather than equipment.
func is_stone() -> bool:
	return tier == TIER_STONE


## True when the item declares what it does once socketed. Only a stone does.
func has_stone_effect() -> bool:
	return not stone_effect.is_empty()


## True when the item has a mechanic of its own rather than only numbers. Only a finished item does,
## and the data gate refuses a finished item without one: an upgrade that is nothing but bigger
## numbers is a bigger component, not a completed item.
func has_item_effect() -> bool:
	return not item_effect.is_empty()


## True when the item offers at least one place to put a stone.
func has_stone_slots() -> bool:
	return stone_slots > 0


## The declared amount for one modifier key, or `fallback` when the item does not declare it.
func modifier(key: String) -> float:
	return ModifierKeys.number(modifiers.get(key, 0.0))


## The modifier this item is *about*: the largest magnitude it declares, ties broken by the shared
## vocabulary's own order so two reads of one definition never disagree. Empty for an item that
## declares no numbers at all. A growth payload authored as `stat: "primary"` resolves through
## here, which is why one growth block grows Damage on one item and Shield on the next.
func primary_stat() -> String:
	var best: String = ""
	var best_amount: float = 0.0
	for key: String in modifier_keys():
		if not modifiers.has(key):
			continue
		var amount: float = absf(ModifierKeys.number(modifiers[key]))
		if amount > best_amount:
			best = key
			best_amount = amount
	return best


## True when this item is on the side `unit` belongs to. An item with nobody on the end it names
## touches nobody there, which is why an unattributed number never picks up a bonus meant for one
## side.
func applies_to(unit: Unit) -> bool:
	if unit == null:
		return false
	return unit.is_ally if scope == SCOPE_ALLIES else not unit.is_ally


## True when this item can be built right now out of `owned` (item id -> count).
func buildable_from(owned: Dictionary) -> bool:
	if recipe.is_empty():
		return false
	var remaining: Dictionary = owned.duplicate()
	for ingredient: String in recipe:
		var available: int = ModifierKeys.count(remaining.get(ingredient, 0))
		if available <= 0:
			return false
		remaining[ingredient] = available - 1
	return true
#endregion

#region Private Methods
static func _shape_of(entry: Dictionary) -> ItemShape:
	var raw: Variant = entry.get("shape", null)
	if not (raw is Array):
		return ItemShape.from_rect(1, 1)
	var rows: Array = raw
	var shape: ItemShape = ItemShape.from_rows(rows)
	if not shape.is_valid():
		return ItemShape.from_rect(1, 1)
	return shape


static func _recipe_of(entry: Dictionary) -> PackedStringArray:
	var recipe: PackedStringArray = PackedStringArray()
	var raw: Variant = entry.get("recipe", null)
	if not (raw is Array):
		return recipe
	var entries: Array = raw
	for ingredient: Variant in entries:
		var ingredient_id: String = str(ingredient).strip_edges()
		if not ingredient_id.is_empty():
			recipe.append(ingredient_id)
	return recipe


static func _modifiers_of(entry: Dictionary) -> Dictionary:
	var declared: Dictionary = {}
	for raw_key: Variant in entry:
		var key: String = str(raw_key)
		if not is_modifier_key(key):
			continue
		declared[key] = value_of(entry[raw_key])
	return declared


# One optionally-declared object block. A block that is not an object is dropped rather than
# half-read, so a typo leaves an inert entry instead of a mechanic with a stray number.
static func _block_of(entry: Dictionary, key: String) -> Dictionary:
	var raw: Variant = entry.get(key, null)
	if raw is Dictionary:
		var block: Dictionary = raw
		return block
	return {}


# The two blocks a stone authors, keyed by role.
static func _stone_effect_of(entry: Dictionary) -> Dictionary:
	var declared: Dictionary = {}
	var blocks: Dictionary = _block_of(entry, KEY_STONE_EFFECT)
	for role: String in [KEY_STONE_PRIMARY, KEY_STONE_SECONDARY]:
		var block: Variant = blocks.get(role, null)
		if block is Dictionary:
			declared[role] = block
	return declared
#endregion
