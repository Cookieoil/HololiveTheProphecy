class_name InventoryBenchView
extends VBoxContainer
## The crafting bench: one card per recipe, the ones the bag already pays for first.
##
## Split out of the bag window because the list is where most of the rule lives - what is
## craftable, which parts are short, and what order those two are read in - and the window is
## already the part that owns the grid, the stash and the inspector.
##
## Read-only towards the run: it says what it would build and emits `craft_requested`, and the
## window is what calls down into `GameState`, exactly like every other view in this UI.

#region Signals
## The player pressed a recipe's Craft button. Nothing has been built yet.
signal craft_requested(recipe_id: String)
## The pointer entered a recipe card, so the window can describe that item.
signal item_hovered(item_id: String)
#endregion

#region Constants
const NAME_FONT_SIZE: int = 12
const SMALL_FONT_SIZE: int = 10
const ROW_SEPARATION: int = 8
const CARD_GAP: int = 6
const BORDER_WIDTH: int = 2
const CORNER_RADIUS: int = 0
const RECIPE_CELL: float = 6.0
## One ingredient's framed silhouette: a cell big enough to name the shape it is, small enough that
## a three-part recipe still fits beside the item's name.
const INGREDIENT_CELL: float = 5.0
const INGREDIENT_PAD: int = 2
const INGREDIENT_GAP: int = 4
## An ingredient the bag does not own yet: dimmed rather than hidden, so the shape of what is still
## missing is on the card and the one that is in the bag is the one that stands out.
const INGREDIENT_MISSING_ALPHA: float = 0.4
## The readout the hovered ingredient is repeated in, at the right of the card.
const PREVIEW_CELL: float = 9.0
## The Craft button, as the square icon button the top bar's actions wear.
const CRAFT_BUTTON_SIZE: Vector2 = Vector2(30.0, 30.0)
const CARD_BG: Color = Color(0.105, 0.135, 0.185, 1.0)
const CARD_BG_READY: Color = Color(0.125, 0.205, 0.215, 1.0)
const CARD_BORDER_READY: Color = Color(0.34, 0.62, 0.80, 0.9)
const CARD_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)

const KEY_TITLE: String = "ui.inventory.craft.title"
const SOURCE_TITLE: String = "CRAFTING"
const KEY_ACTION: String = "ui.inventory.craft.action"
const SOURCE_ACTION: String = "Craft"
const KEY_EMPTY: String = "ui.inventory.craft.empty"
const SOURCE_EMPTY: String = "No recipes yet - the inventory has no finished item to build."
const KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"
const SOURCE_BUILT_FROM: String = "Built from %s"
#endregion

#region Public Variables
## The run whose bag is being read. Set by `setup`.
var state: GameState
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "InventoryBenchView"
	add_theme_constant_override("separation", CARD_GAP)
#endregion

#region Public Methods
## Binds the bench to `run` and draws its cards.
func setup(run: GameState) -> void:
	state = run
	refresh()


## The band title. Which recipes are payable is read off the cards' own lit ingredient icons
## (`InventoryItemVisuals.OK_COLOR` on a part the bag pays for, dimmed otherwise), so a count in the
## header would be the same answer said twice.
func title_text() -> String:
	return InventoryItemVisuals.copy(KEY_TITLE, SOURCE_TITLE)


## The recipes as drawn, top to bottom, so a test can read the order back.
func recipe_ids() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for entry: Dictionary in _rows():
		ids.append(str(entry.get("id", "")))
	return ids


## The Craft button of one recipe, so tooling can press the real one instead of calling the handler.
func craft_button(recipe_id: String) -> Button:
	var card: Node = get_node_or_null("Craft_%s" % recipe_id)
	if card == null:
		return null
	return card.get_node_or_null("Row/CraftButton_%s" % recipe_id) as Button


## Redraws every card from the run's bag.
func refresh() -> void:
	_clear_children()
	if state == null:
		return
	var rows: Array[Dictionary] = _rows()
	if rows.is_empty():
		add_child(InventoryItemVisuals.wrapped_label(
			InventoryItemVisuals.copy(KEY_EMPTY, SOURCE_EMPTY), SMALL_FONT_SIZE,
			InventoryItemVisuals.MUTED_COLOR, "BenchEmpty"
		))
		return
	for entry: Dictionary in rows:
		add_child(_card(entry))
