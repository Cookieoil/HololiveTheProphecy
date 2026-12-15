class_name UiInteractionDriver
extends RefCounted
## Drives a live UI with real pointer and keyboard events and reports what actually
## received them.
##
## Synthetic input is the only way to catch what a method-call test cannot see: a
## full-screen backdrop left at `MOUSE_FILTER_STOP`, a control whose layout collapsed to
## zero pixels, a modal that never unblocks the board behind it, or a cancelled drag that
## leaves a card invisible and ungrabbable. Every action here is pushed as an
## `InputEvent` at the coordinates a player would aim at, and every assertion reads
## `Viewport.gui_get_hovered_control()` - the engine's own hit test - instead of trusting
## a node path.
##
## Usage:
##   - `UiInteractionDriver.for_scene(scene)` binds a driver to the UI's viewport.
##   - `driver.interactable(control)` answers `{ok, reason, hit}`, naming the blocker when
##     something sits over the control.
##   - `driver.click_control(control)` clicks it, and returns the same report, so a click
##     that never lands explains itself.
##   - `driver.drag_control_to(source, target)` runs Godot's own drag-and-drop lifecycle.

#region Constants
## Steps a drag is broken into. Godot only starts a drag once the pointer has moved past
## the engine's own drag threshold, so a single jump never starts one.
const DRAG_STEPS: int = 8
## Smallest hit box a pointer can reliably land on, in pixels. Anything smaller is a
## collapsed container rather than a target.
const MIN_TARGET_SIZE: float = 2.0
#endregion

#region Public Variables
## The viewport every event is delivered to: the one the UI is actually mounted on.
var viewport: Viewport
#endregion

#region Private Variables
var _button_mask: int = 0
var _last_position: Vector2 = Vector2.ZERO
var _trace: Array[Dictionary] = []
#endregion

#region Public Methods
## A driver bound to the viewport `node` is mounted on.
static func for_scene(node: Node) -> UiInteractionDriver:
	var driver: UiInteractionDriver = UiInteractionDriver.new()
	driver.viewport = node.get_viewport()
	return driver


## True when `interactable()` found nothing between the pointer and the control.
static func report_ok(report: Dictionary) -> bool:
	return report.get("ok", false) == true


## Why a control could not be reached, in one line, or an empty string when it could.
static func report_reason(report: Dictionary) -> String:
	var raw: Variant = report.get("reason", "")
	if raw == null:
		return ""
	return str(raw)


## Every event pushed, in order, with the control it landed on: the trace a bug report
## needs to see which node actually swallowed a click.
func entries() -> Array[Dictionary]:
	return _trace


## The code a US keyboard reports for `physical` while Shift is held: `Shift+1`
## arrives as `KEY_EXCLAM`. Letters report the same `keycode` shifted or not, so
## everything else is returned unchanged.
static func shifted_keycode(physical: Key) -> Key:
	match physical:
		KEY_1:
			return KEY_EXCLAM
		KEY_2:
			return KEY_AT
		KEY_3:
			return KEY_NUMBERSIGN
		KEY_4:
			return KEY_DOLLAR
		KEY_5:
			return KEY_PERCENT
		KEY_6:
			return KEY_ASCIICIRCUM
		KEY_7:
			return KEY_AMPERSAND
		KEY_8:
			return KEY_ASTERISK
		KEY_9:
			return KEY_PARENLEFT
		KEY_0:
			return KEY_PARENRIGHT
	return physical


## Moves the pointer to `position`.
func move_to(position: Vector2) -> void:
	_push(_motion(position))


## Clicks the left mouse button at `position`.
func click_at(position: Vector2) -> void:
	move_to(position)
	_push(_button(MOUSE_BUTTON_LEFT, true, position))
	_push(_button(MOUSE_BUTTON_LEFT, false, position))


## Presses and releases `keycode`, the way a hotkey is tested.
func press_key(keycode: Key) -> void:
	_push(_key(keycode, true))
	_push(_key(keycode, false))


## Presses and releases a chord exactly as a physical keyboard sends it: the
## `keycode` is the character the layout produces while `physical_keycode` stays
## the key the player actually pressed. `Shift+1` therefore arrives as
## `keycode = KEY_EXCLAM` on `physical_keycode = KEY_1` - a distinction a merged
## event cannot express, and one a shifted slot merge depends on.
func press_physical_key(physical: Key, shift_held: bool = false) -> void:
	_push(_physical_key(physical, shift_held, true))
	_push(_physical_key(physical, shift_held, false))


