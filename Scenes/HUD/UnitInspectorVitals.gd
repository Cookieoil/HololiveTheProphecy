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
const MUTED_FONT_SIZE: int = 12
const SHIELD_FONT_SIZE: int = 12
const SHIELD_ICON_SIZE: float = 14.0
## Five quintile marks, so a 20 Moxie gauge reads as five steps instead of twenty hairlines.
const MOXIE_TICKS: int = 5
#endregion


class HpBar:
	extends Control
	const BACK: Color = Color(0.05, 0.05, 0.07, 1.0)
	const RIM: Color = Color(1.0, 1.0, 1.0, 0.10)
	const LOW_RATIO: float = 0.3
	var ratio: float = 1.0
	var ink: Color = UnitInspectorChrome.HP_ALLY_INK

	func show_values(current: int, maximum: int, ally: bool) -> void:
		var pool: float = float(maxi(0, maximum))
		ratio = 0.0 if pool <= 0.0 else clampf(float(current) / pool, 0.0, 1.0)
		ink = UnitInspectorChrome.HP_ALLY_INK if ally else UnitInspectorChrome.HP_ENEMY_INK
		if ally and ratio <= LOW_RATIO:
			ink = UnitInspectorChrome.HP_LOW_INK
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
			draw_rect(Rect2(0.0, 0.0, fill_width, height), UnitInspectorChrome.MOXIE_INK, true)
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
		shield_icon.texture = UnitInspectorChrome.keyword_icon(_tooltip_catalog, "shield")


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
		UnitInspectorChrome.MOXIE_INK if unit.moxie > 0 else UnitInspectorChrome.MUTED_COLOR
	)
#endregion


#region Private Methods
func _build() -> void:
	var bar_row: HBoxContainer = HBoxContainer.new()
	bar_row.name = "BarRow"
	bar_row.add_theme_constant_override("separation", 8)
	add_child(bar_row)

	hp_bar = HpBar.new()
	hp_bar.name = "HpBar"
	hp_bar.custom_minimum_size = Vector2(0.0, HP_BAR_HEIGHT)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_child(hp_bar)

	hp_value = UnitInspectorChrome.label(MUTED_FONT_SIZE, Color.WHITE)
	hp_value.name = "HpValue"
	hp_value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_value.add_theme_constant_override("outline_size", 4)
	hp_value.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	hp_bar.add_child(hp_value)

	shield_chip = PanelContainer.new()
	shield_chip.name = "ShieldChip"
	shield_chip.custom_minimum_size = Vector2(52.0, 0.0)
	shield_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shield_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_chip.add_theme_stylebox_override(
		"panel", UnitInspectorChrome.chip_box(UnitInspectorChrome.SHIELD_INK)
	)
	bar_row.add_child(shield_chip)

	var shield_row: HBoxContainer = HBoxContainer.new()
	shield_row.add_theme_constant_override("separation", 3)
	shield_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_chip.add_child(shield_row)

	shield_value = UnitInspectorChrome.label(SHIELD_FONT_SIZE, UnitInspectorChrome.SHIELD_INK)
	shield_value.name = "ShieldValue"
	shield_row.add_child(shield_value)

	shield_icon = TextureRect.new()
	shield_icon.name = "ShieldIcon"
	shield_icon.texture = UnitInspectorChrome.keyword_icon(_tooltip_catalog, "shield")
	shield_icon.custom_minimum_size = Vector2(SHIELD_ICON_SIZE, SHIELD_ICON_SIZE)
	shield_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shield_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shield_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_row.add_child(shield_icon)

	var moxie_row: HBoxContainer = HBoxContainer.new()
	moxie_row.name = "MoxieRow"
	moxie_row.add_theme_constant_override("separation", 8)
	add_child(moxie_row)

	moxie_rail = MoxieRail.new()
	moxie_rail.name = "MoxieRail"
	moxie_rail.custom_minimum_size = Vector2(0.0, MOXIE_RAIL_HEIGHT)
	moxie_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moxie_rail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	moxie_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moxie_row.add_child(moxie_rail)

	moxie_value = UnitInspectorChrome.label(MUTED_FONT_SIZE, UnitInspectorChrome.MOXIE_INK)
	moxie_value.name = "MoxieValue"
	moxie_value.custom_minimum_size = Vector2(46.0, 0.0)
	moxie_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	moxie_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moxie_row.add_child(moxie_value)
#endregion
