class_name InventoryItemVisuals
extends RefCounted
## The small factories the shared inventory draws its items with: a shape icon, a tag pill, the line
## that says what an item changes, and the words that go with them.
##
## The window and the bench both need these and neither owns them. An item has to look the same in
## the grid, the stash, the inspector and a recipe card, and a second copy of these helpers is
## exactly how those four drift apart.

#region Constants
## The square a tag's icon is drawn in. Big enough to read on its own, with no pill around it:
## the interface shows the item's own art and puts the name on a hover instead of in a label.
const TAG_ICON_SIZE: float = 16.0
const TAG_ICON_NAME: String = "TagIcon"
## The gap between a stat's icon and its number, and between two stats.
const STAT_GAP: int = 3
const STAT_ROW_GAP: int = 10
const RECIPE_GAP: int = 3
## The chip a stashed item wears: its own shape beside its plain name, in a box filled with the
## item's tier tone. The tray draws one per stashed item and the carried piece wears the same chip
## over the tray, so what a player lifts off the tray is what they carry back to it.
const CHIP_HEIGHT: float = 40.0
const CHIP_CELL: float = 8.0
const CHIP_GAP: int = 6
const CHIP_PAD_H: float = 8.0
const CHIP_PAD_V: float = 5.0
const CHIP_FONT_SIZE: int = 12
## The two stand-ins the whole interface draws while the art pass is pending: the same pair the top
## bar, the status strip and the quick-cast bolts already use, so a tag looks like the rest of it.
const TAG_ART_COMPONENT: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
const TAG_ART_FINISHED: Texture2D = preload("res://Scenes/BattleScene/Assets/icon2.png")
const OK_COLOR: Color = Color(0.45, 0.85, 0.58)
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const MUTED_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR

const KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"
const SOURCE_BUILT_FROM: String = "Built from %s"
const KEY_USED_IN: String = "ui.inventory.inspect.used_in"
const SOURCE_USED_IN: String = "Used in %s"

## What each modifier key is called in a summary line, as `[key, english]` so the line reads in the
## player's language while the number stays the number the pipeline uses. `art` is the stand-in its
## bare icon wears until the art pass.
const STAT_LABELS: Dictionary = {
	"damage_dealt_flat": ["ui.inventory.stat.damage", "Damage"],
	"damage_dealt_multiplier": ["ui.inventory.stat.damage", "Damage"],
	"damage_taken_flat": ["ui.inventory.stat.damage_taken", "Damage taken"],
	"damage_taken_multiplier": ["ui.inventory.stat.damage_taken", "Damage taken"],
	"heal_flat": ["ui.inventory.stat.heal", "Healing"],
	"heal_multiplier": ["ui.inventory.stat.heal", "Healing"],
	"shield_flat": ["ui.inventory.stat.shield", "Shield"],
	"shield_multiplier": ["ui.inventory.stat.shield", "Shield"],
}
## The stand-in art one stat's bare icon wears, keyed by the key's prefix.
const STAT_ART: Dictionary = {
	"damage_dealt": TAG_ART_COMPONENT,
	"damage_taken": TAG_ART_FINISHED,
	"heal": TAG_ART_FINISHED,
	"shield": TAG_ART_COMPONENT,
}
#endregion

#region Public Methods
## Interface copy in the player's language, with the English source as the fallback.
static func copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)


## A label that never eats a click aimed past it.
static func label(text: String, font_size: int, color: Color) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", font_size)
	made.add_theme_color_override("font_color", color)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## A label that wraps into the width it is given, so a long description never widens its panel.
static func wrapped_label(text: String, font_size: int, color: Color, node_name: String) -> Label:
	var made: Label = label(text, font_size, color)
	made.name = node_name
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


