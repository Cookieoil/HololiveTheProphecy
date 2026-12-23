class_name UnitHpReadout
extends RefCounted
## Owns the numeric HP / shield line above one `UnitUI`'s bar: the `current/max` reading and the
## `+N` shield beside it.
##
## The reading sits *above* the rail instead of on it - the League placement - so no digit is
## read against a bright fill, a tick mark or the silver shield cap, and nothing has to be
## squeezed into the bar to make the number work. The authored glyph still marks shield popups
## (`FloatingCombatText`), where there is room for it.

#region Constants
const FONT_SIZE: int = 12
## SYNC: the bar's silver-white shield cap (UnitHealthBar.SHIELD_FILL), so the reading and the
## segment it reports read as one substance.
const SHIELD_COLOR: Color = Color(0.90, 0.96, 1.0, 1.0)
const HP_COLOR: Color = Color(0.98, 0.99, 1.0, 1.0)
## The same two for a low-vision player: pure ink and a thicker dark outline.
const HP_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)
const SHIELD_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)
const OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.92)
## The outline is drawn outside the glyph, so 12px ink + 2px each side has to fit the row height.
const OUTLINE_SIZE: int = 2
const OUTLINE_SIZE_CONTRAST: int = 3
## The reading floats over the stage art, so a 1px shadow under the outline keeps it crisp on a
## pale sky as well as on the dark town.
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)
const SHADOW_OFFSET: int = 1
#endregion

#region Private Variables
var _row: Control
var _hp_label: Label
var _shield_label: Label
var _last_hp: int = -1
var _last_max: int = -1
var _last_shield: int = -1
#endregion

#region Public Methods
## Hands the readout the row it shows and the labels it writes into. Called from
## `UnitUI._ready()`, once the scene is in the tree.
func bind(row: Control, hp_label: Label, shield_label: Label) -> void:
	_row = row
	_hp_label = hp_label
	_shield_label = shield_label
	_last_hp = -1
	_last_max = -1
	_last_shield = -1
	refresh_accessibility()


## Repaints the readout from the values the bar reports: `hp` and `shield` are the model totals
## behind the rail, so a number is exact on the impact frame while the bar eases underneath it.
## `visible_now` hides the row while the unit shows its death visual, where the bar has already
## shattered.
func refresh(hp: int, max_hp: int, shield: int, visible_now: bool) -> void:
	if _hp_label == null:
		return
	if _row != null and is_instance_valid(_row):
		_row.visible = visible_now
	if hp != _last_hp or max_hp != _last_max:
		_last_hp = hp
		_last_max = max_hp
		_hp_label.text = "%d/%d" % [hp, max_hp]
	if _shield_label == null:
		return
	var shown_shield: int = maxi(0, shield)
	if shown_shield != _last_shield:
		_last_shield = shown_shield
		_shield_label.text = "+%d" % shown_shield
	if is_instance_valid(_shield_label):
		_shield_label.visible = shown_shield > 0


## Repaints the ink from the accessibility profile. The options window calls it after an apply,
## so High-Contrast Text reaches a unit already on screen.
func refresh_accessibility() -> void:
	if _hp_label == null:
		return
	var high_contrast: bool = AccessibilityProfile.high_contrast_text
	var outline: int = OUTLINE_SIZE_CONTRAST if high_contrast else OUTLINE_SIZE
	_style(_hp_label, HP_CONTRAST if high_contrast else HP_COLOR, outline)
	_style(_shield_label, SHIELD_CONTRAST if high_contrast else SHIELD_COLOR, outline)
#endregion

#region Private Methods
func _style(label: Label, ink: Color, outline: int) -> void:
	if label == null:
		return
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	label.add_theme_color_override("font_shadow_color", SHADOW_COLOR)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_constant_override("shadow_offset_x", SHADOW_OFFSET)
	label.add_theme_constant_override("shadow_offset_y", SHADOW_OFFSET)
#endregion
