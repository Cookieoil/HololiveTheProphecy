class_name UnitInspectorVitals
extends VBoxContainer
## The HP / Shield / Moxie block of the unit frame.
##
## One slim HP rail with the numbers drawn over it, the Shield count beside it and the Moxie
## rail underneath: the three numbers a player reads before choosing a card, drawn as rails
## rather than a sentence so they are scanned instead of parsed.
##
## The block is built to the height of the face beside it, so the header keeps no gutter under
## the portrait. Inks are the battlefield's own: green health for the squad and red for the
## wave, blue Shield, purple Moxie. A zero shield draws nothing at all.

#region Constants
const ROW_SEPARATION: int = 3
const HP_BAR_HEIGHT: float = 16.0
const MOXIE_RAIL_HEIGHT: float = 6.0
const CAPTION_FONT_SIZE: int = 11
const MUTED_FONT_SIZE: int = 12
const SHIELD_FONT_SIZE: int = 12
const SHIELD_ICON_SIZE: float = 14.0
## Five quintile marks, so a 20 Moxie gauge reads as five steps instead of twenty hairlines.
const MOXIE_TICKS: int = 5
## Both captions claim one column and both start on its left pixel, so `HP` and `Moxie` sit on
## the same axis as the unit's name above them while the two rails still begin on one column of
## their own. Right-aligning the words instead leaves a hole under the short one.
const CAPTION_WIDTH: float = 38.0
const HP_ALLY_INK: Color = Color(0.3, 0.78, 0.42)
const HP_ENEMY_INK: Color = Color(0.8, 0.32, 0.3)
const HP_LOW_INK: Color = Color(0.86, 0.36, 0.3)
const MOXIE_INK: Color = Color(0.78, 0.49, 1)
## Both readouts end in one slot, so the rails also stop on the same pixel column whether or
## not a Shield chip is on screen - a bar that resizes under a hit is a bar that jumped. Wide
## enough for `20/20` and for a two-digit Shield pill, and no wider: the number ends on the
## frame's right edge, where the close glyph does.
const SLOT_WIDTH: float = 44.0
const KEY_HP: String = "ui.unit_inspector.stat.hp"
const SOURCE_HP: String = "HP"
const KEY_MOXIE: String = "ui.unit_inspector.stat.moxie"
const SOURCE_MOXIE: String = "Moxie"
const KEY_SHIELD: String = "ui.unit_inspector.stat.shield"
const SOURCE_SHIELD: String = "Shield"
const KEY_HP_BODY: String = "ui.unit_inspector.stat.hp_body"
const SOURCE_HP_BODY: String = "Unit health. Defeated at 0."
const KEY_SHIELD_BODY: String = "ui.unit_inspector.stat.shield_body"
const SOURCE_SHIELD_BODY: String = "Absorbs damage before HP."
const KEY_MOXIE_BODY: String = "ui.unit_inspector.stat.moxie_body"
const SOURCE_MOXIE_BODY: String = "Charges the Ultimate. Full at max."
#endregion


class HpBar:
	extends Control
	const BACK: Color = Color(0.05, 0.05, 0.07, 1.0)
	const RIM: Color = Color(1.0, 1.0, 1.0, 0.10)
	const LOW_RATIO: float = 0.3
	var ratio: float = 1.0
	var ink: Color = UnitInspectorVitals.HP_ALLY_INK

	func show_values(current: int, maximum: int, ally: bool) -> void:
		var pool: float = float(maxi(0, maximum))
		ratio = 0.0 if pool <= 0.0 else clampf(float(current) / pool, 0.0, 1.0)
		ink = UnitInspectorVitals.HP_ALLY_INK if ally else UnitInspectorVitals.HP_ENEMY_INK
		if ally and ratio <= LOW_RATIO:
			ink = UnitInspectorVitals.HP_LOW_INK
		queue_redraw()

	func _draw() -> void:
		var width: float = roundf(size.x)
		var height: float = roundf(size.y)
		draw_rect(Rect2(0.0, 0.0, width, height), BACK, true)
		var fill_width: float = roundf(width * ratio)
		if fill_width > 0.0:
			draw_rect(Rect2(0.0, 0.0, fill_width, height), ink, true)
		draw_rect(Rect2(0.0, 0.0, width, 1.0), RIM, true)
		draw_rect(Rect2(0.0, height - 1.0, width, 1.0), RIM, true)


