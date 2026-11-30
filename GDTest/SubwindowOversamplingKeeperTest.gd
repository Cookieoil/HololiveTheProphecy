class_name SubwindowOversamplingKeeperTest
extends GdUnitTestSuite
## Locks the density the engine's own subwindows are held at.
##
## A hover tooltip is a `PopupPanel` and a dropdown is a `PopupMenu` - Windows of their own, laid
## out on the canvas scale by `Window::_update_viewport_size()` and therefore rasterising their
## glyphs at the canvas scale while the board behind them is supersampled. On the 1200 px vertical
## panel (canvas scale 0.9375) a held 12 px tooltip line keeps 1.0055 edges per ink pixel against
## 0.3285 for the engine's own density - three times the edges - which is the soft label in the bug
## report. The route a player takes is locked in BattleScenePlaytestTest, and the same density is
## checked on every Tools/playtest_runner.tscn pass.
##
## The engine writes that density again on every layout, so the interesting case is not the first
## write: it is that the write survives the layout that follows it. The two values a test compares
## against are read from the runner rather than written down, because what the engine fills in is
## its own canvas scale and a headless runner draws at a different one than a player's monitor.

const DENSITY: float = 3.0

var _host: Window
var _canvas: Control
var _keeper: SubwindowOversamplingKeeper
# What the host and an unheld popup carry before the keeper is given a density, so the assertions
# are about who wrote a value and not about which number the runner happens to use.
var _host_density: float = 0.0
var _engine_density: float = 0.0


func before_test() -> void:
	_host = auto_free(Window.new())
	_host.size = Vector2i(640, 360)
	get_tree().root.add_child(_host)
	_canvas = auto_free(Control.new())
	_canvas.name = "Canvas"
	_host.add_child(_canvas)
	_keeper = auto_free(SubwindowOversamplingKeeper.new())
	_host.add_child(_keeper)
	_host_density = _host.oversampling_override
	_engine_density = _engine_density_of_a_popup()
	_keeper.apply(_host, DENSITY)


# One popup laid out with nobody holding it. It is freed at once so it cannot be held by the
# keeper the rest of the test runs against.
func _engine_density_of_a_popup() -> float:
	var panel := PopupPanel.new()
	_canvas.add_child(panel)
	panel.size = Vector2i(200, 60)
	var value: float = panel.oversampling_override
	panel.free()
	return value


func _make_tooltip() -> PopupPanel:
	var panel := PopupPanel.new()
	_canvas.add_child(panel)
	panel.size = Vector2i(200, 60)
	return panel


## A tooltip is created when the player first hovers something, long after the display record was
## applied, so the keeper has to notice it rather than be handed a list at start-up.
func test_a_popup_created_after_the_density_is_held() -> void:
	var panel: PopupPanel = _make_tooltip()
	assert_float(panel.oversampling_override).is_equal(DENSITY)


## Changing the UI scale while a tooltip is open has to reach the tooltip that is already there.
func test_a_popup_already_open_when_a_new_density_arrives_is_held() -> void:
	var panel: PopupPanel = _make_tooltip()
	_keeper.apply(_host, 4.0)
	assert_float(panel.oversampling_override).is_equal(4.0)


## The engine fills the subwindow's density in itself - with the canvas scale, on every layout -
## so the held value has to be re-asserted after that write rather than only set once.
func test_the_engine_writing_the_canvas_scale_again_is_undone() -> void:
	var panel: PopupPanel = _make_tooltip()
	panel.oversampling_override = _engine_density
	assert_float(panel.oversampling_override).is_equal(DENSITY)


## The layout path is the one that matters in a run: resizing the popup makes the engine lay it
## out and write its own density, and the held one has to win.
func test_a_resize_does_not_lose_the_held_density() -> void:
	var panel: PopupPanel = _make_tooltip()
	panel.size = Vector2i(320, 90)
	assert_float(panel.oversampling_override).is_equal(DENSITY)


## The window's own density is the display binding's job; holding it here as well would make two
## writers fight over one property.
func test_the_host_window_keeps_its_own_density() -> void:
	_keeper.apply(_host, DENSITY)
	assert_float(_host.oversampling_override).is_equal(_host_density)


## A popup on another surface is not resampled by this window's canvas, so it is left alone.
func test_a_popup_outside_the_host_is_left_alone() -> void:
	var panel: PopupPanel = auto_free(PopupPanel.new())
	get_tree().root.add_child(panel)
	panel.size = Vector2i(200, 60)
	assert_float(panel.oversampling_override).is_equal(0.0)


## Zero is the engine's own value. Holding it would trade places with the canvas scale the engine
## writes on every layout, so nothing is written instead.
func test_zero_stops_holding_the_subwindows() -> void:
	_keeper.apply(_host, 0.0)
	assert_float(_keeper.held_density()).is_equal(0.0)
	var panel: PopupPanel = _make_tooltip()
	assert_float(panel.oversampling_override).is_equal(_engine_density)
	assert_float(_host.oversampling_override).is_equal(_host_density)
