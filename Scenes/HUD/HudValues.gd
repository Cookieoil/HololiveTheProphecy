class_name HudValues
extends RefCounted
## Shared HUD helpers for percent conversion, loose booleans and fade-in tweens.

#region Public Methods
## Converts a 0.0-1.0 linear value to the 0-100 HUD percentage scale.
static func percent_of(raw: Variant) -> int:
	var linear: float = 0.0
	if raw is float:
		var float_value: float = raw
		linear = float_value
	elif raw is int:
		var int_value: int = raw
		linear = float(int_value)
	var scaled: float = clampf(linear, 0.0, 1.0) * float(AudioSettings.PERCENT_MAX)
	return clampi(int(roundf(scaled)), 0, AudioSettings.PERCENT_MAX)


## Coerces a bool or non-zero number to a loose boolean; other types are false.
static func truthy(raw: Variant) -> bool:
	if raw is bool:
		var bool_value: bool = raw
		return bool_value
	if raw is int:
		var int_value: int = raw
		return int_value != 0
	if raw is float:
		var float_value: float = raw
		return not is_zero_approx(float_value)
	return false


## Starts a fade-in tween, or snaps visible under reduced motion; returns the tween or null.
static func fade_in(owner: CanvasItem, existing: Tween, duration: float, reduced_motion: bool) -> Tween:
	if existing != null and existing.is_valid():
		existing.kill()
	if reduced_motion:
		owner.modulate.a = 1.0
		return null
	owner.modulate.a = 0.0
	var tween: Tween = owner.create_tween()
	tween.tween_property(
		owner, "modulate:a", 1.0, AccessibilityProfile.motion_duration(duration)
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tween
#endregion
