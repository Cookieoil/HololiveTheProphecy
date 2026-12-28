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
## The size the phrase `+ 4 [icon] damage` is drawn at, in every view that lists a number.
const STAT_FONT_SIZE: int = 11
const RECIPE_GAP: int = 3
## The chip a stashed item wears: its own shape beside its plain name, in a box filled with the
## item's tier tone. The tray draws one per stashed item and the carried piece wears the same chip
## over the tray, so what a player lifts off the tray is what they carry back to it.
const CHIP_HEIGHT: float = 40.0
const CHIP_CELL: float = 8.0
const CHIP_GAP: int = 6
const CHIP_FONT_SIZE: int = 12
## The two stand-ins the whole interface draws while the art pass is pending: the same pair the top
## bar, the status strip and the quick-cast bolts already use, so a tag looks like the rest of it.
const TAG_ART_COMPONENT: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
const TAG_ART_FINISHED: Texture2D = preload("res://Scenes/BattleScene/Assets/icon2.png")
const OK_COLOR: Color = Color(0.45, 0.85, 0.58)
const TITLE_COLOR: Color = UiPalette.TITLE_COLOR
const MUTED_COLOR: Color = UiPalette.SECTION_COLOR
const READOUT_COLOR: Color = UiPalette.READOUT_COLOR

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
	chip.theme_type_variation = _chip_variation(ItemDefinition.find(definitions, item_id))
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


## The fill an item wears: the finished tone for a built item, the warm stone tone for a socketable
## one, the component tone otherwise. Delegated to `InventoryGridCanvas`, which draws the grid with
## the same answer, so a chip and the piece it becomes are never two different colours.
static func fill_for(definitions: Dictionary, item_id: String) -> Color:
	return InventoryGridCanvas.fill_of(ItemDefinition.find(definitions, item_id))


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
	# INPUT: PASS so the overlay resolves a tag tooltip; a tag must not swallow a click.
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


## The numbers an item changes, one tile per stat, in the phrase every inventory view reads them in:
## `+ 4 [icon] damage`. The signed amount leads because it is the thing a player counts, and the name
## is lowercase because it is the unit the number is counted in rather than a title. Wrapped, so a
## long roster of stats never widens the panel it sits in.
static func stat_row(totals: Dictionary) -> Control:
	var row: HFlowContainer = HFlowContainer.new()
	row.name = "StatRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", STAT_ROW_GAP)
	row.add_theme_constant_override("v_separation", STAT_GAP + 3)
	for key: String in _sorted_keys(totals):
		row.add_child(_stat_tile(key, totals[key]))
	return row


## The composed effect line an item and its socket row read as: the compiled mechanic, then a
## stone's own note when the described item is one. Shared by the item panel and the hover card.
static func effect_text(definition: ItemDefinition, stones: Array[ItemDefinition]) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var composed: String = StoneText.describe(definition, stones)
	if not composed.is_empty():
		lines.append(composed)
	if definition != null and definition.is_stone():
		var socketable: String = StoneText.describe_stone(definition)
		if not socketable.is_empty():
			lines.append(socketable)
	return "\n".join(lines)


## The placeholder art an item wears: the finished tone holds the second stand-in, so the two tiers
## stay distinguishable before either word is read.
static func tier_art(definition: ItemDefinition) -> Texture2D:
	if definition != null and definition.tier == ItemDefinition.TIER_FINISHED:
		return TAG_ART_FINISHED
	return TAG_ART_COMPONENT


## The tint that stand-in art is drawn with. The picture itself is the same stand-in for every tier
## until the art pass, so a stone wears the gold of its cells instead: a piece whose home is another
## item's slot must not be drawn as the component it no longer behaves like.
static func tier_art_tint(definition: ItemDefinition) -> Color:
	if definition != null and definition.tier == ItemDefinition.TIER_STONE:
		return InventoryGridCanvas.STONE_BORDER
	return Color.WHITE


## The name a player reads for `item_id`, or the id itself when the run does not carry it.
static func item_name(definitions: Dictionary, item_id: String) -> String:
	var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
	return definition.display_name if definition != null else item_id


## One stat as the phrase a tile draws, for a tooltip or a test: `+ 4 damage`.
static func stat_text(key: String, raw_amount: Variant) -> String:
	return "%s %s" % [stat_amount(key, raw_amount), stat_name(key)]


## The signed amount a stat moves by - `+ 4`, `- 1` - or the ratio a multiplier applies. Every number
## the inventory ships is additive, so a flat amount is a count of the thing and only a multiplier is
## still a scale the status pipeline speaks.
static func stat_amount(key: String, raw_amount: Variant) -> String:
	var amount: float = ModifierKeys.number(raw_amount)
	if key.ends_with(ModifierKeys.KEY_MULTIPLIER):
		return "×%.2f" % amount
	var value: int = roundi(amount)
	return "%s %d" % ["-" if value < 0 else "+", absi(value)]


## What a stat is called in the readout: lowercase, because the phrase reads as a unit (`+ 4 damage`),
## and a key nothing names falls back to the key itself so a hand edit still reads as something.
static func stat_name(key: String) -> String:
	var labels: Array = STAT_LABELS.get(key, [])
	if labels.size() == 2:
		return copy(str(labels[0]), str(labels[1])).to_lower()
	return key.to_lower()


## The stand-in art one stat's bare icon wears. An unknown key falls back to the component stand-in,
## so a hand edit that names a new modifier still draws something.
static func stat_art(key: String) -> Texture2D:
	for prefix: String in STAT_ART:
		if key.begins_with(prefix):
			return STAT_ART[prefix]
	return TAG_ART_COMPONENT


#region Private Methods
static func _chip_variation(definition: ItemDefinition) -> StringName:
	if definition == null:
		return &"HudInventoryChipComponent"
	if definition.tier == ItemDefinition.TIER_STONE:
		return &"HudInventoryChipStone"
	if definition.tier == ItemDefinition.TIER_FINISHED:
		return &"HudInventoryChipFinished"
	return &"HudInventoryChipComponent"


static func _sorted_keys(totals: Dictionary) -> PackedStringArray:
	var keys: Array = totals.keys()
	keys.sort()
	var ordered: PackedStringArray = PackedStringArray()
	for raw_key: Variant in keys:
		ordered.append(str(raw_key))
	return ordered


static func _stat_tile(key: String, raw_amount: Variant) -> Control:
	var tile: HBoxContainer = HBoxContainer.new()
	tile.name = "Stat_%s" % key
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_constant_override("separation", STAT_GAP)
	tile.add_child(label(stat_amount(key, raw_amount), STAT_FONT_SIZE, READOUT_COLOR))
	tile.add_child(tag_icon(stat_art(key), stat_name(key)))
	tile.add_child(label(stat_name(key), STAT_FONT_SIZE, READOUT_COLOR))
	return tile
#endregion

#endregion
