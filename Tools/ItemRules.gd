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
	_require_text(entry, "description", context, errors)
	_check_tier(entry, context, errors)
	_check_cost(entry, context, errors)
	_check_shape(entry, context, errors)
	_check_scope(entry, context, errors)
	var declared: int = _check_modifiers(entry, context, errors, warnings)
	if declared == 0:
		errors.append("%s: declares no modifier (an item that changes nothing is a typo)" % context)


static func _require_text(entry: Dictionary, key: String, context: String, errors: Array[String]) -> void:
	var raw: Variant = entry.get(key, null)
	if not (raw is String):
		errors.append("%s: missing or non-string '%s' (the item card draws it)" % [context, key])
		return
	var text: String = raw
	if text.strip_edges().is_empty():
		errors.append("%s: '%s' must not be empty" % [context, key])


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


# Every declared modifier key, checked against the vocabulary the pipeline reads. Returns how many
# it found, so an entry that changes nothing is reported once rather than twice.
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


# A finished item needs a recipe and a component must not have one, because a component that
# builds out of something would be indistinguishable from a finished item in the window.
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


# One walk per item: a recipe that reaches its own id again can never be built, so the gate
# refuses it rather than letting the craft button promise something it cannot finish.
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


# The bag a run starts with: its size has to be drawable and every granted id has to exist. A
# starting kit that cannot fit is a warning rather than an error - the surplus is stashed, and
# the player is the one who decides what to rearrange. A stashed grant is not measured against the
# bag at all: it opens in the tray, so it costs no cell.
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


# One grant list: every entry has to be a non-empty id the catalogue knows.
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