## The silhouette of `item_id`, at `cell_size`, turned `rotation` quarter turns. `box_cells` reserves
## a fixed box for the drawing, so a one-cell item's silhouette is the same size as a bigger one's.
static func shape_icon(
	definitions: Dictionary,
	item_id: String,
	cell_size: float,
	rotation: int = 0,
	box_cells: Vector2i = Vector2i.ZERO
) -> ItemShapeIcon:
	var icon: ItemShapeIcon = ItemShapeIcon.new()
	icon.name = "Shape"
	var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
	var cells: Array[Vector2i] = []
	if definition != null:
		cells = definition.shape.rotated(rotation).cells
	icon.setup(
		cells, cell_size, fill_for(definitions, item_id), InventoryGridCanvas.ITEM_BORDER, box_cells
	)
	return icon


## A stash chip for `item_id`, ready to be dropped into the tray or hung on the pointer. Display
## only and input-free: the tray wires the press, because a chip in the hand takes no clicks.
static func chip_panel(definitions: Dictionary, item_id: String) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.custom_minimum_size = Vector2(0.0, CHIP_HEIGHT)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", InventoryChrome.chip_box(
		fill_for(definitions, item_id), InventoryGridCanvas.ITEM_BORDER, 0, CHIP_PAD_H, CHIP_PAD_V
	))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Chip"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", CHIP_GAP)
	chip.add_child(row)
	var icon: ItemShapeIcon = shape_icon(definitions, item_id, CHIP_CELL)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var caption: Label = label(item_name(definitions, item_id), CHIP_FONT_SIZE, READOUT_COLOR)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(caption)
	return chip


## The fill an item wears: the finished tone for a built item, the component tone otherwise.
static func fill_for(definitions: Dictionary, item_id: String) -> Color:
	var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
	if definition != null and definition.tier == ItemDefinition.TIER_FINISHED:
		return InventoryGridCanvas.FINISHED_BG
	return InventoryGridCanvas.COMPONENT_BG


