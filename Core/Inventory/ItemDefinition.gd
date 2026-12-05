class_name ItemDefinition
extends RefCounted
## One entry of `res://Data/json/items.json`: what an item is called and looks like on its card,
## which cells it takes, what it is built from, and which combat numbers it changes.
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
## A base item that is bought or granted and can be eaten by a recipe.
const TIER_COMPONENT: String = "component"
## An item built out of components. It declares a recipe; a component does not.
const TIER_FINISHED: String = "finished"
## A one-cell stone: socketed into another item it changes that item's proc, and placed on the grid
## it simply adds its own numbers. A stone never declares a recipe.
const TIER_STONE: String = "stone"
const TIERS: PackedStringArray = [TIER_COMPONENT, TIER_FINISHED, TIER_STONE]
## The most stone slots an item may declare: one primary and one secondary.
const MAX_STONE_SLOTS: int = 2
## The side of the exchange an item speaks to.
const SCOPE_ALLIES: String = "allies"
const SCOPE_ENEMIES: String = "enemies"
const SCOPES: PackedStringArray = [SCOPE_ALLIES, SCOPE_ENEMIES]
## The keys a `proc` and a `stone_effect` object may carry, so the data gate and the two readers
## read the same words (`Core/Inventory/ItemProcResolver.gd` is the reader).
const KEY_PROC_TRIGGER: String = "trigger"
const KEY_PROC_CHANCE: String = "chance_percent"
const KEY_PROC_BONUS: String = "bonus_damage"
const PROC_KEYS: PackedStringArray = [KEY_PROC_TRIGGER, KEY_PROC_CHANCE, KEY_PROC_BONUS]
const KEY_STONE_KIND: String = "kind"
const KEY_STONE_STATUS: String = "status_id"
const KEY_STONE_PRIMARY: String = "primary_amount"
const KEY_STONE_SECONDARY: String = "secondary_amount"
const STONE_KEYS: PackedStringArray = [
	KEY_STONE_KIND, KEY_STONE_STATUS, KEY_STONE_PRIMARY, KEY_STONE_SECONDARY,
]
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
## How many stones this item can hold: 0 for one that cannot be socketed at all.
var stone_slots: int = 0
## The single-attack proc the item grants, empty when it has none:
## `{trigger, chance_percent, bonus_damage}`.
var proc: Dictionary = {}
## What the item does when it is itself socketed as a stone, empty when it is not one:
## `{kind, status_id, primary_amount, secondary_amount}`.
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
	definition.stone_slots = clampi(
		ModifierKeys.count(entry.get("stone_slots", 0)), 0, MAX_STONE_SLOTS
	)
	definition.proc = _proc_of(entry)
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


## True when the item grants a single-attack proc.
func has_proc() -> bool:
	return not proc.is_empty()


## True when the item does something when it is socketed into another item.
func has_stone_effect() -> bool:
	return not stone_effect.is_empty()


## True when the item can hold at least one stone.
func is_socketable() -> bool:
	return stone_slots > 0


## The declared amount for one modifier key, or `fallback` when the item does not declare it.
func modifier(key: String) -> float:
	return ModifierKeys.number(modifiers.get(key, 0.0))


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


# A proc and a stone effect are copied key by key rather than kept as the parsed object, so an
# entry that misspells a key yields a reader-visible field that is simply absent - and a half
# written one cannot smuggle a string into a numeric slot.
static func _proc_of(entry: Dictionary) -> Dictionary:
	var raw: Variant = entry.get("proc", null)
	if not (raw is Dictionary):
		return {}
	var source: Dictionary = raw
	var declared: Dictionary = {}
	for key: String in PROC_KEYS:
		if source.has(key):
			declared[key] = source[key]
	return declared


static func _stone_effect_of(entry: Dictionary) -> Dictionary:
	var raw: Variant = entry.get("stone_effect", null)
	if not (raw is Dictionary):
		return {}
	var source: Dictionary = raw
	var declared: Dictionary = {}
	for key: String in STONE_KEYS:
		if source.has(key):
			declared[key] = source[key]
	return declared
#endregion
