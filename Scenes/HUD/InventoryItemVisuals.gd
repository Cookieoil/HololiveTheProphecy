class_name InventoryItemVisuals
extends RefCounted
## The small factories the shared inventory draws its items with: a shape icon, a tag pill, the line
## that says what an item changes, and the words that go with them.
##
## The window and the bench both need these and neither owns them. An item has to look the same in
## the grid, the stash, the inspector and a recipe card, and a second copy of these helpers is
## exactly how those four drift apart.

#region Constants
const BADGE_ALPHA: float = 0.18
const BADGE_PAD: float = 6.0
const CORNER_RADIUS: int = 2
## The square a tag's placeholder icon is drawn in, and the pill's top and bottom breathing room.
const TAG_ICON_SIZE: float = 13.0
const TAG_PAD_V: float = 2.0
const TAG_ICON_NAME: String = "TagIcon"
## The two stand-ins the whole interface draws while the art pass is pending: the same pair the top
## bar, the status strip and the quick-cast bolts already use, so a tag looks like the rest of it.
const TAG_ART_COMPONENT: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
const TAG_ART_FINISHED: Texture2D = preload("res://Scenes/BattleScene/Assets/icon2.png")
const OK_COLOR: Color = Color(0.45, 0.85, 0.58)
const SHORT_COLOR: Color = Color(0.88, 0.55, 0.45)
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const MUTED_COLOR: Color = DebugMenuPopup.SECTION_COLOR

const KEY_TIER_COMPONENT: String = "ui.inventory.tier.component"
const SOURCE_TIER_COMPONENT: String = "Component"
const KEY_TIER_FINISHED: String = "ui.inventory.tier.finished"
const SOURCE_TIER_FINISHED: String = "Finished"
const KEY_SCOPE_ALLIES: String = "ui.inventory.scope.allies"
const SOURCE_SCOPE_ALLIES: String = "Allies"
const KEY_SCOPE_ENEMIES: String = "ui.inventory.scope.enemies"
const SOURCE_SCOPE_ENEMIES: String = "Enemies"

## What each modifier key is called in a summary line, as `[key, english]` so the line reads in the
## player's language while the number stays the number the pipeline uses.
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


## The silhouette of `item_id`, at `cell_size`, turned `rotation` quarter turns.
static func shape_icon(
	definitions: Dictionary, item_id: String, cell_size: float, rotation: int = 0
) -> ItemShapeIcon:
	var icon: ItemShapeIcon = ItemShapeIcon.new()
	icon.name = "Shape"
	var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
	var cells: Array[Vector2i] = []
	if definition != null:
		cells = definition.shape.rotated(rotation).cells
	icon.setup(cells, cell_size, fill_for(definitions, item_id), InventoryGridCanvas.ITEM_BORDER)
	return icon


## The fill an item wears: the finished tone for a built item, the component tone otherwise.
static func fill_for(definitions: Dictionary, item_id: String) -> Color:
	var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
	if definition != null and definition.tier == ItemDefinition.TIER_FINISHED:
		return InventoryGridCanvas.FINISHED_BG
	return InventoryGridCanvas.COMPONENT_BG


## A tinted outline pill carrying a placeholder icon instead of the tag's own word. The tooltip
## holds the name, so the pill still says what it means while the art is a stand-in.
static func icon_badge(art: Texture2D, tint: Color, tooltip: String) -> Control:
	var pill: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(tint.r, tint.g, tint.b, BADGE_ALPHA)
	box.border_color = tint
	box.set_border_width_all(1)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = BADGE_PAD
	box.content_margin_right = BADGE_PAD
	box.content_margin_top = TAG_PAD_V
	box.content_margin_bottom = TAG_PAD_V
	pill.add_theme_stylebox_override("panel", box)
	# PASS: the overlay resolves the tag's tooltip from whatever the pointer is on, and a control
	# that ignored the pointer would never be that - but it must not swallow a click either.
	pill.mouse_filter = Control.MOUSE_FILTER_PASS
	pill.tooltip_text = tooltip
	var icon: TextureRect = TextureRect.new()
	icon.name = TAG_ICON_NAME
	icon.texture = art
	icon.custom_minimum_size = Vector2(TAG_ICON_SIZE, TAG_ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = tint
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(icon)
	return pill


## The placeholder art an item's tier tag draws: the finished tone wears the second stand-in.
static func tier_art(definition: ItemDefinition) -> Texture2D:
	if definition != null and definition.tier == ItemDefinition.TIER_FINISHED:
		return TAG_ART_FINISHED
	return TAG_ART_COMPONENT


## The placeholder art the side tag draws. An item that speaks to the enemies wears the other one,
## so the two pills stay distinguishable before either tint is read.
static func scope_art(definition: ItemDefinition) -> Texture2D:
	if definition != null and definition.scope == ItemDefinition.SCOPE_ENEMIES:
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


## One modifier as the player reads it: a flat amount adds, a multiplier scales.
static func stat_text(key: String, raw_amount: Variant) -> String:
	var labels: Array = STAT_LABELS.get(key, [])
	var shown: String = key
	if labels.size() == 2:
		shown = copy(str(labels[0]), str(labels[1]))
	var amount: float = ModifierKeys.number(raw_amount)
	if key.ends_with(ModifierKeys.KEY_MULTIPLIER):
		return "%s ×%.2f" % [shown, amount]
	return "%s +%d" % [shown, roundi(amount)]


## Every number the squad gets, one pill per modifier, sorted so the line never reorders.
static func stat_parts(totals: Dictionary) -> PackedStringArray:
	var keys: Array = totals.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray()
	for raw_key: Variant in keys:
		parts.append(stat_text(str(raw_key), totals[raw_key]))
	return parts


## Every number an item changes, in one line, sorted so the same item always reads the same way.
static func definition_stats(definition: ItemDefinition) -> String:
	if definition == null:
		return ""
	var keys: Array = definition.modifiers.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray()
	for raw_key: Variant in keys:
		parts.append(stat_text(str(raw_key), definition.modifiers[raw_key]))
	return "   ·   ".join(parts)


## The word an item's tier is read by: Component or Finished.
static func tier_text(definition: ItemDefinition) -> String:
	if definition != null and definition.tier == ItemDefinition.TIER_FINISHED:
		return copy(KEY_TIER_FINISHED, SOURCE_TIER_FINISHED)
	return copy(KEY_TIER_COMPONENT, SOURCE_TIER_COMPONENT)


## Whose numbers the item moves: the squad's or the enemy's.
static func scope_text(definition: ItemDefinition) -> String:
	if definition != null and definition.scope == ItemDefinition.SCOPE_ENEMIES:
		return copy(KEY_SCOPE_ENEMIES, SOURCE_SCOPE_ENEMIES)
	return copy(KEY_SCOPE_ALLIES, SOURCE_SCOPE_ALLIES)


## The tone the side's badge wears: warm for the enemy's numbers, green for the squad's.
static func scope_color(definition: ItemDefinition) -> Color:
	if definition != null and definition.scope == ItemDefinition.SCOPE_ENEMIES:
		return SHORT_COLOR
	return OK_COLOR


## How many of each component a recipe consumes, so a recipe that needs two whetstones says two.
static func required_counts(recipe: PackedStringArray) -> Dictionary:
	var counts: Dictionary = {}
	for ingredient: String in recipe:
		counts[ingredient] = ModifierKeys.count(counts.get(ingredient, 0)) + 1
	return counts
#endregion
