class_name FloatingCombatText
extends RefCounted
## Owns the signed numbers that pop off one `UnitUI` when its HP or shield moves: the damage
## taken on the impact frame, the HP healed, the shield gained and the shield lost or absorbed.
##
## Extracted from `Scenes/BattleUnit/UnitUI.gd` the way `UnitHealthBar` and
## `UnitStatusStrip` are, so the unit widget keeps the scene and its wiring while every
## popup - its copy, colour, shield glyph, scale punch and rise - lives in one place. It is
## handed the layer to draw on and the portrait to rise above, binds itself to the unit's
## heal and shield signals, and never walks up the tree.

#region Constants
## The four readings a popup has, named the way the unit widget reports a delta.
const KIND_DAMAGE: String = "damage"
const KIND_HEAL: String = "heal"
const KIND_SHIELD_GAIN: String = "shield_gain"
const KIND_SHIELD_LOSS: String = "shield_loss"

## Larger than the 12px HP plate beside the bar: the popup is the momentary answer to "how
## much", and it has to read at a glance while the bar is still draining.
const FONT_SIZE: int = 16
const HEAVY_FONT_SIZE: int = 20
const SMALL_FONT_SIZE: int = 13
const OUTLINE_SIZE: int = 4
const OUTLINE_SIZE_SMALL: int = 3
const OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.92)
const DAMAGE_COLOR: Color = Color(1.0, 0.44, 0.38, 1.0)
const HEAL_COLOR: Color = Color(0.52, 0.96, 0.56, 1.0)
## SYNC: the same silver shield ink the bar cap and the reading use (UnitHealthBar.SHIELD_FILL).
const SHIELD_GAIN_COLOR: Color = Color(0.88, 0.95, 1.0, 1.0)
const SHIELD_LOSS_COLOR: Color = Color(0.66, 0.80, 0.92, 1.0)
const HIGH_CONTRAST_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)
## A hit worth this share of the target's max HP reads heavier than a chip.
const HEAVY_SHARE: float = 0.25

## How far a number travels while it holds and fades, in canvas pixels.
const RISE_HEIGHT: float = 34.0
const RISE_TIME: float = 0.5
const HOLD_TIME: float = 0.55
const FADE_TIME: float = 0.35
const POP_TIME: float = 0.1
const POP_SCALE: float = 1.35
## The bounded slots consecutive popups take around the portrait: two rows of three, so a
## burst stays on the unit instead of drifting off one edge.
const FAN_OFFSETS: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(-40.0, 0.0), Vector2(40.0, 0.0),
	Vector2(-20.0, -26.0), Vector2(20.0, -26.0),
]
## Side of the square glyph slot a shield reading carries, as a multiple of its font size.
const GLYPH_HEIGHT_RATIO: float = 1.2
#endregion

#region Private Variables
var _layer: Control
var _anchor: Control
var _bound_unit: Unit
var _icon: Texture2D = null
var _live: int = 0
var _spawn_seq: int = 0
# OWN: a tween outliving its popup would still run the callback and decrement a new burst's count.
var _tweens: Array[Tween] = []
#endregion

#region Public Methods
## Hands the popups the layer they draw on and the widget they rise above. Called from
## `UnitUI._ready()`, once the scene is in the tree.
func bind(layer: Control, anchor: Control) -> void:
	_layer = layer
	_anchor = anchor
	_live = 0
	_spawn_seq = 0


## Sets the authored glyph a shield reading carries beside its number. A null texture leaves
## the signed number on its own, so a missing asset never pops an empty square.
func set_icon(icon: Texture2D) -> void:
	_icon = icon