## Presses and releases a controller button, the way a pad reports it. The event is
## pushed through the same viewport as a click, so a pad binding is proven by the
## board reacting to it rather than by calling the handler that would.
func press_joy_button(button: JoyButton, device: int = 0) -> void:
	_push(_joy_button(button, true, device))
	_push(_joy_button(button, false, device))


## Pushes one axis motion, so a stick push or its return to centre is driven with a
## real event. A stick that never reports its rest position leaves a held direction
## latched, which is exactly the bug this makes visible.
func move_joy_axis(axis: JoyAxis, value: float, device: int = 0) -> void:
	_push(_joy_axis(axis, value, device))


## Presses `button` at `position`, for a gesture the left-button helpers do not cover: a
## right-click that must do nothing, or a drag held with another button.
func press_button_at(button: MouseButton, position: Vector2) -> void:
	move_to(position)
	_push(_button(button, true, position))


## Releases a button pressed with `press_button_at()`.
func release_button_at(button: MouseButton, position: Vector2) -> void:
	_push(_button(button, false, position))


## Puts a finger down at `position`, the way a touchscreen reports it. No hover precedes a
## touch, so the gestures that have to survive one - a long press that pins a tooltip, a tap
## outside that dismisses it - are only testable through this route.
func press_touch(position: Vector2, index: int = 0) -> void:
	_move_pointer(position)
	_push(_touch(index, true, position))


## Lifts the finger put down with `press_touch()`.
func release_touch(position: Vector2, index: int = 0) -> void:
	_push(_touch(index, false, position))


## Moves the pointer to `position` and returns the control that received it.
func hover_at(position: Vector2) -> Control:
	move_to(position)
	return _hovered()


## Moves the pointer onto `control` and returns what received it, so a tooltip can be
## checked for stealing its own hover.
func hover_control(control: Control) -> Control:
	if control == null:
		return null
	return hover_at(control.get_global_rect().get_center())


## Can a player actually reach `control` with the pointer? Returns `{ok, reason, hit}`:
## `ok` is false and `reason` names the blocker when a backdrop, a collapsed layout or a
## higher canvas layer sits in the way.
##
## A disabled control is reported as unreachable even though the pointer lands on it: the click
## arrives and nothing happens, which is precisely the failure that looks like a working page
## with broken settings. Reporting it is what turns "I clicked everything and nothing changed"
## into a named reason.
func interactable(control: Control) -> Dictionary:
	if control == null or not is_instance_valid(control):
		return _report(false, "the control does not exist", null)
	if not control.is_inside_tree():
		return _report(false, "the control is not in the scene tree", null)
	if not control.is_visible_in_tree():
		return _report(false, "the control is hidden", null)
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return _report(false, "mouse_filter is IGNORE, so it never receives input", null)
	if _is_disabled(control):
		return _report(false, "it is disabled, so a click does nothing", control)
	if control.size.x < MIN_TARGET_SIZE or control.size.y < MIN_TARGET_SIZE:
		return _report(false, "the hit box collapsed to %s" % str(control.size), null)
	var centre: Vector2 = control.get_global_rect().get_center()
	if not viewport.get_visible_rect().has_point(centre):
		return _report(false, "its centre %s lies outside the %s viewport" % [
			str(centre), str(viewport.get_visible_rect().size)
		], null)
	var hit: Control = hover_at(centre)
	if hit == null:
		return _report(false, "nothing received a pointer at its centre", null)
	if hit == control or control.is_ancestor_of(hit):
		return _report(true, "", hit)
	return _report(false, "%s is on top of it" % _describe(hit), hit)


## Reaches `control` with a real click when nothing blocks it. Returns the same report
## `interactable()` would, so a failed click explains itself.
func click_control(control: Control) -> Dictionary:
	var report: Dictionary = interactable(control)
	if not report_ok(report):
		return report
	click_at(control.get_global_rect().get_center())
	return report


## Double-clicks the left button at `position`. The second press carries the engine's `double_click`
## flag, which `push_input` never sets on its own: the flag is what a real double-click reports and
## what the inventory's lock-on-double-click gesture reads.
func double_click_at(position: Vector2) -> void:
	click_at(position)
	var second: InputEventMouseButton = _button(MOUSE_BUTTON_LEFT, true, position)
	second.double_click = true
	_push(second)
	_push(_button(MOUSE_BUTTON_LEFT, false, position))


## Double-clicks `control` when nothing blocks it. Returns the same report as `interactable()`.
func double_click_control(control: Control) -> Dictionary:
	var report: Dictionary = interactable(control)
	if not report_ok(report):
		return report
	double_click_at(control.get_global_rect().get_center())
	return report


