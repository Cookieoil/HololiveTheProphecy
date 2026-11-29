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
func interactable(control: Control) -> Dictionary:
	if control == null or not is_instance_valid(control):
		return _report(false, "the control does not exist", null)
	if not control.is_inside_tree():
		return _report(false, "the control is not in the scene tree", null)
	if not control.is_visible_in_tree():
		return _report(false, "the control is hidden", null)
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return _report(false, "mouse_filter is IGNORE, so it never receives input", null)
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


## Drags the pointer from one position to another with the left button held, so Godot
## runs its own `_get_drag_data` / `_can_drop_data` / `_drop_data` lifecycle.
func drag_between(from_position: Vector2, to_position: Vector2) -> void:
	move_to(from_position)
	_push(_button(MOUSE_BUTTON_LEFT, true, from_position))
	for step: int in range(1, DRAG_STEPS + 1):
		var progress: float = float(step) / float(DRAG_STEPS)
		_push(_motion(from_position.lerp(to_position, progress)))
	_push(_button(MOUSE_BUTTON_LEFT, false, to_position))


## Drags `source` onto `target`. The returned report describes the *source*, because a
## drag that never starts is otherwise invisible: the caller then asserts on the effect.
func drag_control_to(source: Control, target: Control) -> Dictionary:
	var report: Dictionary = interactable(source)
	if not report_ok(report):
		return report
	drag_between(source.get_global_rect().get_center(), target.get_global_rect().get_center())
	return report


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


#region Private Methods
func _hovered() -> Control:
	if viewport == null:
		return null
	return viewport.gui_get_hovered_control()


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


func _key(keycode: Key, pressed: bool) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	return event


func _push(event: InputEvent) -> void:
	if viewport == null:
		return
	if event is InputEventMouse:
		Input.warp_mouse((event as InputEventMouse).position)
	# `in_local_coords = true`: the position is already in this viewport's canvas space,
	# which is what `Control.get_global_rect()` reports. Without it the event is treated as
	# window coordinates and converted by the content scale, which a headless run sets to
	# 64/1280 - every click then lands somewhere else entirely.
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
	# The path already names the CanvasLayer the blocker lives on, which is what a reviewer
	# needs to see; the layer's number would mean walking up a tree the driver does not own.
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


func _is_interactive(control: Control) -> bool:
	return control is BaseButton or control is Slider or control is SpinBox \
		or control is TabBar or control is CardUI or control is UnitUI \
		or control is MoxieOrbUI
#endregion
