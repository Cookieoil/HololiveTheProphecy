class_name MoxieOrbHoverTest
extends GdUnitTestSuite
## Locks the Moxie orb's hover pop: a real pointer scales the medallion's visuals up in a
## fast snap plus a slower glide to the hover scale, while the orb's own rect and scale
## never move under the cursor. A reduced-motion player keeps the medallion still.

#region Constants
const ROOT_SIZE: Vector2 = Vector2(1280.0, 720.0)
const ORB_AT: Vector2 = Vector2(200.0, 200.0)
const STEP: float = 1.0 / 60.0
const SETTLE_STEPS: int = 60
const OFF_ORB: Vector2 = Vector2(900.0, 600.0)
#endregion

#region Private Variables
var _root: Control
var _driver: UiInteractionDriver
#endregion


func before_test() -> void:
	_root = Control.new()
	_root.size = ROOT_SIZE
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	auto_free(_root)
	_driver = UiInteractionDriver.for_scene(_root)


func after_test() -> void:
	AccessibilityProfile.reset()


func _unit(full: bool = false) -> Unit:
	var data: UnitData = UnitData.new()
	data.display_name = "Coach"
	data.ultimate = SkillData.new()
	var unit: Unit = Unit.new(data)
	if full:
		unit.gain_moxie(unit.max_moxie)
	return unit


func _mounted_orb(unit: Unit) -> MoxieOrbUI:
	var orb: MoxieOrbUI = MoxieOrbUI.new()
	orb.position = ORB_AT
	_root.add_child(orb)
	orb.bind_unit(unit, "A1")
	return orb


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _step(orb: MoxieOrbUI, count: int) -> void:
	for i: int in range(count):
		orb._process(STEP)


func _side_point(orb: Control) -> Vector2:
	var rect: Rect2 = orb.get_global_rect()
	return rect.position + Vector2(rect.size.x * 0.85, rect.size.y * 0.5)


func _hover(orb: MoxieOrbUI) -> void:
	assert_object(_driver.hover_at(_side_point(orb))).is_equal(orb)
	await _frames(1)
	assert_bool(orb._is_hovered).is_true()


func _steps_to_hover_time(orb: MoxieOrbUI, hover_time: float) -> int:
	return maxi(0, ceili((hover_time - orb._hover_time) / STEP))


func test_hovering_an_orb_pops_the_medallion_almost_full_then_glides_to_the_hover_scale() -> void:
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	var rect_before: Rect2 = orb.get_global_rect()
	var growth: float = MoxieOrbUI.HOVER_SCALE - 1.0

	await _hover(orb)
	_step(orb, _steps_to_hover_time(orb, MoxieOrbUI.HOVER_SNAP_DURATION + 0.004))
	var popped: float = orb._visual_root.scale.x
	assert_float(popped).is_greater(1.0 + growth * 0.7)
	assert_float(popped).is_less(MoxieOrbUI.HOVER_SCALE)

	_step(orb, 2)
	var gliding: float = orb._visual_root.scale.x
	assert_float(gliding).is_greater(popped)
	assert_float(gliding).is_less(MoxieOrbUI.HOVER_SCALE)

	var peak: float = gliding
	for i: int in range(SETTLE_STEPS):
		_step(orb, 1)
		peak = maxf(peak, orb._visual_root.scale.x)
	assert_float(peak).is_equal_approx(MoxieOrbUI.HOVER_SCALE, 0.0001)
	assert_float(orb._visual_root.scale.x).is_equal_approx(MoxieOrbUI.HOVER_SCALE, 0.0001)
	assert_float(orb._visual_root.scale.y).is_equal_approx(MoxieOrbUI.HOVER_SCALE, 0.0001)

	assert_bool(orb.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_bool(orb.get_global_rect().is_equal_approx(rect_before)).is_true()
	assert_vector(orb._visual_root.pivot_offset).is_equal_approx(
		orb.size * 0.5, Vector2(0.01, 0.01)
	)
	assert_vector(orb._visual_root.position).is_equal_approx(Vector2.ZERO, Vector2(0.0001, 0.0001))
	assert_float(orb._visual_root.rotation).is_equal_approx(0.0, 0.0001)


func test_the_medallion_glides_back_to_rest_when_the_pointer_leaves() -> void:
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	await _hover(orb)
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.scale.x).is_equal_approx(MoxieOrbUI.HOVER_SCALE, 0.001)

	_driver.hover_at(OFF_ORB)
	await _frames(1)
	assert_bool(orb._is_hovered).is_false()

	_step(orb, 3)
	assert_float(orb._visual_root.scale.x).is_less(MoxieOrbUI.HOVER_SCALE)
	assert_float(orb._visual_root.scale.x).is_greater(1.0)

	_step(orb, SETTLE_STEPS)
	assert_bool(orb._visual_root.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_float(orb._hover_anim).is_equal_approx(0.0, 0.0001)
	assert_bool(orb.scale.is_equal_approx(Vector2.ONE)).is_true()


func test_clicking_a_ready_ally_orb_presses_it_and_still_casts() -> void:
	var unit: Unit = _unit(true)
	var orb: MoxieOrbUI = _mounted_orb(unit)
	var casts: Array[Unit] = []
	orb.orb_activated.connect(func(cast_unit: Unit) -> void: casts.append(cast_unit))
	await _frames(1)
	var centre: Vector2 = orb.get_global_rect().get_center()

	await _hover(orb)
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.scale.x).is_equal_approx(MoxieOrbUI.HOVER_READY_SCALE, 0.001)

	_driver.press_button_at(MOUSE_BUTTON_LEFT, centre)
	assert_bool(orb._is_pressed).is_true()
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.scale.x).is_equal_approx(MoxieOrbUI.PRESS_SCALE, 0.001)
	assert_int(casts.size()).is_equal(0)

	_driver.release_button_at(MOUSE_BUTTON_LEFT, centre)
	assert_bool(orb._is_pressed).is_false()
	assert_int(casts.size()).is_equal(1)
	assert_object(casts[0]).is_same(unit)

	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.scale.x).is_equal_approx(MoxieOrbUI.HOVER_READY_SCALE, 0.001)


func test_a_reduced_motion_orb_keeps_the_medallion_still_on_hover() -> void:
	AccessibilityProfile.reduced_motion = true
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	await _hover(orb)
	_step(orb, 8)

	assert_bool(orb._is_hovered).is_true()
	assert_bool(orb._visual_root.scale.is_equal_approx(Vector2.ONE)).is_true()
	var boost: Variant = orb._ring_mat.get_shader_parameter("hover_boost")
	assert_bool(boost is float).is_true()
	assert_float(boost).is_equal_approx(1.0, 0.001)


func test_switching_reduced_motion_on_mid_hover_snaps_the_medallion_back() -> void:
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	await _hover(orb)
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.scale.x).is_greater(1.0)

	AccessibilityProfile.reduced_motion = true
	orb.refresh_accessibility()
	assert_bool(orb._visual_root.scale.is_equal_approx(Vector2.ONE)).is_true()

	_step(orb, 8)
	assert_float(orb._visual_root.scale.x).is_equal_approx(1.0, 0.001)
