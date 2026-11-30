class_name DisplayModePlanTest
extends GdUnitTestSuite
## Locks the translation from a display record to a window on a machine that may not have
## the monitor the record names: a monitor that exists, a size that fits the screen it opens
## on, a centre inside that screen, and the windowed hop a fullscreen monitor move needs
## before it can happen at all.

const RECORD_PATH: String = "user://display_mode_plan_test.json"
const LAPTOP: Rect2i = Rect2i(0, 0, 1366, 768)
const LEFT_OF_PRIMARY: Rect2i = Rect2i(-1600, 0, 1600, 900)
const PORTRAIT_PANEL: Rect2i = Rect2i(0, 0, 1080, 1920)


func _record(fullscreen: bool, index: int, resolution: Vector2i) -> GraphicsSettings:
	var record: GraphicsSettings = GraphicsSettings.new(RECORD_PATH)
	record.fullscreen = fullscreen
	record.display_index = index
	record.resolution = resolution
	return record


func _one_monitor() -> Array[Rect2i]:
	var rects: Array[Rect2i] = [LAPTOP]
	return rects


## A record written on a two-monitor desktop must open on this laptop, not nowhere.
func test_a_monitor_this_machine_does_not_have_falls_back_to_the_one_it_has() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 2, Vector2i(1280, 720)), _one_monitor(), false, 0
	)
	assert_int(plan.screen).is_equal(0)


## A 1920x1080 window on a 1366x768 panel puts its own title bar off the screen, and it is cut
## down on both axes by the same factor: one pixel narrower than the panel is the price of the
## window keeping the 16:9 shape of the frame it shows.
func test_a_window_larger_than_the_monitor_is_cut_down_to_fit() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1920, 1080)), _one_monitor(), false, 0
	)
	assert_that(plan.size).is_equal(Vector2i(1365, 768))


## A portrait panel is the case every scaling complaint comes from: a 1600x900 window used to
## be handed a 1080x900 slot - clamped on each axis, so no longer 16:9 and therefore resampled
## at two different ratios on screen. Proportional fit keeps the window the frame's shape.
func test_a_wide_window_on_a_portrait_panel_keeps_the_frames_shape() -> void:
	var rects: Array[Rect2i] = [LAPTOP, PORTRAIT_PANEL]
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 1, Vector2i(1600, 900)), rects, false, 0
	)
	assert_that(plan.size).is_equal(Vector2i(1080, 608))
	assert_that(plan.position).is_equal(Vector2i(0, 656))
	assert_float(float(plan.size.x) / float(plan.size.y)).is_equal_approx(16.0 / 9.0, 0.01)


func test_a_fixed_ratio_letterboxes_the_canvas() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1280, 720)), _one_monitor(), false, 0
	)
	assert_str(plan.content_aspect).is_equal(DisplayModePlan.ASPECT_KEEP)
	assert_str(DisplayModePlan.aspect_for(GraphicsSettings.ASPECT_CINEMA)).is_equal(
		DisplayModePlan.ASPECT_KEEP
	)


## "Unconstrained" is the one choice that asks the canvas to fill the window it is given,
## which is why it is the one choice that is not letterboxed.
func test_unconstrained_fills_the_window() -> void:
	var record: GraphicsSettings = _record(false, 0, Vector2i(1280, 720))
	record.aspect_ratio = GraphicsSettings.ASPECT_FREE
	var plan: DisplayModePlan = DisplayModePlan.of(record, _one_monitor(), false, 0)
	assert_str(plan.content_aspect).is_equal(DisplayModePlan.ASPECT_EXPAND)


## The mode a record asks for is one call away from the value the window is given, and the two
## mappings sit next to each other so a "Unconstrained" window can never be letterboxed.
func test_the_canvas_mode_maps_onto_the_engines_own_value() -> void:
	assert_int(DisplayModePlan.window_aspect(DisplayModePlan.ASPECT_KEEP)).is_equal(
		Window.CONTENT_SCALE_ASPECT_KEEP
	)
	assert_int(DisplayModePlan.window_aspect(DisplayModePlan.ASPECT_EXPAND)).is_equal(
		Window.CONTENT_SCALE_ASPECT_EXPAND
	)


