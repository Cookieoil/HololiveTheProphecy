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


## How many monitors the display reports, never less than one.
func screen_count() -> int:
	return maxi(DisplayServer.get_screen_count(), 1)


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


## The monitor the window is on right now.
func current_screen() -> int:
	return DisplayServer.window_get_current_screen()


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
	apply(DisplayModePlan.of(record, usable_rects(), is_fullscreen(), current_screen()))


## Applies one plan, in the order a multi-monitor machine needs.
func apply(plan: DisplayModePlan) -> void:
	if is_headless():
		return
	if plan.needs_windowed_hop:
		set_mode(false)
	set_screen(plan.screen)
	set_mode(plan.fullscreen)
	if not plan.fullscreen:
		set_size(plan.size)
		if plan.has_position:
			set_position(plan.position)
	set_resizable(plan.resizable)


## Turns fullscreen on or off for the window.
func set_mode(fullscreen: bool) -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


## Sends the window to a monitor. Only honoured while the window is windowed.
func set_screen(screen: int) -> void:
	DisplayServer.window_set_current_screen(screen)


## Sets the windowed size, in pixels.
func set_size(size: Vector2i) -> void:
	DisplayServer.window_set_size(size)


## Puts the window's top-left corner at a point on the desktop.
func set_position(position: Vector2i) -> void:
	DisplayServer.window_set_position(position)


## Lets the border resize the window, or takes that away.
func set_resizable(resizable: bool) -> void:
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
