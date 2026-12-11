class_name BattleStagePlaytestTest
extends GdUnitTestSuite
## Locks the two things the multi-plane backdrop must never cost a player
## (Scenes/BattleScene/BattleStage.gd): a click, and a hit box that has slid away from
## where it was drawn.
##
## Real input only. The stage draws a foreground plane over the board and briefly puts a
## camera transform on the layer the units live in, which is exactly the shape of change
## that quietly swallows a press or moves a target under a pointer. Every assertion below
## reads back from Godot's own hit test through Tools/UiInteractionDriver.gd.
##
## The flag is forced on through `flag_overrides`, so the suite tests the shipped path and
## the control path side by side rather than whichever one the rollout happened to pick.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand, the rolls and the enemy intents are the same everywhere.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 1800
## Fast-forward for the intro and the deal; the cut curve is measured on the real clock.
const TIME_SCALE: float = 4.0
const SCRATCH_DIR: String = "user://battle_stage_playtest"
## Frames that land inside a skill cut's rise at 60 fps with the clock left alone.
const CUT_RISE_FRAMES: int = 5
## Comfortably longer than the longest cut the stage can be asked for.
const CUT_DONE_FRAMES: int = 90
#endregion

#region Private Variables
var _scene: BattleScene = null
var _driver: UiInteractionDriver = null
#endregion


#region Harness
func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	_remove_tree(SCRATCH_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	_scene = null
	_driver = null
	_remove_tree(SCRATCH_DIR)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(global)


func _frames(count: int) -> void:
	for _i: int in range(count):
		await get_tree().process_frame


# Mounts the battle scene the way the game does, with every answer file thrown away and the
# stage's flag forced to `stage_on`.
func _open(stage_on: bool) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	TelemetryConsentPopup.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = SCRATCH_DIR.path_join("consent.json")
	scene.audio_settings_path_override = SCRATCH_DIR.path_join("audio.json")
	scene.hotkey_settings_path_override = SCRATCH_DIR.path_join("hotkeys.json")
	scene.controller_settings_path_override = SCRATCH_DIR.path_join("controller.json")
	scene.language_settings_path_override = SCRATCH_DIR.path_join("language.json")
	scene.display_settings_dir_override = SCRATCH_DIR.path_join("display")
	scene.flag_overrides = {
		RunSaveBinding.FLAG_NAME: true,
		BattleStage.FLAG_NAME: stage_on,
	}
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


func _dismiss_consent() -> void:
	if _scene == null or _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _wait_for_player_action() -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		if _scene != null and _scene.game_manager != null and _scene.game_manager.state != null \
			and _scene.is_awaiting_player_action():
			return
		await get_tree().process_frame


func _first_enemy_ui() -> Control:
	for child: Node in _scene.enemies_container.get_children():
		if child is Control:
			return child as Control
	return null


func _stage() -> BattleStage:
	return _scene.stage_binding.stage


func _overlay() -> CanvasLayer:
	return _scene.get_node_or_null("EntityOverlay") as CanvasLayer


func _is_identity(transform: Transform2D) -> bool:
	return transform.origin.length() <= 0.001 and absf(transform.get_scale().x - 1.0) <= 0.001
#region The board stays clickable
## The whole point of drawing the planes as Node2D: a foreground silhouette over the board
## must not be a hit target. Every reachable control is asked directly, so a plane that ever
## becomes a Control fails here instead of at a player's first click.
func test_the_stage_never_takes_a_click_meant_for_the_board() -> void:
	var scene: BattleScene = await _open(true)
	assert_bool(_stage().is_active()).is_true()

	# Nothing the stage owns is a hit target: the mist and the vignette ignore the pointer,
	# and the planes are not Controls at all.
	for node: Node in _stage().find_children("*", "Control", true, false):
		var control: Control = node as Control
		assert_object(control).is_not_null()
		assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.end_turn_button))).is_true()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.settings_button))).is_true()
	var enemy: Control = _first_enemy_ui()
	assert_object(enemy).is_not_null()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(enemy))).is_true()

	# And the click that matters really lands: ending the turn is the busiest route there is.
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.end_turn_button))).is_true()


## The foreground planes have to draw over the units and still under the HUD. Both are ties
## on canvas layer 1 and 2, so the picture is decided by tree order - the property pinned
## here, because a tie resolved the other way would put a silhouette over the top bar.
func test_the_foreground_draws_over_the_board_and_under_the_hud() -> void:
	var scene: BattleScene = await _open(true)
	assert_int(_stage().get_index()).is_greater(_overlay().get_index())
	var hud: CanvasLayer = scene.get_node_or_null("HUD") as CanvasLayer
	assert_object(hud).is_not_null()
	assert_int(hud.layer).is_greater(BattleStage.FORE_LAYER)
	assert_int(_overlay().layer).is_equal(BattleStage.FORE_LAYER)
#endregion


#region A cut lands before the board is aimable
## A skill cut moves the layer the units live in. The contract is that it always lands: the
## picture is back to the identity and the same unit is still reachable at the same place,
## which is the frame a player actually clicks on.
func test_a_cut_leaves_the_board_where_the_player_last_saw_it() -> void:
	var scene: BattleScene = await _open(true)
	# The cut curve is measured on the real clock, not the harness's fast-forward.
	Engine.time_scale = 1.0
	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	var before: Rect2 = target.get_global_rect()

	_stage().focus_unit(target)
	assert_bool(_stage().rig.is_cutting()).is_true()
	await _frames(CUT_RISE_FRAMES)
	# Mid-cut the picture really is magnified - a stage that silently no-ops would pass the
	# rest of this case otherwise.
	assert_float(_overlay().transform.get_scale().x).is_greater(1.001)

	await _frames(CUT_DONE_FRAMES)
	assert_bool(_stage().rig.is_cutting()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(target))).is_true()
	assert_float(target.get_global_rect().get_center().x).is_equal_approx(
		before.get_center().x, 0.5)


## Reduced motion is a promise, not a preference: the stage must answer it with a still
## picture and no cut at all, so a player who asked for calm never sees the board move.
func test_reduced_motion_leaves_the_picture_still() -> void:
	var scene: BattleScene = await _open(true)
	AccessibilityProfile.reduced_motion = true
	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	_stage().focus_unit(target)
	_stage().impact(1.0)
	await _frames(CUT_RISE_FRAMES)
	assert_bool(_stage().rig.is_cutting()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()
	AccessibilityProfile.reset()
#endregion


#region The flag
## A resize re-measures the planes and rebuilds them. It must replace them, not stack a
## second copy of every layer: a display change would otherwise double the town's opacity
## and the copy count would keep growing with every letterbox toggle.
func test_a_rebuild_replaces_the_planes_instead_of_stacking_them() -> void:
	var scene: BattleScene = await _open(true)
	var expected: int = _stage().theme.layers.size()
	assert_int(_stage().plane_count()).is_equal(expected)
	_stage().rebuild()
	assert_int(_stage().plane_count()).is_equal(expected)


## Off for a run means the flat backdrop the scene shipped with, and a board that is not
## touched at all - the control path has to be byte for byte what it was.
func test_the_flag_off_leaves_the_flat_backdrop_and_the_board_neutral() -> void:
	var scene: BattleScene = await _open(false)
	assert_bool(_stage().is_active()).is_false()
	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	_stage().focus_unit(target)
	_stage().impact(1.0)
	await _frames(CUT_RISE_FRAMES)
	assert_bool(_stage().rig.is_cutting()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()
#endregion
#endregion