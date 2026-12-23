class_name AllyKitHitTest
extends RefCounted
## Which ally a click landed on, and whether that click is really the player's aim at it.
##
## Kept out of `BattleOverlayController`, which draws the kit rather than finding it, and pure
## enough to be read on its own: no nodes of its own, no state, no input devices.


## The live ally whose rect holds `point`, or null. A unit that has left the board is not
## evidence of who is on it.
static func ally_under(units: Dictionary[Unit, UnitUI], point: Vector2) -> UnitUI:
	for unit: Unit in units.keys():
		var uui: UnitUI = units[unit]
		if uui == null or not is_instance_valid(uui) or uui.unit == null or not uui.unit.is_ally:
			continue
		if uui.get_global_rect().has_point(point):
			return uui
	return null


## Whether the engine's own hit test puts `hovered` on this unit or inside it. A popup over the
## unit, or a card in front of it, is what the player is aiming at: a kit opened behind one would
## be a panel nobody asked for.
static func is_aimed_at(uui: UnitUI, hovered: Control) -> bool:
	if uui == null or hovered == null:
		return false
	return hovered == uui or uui.is_ancestor_of(hovered)


## The live unit on either row whose rect holds `point`, or null. The same evidence rule as
## `ally_under`, widened to the enemy row so the inspector can open on either side. A dead unit
## still owns its rect until the row is rebuilt, so it is not evidence of who is on the board.
static func unit_under(units: Dictionary[Unit, UnitUI], point: Vector2) -> UnitUI:
	for unit: Unit in units.keys():
		var uui: UnitUI = units[unit]
		if uui == null or not is_instance_valid(uui) or uui.unit == null or uui.unit.is_dead:
			continue
		if uui.get_global_rect().has_point(point):
			return uui
	return null


## The rect the player actually sees and clicks: the unit's oval body, or the whole widget
## before it is laid out. A frame docked beside a unit anchors to this, so a wide intent label
## above the face never counts as part of the unit's own footprint.
static func body_rect(uui: UnitUI) -> Rect2:
	if uui == null or not is_instance_valid(uui):
		return Rect2()
	var body: Control = uui.oval_body
	if body == null or not is_instance_valid(body):
		return uui.get_global_rect()
	return body.get_global_rect()
