class_name DisplayModePlan
extends RefCounted
## The window one display record asks for, worked out against the monitors this machine
## actually has: which monitor, whether it is covered, how big the window is, where it
## sits and how the design frame letterboxes inside it.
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
## windowed, change screen and go back up, in that order. Leaving fullscreen is the same hop
## without the way back up: the engine restores the windowed rectangle the player had before
## fullscreen, which can be on the monitor they are leaving, so the window has to be placed
## inside the monitor it lands on while it is still windowed.
##
## The second subtlety is the shape. The game is authored at 1280x720 and the canvas is
## scaled to whatever window it is given, so a window whose shape does not match the frame is
## not a cosmetic detail: the engine then scales the two axes by different amounts (measured
## on a 1129x635 window: 0.88125 across, 0.88194 down) and every glyph is resampled
## anisotropically. Cutting an oversized window down proportionally instead of clamping each
## axis keeps the window the shape of the frame it shows.

#region Constants
## The canvas modes a record can ask for. A fixed ratio letterboxes the design frame; only
## "Unconstrained" asks the canvas to fill whatever shape the window happens to be.
const ASPECT_KEEP: String = "keep"
const ASPECT_EXPAND: String = "expand"
## Width over height of the screen-shaped panel the debug tools reproduce: a phone held up.
const PORTRAIT_RATIO: float = 9.0 / 16.0
#endregion

#region Public Variables
## The monitor the window belongs on, clamped to one that exists.
var screen: int = 0
## Whether the window covers it.
var fullscreen: bool = false
## The windowed size, clamped to fit the monitor it opens on.
var size: Vector2i = Vector2i.ZERO
## Where the window sits. Only meaningful when `has_position` is true - a window that keeps its
## monitor and its mode is left where the player put it.
var position: Vector2i = Vector2i.ZERO
## The usable area of the monitor this plan resolved against, so a caller can pull a window that
## starts outside it back in without reading the display a second time. Empty when the display
## could not be read, which is the one case where nothing may be clamped.
var usable: Rect2i = Rect2i()
## Whether this plan has an opinion about where the window sits. It does when the display
## could describe the monitor and the window is changing monitor or leaving fullscreen - a
## window that keeps its monitor and its mode is left where the player put it.
var has_position: bool = false
## Whether the border may resize the window.
var resizable: bool = true
## True when the window has to be windowed, and already inside the target monitor, before the
## final mode lands. A screen change is only honoured for a windowed window, and a window wider
## than the monitor it is moving to would otherwise be resolved back to the monitor it came
## from the moment it goes fullscreen there.
var needs_windowed_hop: bool = false
## How the canvas letterboxes inside the window: ASPECT_KEEP for a fixed ratio,
## ASPECT_EXPAND for "Unconstrained".
var content_aspect: String = ASPECT_KEEP
#endregion

#region Public Methods
## The window one record asks for. `usable_rects` is one entry per attached monitor, in the
## order the display reports them, so the monitor, the size and the position are all checked
## against the surface the window will really open on. An empty array means the display could
## not be read, and then nothing is clamped and nothing is moved.
##
## `primary_screen` is the monitor the OS calls primary, which is the monitor the shipped
## record names instead of a number: the panel a desktop enumerates first can be a vertical
## one, and opening a 1280x720 window there shrinks it - and everything drawn in it - to a
## fraction of its size.
static func of(
	record: GraphicsSettings,
	usable_rects: Array[Rect2i],
	current_fullscreen: bool,
	current_screen: int,
	primary_screen: int = 0
) -> DisplayModePlan:
	var plan: DisplayModePlan = new()
	var wanted: int = record.resolved_display_index(primary_screen)
	plan.screen = clampi(wanted, 0, maxi(usable_rects.size(), 1) - 1)
	plan.fullscreen = record.fullscreen
	plan.resizable = record.window_resizing
	plan.content_aspect = aspect_for(record.aspect_ratio)
	plan.needs_windowed_hop = (
		plan.screen != current_screen or (current_fullscreen and not plan.fullscreen)
	)
	var monitor: Rect2i = _rect_at(usable_rects, plan.screen)
	plan.usable = monitor
	plan.size = fit_in_monitor(record.resolution, monitor)
	var known: bool = monitor.size.x > 0 and monitor.size.y > 0
	var reshaping: bool = plan.screen != current_screen or current_fullscreen
	plan.has_position = known and reshaping
	if plan.has_position:
		plan.position = centre(plan.size, monitor)
	return plan