## Points the popups at `target`'s heal and shield signals, dropping the previous unit's
## listeners and any number it still had in flight.
func bind_unit(target: Unit) -> void:
	_disconnect_bound_unit()
	_bound_unit = target
	clear()
	if _bound_unit == null:
		return
	if not _bound_unit.hp_restored.is_connected(on_healed):
		_bound_unit.hp_restored.connect(on_healed)
	if not _bound_unit.shield_added.is_connected(on_shield_gained):
		_bound_unit.shield_added.connect(on_shield_gained)
	if not _bound_unit.shield_removed.is_connected(on_shield_reduced):
		_bound_unit.shield_removed.connect(on_shield_reduced)


## Frees every popup still on screen and restarts the fan, so a rebound widget starts clean.
func clear() -> void:
	_live = 0
	_spawn_seq = 0
	for tween: Tween in _tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_tweens.clear()
	if _layer == null or not is_instance_valid(_layer):
		return
	for child: Node in _layer.get_children():
		child.queue_free()


## Pops a hit on the frame the bar drops it: the HP lost as damage and the shield that
## absorbed part of it, sized heavier when the hit took a quarter of the unit or more.
func on_hit_landed(hp_lost: int, shield_lost: int, max_hp: int) -> void:
	if hp_lost > 0:
		spawn(KIND_DAMAGE, hp_lost, float(hp_lost) >= float(maxi(1, max_hp)) * HEAVY_SHARE)
	if shield_lost > 0:
		spawn(KIND_SHIELD_LOSS, shield_lost)


## Pops the HP `Unit.heal()` actually restored.
func on_healed(amount: int) -> void:
	spawn(KIND_HEAL, amount)


## Pops the shield `Unit.gain_shield()` actually added.
func on_shield_gained(amount: int) -> void:
	spawn(KIND_SHIELD_GAIN, amount)


## Pops the shield a card or skill removed directly; a round-end expiry never calls this.
func on_shield_reduced(amount: int) -> void:
	spawn(KIND_SHIELD_LOSS, amount)


## Pops one signed number for a positive `amount`: `kind` is one of the KIND_* ids. Returns
## false without spawning when there is nothing to show or no layer to draw on.
func spawn(kind: String, amount: int, heavy: bool = false) -> bool:
	if amount <= 0 or _layer == null or _anchor == null:
		return false
	if not is_instance_valid(_layer) or not is_instance_valid(_anchor):
		return false
	if not _layer.is_inside_tree() or not _anchor.is_inside_tree():
		return false
	# FAN: a lone reading lands dead centre; slots only spread the numbers of one burst.
	if _live == 0:
		_spawn_seq = 0
	var popup: Control = _make_popup(kind, amount, heavy)
	var fan: Vector2 = FAN_OFFSETS[_spawn_seq % FAN_OFFSETS.size()]
	_spawn_seq += 1
	_layer.add_child(popup)
	popup.reset_size()
	popup.position = _spawn_position(popup, fan)
	popup.pivot_offset = popup.size * 0.5
	_live += 1
	_animate(popup, kind, fan)
	return true


## The signed copy one popup prints: a gain carries a plus, a loss a minus.
static func signed_text(kind: String, amount: int) -> String:
	var gain: bool = kind == KIND_HEAL or kind == KIND_SHIELD_GAIN
	return ("+%d" if gain else "-%d") % amount


## Whether a reading is about shield, so its popup carries the shield glyph beside the number.
static func is_shield_kind(kind: String) -> bool:
	return kind == KIND_SHIELD_GAIN or kind == KIND_SHIELD_LOSS


## The ink one popup uses, lifted to one white for a high-contrast reader; the sign and the
## shield glyph keep the kinds apart without colour.
static func color_for(kind: String) -> Color:
	if AccessibilityProfile.high_contrast_text:
		return HIGH_CONTRAST_COLOR
	match kind:
		KIND_HEAL:
			return HEAL_COLOR
		KIND_SHIELD_GAIN:
			return SHIELD_GAIN_COLOR
		KIND_SHIELD_LOSS:
			return SHIELD_LOSS_COLOR
		_:
			return DAMAGE_COLOR
#endregion

