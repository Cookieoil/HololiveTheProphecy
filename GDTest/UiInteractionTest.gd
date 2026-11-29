class_name UiInteractionTest
extends GdUnitTestSuite
## Locks the real-input driver (Tools/UiInteractionDriver.gd): what a pointer can reach
## and what blocks it.
##
## The point of these tests is that they never call a signal or a `_gui_input` handler
## directly. They build a small UI, push real `InputEvent`s at the coordinates a player
## would aim at, and assert on what the engine's own hit test actually delivered. That is
## the layer a method-call test cannot see: a backdrop that stays in front of a button, a
## container that collapsed to nothing, a modal that never lets go of the board, or a
## drag whose lifecycle never ran.

# Every test aims at its own row of the window, so the suite is order-independent: gdUnit
# shuffles test order, and two controls at one point would make the later test the one
# that fails.
const CLICK_AT: Vector2 = Vector2(120.0, 120.0)
const BACKDROP_AT: Vector2 = Vector2(120.0, 220.0)
const COLLAPSED_AT: Vector2 = Vector2(120.0, 320.0)
const HIDDEN_AT: Vector2 = Vector2(120.0, 420.0)
const HOVER_AT: Vector2 = Vector2(120.0, 520.0)
const DRAG_FROM: Vector2 = Vector2(120.0, 620.0)
const DRAG_TO: Vector2 = Vector2(460.0, 620.0)
const AUDIT_AT: Vector2 = Vector2(760.0, 120.0)
const TRACE_AT: Vector2 = Vector2(760.0, 520.0)
const BOX_SIZE: Vector2 = Vector2(80.0, 60.0)
const WINDOW_SIZE: Vector2 = Vector2(1280.0, 720.0)

const PAYLOAD: String = "card"


var _roots: Array[Control] = []


func after_test() -> void:
	for root: Control in _roots:
		if is_instance_valid(root):
			root.free()
	_roots.clear()
	await get_tree().process_frame


class DropSource extends Control:
	var payload: Variant = null

	func _get_drag_data(_at_position: Vector2) -> Variant:
		return payload


class DropTarget extends Control:
	var dropped_payload: Variant = null
	var drop_count: int = 0

	func _can_drop_data(_at_position: Vector2, _data: Variant) -> bool:
		return true

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		dropped_payload = data
		drop_count += 1


class KeySink extends Node:
	var keys: Array[int] = []

	func _unhandled_key_input(event: InputEvent) -> void:
		var key: InputEventKey = event as InputEventKey
		if key != null and key.pressed:
			keys.append(int(key.keycode))


func _mount() -> Control:
	var root: Control = Control.new()
	root.size = WINDOW_SIZE
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	auto_free(root)
	_roots.append(root)
	await get_tree().process_frame
	return root


func _place(control: Control, at: Vector2) -> void:
	control.position = at
	control.size = BOX_SIZE


func _button(parent: Node, at: Vector2) -> Button:
	var button: Button = Button.new()
	button.name = "Target"
	button.text = "ok"
	_place(button, at)
	parent.add_child(button)
	return button


func _backdrop(parent: Node) -> ColorRect:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.0, 0.0, 0.0, 0.6)
	backdrop.size = WINDOW_SIZE
	parent.add_child(backdrop)
	return backdrop


func _presses(button: Button) -> Array[int]:
	var recorded: Array[int] = []
	button.pressed.connect(func() -> void: recorded.append(1))
	return recorded



func test_a_click_reaches_an_unoccluded_button() -> void:
	var root: Control = await _mount()
	var button: Button = _button(root, CLICK_AT)
	var presses: Array[int] = _presses(button)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	var report: Dictionary = driver.click_control(button)
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	assert_int(presses.size()).is_equal(1)


