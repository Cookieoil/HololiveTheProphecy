class_name HudTooltipOverlayPlaytestTest
extends GdUnitTestSuite
## Locks where a hovered top-bar widget's tooltip is drawn, through the route a player takes: a
## real pointer at the widget, then the slab that hover opened.
##
## Godot builds its own tooltip inside an embedded `PopupPanel`, a Window whose render target is
## laid out at the canvas scale and then composited onto the board - 238x65 at canvas scale 0.9375
## and 380x104 at 1.5, against a 253x69 tooltip - so the label is resampled before the player sees
## it. Writing a denser `oversampling_override` to that popup cannot fix it, because the write caps
## the target at one atlas pixel per canvas pixel; that is why the slab is drawn on the board
## instead. `HudTooltipTest` holds the content and the chrome, and this holds the surface they land
## on, which is the half a capture of the popup cannot show.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"
const MERGES_PATH: String = "HUD/TopBar/Margin/HBox/CenterGroup/MergesStat"
const WAVE_PATH: String = "HUD/TopBar/Margin/HBox/LeftGroup/WaveStat"
## A fixed seed, so the deal behind the tooltip is the same on every run.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 900
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync:
## at the real frame delta a tween would need thousands of frames of game time.
const TIME_SCALE: float = 8.0
## Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
const CONSENT_PATH: String = "user://_playtest_consent.json"
const AUDIO_PATH: String = "user://_playtest_audio.json"
const DISPLAY_DIR: String = "user://_playtest_display"
## Board space with no widget under it, so leaving a stat is the only thing the move does.
const OFF_BAR: Vector2 = Vector2(640.0, 400.0)
const MERGES_TITLE: String = "Merges"
const MERGES_BODY: String = "Merges left this turn. A merge fuses two cards into a stronger one."

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()


## The whole point of the overlay: the slab is a child of the board's canvas, so nothing
## resamples it on the way to the screen.
func test_a_hovered_widget_draws_its_slab_on_the_board() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()
	assert_object(overlay.current_anchor()).is_equal(stat)

	var slab: PanelContainer = overlay.slab()
	assert_object(slab).is_not_null()
	if slab == null:
		return
	# `get_window()` is the nearest Window above the slab, so equality with the scene's own window
	# is what proves no embedded subwindow sits between the text and the board.
	assert_object(slab.get_window()).is_equal(scene.get_window())
	assert_array(_texts(slab)).contains_exactly([MERGES_TITLE, MERGES_BODY])


## The engine's own tooltip popup must not be built as well, or the player would see two slabs
## and the soft one would still be there.
func test_the_engine_tooltip_popup_is_never_built() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	assert_object(_engine_popup()).is_null()


## One slab at a time: moving along the bar hands the tooltip to the widget under the pointer
## instead of leaving the previous one on screen.
func test_moving_to_another_widget_hands_the_slab_over() -> void:
	var scene: BattleScene = await _open()
	var merges: Control = scene.get_node_or_null(MERGES_PATH) as Control
	var wave: Control = scene.get_node_or_null(WAVE_PATH) as Control
	assert_object(merges).is_not_null()
	assert_object(wave).is_not_null()
	if merges == null or wave == null:
		return

	_driver.hover_control(merges)
	await _frames(SETTLE_FRAMES)
	_driver.hover_control(wave)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_object(overlay.current_anchor()).is_equal(wave)
	var texts: Array[String] = _texts(overlay.slab())
	assert_int(texts.size()).is_equal(2)
	if texts.size() != 2:
		return
	assert_str(texts[0]).is_equal("Wave")


## Leaving the bar has to take the tooltip with it: a slab that outlives its hover is a tooltip
## the cursor no longer owns.
func test_leaving_the_bar_closes_the_slab() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()

	_driver.hover_at(OFF_BAR)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


# The disclosure is shown once per launch and never in a headless run, so this is only a click
# when it is up.
func _dismiss_consent() -> void:
	if _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _wait_for_player_action() -> void:
	var state: GameState = _scene.game_manager.state
	for i: int in range(MAX_WAIT_FRAMES):
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await _frames(1)


func _texts(slab: Node) -> Array[String]:
	var texts: Array[String] = []
	if slab == null:
		return texts
	for node: Node in slab.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			texts.append(label.text)
	return texts


# Any visible `PopupPanel` in the tree: the shape of the popup the engine would have built.
func _engine_popup() -> Window:
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is PopupPanel and (node as Window).visible:
			return node as Window
		for child: Node in node.get_children(true):
			stack.append(child)
	return null


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame
