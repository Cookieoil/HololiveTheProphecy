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
const NAME_FONT_SIZE: int = 13
const BODY_FONT_SIZE: int = 11
const ROW_SEPARATION: int = 12
const CARD_GAP: int = 8
const BORDER_WIDTH: int = 2
const CORNER_RADIUS: int = 0
## The width the item's stand-in art holds, vertically centred, so every card's text starts at the
## same place no matter what art a row eventually carries. The art is drawn bare: a box around a
## picture was a frame nothing needed, and it read as a click target it never was.
const ART_FRAME: Vector2 = Vector2(52.0, 52.0)
const ART_SIZE: Vector2 = Vector2(44.0, 44.0)
## The Craft button, as the square icon button the top bar's actions wear.
const CRAFT_BUTTON_SIZE: Vector2 = Vector2(36.0, 36.0)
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


## The band title, so the fold that holds the bench can carry it.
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
			InventoryItemVisuals.copy(KEY_EMPTY, SOURCE_EMPTY), BODY_FONT_SIZE,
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
	var ready: bool = _missing_of(entry).is_empty()
	var card: PanelContainer = PanelContainer.new()
	card.name = "Craft_%s" % definition.item_id
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", _card_box(ready))
	# The card says what it is and what it eats in the header a player already reads on the item
	# panel: the name, then the parts as their own icons. A written-out "Built from ..." line was a
	# second vocabulary for the same fact.
	card.tooltip_text = definition.display_name
	card.set_meta(HudTooltipOverlay.TOOLTIP_BUILDER_META, _tooltip_content.bind(definition))
	card.mouse_entered.connect(_on_card_hovered.bind(definition.item_id))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	card.add_child(row)
	row.add_child(_art_frame(definition))
	row.add_child(_card_text(definition))
	row.add_child(_craft_button(definition, ready))
	return card


# The art is a picture at a fixed width and nothing else: no frame, no fill, no border. It is
# centred on the row so the name beside it starts at the same x on every card.
func _art_frame(definition: ItemDefinition) -> Control:
	var frame: PanelContainer = PanelContainer.new()
	frame.name = "Art"
	frame.custom_minimum_size = ART_FRAME
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var art: TextureRect = TextureRect.new()
	art.name = "ArtImage"
	art.texture = InventoryItemVisuals.tier_art(definition)
	art.custom_minimum_size = ART_SIZE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	return frame


# The overview header the slab draws on a hover: the item's name and the bare icons of the parts it
# is built from, in the same order and the same shape as the item panel's own header row.
func _tooltip_content(definition: ItemDefinition) -> Control:
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "BenchTooltipHeader"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", ROW_SEPARATION)
	header.add_child(InventoryItemVisuals.label(
		definition.display_name, HudTooltip.TITLE_FONT_SIZE, InventoryItemVisuals.READOUT_COLOR
	))
	var definitions: Dictionary = state.item_definitions() if state != null else {}
	header.add_child(InventoryItemVisuals.recipe_icon_row(definitions, definition.recipe))
	return header


func _card_text(definition: ItemDefinition) -> Control:
	var text: VBoxContainer = VBoxContainer.new()
	text.name = "Text"
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 4)
	var item_name: Label = InventoryItemVisuals.label(
		definition.display_name, NAME_FONT_SIZE, DebugMenuPopup.READOUT_COLOR
	)
	item_name.name = "Name"
	text.add_child(item_name)
	var stats: Control = InventoryItemVisuals.stat_icon_row(definition.modifiers)
	stats.name = "Stats"
	text.add_child(stats)
	return text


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


# Empties the list. Detached before it is freed, because a hover can land while a card is still
# drawing itself.
func _clear_children() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
#endregion

#region Signal Handlers
func _on_craft_pressed(recipe_id: String) -> void:
	craft_requested.emit(recipe_id)


func _on_card_hovered(item_id: String) -> void:
	item_hovered.emit(item_id)
#endregion
