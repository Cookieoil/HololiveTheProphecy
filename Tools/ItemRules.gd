class_name ItemRules
extends RefCounted
## The data gate's inventory chapter: the rules `res://Data/json/items.json` and the bag
## `config.json` declares have to follow.
##
## It returns its diagnostics instead of appending to a validator's lists, so one call covers the
## definitions and the run's starting bag - and the caller reports them with everything else in
## the same run. Kept in its own file because `Tools/GameDataValidator.gd` is at its size
## ceiling, and because the wording of an item rule belongs next to the vocabulary it checks.
##
## Every allowlist is pulled from the runtime (`Core/Hooks/ModifierKeys.gd`,
## `Core/Inventory/ItemDefinition.gd`, `Core/Inventory/GridInventory.gd`), so a key this gate
## accepts is a key the pipeline actually reads and a shape it accepts is one the bag can hold.

#region Constants
## Keys an item entry carries besides its modifier vocabulary.
const ITEM_TEXT_KEYS: PackedStringArray = [
	"display_name", "description", "tier", "cost", "shape", "recipe", "scope",
	"stone_slots", "stone_effect", ItemDefinition.KEY_ITEM_EFFECT,
]
## The keys an authored `item_effect` may hold. An unknown one is an error rather than a warning,
## because it would read as a mechanic while doing nothing.
const ITEM_EFFECT_KEYS: PackedStringArray = [
	StoneEffect.KEY_TRIGGER, StoneEffect.KEY_CHANCE, StoneEffect.KEY_ACTION,
	StoneEffect.KEY_AMOUNT, StoneEffect.KEY_STATUS, StoneEffect.KEY_SIDE,
	StoneEffect.KEY_STEP, StoneEffect.KEY_CAP, StoneEffect.KEY_STAT,
]
## The actions that grow a number instead of paying one out, so they are sized by a `step` and a
## `cap` rather than by an `amount`.
const GROWTH_ACTIONS: PackedStringArray = [
	StoneEffect.ACTION_PERMANENT_STAT, StoneEffect.ACTION_PERMANENT_MAX_HP,
]
## Tolerance for a whole-number check. A JSON number arrives as a float, so 2.0000001 is a typo
## worth reporting while 2.0 is not.
const WHOLE_NUMBER_EPSILON: float = 0.0001
## The only characters an authored shape row may hold.
const SHAPE_CHARS: PackedStringArray = [ItemShape.FILLED, ItemShape.EMPTY]
#endregion

