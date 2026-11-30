class_name DisplayWindowBackend
extends RefCounted
## Every window call one display change makes, in the one order that survives a monitor move.
##
## The order is the reason this is a class and not four lines inside the binding: a window
## that is already fullscreen cannot be sent to another monitor (the engine only honours a
## screen change for a windowed one), so it has to come down, change screen and go back up.
## A headless runner has one screen and never leaves windowed mode, which means that order
## could never be exercised in CI - so the primitives below are separate calls a test can
## override, and the plan they are given (Core/Graphics/DisplayModePlan.gd) is pure.
##
## Nothing here decides anything: what monitor, what size and where the window sits is the
## plan's job, and this is the surface that carries the plan to the engine.

#region Constants
const HEADLESS_DRIVER: String = "headless"
#endregion

#region Public Methods
## Whether the engine is running without a display. A headless runner pins a 1280x720 window
## and a fixed frame delta, and a record that resized it would make two runs of the same seed
## render differently - so every call below is a no-op there.
func is_headless() -> bool:
	return DisplayServer.get_name() == HEADLESS_DRIVER


## Whether the game is running inside the editor's embedded game window. The engine refuses
## every window call there - the log fills with `Embedded window can't be moved to another
## screen.`, `Embedded window can't be resized.`, `Embedded window only supports Windowed
## mode.` - so a record that asks for a monitor, a size or fullscreen has nothing to move.
##
## Reading it lets the Graphics page say that instead of writing calls the engine drops, and
## stops a confirmation dialog from asking the player to judge a picture that never changed.
func is_embedded() -> bool:
	return Engine.is_embedded_in_editor()


## Whether the window can be moved, resized or sent to another monitor at all. A headless
## runner pins its own window and the embedded game window refuses the calls, so both read as
## "there is no window to move" for everything that writes to one.
func can_move_window() -> bool:
	return not is_headless() and not is_embedded()


## How many monitors the display reports, never less than one.
func screen_count() -> int:
	return maxi(DisplayServer.get_screen_count(), 1)


## The monitor the OS calls primary. A record that names "the primary monitor" is resolved
## against this, so the game opens where the player's own desktop starts instead of on
## whichever panel the enumeration happens to put first.
func primary_screen() -> int:
	if is_headless():
		return 0
	return clampi(DisplayServer.get_primary_screen(), 0, screen_count() - 1)


## The usable area of every monitor - the screen minus the taskbar and any panels - so a plan
## can keep the window inside it instead of under it.
func usable_rects() -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	for index: int in range(screen_count()):
		rects.append(usable_rect(index))
	return rects


## The usable area of one monitor. The debug tools and a resync after a monitor hop need one
## monitor's rect rather than the whole list, so this is the primitive `usable_rects()` builds
## on instead of the other way round.
func usable_rect(screen: int) -> Rect2i:
	if is_headless() or screen < 0 or screen >= DisplayServer.get_screen_count():
		return Rect2i()
	return DisplayServer.screen_get_usable_rect(screen)


## The size of one monitor, in pixels.
func screen_size(screen: int) -> Vector2i:
	if is_headless() or screen < 0 or screen >= DisplayServer.get_screen_count():
		return Vector2i.ZERO
	return DisplayServer.screen_get_size(screen)


## The OS scale factor of one monitor: 1.0 at 100%, 1.5 at 150%. A window dragged from a 150%
## monitor onto a 100% one is resized under it, which is why the canvas contract has to be
## re-applied rather than applied once at launch.
func screen_scale(screen: int) -> float:
	if is_headless() or screen < 0 or screen >= DisplayServer.get_screen_count():
		return 1.0
	return DisplayServer.screen_get_scale(screen)


## The window's current size, in pixels.
func window_size() -> Vector2i:
	if is_headless():
		return Vector2i.ZERO
	return DisplayServer.window_get_size()


## The window's top-left corner on the desktop.
func window_position() -> Vector2i:
	if is_headless():
		return Vector2i.ZERO
	return DisplayServer.window_get_position()


## The monitor the window is on right now. A headless runner reports -1 (there is no window),
## which reads as the first monitor rather than as an index nothing can be clamped against.
func current_screen() -> int:
	return maxi(DisplayServer.window_get_current_screen(), 0)