#endregion

#region Private Methods
func _rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if state == null:
		return rows
	var definitions: Dictionary = state.item_definitions()
	for raw_id: Variant in definitions.keys():
		var definition: ItemDefinition = state.item_definition(str(raw_id))
		if definition == null or definition.recipe.is_empty():
			continue
		var missing: PackedStringArray = state.inventory.missing_components(definition.item_id, definitions)
		rows.append({"definition": definition, "missing": missing, "id": definition.item_id})
	rows.sort_custom(_sorts_before)
	return rows


# Ready first, then the recipe that needs the fewest parts, then by name: the list answers "what
# can I build now" at its top and "what am I closest to" right under it.
func _sorts_before(a: Dictionary, b: Dictionary) -> bool:
	var left: PackedStringArray = _missing_of(a)
	var right: PackedStringArray = _missing_of(b)
	if left.size() != right.size():
		return left.size() < right.size()
	return str(a.get("id", "")) < str(b.get("id", ""))


func _missing_of(entry: Dictionary) -> PackedStringArray:
	var raw: Variant = entry.get("missing", null)
	if raw is PackedStringArray:
		var missing: PackedStringArray = raw
		return missing
	return PackedStringArray()


func _definition_of(entry: Dictionary) -> ItemDefinition:
	var raw: Variant = entry.get("definition", null)
	if raw is ItemDefinition:
		var definition: ItemDefinition = raw
		return definition
	return null


func _card(entry: Dictionary) -> Control:
	var definition: ItemDefinition = _definition_of(entry)
	if definition == null:
		return null
	var missing: PackedStringArray = _missing_of(entry)
	var ready: bool = missing.is_empty()
	var card: PanelContainer = PanelContainer.new()
	card.name = "Craft_%s" % definition.item_id
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", _card_box(ready))
	card.mouse_entered.connect(_on_card_hovered.bind(definition.item_id))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	card.add_child(row)
	row.add_child(InventoryItemVisuals.shape_icon(state.item_definitions(), definition.item_id, RECIPE_CELL))
	# The readout sits between the text and the button, so a hovered ingredient is repeated where the
	# eye already is and at a size the whole shape reads at - the small icon only says which is which.
	var readout: HBoxContainer = _ingredient_readout()
	row.add_child(_card_text(definition, readout))
	row.add_child(readout)
	row.add_child(_craft_button(definition, ready))
	return card


func _card_text(definition: ItemDefinition, readout: HBoxContainer) -> Control:
	var text: VBoxContainer = VBoxContainer.new()
	text.name = "Text"
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	var title: HBoxContainer = HBoxContainer.new()
	title.name = "Title"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", 6)
	title.add_child(InventoryItemVisuals.label(
		definition.display_name, NAME_FONT_SIZE, DebugMenuPopup.READOUT_COLOR
	))
	title.add_child(_ingredient_icons(definition, readout))
	text.add_child(title)
	var stats: Control = InventoryItemVisuals.stat_icon_row(definition.modifiers)
	stats.name = "Stats"
	text.add_child(stats)
	return text


# One framed silhouette per part the recipe eats, in recipe order, lit when the bag already pays for
# that copy: a recipe that cannot be built says which part is short by which shape is dimmed, which
# is why the card needs no "owned/needed" line under it.
func _ingredient_icons(definition: ItemDefinition, readout: HBoxContainer) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Ingredients"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", INGREDIENT_GAP)
	var definitions: Dictionary = state.item_definitions()
	var remaining: Dictionary = state.inventory.owned_counts()
	for ingredient: String in definition.recipe:
		var available: int = ModifierKeys.count(remaining.get(ingredient, 0))
		if available > 0:
			remaining[ingredient] = available - 1
		row.add_child(_ingredient_icon(definitions, ingredient, available > 0, readout))
	return row


