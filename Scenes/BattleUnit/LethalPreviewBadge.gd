class_name LethalPreviewBadge
extends RefCounted
## The pill a health bar wears while a damage preview is on it.
##
## "-7" says what the hit would take, "LETHAL" says it would end the unit, and a trailing
## "+" says the number is the floor of a skill that still depends on a draw. It is drawn
## on the bar's own canvas above the right end, so the number and the drain it describes
## are read together instead of in two corners of the board.

#region Constants
const HEIGHT: float = 15.0
const PAD_X: float = 5.0
const FONT_SIZE: int = 11
const OUTLINE_SIZE: int = 3
const TOP_GAP: float = 4.0
const LETHAL_FILL: Color = Color(0.86, 0.13, 0.16, 0.96)
const LETHAL_BORDER: Color = Color(1.0, 0.72, 0.70, 0.95)
const DAMAGE_FILL: Color = Color(0.07, 0.08, 0.12, 0.94)
const DAMAGE_BORDER: Color = Color(0.95, 0.55, 0.45, 0.92)
const INK: Color = Color(1.0, 0.95, 0.95, 1.0)
#endregion


#region Public Methods
## The text the badge draws, or "" when the preview takes nothing.
static func label(row: Dictionary) -> String:
	if flag_of(row, "is_lethal"):
		return TranslationLoader.translate_key("ui.combat.preview.lethal", "LETHAL")
	var total: int = _int_of(row, "total_damage")
	if total <= 0:
		return ""
	return "-%d%s" % [total, "+" if flag_of(row, "is_uncertain") else ""]


## Draws the pill above `inner`'s right end. The canvas is the bar, so it clips nothing
## the caller has not already measured.
static func draw(canvas: Control, inner: Rect2, row: Dictionary) -> void:
	var text: String = label(row)
	var font: Font = ThemeDB.fallback_font
	if text.is_empty() or canvas == null or font == null:
		return
	var lethal: bool = flag_of(row, "is_lethal")
	var width: float = font.get_string_size(
		text, HORIZONTAL_ALIGNMENT_CENTER, -1, FONT_SIZE
	).x + PAD_X * 2.0
	var pill := Rect2(
		maxf(inner.position.x, inner.end.x - width),
		inner.position.y - HEIGHT - TOP_GAP,
		width, HEIGHT
	)
	canvas.draw_rect(pill, LETHAL_FILL if lethal else DAMAGE_FILL, true)
	canvas.draw_rect(pill, LETHAL_BORDER if lethal else DAMAGE_BORDER, false, 1.0)
	var baseline: float = pill.position.y + (pill.size.y + FONT_SIZE) * 0.5 - 2.0
	canvas.draw_string(
		font, Vector2(pill.position.x + PAD_X, baseline), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK
	)


## True when `row` carries `key` set to true. Variants are narrowed here rather than
## cast, so a row built by hand in a test can never crash the badge.
static func flag_of(row: Dictionary, key: String) -> bool:
	var raw: Variant = row.get(key, false)
	if raw is bool:
		var flag: bool = raw
		return flag
	return false


static func _int_of(row: Dictionary, key: String) -> int:
	var raw: Variant = row.get(key, 0)
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0
#endregion
