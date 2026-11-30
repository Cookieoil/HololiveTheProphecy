class_name DisplayScaleKeeperTest
extends GdUnitTestSuite
## Locks the node that notices the player moving the window between monitors.
##
## The keeper's whole job is *when*: the record says what should be on screen, and this says the
## question has to be asked again. A monitor hop produces a burst of window notifications - a
## size, a position and often a DPI change in the same frame - and re-applying three times would
## resize the window three times, so the burst has to collapse into one request.

var _resyncs: int = 0
var _screen: int = 0


func before_test() -> void:
	_resyncs = 0
	_screen = 0


## The complaint itself: a window dragged onto another monitor reports several changes at once,
## and the record is applied once.
func test_a_burst_of_window_notifications_asks_for_one_resync() -> void:
	var keeper: DisplayScaleKeeper = await _keeper()
	keeper.notification(Node.NOTIFICATION_WM_SIZE_CHANGED)
	keeper.notification(Node.NOTIFICATION_WM_POSITION_CHANGED)
	keeper.notification(Node.NOTIFICATION_WM_DPI_CHANGE)
	assert_int(_resyncs).is_equal(0)
	assert_bool(keeper.is_pending()).is_true()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_resyncs).is_equal(1)
	assert_bool(keeper.is_pending()).is_false()


func test_a_dpi_change_alone_asks_for_a_resync() -> void:
	var keeper: DisplayScaleKeeper = await _keeper()
	keeper.notification(Node.NOTIFICATION_WM_DPI_CHANGE)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_resyncs).is_equal(1)


## The keeper is mounted for the whole run, so it must not spend a request on anything that is
## not a window change - a focus or theme notification is not a reason to resize a window.
func test_an_unrelated_notification_is_ignored() -> void:
	var keeper: DisplayScaleKeeper = await _keeper()
	keeper.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	keeper.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_resyncs).is_equal(0)


## The case the size and DPI notifications cannot see: two monitors at the same OS scale, one
## landscape and one portrait. Dragging a 1280x720 window onto the taller-but-narrower panel
## changes neither its size nor its scale - only where it is - so the position notification is
## the only evidence the record now describes the wrong monitor.
func test_a_move_between_monitors_of_the_same_scale_asks_for_a_resync() -> void:
	var keeper: DisplayScaleKeeper = await _keeper()
	assert_int(keeper.current_screen()).is_equal(0)
	_screen = 1
	keeper.notification(Node.NOTIFICATION_WM_POSITION_CHANGED)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_resyncs).is_equal(1)


## Moving the window around the monitor it is already on is not a monitor change: a resync
## there would be a resync per mouse motion.
func test_moving_within_one_monitor_asks_for_nothing() -> void:
	var keeper: DisplayScaleKeeper = await _keeper()
	keeper.notification(Node.NOTIFICATION_WM_POSITION_CHANGED)
	keeper.notification(Node.NOTIFICATION_WM_POSITION_CHANGED)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_resyncs).is_equal(0)


func _keeper() -> DisplayScaleKeeper:
	var keeper: DisplayScaleKeeper = DisplayScaleKeeper.new()
	keeper.screen_probe = _probe_screen
	add_child(keeper)
	auto_free(keeper)
	keeper.resync_requested.connect(_count_resync)
	return keeper


func _probe_screen() -> int:
	return _screen


func _count_resync() -> void:
	_resyncs += 1