## A bare icon with its name on a hover instead of in a pill beside it. The tag's own art is
## untinted, and the words live in `tooltip_text` where the interface's one tooltip node reads them -
## the layout a player already knows from a card's item row.
## @param art     the stand-in art (or the real icon, once the art pass lands)
## @param tooltip the plain name a player reads when the pointer rests on it
static func tag_icon(art: Texture2D, tooltip: String) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = TAG_ICON_NAME
	icon.texture = art
	icon.custom_minimum_size = Vector2(TAG_ICON_SIZE, TAG_ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = Color.WHITE
	# PASS: the overlay resolves a tag's tooltip from whatever the pointer is on, and a control that
	# ignored the pointer would never be that - but a tag must not swallow a click either.
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.tooltip_text = tooltip
	return icon


## The tile an item's recipe wears, in the order the recipe names its parts: `[armour] + [armour]`,
## each carrying that component's own name. A component shows nothing, because it is made of nothing.
static func recipe_icon_row(definitions: Dictionary, item_ids: PackedStringArray) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "RecipeIcons"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", RECIPE_GAP)
	for index: int in item_ids.size():
		if index > 0:
			row.add_child(label("+", 10, MUTED_COLOR))
		row.add_child(tag_icon(tier_art(ItemDefinition.find(definitions, item_ids[index])),
			item_name(definitions, item_ids[index])))
	return row


## The numbers an item changes as bare icons with their values beside them - what a card's stat row
## says without a word of prose. Empty when the item changes nothing.
static func stat_icon_row(totals: Dictionary) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "StatIcons"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", STAT_ROW_GAP)
	var keys: Array = totals.keys()
	keys.sort()
	for raw_key: Variant in keys:
		var key: String = str(raw_key)
		row.add_child(_stat_tile(key, totals[raw_key]))
	return row


## The placeholder art an item wears: the finished tone holds the second stand-in, so the two tiers
## stay distinguishable before either word is read.
static func tier_art(definition: ItemDefinition) -> Texture2D:
	if definition != null and definition.tier == ItemDefinition.TIER_FINISHED:
		return TAG_ART_FINISHED
	return TAG_ART_COMPONENT


## The name a player reads for `item_id`, or the id itself when the run does not carry it.
static func item_name(definitions: Dictionary, item_id: String) -> String:
	var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
	return definition.display_name if definition != null else item_id


## Several item ids as one line - `Whetstone + Whetstone + Banner` - for a recipe or an upgrade.
static func names(definitions: Dictionary, item_ids: PackedStringArray) -> String:
	var named: PackedStringArray = PackedStringArray()
	for item_id: String in item_ids:
		named.append(item_name(definitions, item_id))
	return " + ".join(named)


## One modifier as the player reads it. Every number the inventory ships is additive, so it reads as
## a signed amount: `+3`, or `-1` for a value that makes the squad take less.
static func stat_text(key: String, raw_amount: Variant) -> String:
	var labels: Array = STAT_LABELS.get(key, [])
	var shown: String = key
	if labels.size() == 2:
		shown = copy(str(labels[0]), str(labels[1]))
	var amount: float = ModifierKeys.number(raw_amount)
	if key.ends_with(ModifierKeys.KEY_MULTIPLIER):
		return "%s ×%.2f" % [shown, amount]
	return "%s %+d" % [shown, roundi(amount)]


## Every number the squad gets, one pill per modifier, sorted so the line never reorders.
static func stat_parts(totals: Dictionary) -> PackedStringArray:
	var keys: Array = totals.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray()
	for raw_key: Variant in keys:
		parts.append(stat_text(str(raw_key), totals[raw_key]))
	return parts


## What the item is made of, or what it is a part of: the recipe relation is the one thing a player
## choosing between two components needs and the cards cannot show.
static func recipe_text(definitions: Dictionary, definition: ItemDefinition) -> String:
	if definition == null:
		return ""
	if not definition.recipe.is_empty():
		return copy(KEY_BUILT_FROM, SOURCE_BUILT_FROM) % names(definitions, definition.recipe)
	var users: PackedStringArray = PackedStringArray()
	var ids: Array = definitions.keys()
	ids.sort()
	for raw_id: Variant in ids:
		var other: ItemDefinition = ItemDefinition.find(definitions, str(raw_id))
		if other != null and other.recipe.has(definition.item_id):
			users.append(str(raw_id))
	if users.is_empty():
		return ""
	return copy(KEY_USED_IN, SOURCE_USED_IN) % names(definitions, users)


## The proc the item actually resolves - "Single attacks have a 30 percent chance to inflict 2 Gloom
## and grant 1 Regeneration." - with every stone socketed in it folded in. Rewritten on every read,
## so a socket changes the sentence the player is looking at.
static func proc_text(definitions: Dictionary, definition: ItemDefinition, stones: Array[PlacedItem]) -> String:
	return ItemProcResolver.sentence(ItemProcResolver.resolve(definition, stones, definitions))


#region Private Methods
# One stat as a bare icon and its number, with the stat's own name in the icon's tooltip. A flat
# amount reads as the signed number it is; a multiplier stays a scale for the status pipeline, which
# still speaks that vocabulary even though no shipped item does.
static func _stat_tile(key: String, raw_amount: Variant) -> Control:
	var tile: HBoxContainer = HBoxContainer.new()
	tile.name = "Stat_%s" % key
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_constant_override("separation", STAT_GAP)
	var labels: Array = STAT_LABELS.get(key, [])
	var shown: String = key
	if labels.size() == 2:
		shown = copy(str(labels[0]), str(labels[1]))
	tile.add_child(tag_icon(stat_art(key), shown))
	var amount: float = ModifierKeys.number(raw_amount)
	var value: String = "×%.2f" % amount if key.ends_with(ModifierKeys.KEY_MULTIPLIER) else "%+d" % roundi(amount)
	tile.add_child(label(value, 10, READOUT_COLOR))
	return tile


## The stand-in art one stat's bare icon wears. An unknown key falls back to the component stand-in,
## so a hand edit that names a new modifier still draws something.
static func stat_art(key: String) -> Texture2D:
	for prefix: String in STAT_ART:
		if key.begins_with(prefix):
			return STAT_ART[prefix]
	return TAG_ART_COMPONENT
#endregion

#endregion