## The debug tools open a screen-shaped window to reproduce a vertical monitor on a landscape
## one, so the shape they produce is the thing that has to hold.
func test_the_portrait_test_window_is_screen_shaped_and_fits() -> void:
	var landscape: Vector2i = DisplayModePlan.portrait_window(Rect2i(0, 0, 1920, 1080))
	assert_that(landscape).is_equal(Vector2i(608, 1080))
	assert_int(landscape.y).is_less_equal(1080)
	var portrait: Vector2i = DisplayModePlan.portrait_window(PORTRAIT_PANEL)
	assert_that(portrait).is_equal(Vector2i(1080, 1920))


func test_a_portrait_panel_is_reported_as_one() -> void:
	assert_bool(DisplayModePlan.is_portrait(PORTRAIT_PANEL)).is_true()
	assert_bool(DisplayModePlan.is_portrait(LAPTOP)).is_false()


## A window dragged onto a narrower monitor can keep a corner outside it; the nearest origin
## inside the screen is what the resync moves it to.
func test_an_origin_outside_the_monitor_is_pulled_inside() -> void:
	assert_that(DisplayModePlan.clamp_origin(
		Vector2i(2000, 100), Vector2i(1280, 720), PORTRAIT_PANEL
	)).is_equal(Vector2i(0, 100))
	assert_that(DisplayModePlan.clamp_origin(
		Vector2i(-200, -50), Vector2i(1280, 720), PORTRAIT_PANEL
	)).is_equal(Vector2i(0, 0))


## The engine only honours a screen change for a windowed window, so a fullscreen move has to
## come down, change screen and go back up.
func test_a_fullscreen_move_between_monitors_has_to_come_down_first() -> void:
	var rects: Array[Rect2i] = [LAPTOP, LEFT_OF_PRIMARY]
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(true, 1, Vector2i(1280, 720)), rects, true, 0
	)
	assert_bool(plan.needs_windowed_hop).is_true()
	assert_int(plan.screen).is_equal(1)


func test_fullscreen_on_the_same_monitor_never_hops() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(true, 0, Vector2i(1280, 720)), _one_monitor(), true, 0
	)
	assert_bool(plan.needs_windowed_hop).is_false()


## Coming out of fullscreen leaves the window at the fullscreen size in the fullscreen place,
## so the one thing that must happen is putting it back inside the screen.
func test_leaving_fullscreen_lands_the_window_centred() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1280, 720)), _one_monitor(), true, 0
	)
	assert_bool(plan.has_position).is_true()
	assert_that(plan.position).is_equal(Vector2i(43, 24))


## A window that keeps its monitor and its mode is where the player put it; moving it would be
## the game tidying up after somebody who did not ask.
func test_a_window_that_keeps_its_monitor_is_left_where_it_is() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1280, 720)), _one_monitor(), false, 0
	)
	assert_bool(plan.has_position).is_false()


## A monitor to the left of the primary one has a negative origin, which is exactly where a
## window that is centred with unsigned arithmetic ends up off the screen.
func test_a_monitor_left_of_the_primary_one_centres_at_its_own_origin() -> void:
	var rects: Array[Rect2i] = [LAPTOP, LEFT_OF_PRIMARY]
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 1, Vector2i(1280, 720)), rects, false, 0
	)
	assert_that(plan.position).is_equal(Vector2i(-1440, 90))


## A headless runner cannot describe its display, and a plan that invented a size for it would
## be guessing at the window the tooling pins.
func test_an_unreadable_display_is_not_clamped() -> void:
	var rects: Array[Rect2i] = []
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(true, 3, Vector2i(2560, 1440)), rects, false, 0
	)
	assert_int(plan.screen).is_equal(0)
	assert_that(plan.size).is_equal(Vector2i(2560, 1440))
	assert_bool(plan.has_position).is_false()


func test_the_resizing_choice_rides_along() -> void:
	var record: GraphicsSettings = _record(false, 0, Vector2i(1280, 720))
	record.window_resizing = false
	var plan: DisplayModePlan = DisplayModePlan.of(record, _one_monitor(), false, 0)
	assert_bool(plan.resizable).is_false()