## Reaches the options window from wherever the board is: the pause menu may already be up from
## the previous step, in which case its own row is the next press a player would make, and
## otherwise the top bar's icon raises the menu first. Returns the click that landed on the row.
func reach_options(bar_button: Control, menu_row: Control, menu_open: bool) -> Dictionary:
	if menu_open:
		return click_control(menu_row)
	var report: Dictionary = click_control(bar_button)
	if not report_ok(report):
		return report
	await RenderingServer.frame_post_draw
	return click_control(menu_row)


## Drags the pointer from one position to another with the left button held, so Godot
## runs its own `_get_drag_data` / `_can_drop_data` / `_drop_data` lifecycle.
func drag_between(from_position: Vector2, to_position: Vector2) -> void:
	_press_and_move(from_position, to_position)
	_push(_button(MOUSE_BUTTON_LEFT, false, to_position))


## Drags `source` onto `target`. The returned report describes the *source*, because a
## drag that never starts is otherwise invisible: the caller then asserts on the effect.
func drag_control_to(source: Control, target: Control) -> Dictionary:
	var report: Dictionary = interactable(source)
	if not report_ok(report):
		return report
	drag_between(source.get_global_rect().get_center(), target.get_global_rect().get_center())
	return report


## Drags a floating panel by its own drag handle - a header bar - the way a player pushes a
## window clear of what they are looking at. `grab_ratio` picks the point along the handle's
## width, so a grab can avoid the buttons that share that header. The caller asserts on the
## effect (the panel's own position): a grab that misses a drag handle simply does nothing.
func drag_control_by(handle: Control, delta: Vector2, grab_ratio: float = 0.25) -> Dictionary:
	var report: Dictionary = interactable(handle)
	if not report_ok(report):
		return report
	var grabbed: Vector2 = _point_across(handle, grab_ratio)
	_press_and_move(grabbed, grabbed + delta)
	_push(_button(MOUSE_BUTTON_LEFT, false, grabbed + delta))
	return report


## Drags a slider's grabber to `ratio` (0.0 to 1.0) along its track, the way a player scrubs
## a volume. The value has to come from the drag, so a slider that ignores a real pointer is
## reported rather than worked around.
func drag_slider_to(slider: Range, ratio: float) -> Dictionary:
	var report: Dictionary = interactable(slider)
	if not report_ok(report):
		return report
	var rect: Rect2 = slider.get_global_rect()
	var from_position: Vector2 = _point_across(slider, _range_ratio(slider))
	var to_position: Vector2 = Vector2(
		rect.position.x + rect.size.x * clampf(ratio, 0.0, 1.0), rect.get_center().y
	)
	drag_between(from_position, to_position)
	return report


## Clicks a tab header on `tabs`, the way a player switches pages. `show_tab()` is the
## scripted seam `Tools/SnapshotRunner.gd` uses; this is the click a player actually makes,
## and it only answers `ok` once the tab has really switched.
func click_tab(tabs: TabContainer, title: String) -> Dictionary:
	if tabs == null or not is_instance_valid(tabs):
		return _report(false, "there is no tab container", null)
	var index: int = _tab_index(tabs, title)
	if index < 0:
		return _report(false, "there is no '%s' tab" % title, null)
	var bar: TabBar = tabs.get_tab_bar()
	if bar == null:
		return _report(false, "the tab bar is not available", tabs)
	var point: Vector2 = bar.get_global_transform() * bar.get_tab_rect(index).get_center()
	var hit: Control = hover_at(point)
	if hit == null or not (hit == bar or bar.is_ancestor_of(hit)):
		return _report(false, "%s is on top of the tab" % _describe(hit), hit)
	click_at(point)
	if tabs.current_tab != index:
		return _report(false, "the click landed but the '%s' tab did not switch" % title, bar)
	return _report(true, "", bar)


## Presses on `source`, drags onto `target` and leaves the button held, so a caller can look
## at what a mid-drag hover produced - a preview tooltip, a lit drop target - before letting
## go. `end_drag()` finishes the gesture the caller started.
## @param via positions the pointer crosses on the way, so a hover the straight line would
##            jump over - a gap above a chip, a header strip - is one the drag really makes.
func begin_drag(source: Control, target: Control, via: Array[Vector2] = []) -> Dictionary:
	var report: Dictionary = interactable(source)
	if not report_ok(report):
		return report
	_press_and_move(
		source.get_global_rect().get_center(), target.get_global_rect().get_center(), via
	)
	return report


## Releases a drag started with `begin_drag()`, at the point the player let go.
func end_drag(position: Vector2) -> void:
	_push(_button(MOUSE_BUTTON_LEFT, false, position))


## True while Godot is mid-drag. A drag left open is how a card ends up stuck to the
## cursor after the player lets go.
func is_dragging() -> bool:
	return viewport != null and viewport.gui_is_dragging()