func _ingredient_icon(
	definitions: Dictionary, item_id: String, paid: bool, readout: HBoxContainer
) -> Control:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "Ingredient_%s" % item_id
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chip.add_theme_stylebox_override("panel", _ingredient_box(paid))
	chip.tooltip_text = InventoryItemVisuals.item_name(definitions, item_id)
	var icon: ItemShapeIcon = InventoryItemVisuals.shape_icon(definitions, item_id, INGREDIENT_CELL)
	icon.modulate = Color.WHITE if paid else Color(1.0, 1.0, 1.0, INGREDIENT_MISSING_ALPHA)
	chip.add_child(icon)
	chip.mouse_entered.connect(_on_ingredient_hovered.bind(definitions, item_id, readout))
	chip.mouse_exited.connect(_on_ingredient_unhovered.bind(readout))
	return chip


func _ingredient_box(paid: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CARD_BG
	box.border_color = InventoryItemVisuals.OK_COLOR if paid else CARD_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(INGREDIENT_PAD)
	box.content_margin_right = float(INGREDIENT_PAD)
	box.content_margin_top = float(INGREDIENT_PAD)
	box.content_margin_bottom = float(INGREDIENT_PAD)
	return box


# The slot a hovered part is repeated in: the part's own shape, larger, then its name.
func _ingredient_readout() -> HBoxContainer:
	var readout: HBoxContainer = HBoxContainer.new()
	readout.name = "IngredientReadout"
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.add_theme_constant_override("separation", 6)
	readout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return readout


func _craft_button(definition: ItemDefinition, ready: bool) -> Button:
	var button: Button = Button.new()
	button.name = "CraftButton_%s" % definition.item_id
	# An icon button with no label, the square shape the top bar's actions wear: the card is already
	# narrow, and what the button does is its tooltip.
	button.icon = InventoryItemVisuals.tier_art(definition)
	button.expand_icon = true
	button.custom_minimum_size = CRAFT_BUTTON_SIZE
	button.tooltip_text = InventoryItemVisuals.copy(KEY_ACTION, SOURCE_ACTION)
	button.disabled = not ready
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ready else Control.CURSOR_ARROW
	button.pressed.connect(_on_craft_pressed.bind(definition.item_id))
	return button


# A card wears the accent down its leading edge once every part is in the bag, so the list reads as
# "these are the ones you can build" before a single button is read.
func _card_box(ready: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CARD_BG_READY if ready else CARD_BG
	box.border_color = CARD_BORDER_READY if ready else CARD_BORDER
	box.border_width_left = BORDER_WIDTH if ready else 1
	box.border_width_right = 1
	box.border_width_top = 1
	box.border_width_bottom = 1
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(ROW_SEPARATION)
	box.content_margin_right = float(ROW_SEPARATION)
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box


func _clear_children() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


# Empties one row of the card. Detached before it is freed, because a hover can land while the row
# is still drawing itself.
func _clear(node: Node) -> void:
	if node == null:
		return
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()
#endregion

#region Signal Handlers
func _on_craft_pressed(recipe_id: String) -> void:
	craft_requested.emit(recipe_id)


func _on_card_hovered(item_id: String) -> void:
	item_hovered.emit(item_id)


# A part is repeated beside the pointer's own card, bigger than the chip it came from: the chip only
# carries the shape at a readable-at-a-glance size, and a part the player cannot identify is a part
# they will not go and buy.
func _on_ingredient_hovered(
	definitions: Dictionary, item_id: String, readout: HBoxContainer
) -> void:
	_clear(readout)
	if readout == null:
		return
	var icon: ItemShapeIcon = InventoryItemVisuals.shape_icon(definitions, item_id, PREVIEW_CELL)
	icon.name = "ReadoutIcon"
	readout.add_child(icon)
	var part_name: Label = InventoryItemVisuals.label(
		InventoryItemVisuals.item_name(definitions, item_id), SMALL_FONT_SIZE,
		DebugMenuPopup.READOUT_COLOR
	)
	part_name.name = "ReadoutName"
	part_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	part_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	readout.add_child(part_name)


func _on_ingredient_unhovered(readout: HBoxContainer) -> void:
	_clear(readout)
#endregion