func test_a_backdrop_blocks_the_button_and_releasing_it_unblocks_it() -> void:
	var root: Control = await _mount()
	var button: Button = _button(root, BACKDROP_AT)
	var presses: Array[int] = _presses(button)
	var backdrop: ColorRect = _backdrop(root)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	var blocked: Dictionary = driver.interactable(button)
	assert_bool(UiInteractionDriver.report_ok(blocked)).is_false()
	assert_bool(UiInteractionDriver.report_reason(blocked).contains("Backdrop")).is_true()
	driver.click_at(button.get_global_rect().get_center())
	assert_int(presses.size()).is_equal(0)

	backdrop.visible = false
	var clear: Dictionary = driver.click_control(button)
	assert_bool(UiInteractionDriver.report_ok(clear)).is_true()
	assert_int(presses.size()).is_equal(1)


func test_a_collapsed_hit_box_is_reported_instead_of_clicked() -> void:
	var root: Control = await _mount()
	var collapsed: Control = Control.new()
	collapsed.name = "Collapsed"
	collapsed.position = COLLAPSED_AT
	collapsed.size = Vector2(1.0, 1.0)
	root.add_child(collapsed)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	var report: Dictionary = driver.interactable(collapsed)
	assert_bool(UiInteractionDriver.report_ok(report)).is_false()
	assert_bool(UiInteractionDriver.report_reason(report).contains("collapsed")).is_true()


func test_a_hidden_control_is_reported_instead_of_clicked() -> void:
	var root: Control = await _mount()
	var button: Button = _button(root, HIDDEN_AT)
	button.visible = false
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	var report: Dictionary = driver.interactable(button)
	assert_bool(UiInteractionDriver.report_ok(report)).is_false()
	assert_bool(UiInteractionDriver.report_reason(report).contains("hidden")).is_true()


func test_a_hover_lands_on_the_control_it_aims_at() -> void:
	var root: Control = await _mount()
	var button: Button = _button(root, HOVER_AT)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	assert_bool(driver.hover_control(button) == button).is_true()


func test_a_drag_runs_godots_real_drag_and_drop_lifecycle() -> void:
	var root: Control = await _mount()
	var source: DropSource = DropSource.new()
	source.name = "Source"
	source.payload = PAYLOAD
	_place(source, DRAG_FROM)
	root.add_child(source)
	var target: DropTarget = DropTarget.new()
	target.name = "DropTarget"
	_place(target, DRAG_TO)
	root.add_child(target)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	var report: Dictionary = driver.drag_control_to(source, target)
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	assert_int(target.drop_count).is_equal(1)
	assert_str(str(target.dropped_payload)).is_equal(PAYLOAD)
	assert_bool(driver.is_dragging()).is_false()


func test_a_key_press_reaches_the_unhandled_hotkey_path() -> void:
	var root: Control = await _mount()
	var sink: KeySink = KeySink.new()
	sink.name = "KeySink"
	root.add_child(sink)
	auto_free(sink)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	driver.press_key(KEY_F1)
	assert_int(sink.keys.size()).is_equal(1)
	assert_int(sink.keys[0]).is_equal(int(KEY_F1))


func test_the_audit_reports_a_control_a_backdrop_covers() -> void:
	var root: Control = await _mount()
	var button: Button = _button(root, AUDIT_AT)
	var backdrop: ColorRect = _backdrop(root)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	var rows: Array[Dictionary] = driver.audit_interactables(root)
	var blocked: Dictionary = {}
	for row: Dictionary in rows:
		if str(row.get("path", "")).ends_with("/Target"):
			blocked = row
	assert_bool(blocked.is_empty()).is_false()
	assert_bool(blocked.get("ok", true) == false).is_true()
	assert_bool(str(blocked.get("reason", "")).contains("Backdrop")).is_true()
	assert_bool(button.is_visible_in_tree()).is_true()
	# A full-window backdrop covers every other test's row too, so it is taken down here
	# rather than left for whichever test runs next.
	backdrop.visible = false


func test_the_trace_records_what_every_event_landed_on() -> void:
	var root: Control = await _mount()
	var button: Button = _button(root, TRACE_AT)
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(root)

	driver.click_control(button)
	var entries: Array[Dictionary] = driver.entries()
	# One hover for the reachability report, then the click's move, press and release.
	assert_int(entries.size()).is_equal(4)
	var last: Dictionary = entries[entries.size() - 1]
	assert_bool(str(last.get("hovered", "")).ends_with("/Target")).is_true()