## The shipped record names the monitor the OS calls primary, so a two-monitor desktop that
## enumerates the vertical panel first no longer shrinks the game's 1280x720 window onto it.
func test_the_default_record_opens_on_the_monitor_the_os_calls_primary() -> void:
	var rects: Array[Rect2i] = [PORTRAIT_PANEL, LAPTOP]
	var record: GraphicsSettings = GraphicsSettings.new(RECORD_PATH)
	var plan: DisplayModePlan = DisplayModePlan.of(record, rects, false, 0, 1)
	assert_int(plan.screen).is_equal(1)
	assert_that(plan.size).is_equal(Vector2i(1280, 720))


## A monitor the player named is the monitor they meant, whichever one the OS calls primary.
func test_a_named_monitor_ignores_which_one_is_primary() -> void:
	var rects: Array[Rect2i] = [PORTRAIT_PANEL, LAPTOP]
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1280, 720)), rects, false, 1, 1
	)
	assert_int(plan.screen).is_equal(0)
	assert_that(plan.size).is_equal(Vector2i(1080, 608))


## Leaving fullscreen is the hop without the way back up: the engine drops a screen change while
## the window covers one, and the rectangle it restores is the one the player had before
## fullscreen - which can be on the monitor they are leaving. So the window comes down first and
## is placed inside the monitor it lands on.
func test_leaving_fullscreen_on_another_monitor_comes_down_first() -> void:
	var rects: Array[Rect2i] = [LAPTOP, PORTRAIT_PANEL]
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 1, Vector2i(1280, 720)), rects, true, 0
	)
	assert_bool(plan.needs_windowed_hop).is_true()
	assert_int(plan.screen).is_equal(1)
	assert_bool(plan.has_position).is_true()
	assert_that(plan.size).is_equal(Vector2i(1080, 608))
	assert_that(plan.position).is_equal(Vector2i(0, 656))


## The same hop on one monitor: the restored windowed rectangle is not the record's size, so it
## still has to be written while the window is windowed.
func test_leaving_fullscreen_on_the_same_monitor_comes_down_first_too() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1280, 720)), _one_monitor(), true, 0
	)
	assert_bool(plan.needs_windowed_hop).is_true()
	assert_bool(plan.has_position).is_true()


## A windowed window asked to go fullscreen on another monitor is placed inside that monitor
## while it is still windowed: a window wider than the panel it is moving to would otherwise be
## resolved back to the monitor it came from the moment it goes fullscreen.
func test_going_fullscreen_on_another_monitor_places_the_window_first() -> void:
	var rects: Array[Rect2i] = [LAPTOP, PORTRAIT_PANEL]
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(true, 1, Vector2i(1280, 720)), rects, false, 0
	)
	assert_bool(plan.needs_windowed_hop).is_true()
	assert_bool(plan.has_position).is_true()
	assert_that(plan.size).is_equal(Vector2i(1080, 608))
	assert_that(plan.position).is_equal(Vector2i(0, 656))


## Going fullscreen on the monitor the window is already on moves nothing: there is no monitor
## to place it inside, and the record has no say in where the window sits.
func test_going_fullscreen_where_the_window_already_is_moves_nothing() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(true, 0, Vector2i(1280, 720)), _one_monitor(), false, 0
	)
	assert_bool(plan.needs_windowed_hop).is_false()
	assert_bool(plan.has_position).is_false()


## The plan carries the monitor it resolved against, so a window that starts outside that monitor
## can be pulled back inside without reading the display a second time.
func test_the_plan_carries_the_monitor_it_resolved_against() -> void:
	var rects: Array[Rect2i] = [LAPTOP, PORTRAIT_PANEL]
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 1, Vector2i(1280, 720)), rects, false, 0
	)
	assert_that(plan.usable).is_equal(PORTRAIT_PANEL)


## A display that cannot be read carries no rect, which is the one case where a caller must not
## clamp a window against it: the rect would read as an origin at zero with no size.
func test_an_unreadable_display_carries_no_usable_rect() -> void:
	var rects: Array[Rect2i] = []
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1280, 720)), rects, false, 0
	)
	assert_that(plan.usable).is_equal(Rect2i())