## Every interactive control under `root`, each with whether a pointer can reach it.
## This is the "what can I click here" map, and it turns a silent occlusion into a
## printed row.
func audit_interactables(root: Node) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for control: Control in _interactive_controls(root):
		var report: Dictionary = interactable(control)
		rows.append({
			"path": _path_of(control),
			"type": control.get_class(),
			"ok": report_ok(report),
			"reason": report_reason(report),
		})
	return rows
#endregion


#region Private Methods
func _hovered() -> Control:
	if viewport == null:
		return null
	return viewport.gui_get_hovered_control()


func _press_and_move(
	from_position: Vector2, to_position: Vector2, via: Array[Vector2] = []
) -> void:
	move_to(from_position)
	_push(_button(MOUSE_BUTTON_LEFT, true, from_position))
	var leg_start: Vector2 = from_position
	for waypoint: Vector2 in via:
		_drag_leg(leg_start, waypoint)
		leg_start = waypoint
	_drag_leg(leg_start, to_position)


func _drag_leg(from_position: Vector2, to_position: Vector2) -> void:
	for step: int in range(1, DRAG_STEPS + 1):
		var progress: float = float(step) / float(DRAG_STEPS)
		_push(_motion(from_position.lerp(to_position, progress)))


func _point_across(control: Control, ratio: float) -> Vector2:
	var rect: Rect2 = control.get_global_rect()
	return Vector2(
		rect.position.x + rect.size.x * clampf(ratio, 0.0, 1.0), rect.get_center().y
	)


func _range_ratio(slider: Range) -> float:
	var span: float = slider.max_value - slider.min_value
	if is_zero_approx(span):
		return 0.0
	return clampf((slider.value - slider.min_value) / span, 0.0, 1.0)


func _tab_index(tabs: TabContainer, title: String) -> int:
	for index: int in range(tabs.get_tab_count()):
		if str(tabs.get_tab_title(index)) == title:
			return index
	return -1


func _motion(position: Vector2) -> InputEventMouseMotion:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.button_mask = _button_mask
	event.relative = position - _last_position
	_last_position = position
	return event


func _button(button: MouseButton, pressed: bool, position: Vector2) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = position
	event.global_position = position
	var mask: int = 1 << (int(button) - 1)
	_button_mask = _button_mask | mask if pressed else _button_mask & ~mask
	event.button_mask = _button_mask
	return event


func _touch(index: int, pressed: bool, position: Vector2) -> InputEventScreenTouch:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	return event


# GODOT: touch has no motion; pointer kept at the last finger position for hover.
func _move_pointer(position: Vector2) -> void:
	_last_position = position


func _key(keycode: Key, pressed: bool) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	return event


func _physical_key(physical: Key, shift_held: bool, pressed: bool) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = physical
	event.keycode = shifted_keycode(physical) if shift_held else physical
	event.shift_pressed = shift_held
	event.pressed = pressed
	return event


func _joy_button(button: JoyButton, pressed: bool, device: int) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.device = device
	event.pressure = 1.0 if pressed else 0.0
	return event


func _joy_axis(axis: JoyAxis, value: float, device: int) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = device
	return event


func _push(event: InputEvent) -> void:
	if viewport == null:
		return
	viewport.push_input(event, true)
	_trace.append({
		"event": event.as_text(),
		"hovered": _path_of(_hovered()),
		"dragging": viewport.gui_is_dragging(),
	})


func _report(ok: bool, reason: String, hit: Control) -> Dictionary:
	return {"ok": ok, "reason": reason, "hit": _path_of(hit)}


func _describe(control: Control) -> String:
	if control == null:
		return "nothing"
	return "%s (%s, mouse_filter=%d)" % [
		_path_of(control), control.get_class(), int(control.mouse_filter)
	]


func _path_of(node: Node) -> String:
	if node == null or not is_instance_valid(node):
		return ""
	return str(node.get_path())


func _interactive_controls(root: Node) -> Array[Control]:
	var found: Array[Control] = []
	if root == null:
		return found
	for node: Node in root.find_children("*", "", true, false):
		var control: Control = node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		if _is_interactive(control):
			found.append(control)
	return found


func _is_disabled(control: Control) -> bool:
	var button: BaseButton = control as BaseButton
	if button != null:
		return button.disabled
	var slider: Slider = control as Slider
	if slider != null:
		return not slider.editable
	return false


func _is_interactive(control: Control) -> bool:
	if _is_disabled(control):
		return false
	return control is BaseButton or control is Slider or control is SpinBox \
		or control is TabBar or control is CardUI or control is UnitUI \
		or control is MoxieOrbUI
#endregion
