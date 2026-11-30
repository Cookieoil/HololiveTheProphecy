class_name DisplayScaleKeeper
extends Node
## Notices the player moving the game window to another monitor and asks for the display
## record to be re-applied.
##
## A display change made in the options window is one call, but a window dragged onto another
## monitor is not a call at all: the OS (or the engine, for a DPI change) resizes it, rescales
## it for the new surface, and nothing in the options window runs. The letterbox mode and the
## UI scale stay at the values the previous monitor needed, so the picture keeps a scale
## factor that no longer matches the screen it is on - which is what makes the text on a
## second, differently shaped monitor look soft next to the monitor it came from.
##
## This is the only thing that notices. It listens for the engine's window notifications and
## asks the binding to re-apply, coalescing a burst into one call: a single drag reports a
## size, a position and often a DPI change, and re-applying three times in one frame would
## resize the window three times.
##
## It decides nothing itself, exactly like DisplayWindowBackend: what should be on screen is
## the record's job, and this only says *when* the question has to be asked again.

#region Signals
## The window moved, was resized, or landed on a monitor with a different DPI scale.
signal resync_requested()
#endregion

#region Public Variables
## How the keeper asks which monitor the window is on. A seam, like the binding's window
## backend: a test has no second monitor to drag a window onto, so it answers instead. When
## it is not set the keeper asks the engine.
var screen_probe: Callable = Callable()
#endregion

#region Private Variables
# True while a re-apply is already queued for this frame.
var _pending: bool = false
# The monitor the window was last seen on, so a move between two monitors of the *same* DPI
# scale is still noticed: that drag reports nothing but a position change.
var _last_screen: int = -1
#endregion

#region Lifecycle Methods
func _ready() -> void:
	_last_screen = current_screen()
#endregion


#region Public Methods
## Whether a re-apply is already queued. A test reads this to prove a burst of notifications
## produced one call rather than one per notification.
func is_pending() -> bool:
	return _pending


## The monitor the window is on, as the keeper sees it.
func current_screen() -> int:
	if screen_probe.is_valid():
		var probed: Variant = screen_probe.call()
		if probed is int:
			var index: int = probed
			return maxi(index, 0)
	return maxi(DisplayServer.window_get_current_screen(), 0)
#endregion


#region Private Methods
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_DPI_CHANGE, NOTIFICATION_WM_SIZE_CHANGED:
			_queue()
		NOTIFICATION_WM_POSITION_CHANGED:
			_queue_on_monitor_change()


# A window dragged from one 100% monitor to another keeps its size and its scale: the only
# thing that changes is where it is, so the position notification is the only chance there is
# to notice that the record is now describing the wrong monitor.
func _queue_on_monitor_change() -> void:
	var screen: int = current_screen()
	if screen == _last_screen:
		return
	_last_screen = screen
	_queue()


# call_deferred rather than a timer or a frame await: the deferral queue is the engine's own
# end-of-frame hook, and the flag is what turns the burst into a single re-apply.
func _queue() -> void:
	_last_screen = current_screen()
	if _pending:
		return
	_pending = true
	_resync.call_deferred()


func _resync() -> void:
	_pending = false
	resync_requested.emit()
#endregion