class MoxieRail:
	extends Control
	const TRACK: Color = Color(0.15, 0.12, 0.21, 1.0)
	const TICK: Color = Color(0.0, 0.0, 0.0, 0.55)
	var filled: int = 0
	var total: int = 0

	func show_values(value: int, maximum: int) -> void:
		filled = maxi(0, value)
		total = maxi(0, maximum)
		queue_redraw()

	func _draw() -> void:
		var width: float = roundf(size.x)
		var height: float = roundf(size.y)
		if width <= 0.0 or height <= 0.0:
			return
		draw_rect(Rect2(0.0, 0.0, width, height), TRACK, true)
		if total <= 0:
			return
		var fill_width: float = roundf(width * clampf(float(filled) / float(total), 0.0, 1.0))
		if fill_width > 0.0:
			draw_rect(Rect2(0.0, 0.0, fill_width, height), UnitInspectorVitals.MOXIE_INK, true)
		var step: int = maxi(1, int(ceilf(float(total) / float(UnitInspectorVitals.MOXIE_TICKS))))
		for index: int in range(step, total, step):
			var x: float = roundf(width * float(index) / float(total))
			draw_rect(Rect2(x, 0.0, 1.0, height), TICK, true)


#region Public Variables
var hp_bar: HpBar
var hp_value: Label
var shield_chip: PanelContainer
var shield_value: Label
var shield_icon: TextureRect
var moxie_rail: MoxieRail
var moxie_value: Label
## The `HP` / `Moxie` words, so a proof can read the label a beginner reads.
var captions: Array[Label] = []
#endregion


#region Private Variables
var _tooltip_catalog: TooltipIconCatalog
#endregion


#region Lifecycle Methods
func _init() -> void:
	name = "Vitals"
	add_theme_constant_override("separation", ROW_SEPARATION)
	_build()
#endregion


#region Public Methods
## Hands the block the catalog its Shield glyph resolves through, so the readout and the prose
## that names Shield draw the same picture.
func set_icon_catalog(catalog: TooltipIconCatalog) -> void:
	_tooltip_catalog = catalog
	if shield_icon != null:
		shield_icon.texture = _keyword_icon(_tooltip_catalog, "shield")


## Draws `unit`'s HP, shield and Moxie, and blanks every rail for a null unit.
func show_unit(unit: Unit) -> void:
	if unit == null:
		hp_bar.show_values(0, 0, true)
		hp_value.text = ""
		shield_chip.visible = false
		moxie_rail.show_values(0, 0)
		moxie_value.text = ""
		return
	hp_bar.show_values(unit.current_hp, unit.max_hp, unit.is_ally)
	hp_value.text = "%d/%d" % [unit.current_hp, unit.max_hp]
	shield_chip.visible = unit.shield > 0
	shield_value.text = "+%d" % unit.shield
	moxie_rail.show_values(unit.moxie, unit.max_moxie)
	moxie_value.text = "%d/%d" % [unit.moxie, unit.max_moxie]
	moxie_value.add_theme_color_override(
		"font_color",
		MOXIE_INK if unit.moxie > 0 else UnitInspectorPanel.MUTED_COLOR
	)


## Repaints the captions from the accessibility profile, so a low-vision reader gets the same
## bright ink as the prose beside them instead of a muted label.
func refresh_accessibility() -> void:
	var ink: Color = UnitInspectorPanel.TITLE_COLOR if AccessibilityProfile.high_contrast_text \
		else UnitInspectorPanel.MUTED_COLOR
	for caption: Label in captions:
		caption.add_theme_color_override("font_color", ink)
#endregion


#region Private Methods
# GLYPH: the catalog's own picture for a keyword, falling back to the placeholder art.
static func _keyword_icon(catalog: TooltipIconCatalog, id: String) -> Texture2D:
	if catalog != null:
		var entry: TooltipIconEntry = catalog.find_entry(id)
		if entry != null and entry.icon != null:
			return entry.icon
	return UnitUI.PLACEHOLDER_ICON


func _build() -> void:
	_build_hp_row()
	_build_moxie_row()