## Whether the window is currently covering its monitor.
func is_fullscreen() -> bool:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return true
	return mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## The monitor a saved index really means. A record written on a two-monitor desktop can name
## a monitor this machine does not have - the second screen was unplugged - and that index has
## to read as the last monitor that does exist rather than as an engine error.
func effective_screen(index: int) -> int:
	return clampi(index, 0, screen_count() - 1)


## Reads the display, works out the plan and applies it in one step.
func apply_for(record: GraphicsSettings) -> void:
	apply(DisplayModePlan.of(
		record, usable_rects(), is_fullscreen(), current_screen(), primary_screen()
	))


## Applies one plan, in the order a multi-monitor machine needs.
##
## The window is never sent to a monitor while it covers one: the engine drops that screen
## change, and the size and position that follow are written against the monitor the window is
## still on. So a plan that leaves fullscreen or changes monitor comes down first, is sized and
## placed inside the monitor it is going to, and only then takes its final mode - a fullscreen
## window that is bigger than its new monitor would otherwise resolve back to the old one.
##
## A plan with no opinion about where the window sits - the record kept its monitor and its mode -
## still owns the monitor it opens on, so a window left on a panel that is no longer attached (or
## remembered at a corner no longer on any screen) is pulled back inside. Nothing that actually
## fits is moved: that is the player's placement, not the game's to tidy up.
func apply(plan: DisplayModePlan) -> void:
	if not can_move_window():
		return
	if plan.needs_windowed_hop:
		set_mode(false)
	set_screen(plan.screen)
	if plan.needs_windowed_hop or not plan.fullscreen:
		set_size(plan.size)
		if plan.has_position:
			set_position(plan.position)
		else:
			_pull_inside(plan)
	set_mode(plan.fullscreen)
	set_resizable(plan.resizable)


## Turns fullscreen on or off for the window. A mode the window already has is not written
## again: it would be the only change a redundant plan made, and one display change can send
## several plans in a single frame.
func set_mode(fullscreen: bool) -> void:
	if not can_move_window():
		return
	if is_fullscreen() == fullscreen:
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


## Sends the window to a monitor. Only honoured while the window is windowed.
func set_screen(screen: int) -> void:
	if not can_move_window():
		return
	DisplayServer.window_set_current_screen(screen)


## Sets the windowed size, in pixels.
func set_size(size: Vector2i) -> void:
	if not can_move_window():
		return
	DisplayServer.window_set_size(size)


## Puts the window's top-left corner at a point on the desktop.
func set_position(position: Vector2i) -> void:
	if not can_move_window():
		return
	DisplayServer.window_set_position(position)


## Lets the border resize the window, or takes that away.
func set_resizable(resizable: bool) -> void:
	if not can_move_window():
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, not resizable)


## How the canvas letterboxes inside the window: `keep` letterboxes the design frame,
## `expand` fills whatever shape the window has.
##
## This is a property of the Window rather than of the DisplayServer, so the window is passed
## in: the plan is pure and this class never holds state the engine already holds.
func set_content_aspect(window: Window, aspect: String) -> void:
	if is_headless() or window == null:
		return
	window.content_scale_aspect = DisplayModePlan.window_aspect(aspect)


## How much the UI scale multiplies the canvas. Applied here rather than at the call site so
## every window write this game makes is one of the calls on this class.
func set_ui_scale(window: Window, factor: float) -> void:
	if is_headless() or window == null:
		return
	window.content_scale_factor = clampf(factor, 0.5, 8.0)


## Forces the font oversampling factor. Zero restores the automatic one, which is the canvas
## scale the engine has measured - the value a tester wants to compare against.
func set_oversampling(window: Window, factor: float) -> void:
	if is_headless() or window == null:
		return
	window.oversampling_override = maxf(factor, 0.0)
#endregion


#region Private Methods
# A window is only written when it really is outside: a corner that still fits is where the
# player put it. An unreadable display carries no rect to clamp against, so nothing is moved.
func _pull_inside(plan: DisplayModePlan) -> void:
	if is_headless() or plan.usable.size.x <= 0 or plan.usable.size.y <= 0:
		return
	var origin: Vector2i = window_position()
	var clamped: Vector2i = DisplayModePlan.clamp_origin(origin, plan.size, plan.usable)
	if clamped != origin:
		set_position(clamped)
#endregion
