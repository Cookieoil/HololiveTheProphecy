class_name UnitInspectorVitals
extends VBoxContainer
## The HP / Shield / Moxie block of the docked unit frame.
##
## One filled HP bar with the numbers drawn over it, the shield count beside the bar and the
## Moxie pips underneath: the three numbers a player reads before choosing a card, drawn as
## rails rather than a sentence so they are scanned instead of parsed.
##
## Extracted from `UnitInspectorPanel` for the reason `UnitStatusStrip` was extracted from
## `UnitUI` - the frame keeps the roster and the prose, this block keeps its two drawn rails.

#region Constants
const ROW_SEPARATION: int = 6
const HP_BAR_HEIGHT: float = 22.0
const PIP_HEIGHT: float = 8.0
const BODY_FONT_SIZE: int = 13
const MUTED_FONT_SIZE: int = 12

const KEY_STAT_HP: String = "ui.unit_inspector.stat.hp"
const SOURCE_STAT_HP: String = "HP"
const KEY_SHIELD: String = "ui.keyword.shield.title"
const SOURCE_SHIELD: String = "Shield"
const KEY_MOXIE: String = "ui.keyword.moxie.title"
const SOURCE_MOXIE: String = "Moxie"
#endregion


class HpBar:
	extends Control
	const BACK: Color = Color(0.05, 0.06, 0.08, 1.0)
	const FILL: Color = Color(0.30, 0.78, 0.42, 1.0)
	const FILL_LOW: Color = Color(0.86, 0.36, 0.30, 1.0)
	const SHIELD: Color = Color(0.62, 0.80, 1.0, 1.0)
	const RIM: Color = Color(0.0, 0.0, 0.0, 0.55)
	const LOW_RATIO: float = 0.3
	const SHIELD_MAX_RATIO: float = 0.6
	var ratio: float = 1.0
	var shield_ratio: float = 0.0

	func show_values(current: int, maximum: int, shield: int) -> void:
		var pool: float = float(maxi(0, maximum))
		ratio = 0.0 if pool <= 0.0 else clampf(float(current) / pool, 0.0, 1.0)
		shield_ratio = 0.0 if pool <= 0.0 else clampf(float(shield) / pool, 0.0, SHIELD_MAX_RATIO)
		queue_redraw()

	func _draw() -> void:
		var width: float = roundf(size.x)
		var height: float = roundf(size.y)
		draw_rect(Rect2(0.0, 0.0, width, height), BACK, true)
		var fill_width: float = roundf(width * ratio)
		if fill_width > 0.0:
			var ink: Color = FILL_LOW if ratio <= LOW_RATIO else FILL
			draw_rect(Rect2(0.0, 0.0, fill_width, height), ink, true)
		var shield_width: float = roundf(width * shield_ratio)
		if shield_width > 0.0:
			draw_rect(Rect2(maxf(0.0, width - shield_width), 0.0, shield_width, height), SHIELD, true)
		draw_rect(Rect2(0.0, 0.0, width, 1.0), RIM, true)
		draw_rect(Rect2(0.0, height - 1.0, width, 1.0), RIM, true)


class MoxiePips:
	extends Control
	const FILLED: Color = Color(0.36, 0.64, 1.0, 1.0)
	const EMPTY: Color = Color(0.14, 0.17, 0.23, 1.0)
	const GAP: float = 3.0
	var filled: int = 0
	var total: int = 0

	func show_values(value: int, maximum: int) -> void:
		filled = maxi(0, value)
		total = maxi(0, maximum)
		queue_redraw()

	func _draw() -> void:
		if total <= 0:
			return
		var height: float = roundf(size.y)
		var width: float = roundf((size.x - GAP * float(total - 1)) / float(total))
		if width <= 0.0:
			return
		for index: int in total:
			var x: float = roundf(float(index) * (width + GAP))
			draw_rect(Rect2(x, 0.0, width, height), FILLED if index < filled else EMPTY, true)


#region Public Variables
var hp_bar: HpBar
var hp_value: Label
var shield_label: Label
var pips: MoxiePips
var moxie_value: Label
#endregion


#region Lifecycle Methods
func _init() -> void:
	name = "Vitals"
	add_theme_constant_override("separation", ROW_SEPARATION)
	_build()
#endregion


#region Public Methods
## Draws `unit`'s HP, shield and Moxie, and blanks every rail for a null unit.
func show_unit(unit: Unit) -> void:
	if unit == null:
		hp_bar.show_values(0, 0, 0)
		hp_value.text = ""
		shield_label.text = ""
		pips.show_values(0, 0)
		moxie_value.text = ""
		return
	hp_bar.show_values(unit.current_hp, unit.max_hp, unit.shield)
	hp_value.text = "%d/%d" % [unit.current_hp, unit.max_hp]
	shield_label.text = "%s %d" % [_copy(KEY_SHIELD, SOURCE_SHIELD), unit.shield]
	pips.show_values(unit.moxie, unit.max_moxie)
	moxie_value.text = "%d/%d" % [unit.moxie, unit.max_moxie]
#endregion


#region Private Methods
func _build() -> void:
	var bar_row: HBoxContainer = HBoxContainer.new()
	bar_row.name = "BarRow"
	bar_row.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(bar_row)

	hp_bar = HpBar.new()
	hp_bar.name = "HpBar"
	hp_bar.custom_minimum_size = Vector2(0.0, HP_BAR_HEIGHT)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

	shield_label = UnitInspectorChrome.label(BODY_FONT_SIZE, UnitInspectorChrome.READOUT_COLOR)
	shield_label.name = "ShieldValue"
	shield_label.custom_minimum_size = Vector2(76.0, 0.0)
	shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar_row.add_child(shield_label)

	var pip_row: HBoxContainer = HBoxContainer.new()
	pip_row.name = "MoxieRow"
	pip_row.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(pip_row)

	var caption: Label = UnitInspectorChrome.label(MUTED_FONT_SIZE, UnitInspectorChrome.SECTION_COLOR)
	caption.text = _copy(KEY_MOXIE, SOURCE_MOXIE)
	pip_row.add_child(caption)

	pips = MoxiePips.new()
	pips.name = "MoxiePips"
	pips.custom_minimum_size = Vector2(0.0, PIP_HEIGHT)
	pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip_row.add_child(pips)

	moxie_value = UnitInspectorChrome.label(MUTED_FONT_SIZE, UnitInspectorChrome.READOUT_COLOR)
	moxie_value.name = "MoxieValue"
	moxie_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pip_row.add_child(moxie_value)


static func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)
#endregion
