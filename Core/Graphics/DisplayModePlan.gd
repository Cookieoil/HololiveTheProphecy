class_name DisplayModePlan
extends RefCounted
## The window one display record asks for, worked out against the monitors this machine
## actually has: which monitor, whether it is covered, how big the window is and where it
## sits.
##
## The record is a wish - "1920x1080, fullscreen, monitor 2" - and a machine with a single
## 1366x768 panel has to turn that wish into something the player can still see. That
## translation is the part that goes wrong on real hardware and cannot be reproduced on a
## headless runner, so it lives here where it can be tested: nothing in this file reads a
## DisplayServer, and Scenes/BattleScene/DisplayWindowBackend.gd is what reads the display
## and sends the calls a plan describes.
##
## The subtlety is the hop. A fullscreen window cannot be moved between monitors - the engine
## only honours a screen change for a windowed one - so a fullscreen move has to come down to
## windowed, change screen and go back up, in that order.

#region Public Variables
## The monitor the window belongs on, clamped to one that exists.
var screen: int = 0
## Whether the window covers it.
var fullscreen: bool = false
## The windowed size, clamped to fit the monitor it opens on.
var size: Vector2i = Vector2i.ZERO
## Where the window is centred. Only meaningful when `has_position` is true.
var position: Vector2i = Vector2i.ZERO
## Whether this plan has an opinion about where the window sits. It does when the display
## could describe the monitor and the window is changing shape - a window that keeps its
## monitor and its mode is left where the player put it.
var has_position: bool = false
## Whether the border may resize the window.
var resizable: bool = true
## True when the window has to drop to windowed before it can change monitor.
var needs_windowed_hop: bool = false
#endregion

#region Public Methods
## The window one record asks for. `usable_rects` is one entry per attached monitor, in the
## order the display reports them, so the monitor, the size and the position are all checked
## against the surface the window will really open on. An empty array means the display could
## not be read, and then nothing is clamped and nothing is moved.
static func of(
	record: GraphicsSettings,
	usable_rects: Array[Rect2i],
	current_fullscreen: bool,
	current_screen: int
) -> DisplayModePlan:
	var plan: DisplayModePlan = new()
	plan.screen = clampi(record.display_index, 0, maxi(usable_rects.size(), 1) - 1)
	plan.fullscreen = record.fullscreen
	plan.resizable = record.window_resizing
	plan.needs_windowed_hop = (
		current_fullscreen and plan.fullscreen and plan.screen != current_screen
	)
	var usable: Rect2i = _rect_at(usable_rects, plan.screen)
	plan.size = _fit_in(record.resolution, usable)
	var known: bool = usable.size.x > 0 and usable.size.y > 0
	var reshaping: bool = plan.screen != current_screen or current_fullscreen
	plan.has_position = known and not plan.fullscreen and reshaping
	if plan.has_position:
		plan.position = usable.position + (usable.size - plan.size) / 2
	return plan
#endregion


#region Private Methods
static func _rect_at(usable_rects: Array[Rect2i], index: int) -> Rect2i:
	if index < 0 or index >= usable_rects.size():
		return Rect2i()
	return usable_rects[index]


# A window taller or wider than the monitor it opens on puts its own title bar and its own
# buttons off the screen, so the size is the one thing that is always cut down to fit.
static func _fit_in(wanted: Vector2i, usable: Rect2i) -> Vector2i:
	var size: Vector2i = Vector2i(maxi(wanted.x, 1), maxi(wanted.y, 1))
	if usable.size.x <= 0 or usable.size.y <= 0:
		return size
	return Vector2i(clampi(size.x, 1, usable.size.x), clampi(size.y, 1, usable.size.y))
#endregion
