class_name AllyKitHitTest
extends RefCounted
## Which ally a click landed on, and whether that click is really the player's aim at it.
##
## Kept out of `BattleOverlayController`, which draws the kit rather than finding it, and pure
## enough to be read on its own: no nodes of its own, no state, no input devices.


## The live ally whose face holds `point`, or null. A unit that has left the board is not
## evidence of who is on it.
static func ally_under(units: Dictionary[Unit, UnitUI], point: Vector2) -> UnitUI:
	for unit: Unit in units.keys():
		var uui: UnitUI = units[unit]
		if uui == null or not is_instance_valid(uui) or uui.unit == null or not uui.unit.is_ally:
			continue
		if hit_rect(uui).has_point(point):
			return uui
	return null


## Whether the engine's own hit test puts `hovered` on this unit or inside it. A popup over the
## unit, or a card in front of it, is what the player is aiming at: a kit opened behind one would
## be a panel nobody asked for.
static func is_aimed_at(uui: UnitUI, hovered: Control) -> bool:
	if uui == null or hovered == null:
		return false
	return hovered == uui or uui.is_ancestor_of(hovered)


## The live unit on either row whose face holds `point`, or null. The same evidence rule as
## `ally_under`, widened to the enemy row so the inspector can open on either side. A dead unit
## still owns its rect until the row is rebuilt, so it is not evidence of who is on the board.
static func unit_under(units: Dictionary[Unit, UnitUI], point: Vector2) -> UnitUI:
	for unit: Unit in units.keys():
		var uui: UnitUI = units[unit]
		if uui == null or not is_instance_valid(uui) or uui.unit == null or uui.unit.is_dead:
			continue
		if hit_rect(uui).has_point(point):
			return uui
	return null


## The rect a click has to land in to mean "this unit": the face itself.
##
## The widget's own rect spans the badge strip, the intent line, the HP readout and the empty
## column above them, so a click on the bar or on nothing at all used to count as a click on the
## unit - which made the frame refuse to close and the callout open from the sky.
static func hit_rect(uui: UnitUI) -> Rect2:
	if uui == null or not is_instance_valid(uui):
		return Rect2()
	var face: Control = uui.sprite
	if face != null and is_instance_valid(face):
		var rect: Rect2 = face.get_global_rect()
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			return rect
	return body_rect(uui)


## The cursor the pointer has to show at `local_point` inside `uui`: the hand over the face a
## click means, the arrow over the badge strip, the HP row and the empty column the widget also
## spans - a pointer that promised a click there closes the frame instead of opening it.
static func cursor_shape(uui: UnitUI, local_point: Vector2) -> Control.CursorShape:
	if uui == null or not is_instance_valid(uui) or uui.unit == null or uui.unit.is_dead:
		return Control.CURSOR_ARROW
	var global_point: Vector2 = uui.get_global_transform_with_canvas() * local_point
	return Control.CURSOR_POINTING_HAND if hit_rect(uui).has_point(global_point) \
		else Control.CURSOR_ARROW


## The rect the player actually sees: the unit's oval body, or the whole widget before it is
## laid out. A frame docked beside a unit anchors to this, so a wide intent label above the face
## never counts as part of the unit's own footprint. Wider than `hit_rect`, which is the click
## zone: the frame keeps clear of the whole well the face sits in, not only of the art.
static func body_rect(uui: UnitUI) -> Rect2:
	if uui == null or not is_instance_valid(uui):
		return Rect2()
	var body: Control = uui.oval_body
	if body == null or not is_instance_valid(body):
		return uui.get_global_rect()
	return body.get_global_rect()