#region Public Methods
## Checks every definition, the recipes between them and the bag a run starts with.
## @param definitions items.json as parsed (item id -> entry), empty when the file is absent
## @param config      config.json as parsed, for the bag's size and the starting items
## @return {errors: Array[String], warnings: Array[String]}
static func check(definitions: Dictionary, config: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	for raw_id: Variant in definitions:
		_check_entry(str(raw_id), definitions[raw_id], errors, warnings)
	_check_recipes(definitions, errors)
	_check_cycles(definitions, errors)
	_check_bag(config, definitions, errors, warnings)
	return {"errors": errors, "warnings": warnings}
#endregion

#region Private Methods
static func _check_entry(
	item_id: String,
	raw: Variant,
	errors: Array[String],
	warnings: Array[String]
) -> void:
	var context: String = "items.json '%s'" % item_id
	if not (raw is Dictionary):
		errors.append("%s: must be an object (found %s)" % [context, GameDataValidator.type_name(raw)])
		return
	var entry: Dictionary = raw
	_require_text(entry, "display_name", context, errors)
	_check_description(entry, context, errors)
	_check_tier(entry, context, errors)
	_check_cost(entry, context, errors)
	_check_shape(entry, context, errors)
	_check_scope(entry, context, errors)
	var declared: int = _check_modifiers(entry, context, errors, warnings)
	var mechanic: bool = _check_item_effect(entry, context, errors)
	if declared == 0 and not mechanic:
		errors.append("%s: declares nothing - an item with no number and no mechanic is a typo" % context)
	_check_sockets(entry, context, errors)
	_check_stone_effect(entry, context, errors)


# Only a completed item has a mechanic of its own, and that line is what the catalogue is built on.
static func _check_item_effect(
	entry: Dictionary, context: String, errors: Array[String]
) -> bool:
	var tier: String = str(entry.get("tier", "")).strip_edges().to_lower()
	var raw: Variant = entry.get(ItemDefinition.KEY_ITEM_EFFECT, null)
	if raw == null:
		if tier == ItemDefinition.TIER_FINISHED:
			errors.append(
				"%s: a finished item must declare 'item_effect' - an upgrade that only adds numbers is a bigger component" % context
			)
		return false
	if not (raw is Dictionary):
		errors.append("%s: 'item_effect' must be an object (found %s)" % [
			context, GameDataValidator.type_name(raw)
		])
		return false
	if tier != ItemDefinition.TIER_FINISHED:
		errors.append("%s: only a finished item may declare 'item_effect'" % context)
	var block: Dictionary = raw
	var scope: String = "%s item_effect" % context
	_check_effect_keys(block, scope, errors)
	_check_trigger(block, scope, errors, true)
	_check_chance(block, scope, errors)
	_check_payload_block(block, scope, errors)
	return true


static func _check_effect_keys(block: Dictionary, context: String, errors: Array[String]) -> void:
	for raw_key: Variant in block:
		var key: String = str(raw_key)
		if ITEM_EFFECT_KEYS.has(key):
			continue
		errors.append("%s: unknown key '%s' (expected one of: %s)" % [
			context, key, ", ".join(ITEM_EFFECT_KEYS)
		])


# A completed item has to offer somewhere to put a stone - that is what its tier buys; a fragment
# offers none, because nothing draws a socket nested in a purchase.
static func _check_sockets(entry: Dictionary, context: String, errors: Array[String]) -> void:
	var tier: String = str(entry.get("tier", "")).strip_edges().to_lower()
	var raw: Variant = entry.get("stone_slots", null)
	if raw == null:
		if tier == ItemDefinition.TIER_FINISHED:
			errors.append("%s: a finished item must declare 'stone_slots' of at least 1" % context)
		return
	if not _is_whole(raw):
		errors.append("%s: 'stone_slots' must be a whole number (found '%s')" % [context, str(raw)])
		return
	var slots: int = ModifierKeys.count(raw)
	if slots < 0 or slots > ItemDefinition.MAX_STONE_SLOTS:
		errors.append("%s: 'stone_slots' must be between 0 and %d (found %d)" % [
			context, ItemDefinition.MAX_STONE_SLOTS, slots
		])
	if slots > 0 and tier != ItemDefinition.TIER_FINISHED:
		errors.append("%s: only a finished item may offer a stone slot (found %d on a %s)" % [
			context, slots, tier
		])


# Only a stone may declare a socket operator, and each role takes only its own verbs.
static func _check_stone_effect(entry: Dictionary, context: String, errors: Array[String]) -> void:
	var raw: Variant = entry.get("stone_effect", null)
	if raw == null:
		return
	if not (raw is Dictionary):
		errors.append("%s: 'stone_effect' must be an object (found %s)" % [
			context, GameDataValidator.type_name(raw)
		])
		return
	if str(entry.get("tier", "")).strip_edges().to_lower() != ItemDefinition.TIER_STONE:
		errors.append("%s: only a stone may declare 'stone_effect'" % context)
	var blocks: Dictionary = raw
	for primary: bool in [true, false]:
		var role: String = ItemDefinition.KEY_STONE_PRIMARY if primary else ItemDefinition.KEY_STONE_SECONDARY
		var raw_block: Variant = blocks.get(role, null)
		if raw_block == null:
			continue
		if not (raw_block is Dictionary):
			errors.append("%s: 'stone_effect.%s' must be an object" % [context, role])
			continue
		var block: Dictionary = raw_block
		_check_stone_block(block, primary, "%s stone_effect.%s" % [context, role], errors)


static func _check_stone_block(
	block: Dictionary, primary: bool, context: String, errors: Array[String]
) -> void:
	var op: String = str(block.get(StoneEffect.KEY_OP, "")).strip_edges().to_lower()
	if not StoneEffect.is_op(op):
		errors.append("%s: unknown operator '%s' (expected one of: %s)" % [
			context, op, ", ".join(StoneEffect.OPS)
		])
		return
	var allowed: PackedStringArray = StoneEffect.ops_for(primary)
	if not allowed.has(op):
		errors.append("%s: the %s slot takes %s, not '%s'" % [
			context, "primary" if primary else "support", ", ".join(allowed), op
		])
		return
	if block.has(StoneEffect.KEY_TRIGGER):
		errors.append(
			"%s: a stone never names a 'trigger' - the item owns the beat, and a stone only changes what that beat pays"
			% context
		)
	if block.has(StoneEffect.KEY_CHANCE):
		errors.append("%s: a stone never names a '%s' - the item owns the roll it rides" % [
			context, StoneEffect.KEY_CHANCE
		])
	match op:
		StoneEffect.OP_EMPOWER:
			_check_empower(block, primary, context, errors)
		StoneEffect.OP_TWIST:
			_check_twist(block, context, errors)
		StoneEffect.OP_RIDE:
			_check_payload_block(block, context, errors)
		StoneEffect.OP_ECHO:
			_check_echo_block(block, context, errors)


# The two roles state an empower differently on purpose: the primary block names the multiplier it
# applies, a support block the share it adds. Naming the other role's key is an error, because it
# would be a number the compiler never reads.
static func _check_empower(
	block: Dictionary, primary: bool, context: String, errors: Array[String]
) -> void:
	var key: String = StoneEffect.KEY_SCALE if primary else StoneEffect.KEY_PERCENT
	var other: String = StoneEffect.KEY_PERCENT if primary else StoneEffect.KEY_SCALE
	if block.has(other):
		errors.append("%s: an %s block is sized by '%s', not '%s'" % [
			context, "primary" if primary else "support", key, other
		])
	if not block.has(key):
		errors.append("%s: an empower stone has to name '%s'" % [context, key])
		return
	var amount: float = ModifierKeys.number(block[key], NAN)
	if is_nan(amount) or amount <= 0.0:
		errors.append("%s: '%s' must be greater than 0 (found '%s')" % [
			context, key, str(block[key])
		])


# A twist replaces what the item pays out on the beat it already reacts to, so it is sized by a payload
# and an optional `scale` for the item's own numbers - never by a trigger.
static func _check_twist(block: Dictionary, context: String, errors: Array[String]) -> void:
	_check_payload_block(block, context, errors)
	if not block.has(StoneEffect.KEY_SCALE):
		return
	var factor: float = ModifierKeys.number(block[StoneEffect.KEY_SCALE], NAN)
	if is_nan(factor) or factor <= 1.0:
		errors.append("%s: '%s' must be greater than 1 (found '%s')" % [
			context, StoneEffect.KEY_SCALE, str(block[StoneEffect.KEY_SCALE])
		])


static func _check_echo_block(block: Dictionary, context: String, errors: Array[String]) -> void:
	if not block.has(StoneEffect.KEY_TWICE_PERCENT):
		errors.append("%s: an echo stone has to name '%s'" % [
			context, StoneEffect.KEY_TWICE_PERCENT
		])
		return
	_check_positive_count(block, StoneEffect.KEY_TWICE_PERCENT, context, errors)
	if block.has(StoneEffect.KEY_CAP_PERCENT):
		_check_positive_count(block, StoneEffect.KEY_CAP_PERCENT, context, errors)


# The payload a mechanic or a rider names: an action with an amount, or a growth with a step and a
# ceiling. Every payload is checked against the same rules, so a mechanic and a rider cannot drift.
static func _check_payload_block(
	block: Dictionary, context: String, errors: Array[String]
) -> void:
	if not block.has(StoneEffect.KEY_ACTION):
		errors.append("%s: missing 'action' (expected one of: %s)" % [
			context, ", ".join(StoneEffect.ACTIONS)
		])
		return
	_check_payload(block, StoneEffect.KEY_ACTION, context, errors)
	_check_side(block, context, errors)
	var action: String = str(block[StoneEffect.KEY_ACTION]).strip_edges().to_lower()
	if not GROWTH_ACTIONS.has(action):
		_check_positive_count(block, StoneEffect.KEY_AMOUNT, context, errors)
		return
	_check_positive_count(block, StoneEffect.KEY_STEP, context, errors)
	_check_positive_count(block, StoneEffect.KEY_CAP, context, errors)
	if not block.has(StoneEffect.KEY_STAT):
		return
	var stat: String = str(block[StoneEffect.KEY_STAT]).strip_edges()
	if not StoneEffect.is_stat(stat):
		errors.append("%s: unknown stat '%s' (expected a modifier key, '%s' or '%s')" % [
			context, stat, StoneEffect.STAT_PRIMARY, StoneEffect.STAT_MAX_HP
		])


static func _check_side(block: Dictionary, context: String, errors: Array[String]) -> void:
	if not block.has(StoneEffect.KEY_SIDE):
		return
	var side: String = str(block[StoneEffect.KEY_SIDE]).strip_edges().to_lower()
	if ItemDefinition.SCOPES.has(side):
		return
	errors.append("%s: unknown side '%s' (expected one of: %s)" % [
		context, side, ", ".join(ItemDefinition.SCOPES)
	])


static func _check_trigger(
	block: Dictionary, context: String, errors: Array[String], required: bool = false
) -> void:
	if not block.has(StoneEffect.KEY_TRIGGER):
		if required:
			errors.append("%s: missing 'trigger' (expected one of: %s)" % [
				context, ", ".join(StoneEffect.TRIGGERS)
			])
		return
	var trigger: String = str(block[StoneEffect.KEY_TRIGGER]).strip_edges().to_lower()
	if not StoneEffect.is_trigger(trigger):
		errors.append("%s: unknown trigger '%s' (expected one of: %s)" % [
			context, trigger, ", ".join(StoneEffect.TRIGGERS)
		])


static func _check_chance(block: Dictionary, context: String, errors: Array[String]) -> void:
	if not block.has(StoneEffect.KEY_CHANCE):
		return
	_check_whole_key(block, StoneEffect.KEY_CHANCE, context, errors)
	var chance: int = ModifierKeys.count(block[StoneEffect.KEY_CHANCE])
	if chance < 1 or chance > StoneEffect.MAX_CHANCE_PERCENT:
		errors.append("%s: '%s' must be between 1 and %d (found %d)" % [
			context, StoneEffect.KEY_CHANCE, StoneEffect.MAX_CHANCE_PERCENT, chance
		])


static func _check_positive_count(
	block: Dictionary, key: String, context: String, errors: Array[String]
) -> void:
	if not block.has(key):
		errors.append("%s: missing '%s'" % [context, key])
		return
	if not _is_whole(block[key]):
		errors.append("%s: '%s' must be a whole number (found '%s')" % [context, key, str(block[key])])
		return
	if ModifierKeys.count(block[key]) < 1:
		errors.append("%s: '%s' must be at least 1 (found '%s')" % [context, key, str(block[key])])


# One payload's action has to be something `StoneRunner` can apply, and a status payload has to name
# a status the game ships - an id nothing ticks is a payload that silently does nothing.
static func _check_payload(
	block: Dictionary, key: String, context: String, errors: Array[String]
) -> void:
	var action: String = str(block[key]).strip_edges().to_lower()
	if not StoneEffect.is_action(action):
		errors.append("%s: unknown '%s' '%s' (expected one of: %s)" % [
			context, key, action, ", ".join(StoneEffect.ACTIONS)
		])
		return
	if action != StoneEffect.ACTION_STATUS:
		return
	var status_id: String = str(block.get(StoneEffect.KEY_STATUS, "")).strip_edges()
	if Unit.STATUS_DEFS.has(status_id):
		return
	var known: PackedStringArray = PackedStringArray()
	for raw_id: Variant in Unit.STATUS_DEFS.keys():
		known.append(str(raw_id))
	errors.append("%s: unknown status_id '%s' (expected one of: %s)" % [
		context, status_id, ", ".join(known)
	])


static func _check_whole_key(block: Dictionary, key: String, context: String, errors: Array[String]) -> void:
	if not block.has(key):
		errors.append("%s: missing '%s'" % [context, key])
		return
	if not _is_whole(block[key]):
		errors.append("%s: '%s' must be a whole number (found '%s')" % [context, key, str(block[key])])


# True when a parsed JSON value is a whole number. JSON gives 2 as 2.0, so the tolerance is what
# tells 2.0000001 apart from a typo.
static func _is_whole(value: Variant) -> bool:
	var amount: float = ModifierKeys.number(value, NAN)
	if is_nan(amount):
		return false
	return absf(amount - roundf(amount)) < WHOLE_NUMBER_EPSILON


static func _require_text(entry: Dictionary, key: String, context: String, errors: Array[String]) -> void:
	var raw: Variant = entry.get(key, null)
	if not (raw is String):
		errors.append("%s: missing or non-string '%s' (the item card draws it)" % [context, key])
		return
	var text: String = raw
	if text.strip_edges().is_empty():
		errors.append("%s: '%s' must not be empty" % [context, key])


# A finished item's prose is the sentence its mechanic generates, so an item with a mechanic must
# have one. A fragment's line is its stat row (`+ 1 [icon] damage`), so its prose may be empty.
static func _check_description(entry: Dictionary, context: String, errors: Array[String]) -> void:
	var raw: Variant = entry.get("description", null)
	if not (raw is String):
		errors.append("%s: missing or non-string 'description' (the item card draws it)" % context)
		return
	if not str(raw).strip_edges().is_empty():
		return
	if entry.has(ItemDefinition.KEY_ITEM_EFFECT):
		errors.append(
			"%s: an item with an 'item_effect' needs a 'description' - it is the line the panel draws for that mechanic" % context
		)


static func _check_tier(entry: Dictionary, context: String, errors: Array[String]) -> void:
	var raw: Variant = entry.get("tier", null)
	if not (raw is String):
		errors.append("%s: missing or non-string 'tier' (expected one of: %s)" % [
			context, ", ".join(ItemDefinition.TIERS)
		])
		return
	var tier: String = raw
	if not ItemDefinition.TIERS.has(tier):
		errors.append("%s: unknown tier '%s' (expected one of: %s)" % [
			context, tier, ", ".join(ItemDefinition.TIERS)
		])


static func _check_cost(entry: Dictionary, context: String, errors: Array[String]) -> void:
	if not entry.has("cost"):
		return
	var amount: float = ModifierKeys.number(entry["cost"], NAN)
	if is_nan(amount):
		errors.append("%s: 'cost' must be a number (found '%s')" % [context, str(entry["cost"])])
		return
	if amount < 0.0:
		errors.append("%s: 'cost' must be >= 0 (found %s)" % [context, str(amount)])


static func _check_scope(entry: Dictionary, context: String, errors: Array[String]) -> void:
	var raw: Variant = entry.get("scope", null)
	if raw == null:
		return
	if not (raw is String):
		errors.append("%s: 'scope' must be a string (found %s)" % [context, GameDataValidator.type_name(raw)])
		return
	var scope: String = raw
	if not ItemDefinition.SCOPES.has(scope):
		errors.append("%s: unknown scope '%s' (expected one of: %s)" % [
			context, scope, ", ".join(ItemDefinition.SCOPES)
		])


static func _check_shape(entry: Dictionary, context: String, errors: Array[String]) -> void:
	if not entry.has("shape"):
		return
	var raw: Variant = entry["shape"]
	if not (raw is Array):
		errors.append("%s: 'shape' must be an array of row strings (found %s)" % [
			context, GameDataValidator.type_name(raw)
		])
		return
	var rows: Array = raw
	if rows.is_empty():
		errors.append("%s: 'shape' declares no rows" % context)
		return
	for index: int in rows.size():
		_check_shape_row(str(rows[index]), index, context, errors)
	var shape: ItemShape = ItemShape.from_rows(rows)
	if not shape.is_valid():
		errors.append("%s: 'shape' covers no cell - mark an occupied cell with '%s'" % [
			context, ItemShape.FILLED
		])
		return
	var extent: Vector2i = shape.bounds()
	if extent.x > GridInventory.MAX_DIMENSION or extent.y > GridInventory.MAX_DIMENSION:
		errors.append("%s: 'shape' is %dx%d, larger than the bag's %d-cell limit" % [
			context, extent.x, extent.y, GridInventory.MAX_DIMENSION
		])


static func _check_shape_row(
	row: String,
	index: int,
	context: String,
	errors: Array[String]
) -> void:
	if row.is_empty():
		errors.append("%s: shape row %d is empty (use '%s' for a gap)" % [
			context, index, ItemShape.EMPTY
		])
		return
	for character: String in row:
		if SHAPE_CHARS.has(character):
			continue
		errors.append("%s: shape row %d holds '%s' (only '%s' and '%s' are read)" % [
			context, index, character, ItemShape.FILLED, ItemShape.EMPTY
		])
		return


static func _check_modifiers(
	entry: Dictionary,
	context: String,
	errors: Array[String],
	warnings: Array[String]
) -> int:
	var keys: PackedStringArray = ItemDefinition.modifier_keys()
	var declared: int = 0
	for raw_key: Variant in entry:
		var key: String = str(raw_key)
		if ITEM_TEXT_KEYS.has(key):
			continue
		if not keys.has(key):
			warnings.append("%s: unknown key '%s' (typo? expected one of: %s)" % [
				context, key, ", ".join(keys)
			])
			continue
		declared += 1
		_check_amount(key, entry[raw_key], context, errors, warnings)
	return declared


static func _check_amount(
	key: String,
	raw: Variant,
	context: String,
	errors: Array[String],
	warnings: Array[String]
) -> void:
	if raw is bool:
		errors.append("%s: '%s' must be a number, not a boolean" % [context, key])
		return
	var amount: float = ModifierKeys.number(raw, NAN)
	if is_nan(amount):
		errors.append("%s: '%s' must be a number (found '%s')" % [context, key, str(raw)])
		return
	if key.ends_with(ModifierKeys.KEY_MULTIPLIER):
		if amount <= 0.0:
			errors.append("%s: '%s' must be greater than 0 (found %s) - a zero multiplier immunises the side instead of scaling it" % [context, key, str(amount)])
		return
	if absf(amount - roundf(amount)) > WHOLE_NUMBER_EPSILON:
		errors.append("%s: '%s' must be a whole number (found %s)" % [context, key, str(amount)])
	elif is_zero_approx(amount):
		warnings.append("%s: '%s' is 0 and changes nothing" % [context, key])


static func _check_recipes(
	definitions: Dictionary,
	errors: Array[String]
) -> void:
	for raw_id: Variant in definitions:
		var item_id: String = str(raw_id)
		var raw_entry: Variant = definitions[raw_id]
		if not (raw_entry is Dictionary):
			continue
		var entry: Dictionary = raw_entry
		var ingredients: PackedStringArray = _recipe_ids(entry)
		var tier: String = str(entry.get("tier", ItemDefinition.TIER_COMPONENT))
		_check_recipe_tier(item_id, tier, ingredients, errors)
		for ingredient: String in ingredients:
			if not definitions.has(ingredient):
				errors.append("items.json '%s': recipe names unknown item '%s'" % [item_id, ingredient])


static func _check_recipe_tier(
	item_id: String,
	tier: String,
	ingredients: PackedStringArray,
	errors: Array[String]
) -> void:
	if tier == ItemDefinition.TIER_FINISHED and ingredients.is_empty():
		errors.append("items.json '%s': a finished item needs a non-empty 'recipe'" % item_id)
	if tier == ItemDefinition.TIER_COMPONENT and not ingredients.is_empty():
		errors.append("items.json '%s': a component must not declare a 'recipe'" % item_id)


static func _check_cycles(definitions: Dictionary, errors: Array[String]) -> void:
	for raw_id: Variant in definitions:
		var item_id: String = str(raw_id)
		var path: PackedStringArray = PackedStringArray()
		if _reaches(item_id, item_id, definitions, path):
			errors.append("items.json '%s': recipe cycle (%s)" % [item_id, " -> ".join(path)])
			return


static func _reaches(
	target: String,
	current: String,
	definitions: Dictionary,
	path: PackedStringArray
) -> bool:
	var raw_entry: Variant = definitions.get(current, null)
	if not (raw_entry is Dictionary):
		return false
	var walked: PackedStringArray = path.duplicate()
	walked.append(current)
	var entry: Dictionary = raw_entry
	for ingredient: String in _recipe_ids(entry):
		if ingredient == target:
			return true
		if _reaches(target, ingredient, definitions, walked):
			return true
	return false


static func _recipe_ids(entry: Dictionary) -> PackedStringArray:
	var ingredients: PackedStringArray = PackedStringArray()
	var raw: Variant = entry.get("recipe", null)
	if not (raw is Array):
		return ingredients
	var entries: Array = raw
	for ingredient: Variant in entries:
		if ingredient is String:
			var ingredient_id: String = ingredient
			ingredients.append(ingredient_id.strip_edges())
	return ingredients


# The bag a run starts with: its size has to be drawable and every granted id has to exist. A kit
# that cannot fit is a warning rather than an error - the surplus is stashed, and the player decides
# what to rearrange. A stashed grant costs no cell, so it is not measured against the bag at all.
static func _check_bag(
	config: Dictionary,
	definitions: Dictionary,
	errors: Array[String],
	warnings: Array[String]
) -> void:
	_check_dimension(config, "inventory_width", errors)
	_check_dimension(config, "inventory_height", errors)
	_check_grant_list(config, "starting_items", definitions, errors)
	_check_grant_list(config, "starting_stash", definitions, errors)
	var raw: Variant = config.get("starting_items", null)
	if not (raw is Array):
		return
	var granted: Array = raw
	var cells: int = _starting_cells(granted, definitions)
	var capacity: int = _capacity(config)
	if cells > capacity:
		warnings.append("config.json: the starting items take %d cells but the bag holds %d - they will not all fit" % [
			cells, capacity
		])


static func _check_grant_list(
	config: Dictionary,
	key: String,
	definitions: Dictionary,
	errors: Array[String]
) -> void:
	var raw: Variant = config.get(key, null)
	if raw == null:
		return
	if not (raw is Array):
		errors.append("config.json: '%s' must be an array of item ids" % key)
		return
	var granted: Array = raw
	for index: int in granted.size():
		var context: String = "config.json %s[%d]" % [key, index]
		var entry: Variant = granted[index]
		if not (entry is String):
			errors.append("%s: must be an item id (found %s)" % [context, GameDataValidator.type_name(entry)])
			continue
		var item_id: String = entry
		if item_id.strip_edges().is_empty():
			errors.append("%s: must not be empty" % context)
			continue
		if not definitions.has(item_id):
			errors.append("%s: unknown item '%s' (no entry in items.json)" % [context, item_id])


static func _check_dimension(config: Dictionary, key: String, errors: Array[String]) -> void:
	if not config.has(key):
		return
	var size: float = ModifierKeys.number(config[key], NAN)
	if is_nan(size):
		errors.append("config.json: '%s' must be a number (found '%s')" % [key, str(config[key])])
		return
	if size < 1.0 or size > float(GridInventory.MAX_DIMENSION):
		errors.append("config.json: '%s' must be between 1 and %d (found %s)" % [
			key, GridInventory.MAX_DIMENSION, str(size)
		])


static func _starting_cells(granted: Array, definitions: Dictionary) -> int:
	var cells: int = 0
	for entry: Variant in granted:
		if not (entry is String):
			continue
		var item_id: String = entry
		var raw_definition: Variant = definitions.get(item_id, null)
		if not (raw_definition is Dictionary):
			continue
		var entry_data: Dictionary = raw_definition
		cells += ItemDefinition.from_data(item_id, entry_data).shape.area()
	return cells


static func _capacity(config: Dictionary) -> int:
	return _dimension(config, "inventory_width", GridInventory.DEFAULT_WIDTH) \
		* _dimension(config, "inventory_height", GridInventory.DEFAULT_HEIGHT)


static func _dimension(config: Dictionary, key: String, fallback: int) -> int:
	var size: float = ModifierKeys.number(config.get(key, fallback), float(fallback))
	return clampi(int(size), 1, GridInventory.MAX_DIMENSION)
#endregion
