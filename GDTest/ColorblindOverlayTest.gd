class_name ColorblindOverlayTest
extends GdUnitTestSuite
## Locks the full-screen correction layer's off/on contract: the layer must cost
## nothing while the correction is off, must never swallow a pointer, and must sit
## above every screen the player can be looking at.

const MODE_PARAMETER: StringName = &"mode"
const INTENSITY_PARAMETER: StringName = &"intensity"


func _overlay() -> ColorblindOverlay:
	var overlay: ColorblindOverlay = ColorblindOverlay.new()
	auto_free(overlay)
	return overlay


func test_a_new_overlay_is_hidden_so_the_extra_pass_costs_nothing() -> void:
	var overlay: ColorblindOverlay = _overlay()
	assert_bool(overlay.is_active()).is_false()
	assert_bool(overlay.visible).is_false()


func test_the_layer_sits_above_the_settings_window_and_the_consent_gate() -> void:
	var overlay: ColorblindOverlay = _overlay()
	assert_int(overlay.layer).is_equal(ColorblindOverlay.LAYER_INDEX)
	assert_int(ColorblindOverlay.LAYER_INDEX).is_greater(35)


func test_the_filter_never_swallows_a_click() -> void:
	var overlay: ColorblindOverlay = _overlay()
	assert_object(overlay.filter).is_not_null()
	assert_int(overlay.filter.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_a_mode_off_keeps_the_layer_hidden_whatever_the_strength() -> void:
	var overlay: ColorblindOverlay = _overlay()
	overlay.apply(AccessibilitySettings.SHADER_OFF, 0.8)
	assert_bool(overlay.is_active()).is_false()


func test_a_zero_strength_keeps_the_layer_hidden_whatever_the_mode() -> void:
	var overlay: ColorblindOverlay = _overlay()
	overlay.apply(AccessibilitySettings.SHADER_PROTANOPIA, 0.0)
	assert_bool(overlay.is_active()).is_false()


func test_a_mode_and_a_strength_show_the_correction() -> void:
	var overlay: ColorblindOverlay = _overlay()
	overlay.apply(AccessibilitySettings.SHADER_DEUTERANOPIA, 0.8)
	assert_bool(overlay.is_active()).is_true()
	assert_bool(overlay.visible).is_true()


func test_the_shader_receives_the_mode_and_the_clamped_strength() -> void:
	var overlay: ColorblindOverlay = _overlay()
	overlay.apply(AccessibilitySettings.SHADER_TRITANOPIA, 4.0)
	var material: ShaderMaterial = overlay.filter.material as ShaderMaterial
	assert_object(material).is_not_null()
	assert_that(material.get_shader_parameter(MODE_PARAMETER)).is_equal(
		AccessibilitySettings.SHADER_TRITANOPIA
	)
	assert_that(material.get_shader_parameter(INTENSITY_PARAMETER)).is_equal(1.0)


func test_turning_the_correction_off_hides_the_layer_again() -> void:
	var overlay: ColorblindOverlay = _overlay()
	overlay.apply(AccessibilitySettings.SHADER_PROTANOPIA, 0.5)
	assert_bool(overlay.is_active()).is_true()
	overlay.apply(AccessibilitySettings.SHADER_OFF, 0.0)
	assert_bool(overlay.is_active()).is_false()