func _build_hp_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "HpRow"
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(row)
	row.add_child(_caption("HpCaption", KEY_HP, SOURCE_HP))
	_build_hp_bar(row)
	row.add_child(_build_shield_slot())


func _build_hp_bar(row: HBoxContainer) -> void:
	hp_bar = HpBar.new()
	hp_bar.name = "HpBar"
	hp_bar.custom_minimum_size = Vector2(0.0, HP_BAR_HEIGHT)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hp_bar)

	hp_value = UnitInspectorPanel.styled_label(MUTED_FONT_SIZE, Color.WHITE)
	hp_value.name = "HpValue"
	hp_value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_value.add_theme_constant_override("outline_size", 2)
	hp_value.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.7))
	hp_bar.add_child(hp_value)


func _build_shield_slot() -> HBoxContainer:
	var slot: HBoxContainer = HBoxContainer.new()
	slot.name = "ShieldSlot"
	slot.custom_minimum_size = Vector2(SLOT_WIDTH, 0.0)
	slot.alignment = BoxContainer.ALIGNMENT_END
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(_build_shield_chip())
	return slot


func _build_shield_chip() -> PanelContainer:

	shield_chip = PanelContainer.new()
	shield_chip.name = "ShieldChip"
	shield_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shield_chip.mouse_filter = Control.MOUSE_FILTER_PASS
	shield_chip.tooltip_text = _hint(
		KEY_SHIELD, SOURCE_SHIELD, KEY_SHIELD_BODY, SOURCE_SHIELD_BODY
	)
	shield_chip.set_meta(HudTooltipOverlay.TOOLTIP_ESSENTIAL_META, true)
	shield_chip.theme_type_variation = &"HudInspectorChipShield"

	var shield_row: HBoxContainer = HBoxContainer.new()
	shield_row.add_theme_constant_override("separation", 3)
	shield_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_chip.add_child(shield_row)

	shield_value = UnitInspectorPanel.styled_label(SHIELD_FONT_SIZE, UnitInspectorPanel.SHIELD_INK)
	shield_value.name = "ShieldValue"
	shield_row.add_child(shield_value)

	shield_icon = TextureRect.new()
	shield_icon.name = "ShieldIcon"
	shield_icon.texture = _keyword_icon(_tooltip_catalog, "shield")
	shield_icon.custom_minimum_size = Vector2(SHIELD_ICON_SIZE, SHIELD_ICON_SIZE)
	shield_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shield_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shield_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_row.add_child(shield_icon)
	return shield_chip


func _build_moxie_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "MoxieRow"
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = _hint(KEY_MOXIE, SOURCE_MOXIE, KEY_MOXIE_BODY, SOURCE_MOXIE_BODY)
	row.set_meta(HudTooltipOverlay.TOOLTIP_ESSENTIAL_META, true)
	add_child(row)

	row.add_child(_caption("MoxieCaption", KEY_MOXIE, SOURCE_MOXIE))

	moxie_rail = MoxieRail.new()
	moxie_rail.name = "MoxieRail"
	moxie_rail.custom_minimum_size = Vector2(0.0, MOXIE_RAIL_HEIGHT)
	moxie_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moxie_rail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	moxie_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(moxie_rail)

	moxie_value = UnitInspectorPanel.styled_label(MUTED_FONT_SIZE, MOXIE_INK)
	moxie_value.name = "MoxieValue"
	moxie_value.custom_minimum_size = Vector2(SLOT_WIDTH, 0.0)
	moxie_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	moxie_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	moxie_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(moxie_value)


# CAPTION: the word a beginner needs, on one axis with the name above it and both rails.
func _caption(node_name: String, key: String, source: String) -> Label:
	var caption: Label = UnitInspectorPanel.styled_label(
		CAPTION_FONT_SIZE, UnitInspectorPanel.MUTED_COLOR
	)
	caption.name = node_name
	caption.custom_minimum_size = Vector2(CAPTION_WIDTH, 0.0)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.text = _copy(key, source)
	captions.append(caption)
	return caption


# HINT: `Title\nBody`, the payload HudTooltip draws; a rail that only shows a colour names itself.
static func _hint(
	title_key: String, title_source: String, body_key: String, body_source: String
) -> String:
	return "%s\n%s" % [_copy(title_key, title_source), _copy(body_key, body_source)]


static func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)
#endregion