#region Private Methods
func _disconnect_bound_unit() -> void:
	if _bound_unit == null:
		return
	if _bound_unit.hp_restored.is_connected(on_healed):
		_bound_unit.hp_restored.disconnect(on_healed)
	if _bound_unit.shield_added.is_connected(on_shield_gained):
		_bound_unit.shield_added.disconnect(on_shield_gained)
	if _bound_unit.shield_removed.is_connected(on_shield_reduced):
		_bound_unit.shield_removed.disconnect(on_shield_reduced)
	_bound_unit = null


func _make_popup(kind: String, amount: int, heavy: bool) -> Control:
	var ink: Color = color_for(kind)
	var font_size: int = _font_size(kind, heavy)
	var label: Label = _make_label(signed_text(kind, amount), font_size, ink)
	if not is_shield_kind(kind) or _icon == null:
		return label
	var row := HBoxContainer.new()
	row.name = "CombatText"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	row.add_child(_make_glyph(font_size, ink))
	row.add_child(label)
	return row


func _make_label(text: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.name = "Number"
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	label.add_theme_constant_override(
		"outline_size", OUTLINE_SIZE if font_size >= FONT_SIZE else OUTLINE_SIZE_SMALL
	)
	return label


func _make_glyph(font_size: int, ink: Color) -> TextureRect:
	var glyph := TextureRect.new()
	glyph.name = "ShieldGlyph"
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.texture = _icon
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.modulate = ink
	var side: float = float(font_size) * GLYPH_HEIGHT_RATIO
	glyph.custom_minimum_size = Vector2(side, side)
	return glyph


func _font_size(kind: String, heavy: bool) -> int:
	if kind == KIND_DAMAGE and heavy:
		return HEAVY_FONT_SIZE
	if kind == KIND_SHIELD_LOSS:
		return SMALL_FONT_SIZE
	return FONT_SIZE


func _spawn_position(popup: Control, fan: Vector2) -> Vector2:
	var anchor_rect: Rect2 = _anchor.get_global_rect()
	var to_local: Transform2D = _layer.get_global_transform().affine_inverse()
	# ANCHOR: over the portrait's crown, so a number never lands across the character's face.
	var centre: Vector2 = Vector2(
		anchor_rect.get_center().x,
		anchor_rect.position.y + anchor_rect.size.y * 0.15
	)
	var local_centre: Vector2 = to_local * centre
	return Vector2(
		local_centre.x - popup.size.x * 0.5 + fan.x,
		local_centre.y - popup.size.y * 0.5 + fan.y
	)


func _animate(popup: Control, kind: String, fan: Vector2) -> void:
	var rise_time: float = AccessibilityProfile.motion_duration(RISE_TIME)
	var hold_time: float = BattleSpeedProfile.scale_delay(HOLD_TIME)
	var fade_time: float = AccessibilityProfile.motion_duration(FADE_TIME)
	var drift_x: float = fan.x * (0.06 if kind == KIND_HEAL else 0.15)
	var target: Vector2 = popup.position + Vector2(drift_x, -RISE_HEIGHT)
	var tween: Tween = _layer.create_tween()
	_tweens.append(tween)
	if AccessibilityProfile.reduced_motion:
		popup.position = target
		tween.tween_interval(hold_time)
	else:
		popup.scale = Vector2(POP_SCALE, POP_SCALE)
		tween.set_parallel(true)
		tween.tween_property(
			popup, "scale", Vector2.ONE, AccessibilityProfile.motion_duration(POP_TIME)
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(popup, "position", target, rise_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.set_parallel(false)
		tween.tween_interval(hold_time)
	tween.tween_property(popup, "modulate:a", 0.0, fade_time)
	tween.tween_callback(_on_popup_finished.bind(popup, tween))


func _on_popup_finished(popup: Control, tween: Tween) -> void:
	_tweens.erase(tween)
	_live = maxi(0, _live - 1)
	if popup != null and is_instance_valid(popup):
		popup.queue_free()
#endregion