## The canvas mode a record's aspect ratio asks for. Every fixed ratio letterboxes, because
## the frame is authored at one shape and stretching it is what makes the glyphs look wrong.
static func aspect_for(aspect_ratio: String) -> String:
	if aspect_ratio == GraphicsSettings.ASPECT_FREE:
		return ASPECT_EXPAND
	return ASPECT_KEEP


## The engine's canvas-aspect value for a mode from `aspect_for()`. Kept next to the string
## mapping so the two cannot drift, and unit-tested on its own: a Window cannot be written on a
## headless runner, so the value it would be given is the only thing that can be checked there.
static func window_aspect(mode: String) -> Window.ContentScaleAspect:
	if mode == ASPECT_EXPAND:
		return Window.CONTENT_SCALE_ASPECT_EXPAND
	return Window.CONTENT_SCALE_ASPECT_KEEP


## A window of `wanted` cut down to fit `bounds`, scaled on both axes by the same factor so
## the window keeps the shape of the frame it shows. Clamping each axis on its own handed a
## 1600x900 window a 1080x900 slot on a portrait monitor - a window that was no longer 16:9
## and so got its picture resampled at two different ratios.
static func fit_in_monitor(wanted: Vector2i, bounds: Rect2i) -> Vector2i:
	var window_size: Vector2i = Vector2i(maxi(wanted.x, 1), maxi(wanted.y, 1))
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return window_size
	var ratio: float = minf(
		minf(
			float(bounds.size.x) / float(window_size.x),
			float(bounds.size.y) / float(window_size.y)
		),
		1.0
	)
	if ratio >= 1.0:
		return window_size
	return Vector2i(
		maxi(roundi(float(window_size.x) * ratio), 1),
		maxi(roundi(float(window_size.y) * ratio), 1)
	)


## A window of `window_size` centred inside `bounds`. A monitor left of the primary one has a
## negative origin, which is exactly where unsigned arithmetic puts the window off the screen.
## The halving is written in floats and truncated back to an integer, so the platform split
## reads as the deliberate centring it is rather than as an accidental integer division.
static func centre(window_size: Vector2i, bounds: Rect2i) -> Vector2i:
	var slack: Vector2i = bounds.size - window_size
	return bounds.position + Vector2i(
		int(float(slack.x) / 2.0), int(float(slack.y) / 2.0)
	)


## The nearest origin inside `bounds` for a window of `window_size`. A window dragged onto a
## narrower monitor keeps its size and place until the player lets go, and by then part of it -
## often its title bar - can be outside the screen it is on.
static func clamp_origin(origin: Vector2i, window_size: Vector2i, bounds: Rect2i) -> Vector2i:
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return origin
	var margin: Vector2i = Vector2i(
		maxi(bounds.size.x - window_size.x, 0), maxi(bounds.size.y - window_size.y, 0)
	)
	return Vector2i(
		clampi(origin.x, bounds.position.x, bounds.position.x + margin.x),
		clampi(origin.y, bounds.position.y, bounds.position.y + margin.y)
	)


## A screen-shaped window that fits `bounds` - what the debug tools open to reproduce a
## vertical monitor on a landscape one, where a real one to drag onto is not available.
static func portrait_window(bounds: Rect2i) -> Vector2i:
	if bounds.size.y <= 0:
		return Vector2i(roundi(1920.0 * PORTRAIT_RATIO), 1920)
	var height: int = bounds.size.y
	var width: int = roundi(float(height) * PORTRAIT_RATIO)
	if bounds.size.x > 0 and width > bounds.size.x:
		width = bounds.size.x
		height = roundi(float(width) / PORTRAIT_RATIO)
	return Vector2i(maxi(width, 1), maxi(height, 1))


## Whether a monitor is taller than it is wide - the shape every scaling complaint in this
## file comes from, because the design frame only fits across such a panel by shrinking.
static func is_portrait(rect: Rect2i) -> bool:
	return rect.size.y > rect.size.x
#endregion


#region Private Methods
static func _rect_at(usable_rects: Array[Rect2i], index: int) -> Rect2i:
	if index < 0 or index >= usable_rects.size():
		return Rect2i()
	return usable_rects[index]
#endregion
