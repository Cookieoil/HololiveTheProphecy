class_name InventoryTooltipBuilder
extends RefCounted
## The rich card the hover slab draws for one item - a placed tile, a stash chip or a bench card: the
## item's art beside its name and the icons of the recipe it is built from, the numbers it moves once
## its stones are counted, the composed effect line, and one pip per stone slot.
##
## Split out of the grid, the tray and the window because all three hover the same item and the card
## has to read the same wherever the pointer finds it: one hover surface, one card, one call.

#region Constants
const CARD_WIDTH: float = 300.0
const NAME_FONT_SIZE: int = 13
const BODY_FONT_SIZE: int = 11
const ART_SIZE: Vector2 = Vector2(52.0, 52.0)
const ROW_GAP: int = 6
const PIP_SIZE: float = 14.0
const PIP_GAP: int = 3
const PIP_FILLED: Color = InventoryGridCanvas.STONE_BG
const PIP_EMPTY: Color = Color(0.10, 0.13, 0.17, 1.0)
const PIP_BORDER: Color = InventoryGridCanvas.STONE_BORDER
const PIP_EMPTY_BORDER: Color = Color(0.36, 0.42, 0.50, 0.85)
## The display columns one effect line holds before it breaks: an autowrap label reports its height
## for a zero width, which would stretch the hover slab, so the card wraps the words itself. A wide
## glyph counts two columns, and a token with no space to break on splits at the column edge.
const EFFECT_WRAP_CHARS: int = 42
#endregion

#region Public Methods
## The card for `definition` with `stones` socketed and `bank` as the gain those stones already pay.
static func build(
	definitions: Dictionary,
	definition: ItemDefinition,
	stones: Array[ItemDefinition],
	bank: Dictionary
) -> Control:
	if definition == null:
		return null
	var card: VBoxContainer = VBoxContainer.new()
	card.name = "ItemTooltipCard"
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	card.add_theme_constant_override("separation", ROW_GAP)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_title_row(definitions, definition))
	var numbers: Dictionary = StoneEffect.effective_modifiers(definition, stones, bank)
	if not numbers.is_empty():
		var stats: Control = InventoryItemVisuals.stat_row(numbers)
		stats.name = "ItemTooltipStats"
		card.add_child(stats)
	var effect: String = InventoryItemVisuals.effect_text(definition, stones)
	if not effect.is_empty():
		var effect_label: Label = InventoryItemVisuals.label(
			_wrap_effect(effect), BODY_FONT_SIZE, InventoryItemVisuals.MUTED_COLOR
		)
		effect_label.name = "ItemTooltipEffect"
		card.add_child(effect_label)
	if definition.has_stone_slots():
		card.add_child(_socket_row(definition, stones))
	return card


## The card for one placed or stashed instance, resolved against the bag it sits in.
static func for_instance(
	definitions: Dictionary,
	inventory: GridInventory,
	instance: PlacedItem
) -> Control:
	if instance == null or inventory == null:
		return null
	var definition: ItemDefinition = ItemDefinition.find(definitions, instance.item_id)
	var stones: Array[ItemDefinition] = inventory.socketed_definitions(instance, definitions)
	return build(definitions, definition, stones, instance.socket_gain)
#endregion

#region Private Methods
static func _wrap_effect(text: String) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for paragraph: String in text.split("\n"):
		_wrap_paragraph(paragraph, lines)
	return "\n".join(lines)


static func _wrap_paragraph(paragraph: String, lines: PackedStringArray) -> void:
	var current: String = ""
	var width: int = 0
	for word: String in paragraph.split(" ", false):
		var word_width: int = _display_width(word)
		var gap: int = 1 if not current.is_empty() else 0
		if not current.is_empty() and width + gap + word_width > EFFECT_WRAP_CHARS:
			lines.append(current)
			current = ""
			width = 0
			gap = 0
		if current.is_empty() and word_width > EFFECT_WRAP_CHARS:
			for i: int in word.length():
				var char_width: int = _char_width(word.unicode_at(i))
				if not current.is_empty() and width + char_width > EFFECT_WRAP_CHARS:
					lines.append(current)
					current = ""
					width = 0
				current += word.substr(i, 1)
				width += char_width
			continue
		if gap > 0:
			current += " "
		current += word
		width += gap + word_width
	if not current.is_empty():
		lines.append(current)


static func _display_width(text: String) -> int:
	var width: int = 0
	for i: int in text.length():
		width += _char_width(text.unicode_at(i))
	return width


static func _char_width(code: int) -> int:
	if code < 0x1100:
		return 1
	if (
		code <= 0x115F
		or code == 0x2329 or code == 0x232A
		or (code >= 0x2E80 and code <= 0xA4CF and code != 0x303F)
		or (code >= 0xAC00 and code <= 0xD7A3)
		or (code >= 0xF900 and code <= 0xFAFF)
		or (code >= 0xFE10 and code <= 0xFE19)
		or (code >= 0xFE30 and code <= 0xFE6F)
		or (code >= 0xFF00 and code <= 0xFF60)
		or (code >= 0xFFE0 and code <= 0xFFE6)
		or (code >= 0x1F300 and code <= 0x1FAFF)
		or (code >= 0x20000 and code <= 0x3FFFD)
	):
		return 2
	return 1


static func _title_row(definitions: Dictionary, definition: ItemDefinition) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "ItemTooltipTitle"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", ROW_GAP)
	var art: TextureRect = TextureRect.new()
	art.name = "ItemTooltipArt"
	art.texture = InventoryItemVisuals.tier_art(definition)
	art.modulate = InventoryItemVisuals.tier_art_tint(definition)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = ART_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(art)
	var words: VBoxContainer = VBoxContainer.new()
	words.name = "ItemTooltipWords"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 2)
	var title: Label = InventoryItemVisuals.label(
		definition.display_name, NAME_FONT_SIZE, InventoryItemVisuals.READOUT_COLOR
	)
	title.name = "ItemTooltipName"
	words.add_child(title)
	if not definition.recipe.is_empty():
		var recipe: Control = InventoryItemVisuals.recipe_icon_row(definitions, definition.recipe)
		recipe.name = "ItemTooltipRecipe"
		words.add_child(recipe)
	row.add_child(words)
	return row


static func _socket_row(definition: ItemDefinition, stones: Array[ItemDefinition]) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "ItemTooltipSockets"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", PIP_GAP)
	for slot: int in definition.stone_slots:
		row.add_child(_socket_pip(slot, StoneEffect.stone_at(stones, slot)))
	return row


static func _socket_pip(slot: int, stone: ItemDefinition) -> Control:
	var pip: Panel = Panel.new()
	pip.name = "SocketPip_%d" % slot
	pip.custom_minimum_size = Vector2(PIP_SIZE, PIP_SIZE)
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PIP_FILLED if stone != null else PIP_EMPTY
	box.border_color = PIP_BORDER if stone != null else PIP_EMPTY_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(0)
	pip.add_theme_stylebox_override("panel", box)
	return pip
#endregion
