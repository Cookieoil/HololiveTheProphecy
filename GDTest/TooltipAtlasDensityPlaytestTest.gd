class_name TooltipAtlasDensityPlaytestTest
extends GdUnitTestSuite
## Locks the atlas density of the popup the engine builds for a hovered top-bar widget, through the
## route a player takes: a real pointer at the widget, then the `PopupPanel` Godot made for that
## hover.
##
## A tooltip is not drawn on the board. `Viewport::_gui_show_tooltip()` puts it in an embedded
## Window of its own, and `Window::_update_viewport_size()` fills that window's font oversampling
## in with the canvas scale - never the supersampled factor `FontOversampling` asks of the board -
## so on the 1200 px vertical panel the board was sharp while the tooltip was rasterised at
## 0.9375. That is the soft label in the bug report.
##
## SubwindowOversamplingKeeperTest holds the mechanism and DisplayOptionBindingTest holds the
## binding that drives it; this holds the two together at the only place a player can see them.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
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
## A top-bar stat with a hover tooltip, the widget in the report.
const STAT_PATH: String = "HUD/TopBar/Margin/HBox/CenterGroup/MergesStat"

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()


func test_a_hovered_tooltip_is_held_at_the_window_atlas_density() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(STAT_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	var tooltip: Window = _tooltip_popup()
	assert_object(tooltip).is_not_null()
	if tooltip == null:
		return
	var canvas_scale: float = scene.get_window().get_final_transform().get_scale().x
	assert_float(tooltip.oversampling_override).is_equal(
		FontOversampling.resolved(0.0, canvas_scale)
	)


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


# The tooltip the engine built for the hover, wherever it parented it: Godot nests the popup under
# the widget whose hover opened it rather than on the window, and frees it on hover-out.
func _tooltip_popup() -> Window:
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
