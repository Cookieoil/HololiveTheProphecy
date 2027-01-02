class_name MoxieOrbHoverTest
extends GdUnitTestSuite
## Locks the Moxie orb's hover response: a real pointer springs the medallion's visuals up
## and tilts them toward the cursor, while the orb's own rect and scale never move under
## the cursor. A reduced-motion player keeps the medallion still and still reads the hover
## in the ring's highlight.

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


func test_hovering_an_orb_springs_the_medallion_without_resizing_the_orb() -> void:
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	var rect_before: Rect2 = orb.get_global_rect()

	assert_object(_driver.hover_at(_side_point(orb))).is_equal(orb)
	await _frames(1)
	assert_bool(orb._is_hovered).is_true()
	_step(orb, 4)

	assert_bool(orb.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_bool(orb.get_global_rect().is_equal_approx(rect_before)).is_true()
	assert_float(orb._visual_root.position.y).is_less(-1.0)
	assert_float(orb._visual_root.rotation).is_greater(0.01)
	assert_float(orb._hover_blend).is_greater(0.5)

	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.position.y).is_equal_approx(-MoxieOrbUI.HOVER_LIFT, 0.001)
	assert_float(orb._visual_root.rotation).is_equal_approx(orb._pointer_tilt(), 0.001)
	assert_bool(orb.get_global_rect().is_equal_approx(rect_before)).is_true()


func test_the_medallion_springs_back_to_rest_when_the_pointer_leaves() -> void:
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	_driver.hover_at(_side_point(orb))
	await _frames(1)
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.position.y).is_less(-1.0)

	_driver.hover_at(OFF_ORB)
	await _frames(1)
	assert_bool(orb._is_hovered).is_false()
	_step(orb, SETTLE_STEPS)

	assert_float(orb._visual_root.position.y).is_equal_approx(0.0, 0.001)
	assert_float(orb._visual_root.rotation).is_equal_approx(0.0, 0.001)
	assert_bool(orb.scale.is_equal_approx(Vector2.ONE)).is_true()


func test_clicking_a_ready_ally_orb_dips_it_and_still_casts() -> void:
	var unit: Unit = _unit(true)
	var orb: MoxieOrbUI = _mounted_orb(unit)
	var casts: Array[Unit] = []
	orb.orb_activated.connect(func(cast_unit: Unit) -> void: casts.append(cast_unit))
	await _frames(1)
	var centre: Vector2 = orb.get_global_rect().get_center()

	_driver.hover_at(centre)
	await _frames(1)
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.position.y).is_equal_approx(-MoxieOrbUI.HOVER_LIFT, 0.001)

	_driver.press_button_at(MOUSE_BUTTON_LEFT, centre)
	assert_bool(orb._is_pressed).is_true()
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.position.y).is_greater(-MoxieOrbUI.HOVER_LIFT)
	assert_float(orb._visual_root.position.y).is_equal_approx(
		-MoxieOrbUI.HOVER_PRESS_LIFT, 0.001
	)
	assert_int(casts.size()).is_equal(0)

	_driver.release_button_at(MOUSE_BUTTON_LEFT, centre)
	assert_bool(orb._is_pressed).is_false()
	assert_int(casts.size()).is_equal(1)
	assert_object(casts[0]).is_same(unit)


func test_a_reduced_motion_orb_keeps_the_medallion_still_on_hover() -> void:
	AccessibilityProfile.reduced_motion = true
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	_driver.hover_at(_side_point(orb))
	await _frames(1)
	_step(orb, 8)

	assert_bool(orb._is_hovered).is_true()
	assert_bool(orb._visual_root.position.is_equal_approx(Vector2.ZERO)).is_true()
	assert_float(orb._visual_root.rotation).is_equal_approx(0.0, 0.001)
	var boost: Variant = orb._ring_mat.get_shader_parameter("hover_boost")
	assert_bool(boost is float).is_true()
	assert_float(boost).is_equal_approx(1.0, 0.001)


func test_switching_reduced_motion_on_mid_hover_snaps_the_medallion_back() -> void:
	var orb: MoxieOrbUI = _mounted_orb(_unit())
	await _frames(1)
	_driver.hover_at(_side_point(orb))
	await _frames(1)
	_step(orb, SETTLE_STEPS)
	assert_float(orb._visual_root.position.y).is_less(-1.0)

	AccessibilityProfile.reduced_motion = true
	orb.refresh_accessibility()
	assert_float(orb._visual_root.position.y).is_equal_approx(0.0, 0.001)
	assert_float(orb._visual_root.rotation).is_equal_approx(0.0, 0.001)

	_step(orb, 8)
	assert_float(orb._visual_root.position.y).is_equal_approx(0.0, 0.001)
	assert_float(orb._visual_root.rotation).is_equal_approx(0.0, 0.001)
