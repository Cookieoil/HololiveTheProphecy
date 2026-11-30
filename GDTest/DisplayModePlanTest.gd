class_name DisplayModePlanTest
extends GdUnitTestSuite
## Locks the translation from a display record to a window on a machine that may not have
## the monitor the record names: a monitor that exists, a size that fits the screen it opens
## on, a centre inside that screen, and the windowed hop a fullscreen monitor move needs
## before it can happen at all.

const RECORD_PATH: String = "user://display_mode_plan_test.json"
const LAPTOP: Rect2i = Rect2i(0, 0, 1366, 768)
const LEFT_OF_PRIMARY: Rect2i = Rect2i(-1600, 0, 1600, 900)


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


## A 1920x1080 window on a 1366x768 panel puts its own title bar off the screen.
func test_a_window_larger_than_the_monitor_is_cut_down_to_fit() -> void:
	var plan: DisplayModePlan = DisplayModePlan.of(
		_record(false, 0, Vector2i(1920, 1080)), _one_monitor(), false, 0
	)
	assert_that(plan.size).is_equal(Vector2i(1366, 768))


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
