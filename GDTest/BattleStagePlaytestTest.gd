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
## Frames that land inside a skill cut's rise, for the cases that only need "some frames have
## passed" (a stage that did not move has nothing to wait for).
const CUT_RISE_FRAMES: int = 5
## Game seconds a turn lean needs to reach its target or bleed off: the planes close at 2.2 per
## second, so this leaves about a seventh of the distance.
const LEAN_SETTLE_SECONDS: float = 0.9
## The canvas layer the stage mounts its near planes on (`BattleStage._build`).
const STAGE_FORE_NAME: String = "StageFore"
## The canvas layer the far planes sit on (`BattleStage._build`).
const STAGE_BACK_NAME: String = "StageBack"
## The largest magnification change one frame of a whole turn may carry. Zoom is the channel a
## teleport shows up in however far the camera is travelling, which is why it is the measure
## here: a legitimate pan across the board covers hundreds of pixels in a frame and no zoom.
const MAX_TURN_ZOOM_STEP: float = 0.06
## How far a cue's aim may sit from the portrait of the unit it names, in pixels. The measure is
## the portrait's own middle, so anything larger is a shot framed on the card's chrome - the
## intent badge and status strip sit above it - or on the wrong unit entirely.
const AIM_SLACK: float = 8.0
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
	AccessibilityProfile.reset()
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


func _wait_for_frame(depth: float) -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		if _stage().rig.letterbox_amount() >= depth:
			return
		await get_tree().process_frame


func _settle() -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		if not _stage().rig.is_moving():
			return
		await get_tree().process_frame


func _wait_game_seconds(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()


# TEST: motion defaults on so a cut case measures one; the static cases pass it off.
func _open(stage_on: bool, motion_on: bool = true) -> BattleScene:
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
		BattleStage.MOTION_FLAG_NAME: stage_on and motion_on,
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


func _first_ally_ui() -> Control:
	for child: Node in _scene.allies_container.get_children():
		if child is Control:
			return child as Control
	return null


func _stage() -> BattleStage:
	return _scene.stage_binding.stage


func _overlay() -> CanvasLayer:
	return _scene.get_node_or_null("EntityOverlay") as CanvasLayer


func _is_identity(transform: Transform2D) -> bool:
	return transform.origin.length() <= 0.001 and absf(transform.get_scale().x - 1.0) <= 0.001


func _sprite_rect(sprite: Sprite2D) -> Rect2:
	if sprite.texture == null:
		return Rect2()
	var transform: Transform2D = sprite.get_global_transform()
	var size: Vector2 = Vector2(sprite.texture.get_width(), sprite.texture.get_height())
	var scaled: Vector2 = size * transform.get_scale().abs()
	return Rect2(transform.origin - scaled * 0.5, scaled)


func _unit_controls() -> Array[Control]:
	var result: Array[Control] = []
	for container: HBoxContainer in [_scene.enemies_container, _scene.allies_container]:
		for child: Node in container.get_children():
			if child is Control:
				result.append(child as Control)
	return result


func _first_fore_sprite() -> Sprite2D:
	var fore: CanvasLayer = _stage().get_node_or_null(STAGE_FORE_NAME) as CanvasLayer
	if fore == null:
		return null
	for node: Node in fore.find_children("*", "Sprite2D", true, false):
		return node as Sprite2D
	return null


func _first_fore_origin() -> Vector2:
	var sprite: Sprite2D = _first_fore_sprite()
	return Vector2.ZERO if sprite == null else sprite.global_position

#endregion


#region The board stays clickable
## The whole point of drawing the planes as Node2D: a foreground silhouette over the board
## must not be a hit target. Every reachable control is asked directly, so a plane that ever
## becomes a Control fails here instead of at a player's first click.
func test_the_stage_never_takes_a_click_meant_for_the_board() -> void:
	var scene: BattleScene = await _open(true)
	assert_bool(_stage().is_active()).is_true()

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


#region The foreground frames the picture instead of covering it
## The near plane is drawn over the units, so every pixel of it is a pixel taken from a
## character. A prop whose rect lands on a unit hides the portrait (and the intent badge)
## the player is reading, so the whole foreground is checked against every unit at rest.
func test_no_foreground_prop_covers_a_unit() -> void:
	await _open(true)
	var units: Array[Control] = _unit_controls()
	assert_int(units.size()).is_greater(0)
	var fore: CanvasLayer = _stage().get_node_or_null(STAGE_FORE_NAME) as CanvasLayer
	assert_object(fore).is_not_null()
	var sprites: Array[Node] = fore.find_children("*", "Sprite2D", true, false)
	assert_int(sprites.size()).is_greater(0)
	for node: Node in sprites:
		var sprite: Sprite2D = node as Sprite2D
		var rect: Rect2 = _sprite_rect(sprite)
		for unit: Control in units:
			assert_bool(rect.intersects(unit.get_global_rect())).override_failure_message(
				"%s covers the unit at %s" % [rect, unit.get_global_rect()]
			).is_false()


## A foreground entry is one prop, never a row of them. Left at its default copy count a
## plane tiles to cover the worst-case camera travel, which for a lamp-sized texture is a
## fence drawn straight across the board - exactly what this pins shut.
func test_a_foreground_plane_is_one_prop_not_a_tiled_row() -> void:
	await _open(true)
	var fore: CanvasLayer = _stage().get_node_or_null(STAGE_FORE_NAME) as CanvasLayer
	assert_object(fore).is_not_null()
	var groups: int = 0
	for node: Node in fore.get_children():
		if not node is Node2D or node is BackBufferCopy:
			continue
		var group: Node2D = node as Node2D
		var sprites: Array[Node] = group.find_children("*", "Sprite2D", true, false)
		assert_int(sprites.size()).is_equal(1)
		groups += 1
	assert_int(groups).is_greater(0)
#endregion


#region A cut lands before the board is aimable
## A skill cut moves the layer the units live in. The contract is that it always lands: the
## picture is back to the identity and the same unit is still reachable at the same place,
## which is the frame a player actually clicks on.
func test_a_cut_leaves_the_board_where_the_player_last_saw_it() -> void:
	await _open(true)
	Engine.time_scale = 1.0
	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	var before_rect: Rect2 = target.get_global_rect()

	_stage().focus_unit(target)
	assert_bool(_stage().rig.is_cutting()).is_true()
	await _wait_for_frame(0.3)
	assert_float(_overlay().transform.get_scale().x).is_greater(1.001)

	await _settle()
	assert_bool(_stage().rig.is_cutting()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(target))).is_true()
	assert_float(target.get_global_rect().get_center().x).is_equal_approx(
		before_rect.get_center().x, 0.5)


## The cinema frame is a Control mounted over the board, so it has to prove three things: it
## closes while the shot is in flight, it costs no click while it does, and it is gone -
## invisible, not merely transparent - once the board is the player's again.
func test_the_cinema_frame_closes_during_a_cut_and_is_gone_after() -> void:
	await _open(true)
	Engine.time_scale = 1.0
	var fore: String = STAGE_FORE_NAME
	var frame: Control = _stage().get_node_or_null(fore + "/Letterbox") as Control
	assert_object(frame).is_not_null()
	assert_bool(frame.visible).is_false()
	var copy: CanvasItem = _stage().get_node_or_null(fore + "/LetterboxCopy") as CanvasItem
	assert_object(copy).is_not_null()
	assert_bool(copy.visible).is_false()

	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	_stage().focus_unit(target)
	await _wait_for_frame(0.3)
	assert_bool(frame.visible).is_true()
	assert_float(_stage().rig.letterbox_amount()).is_greater(0.0)
	var drawn: Vector2 = _overlay().transform * target.get_global_rect().get_center()
	var hit: Control = _driver.hover_at(drawn)
	assert_object(hit).is_not_null()
	assert_bool(hit == target or target.is_ancestor_of(hit)).is_true()

	await _settle()
	assert_bool(frame.visible).is_false()
	assert_bool(copy.visible).is_false()
	assert_float(_stage().rig.letterbox_amount()).is_equal_approx(0.0, 0.001)


## A shot that starts while another is still flying has to aim at the unit it was handed. The
## aim is read back in the board's authored space, which is the space a unit's rect already
## lives in - so a mistranslation shows up as an aim most of a board-width off the unit. The
## measure is the portrait, not the card: a shot framed on the panel's own middle sits above
## the character it is meant to be about.
func test_a_shot_started_mid_cut_still_aims_at_the_unit_it_names() -> void:
	await _open(true)
	Engine.time_scale = 1.0
	var first: Control = _first_enemy_ui()
	var second: Control = _first_ally_ui()
	assert_object(first).is_not_null()
	assert_object(second).is_not_null()
	_stage().focus_unit(first)
	await _wait_for_frame(0.3)
	assert_bool(_is_identity(_overlay().transform)).is_false()

	var targets: Array[Control] = [first]
	_stage().play_skill_cue(second, targets, CameraChoreography.STRIKE_SINGLE, 1.2)
	var aim: Vector2 = _stage().rig.cut_focus()
	var sprite: Control = (first as UnitUI).sprite
	assert_object(sprite).is_not_null()
	var portrait: Vector2 = sprite.get_global_rect().get_center()
	assert_float(aim.distance_to(portrait)).override_failure_message(
		"aimed at %s while the portrait is at %s (board at %s)" % [
			str(aim), str(portrait), str(_overlay().transform)
		]
	).is_less(AIM_SLACK)
	await _settle()
	assert_bool(_is_identity(_overlay().transform)).is_true()


## The regression no camera-only test could see: an ally's own skill closed no frame at all. A
## unit with no Spine rig returned from its cast on the frame it began, so the scene released
## the stage on that same frame and the shot - bars, zoom and all - was cancelled before one
## was drawn. The fallback beat fixed that (GDTest/SpinePortraitFallbackTest.gd); the promise
## here is the tier that should close the frame, driven through BattleScene.play_unit_skill(),
## the method the turn loop calls, plus the release it performs straight after, and sampled per
## frame because a peak read once the call returns is a frame already opening again.
func test_a_rigless_ally_cast_still_closes_the_frame() -> void:
	var scene: BattleScene = await _open(true)
	Engine.time_scale = 1.0
	var ally: UnitUI = _first_ally_ui() as UnitUI
	assert_object(ally).is_not_null()
	var raw: Variant = DataLoader.db().skills.get("striker_1")
	assert_bool(raw is SkillData).is_true()
	var skill: SkillData = raw
	var frame: Control = _stage().get_node_or_null(STAGE_FORE_NAME + "/Letterbox") as Control
	var top_bar: Control = scene.get_node_or_null("HUD/TopBar") as Control
	assert_object(frame).is_not_null()
	assert_object(top_bar).is_not_null()

	var deepest: Array[float] = [0.0]
	var faintest: Array[float] = [1.0]
	var sample: Callable = func() -> void:
		deepest[0] = maxf(deepest[0], _stage().rig.letterbox_amount())
		faintest[0] = minf(faintest[0], top_bar.modulate.a)
	get_tree().process_frame.connect(sample)
	await scene.play_unit_skill(
		ally.unit, 1, CameraChoreography.SIGNATURE_RANK, 1.0, skill, [], false
	)
	await scene.stage_binding.release_and_wait()
	get_tree().process_frame.disconnect(sample)

	assert_float(deepest[0]).is_greater_equal(0.5)
	assert_float(faintest[0]).is_equal_approx(0.0, 0.001)

	await _settle()
	assert_float(_stage().rig.letterbox_amount()).is_equal_approx(0.0, 0.001)
	assert_bool(frame.visible).is_false()
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)


## The other half of the tier, and the reason the cut stopped wearing thin: the card a player
## throws three of a turn has to leave the picture alone. A plain cast keeps the frame open, the
## chrome opaque and the board exactly where it was authored, so the next two cards follow
## without the HUD blinking in between.
func test_a_plain_ally_cast_leaves_the_frame_open_and_the_board_still() -> void:
	var scene: BattleScene = await _open(true)
	Engine.time_scale = 1.0
	var ally: UnitUI = _first_ally_ui() as UnitUI
	assert_object(ally).is_not_null()
	var raw: Variant = DataLoader.db().skills.get("striker_1")
	assert_bool(raw is SkillData).is_true()
	var skill: SkillData = raw
	var top_bar: Control = scene.get_node_or_null("HUD/TopBar") as Control
	assert_object(top_bar).is_not_null()

	var deepest: Array[float] = [0.0]
	var sample: Callable = func() -> void:
		deepest[0] = maxf(deepest[0], _stage().rig.letterbox_amount())
	get_tree().process_frame.connect(sample)
	await scene.play_unit_skill(ally.unit, 1, 0, 1.0, skill, [], false)
	await scene.stage_binding.release_and_wait()
	get_tree().process_frame.disconnect(sample)

	assert_float(deepest[0]).is_equal_approx(0.0, 0.001)
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	assert_bool(_is_identity(_overlay().transform)).is_true()


#region The chrome steps back for the frame
## The reason the cinema frame read as a cut nobody could see on most skills: the top bar and
## the card hand draw over the bars at full alpha. The chrome stepping off is what turns a cut
## into a shot, and the board has to be handed back exactly as opaque as it was taken.
func test_the_chrome_steps_back_while_the_frame_is_closed() -> void:
	await _open(true)
	Engine.time_scale = 1.0
	var top_bar: Control = _scene.get_node_or_null("HUD/TopBar") as Control
	var hand: Control = _scene.get_node_or_null("HUD/HandBar") as Control
	var rails: CanvasLayer = _scene.get_node_or_null("BattleOverlay/MoxieRailsLayer") as CanvasLayer
	assert_object(top_bar).is_not_null()
	assert_object(hand).is_not_null()
	assert_object(rails).is_not_null()
	var rail: Control = rails.get_node_or_null("EnemyMoxieRail") as Control
	assert_object(rail).is_not_null()
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(rail.modulate.a).is_equal_approx(1.0, 0.001)

	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	_stage().focus_unit(target)
	await _wait_for_frame(0.3)
	assert_float(top_bar.modulate.a).is_less(1.0)
	assert_float(hand.modulate.a).is_less(1.0)
	assert_float(rail.modulate.a).is_less(1.0)

	await _settle()
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(hand.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(rail.modulate.a).is_equal_approx(1.0, 0.001)


## The result cutscene steps the rails off stage on its own tween, so the scene hands the chrome
## back before that starts: two authors on one alpha is a stutter, not a fade.
func test_the_scene_hands_the_chrome_back_for_the_result() -> void:
	await _open(true)
	Engine.time_scale = 1.0
	var top_bar: Control = _scene.get_node_or_null("HUD/TopBar") as Control
	assert_object(top_bar).is_not_null()
	var target: Control = _first_enemy_ui()
	_stage().focus_unit(target)
	await _wait_for_frame(0.3)
	assert_float(top_bar.modulate.a).is_less(1.0)
	_scene.stage_binding.set_cinematic_chrome(false)
	assert_bool(_stage().chrome.is_enabled()).is_false()
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	await _settle()
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)


## The message log is what tells the player what the skill did, and no modal may ever be taken
## by a shot: the fade list is combat chrome and nothing else.
func test_only_combat_chrome_is_ever_faded() -> void:
	assert_int(StageBinding.CHROME_PATHS.size()).is_greater(0)
	for path: String in StageBinding.CHROME_PATHS:
		for excluded: String in [
			"MessageLog", "Settings", "Pause", "Result", "Consent", "Tooltip", "DebugMenu",
		]:
			assert_bool(path.contains(excluded)).override_failure_message(
				"%s would fade %s" % [path, excluded]
			).is_false()
#endregion


## Reduced motion is a promise, not a preference: the stage must answer it with a still
## picture and no cut at all, so a player who asked for calm never sees the board move.
func test_reduced_motion_leaves_the_picture_still() -> void:
	await _open(true)
	AccessibilityProfile.reduced_motion = true
	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	_stage().focus_unit(target)
	_stage().impact(1.0)
	await _frames(CUT_RISE_FRAMES)
	assert_bool(_stage().rig.is_cutting()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()
	_stage().lean_toward_enemies(true)
	await _frames(CUT_RISE_FRAMES)
	assert_float(_stage().rig.camera_offset().length()).is_equal_approx(0.0, 0.001)
#endregion


#region The lean follows whose turn it is
## The lean replaced the cursor-driven parallax, so the two things that made that one tiring
## have to hold here: the planes move with the turn, and nothing the player aims at moves at
## all. Driven through the binding, because the routing is what decides whose side is acting.
func test_an_enemy_action_leans_the_planes_and_leaves_the_board_still() -> void:
	var scene: BattleScene = await _open(true)
	Engine.time_scale = 1.0
	var enemy: Control = _first_enemy_ui()
	assert_object(enemy).is_not_null()
	var before_rect: Rect2 = enemy.get_global_rect()
	scene.stage_binding.focus_unit(enemy)
	await _settle()
	await _wait_game_seconds(LEAN_SETTLE_SECONDS)
	assert_float(_stage().rig.camera_offset().y).is_greater(BattleCameraRig.TURN_LEAN.y * 0.5)
	assert_bool(_is_identity(_overlay().transform)).is_true()
	assert_float(enemy.get_global_rect().get_center().x).is_equal_approx(
		before_rect.get_center().x, 0.5)
	assert_float(enemy.get_global_rect().get_center().y).is_equal_approx(
		before_rect.get_center().y, 0.5)
	var ally: Control = _first_ally_ui()
	assert_object(ally).is_not_null()
	scene.stage_binding.focus_unit(ally)
	await _settle()
	await _wait_game_seconds(LEAN_SETTLE_SECONDS)
	assert_float(absf(_stage().rig.camera_offset().y)).is_less(
		BattleCameraRig.TURN_LEAN.y * 0.5)
	_stage().lean_toward_enemies(true)
	await _wait_game_seconds(LEAN_SETTLE_SECONDS)
	assert_float(_stage().rig.camera_offset().y).is_greater(BattleCameraRig.TURN_LEAN.y * 0.5)
	_stage().settle_now()
	await _wait_game_seconds(LEAN_SETTLE_SECONDS)
	assert_float(absf(_stage().rig.camera_offset().y)).is_less(
		BattleCameraRig.TURN_LEAN.y * 0.5)
#endregion


#region The shipped static backdrop
## The pair `Data/json/features.json` ships: the street drawn for every run, its motion parked
## until the Spine2D portraits land. The planes are the backdrop, so they have to be there; the
## cuts, shake, lean and drift are what a parked stage must not do, and the board a player aims
## at has to sit exactly where it was authored.
func test_the_shipped_static_backdrop_draws_the_planes_and_never_moves() -> void:
	var shipped: Dictionary = DataLoader.db().flags
	assert_bool(shipped.has(BattleStage.FLAG_NAME)).is_true()
	assert_bool(shipped.has(BattleStage.MOTION_FLAG_NAME)).is_true()
	assert_bool(FeatureFlags.is_switched_off(shipped, BattleStage.FLAG_NAME)).is_false()
	assert_bool(FeatureFlags.is_switched_off(shipped, BattleStage.MOTION_FLAG_NAME)).is_true()

	var scene: BattleScene = await _open(true, false)
	Engine.time_scale = 1.0
	assert_bool(_stage().is_active()).is_true()
	assert_bool(_stage().is_motion_enabled()).is_false()
	assert_int(_stage().plane_count()).is_equal(_stage().theme.layers.size())
	assert_object(_first_fore_sprite()).is_not_null()
	var back: CanvasLayer = _stage().get_node_or_null(STAGE_BACK_NAME) as CanvasLayer
	var fore: CanvasLayer = _stage().get_node_or_null(STAGE_FORE_NAME) as CanvasLayer
	assert_object(back).is_not_null()
	assert_object(fore).is_not_null()
	assert_bool(back.visible).is_true()
	assert_bool(fore.visible).is_true()

	var target: Control = _first_enemy_ui()
	var top_bar: Control = scene.get_node_or_null("HUD/TopBar") as Control
	assert_object(target).is_not_null()
	assert_object(top_bar).is_not_null()
	scene.stage_binding.focus_ultimate(target)
	_stage().impact(1.0)
	_stage().lean_toward_enemies(true)
	var rest_offset: Vector2 = _stage().rig.camera_offset()
	var rest_plane: Vector2 = _first_fore_origin()
	await _frames(CUT_RISE_FRAMES)
	assert_bool(_stage().rig.is_cutting()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()
	assert_float(_stage().rig.letterbox_amount()).is_equal_approx(0.0, 0.001)
	assert_vector(rest_offset).is_equal(Vector2.ZERO)
	assert_vector(_stage().rig.camera_offset()).is_equal(rest_offset)
	assert_vector(_first_fore_origin()).is_equal(rest_plane)
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	assert_bool(_stage().is_processing()).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(target))).is_true()


## A cast is the route a cut actually takes, so the static backdrop is proved through the method
## the turn loop calls: the action plays, the picture does not move, and the release after it
## returns instead of waiting on a shot that was never played.
func test_a_cast_on_the_static_backdrop_plays_without_moving_the_picture() -> void:
	var scene: BattleScene = await _open(true, false)
	Engine.time_scale = 1.0
	var ally: UnitUI = _first_ally_ui() as UnitUI
	assert_object(ally).is_not_null()
	var raw: Variant = DataLoader.db().skills.get("striker_1")
	assert_bool(raw is SkillData).is_true()
	var skill: SkillData = raw
	var top_bar: Control = scene.get_node_or_null("HUD/TopBar") as Control
	assert_object(top_bar).is_not_null()

	await scene.play_unit_skill(
		ally.unit, 1, CameraChoreography.SIGNATURE_RANK, 1.0, skill, [], false
	)
	await scene.stage_binding.release_and_wait()
	assert_bool(_is_identity(_overlay().transform)).is_true()
	assert_float(_stage().rig.letterbox_amount()).is_equal_approx(0.0, 0.001)
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	assert_bool(_stage().rig.is_cutting()).is_false()


## A flag that flips between two states is the rollback route, and it can land mid-cut: the
## picture has to come home, the chrome come back, and a caller already awaiting the shot be
## answered rather than left hanging on a signal a parked stage will never emit.
func test_parking_the_motion_mid_cut_lands_the_picture_and_answers_a_waiting_release() -> void:
	var scene: BattleScene = await _open(true, true)
	Engine.time_scale = 1.0
	var top_bar: Control = scene.get_node_or_null("HUD/TopBar") as Control
	var enemy: Control = _first_enemy_ui()
	assert_object(top_bar).is_not_null()
	assert_object(enemy).is_not_null()
	scene.stage_binding.focus_ultimate(enemy)
	await _wait_for_frame(0.3)
	assert_bool(_is_identity(_overlay().transform)).is_false()
	assert_float(top_bar.modulate.a).is_less(1.0)

	_stage().set_motion_enabled(false)
	assert_bool(_stage().is_processing()).is_false()
	assert_bool(_stage().is_moving()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()
	assert_float(_stage().rig.letterbox_amount()).is_equal_approx(0.0, 0.001)
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	await scene.stage_binding.release_and_wait()
	await _settle()

	_stage().set_motion_enabled(true)
	assert_bool(_stage().is_processing()).is_true()
#endregion


#region The flag
## A resize re-measures the planes and rebuilds them. It must replace them, not stack a
## second copy of every layer: a display change would otherwise double the town's opacity
## and the copy count would keep growing with every letterbox toggle.
func test_a_rebuild_replaces_the_planes_instead_of_stacking_them() -> void:
	await _open(true)
	var expected: int = _stage().theme.layers.size()
	assert_int(_stage().plane_count()).is_equal(expected)
	_stage().rebuild()
	assert_int(_stage().plane_count()).is_equal(expected)


## Off for a run means the flat backdrop the scene shipped with, and a board that is not
## touched at all - the control path has to be byte for byte what it was.
func test_the_flag_off_leaves_the_flat_backdrop_and_the_board_neutral() -> void:
	await _open(false)
	assert_bool(_stage().is_active()).is_false()
	var target: Control = _first_enemy_ui()
	assert_object(target).is_not_null()
	_stage().focus_unit(target)
	_stage().impact(1.0)
	await _frames(CUT_RISE_FRAMES)
	assert_bool(_stage().rig.is_cutting()).is_false()
	assert_bool(_is_identity(_overlay().transform)).is_true()


## A parked stage has to cost nothing: no plane is built at all, and a resize that arrives while
## it is off builds none. Neither is visible to a player, so only a read of the node state shows a
## regression - the planes are the proof, because turning it on has to build every one of them.
func test_an_off_stage_builds_no_plane_and_is_never_ticked() -> void:
	await _open(false)
	assert_bool(_stage().is_processing()).is_false()
	assert_int(_stage().plane_count()).is_equal(0)
	assert_object(_first_fore_sprite()).is_null()
	_stage().rebuild()
	assert_int(_stage().plane_count()).is_equal(0)
	_stage().settle_now()
	assert_object(_first_fore_sprite()).is_null()
	_stage().set_motion_enabled(true)
	_stage().set_active(true)
	assert_bool(_stage().is_processing()).is_true()
	assert_int(_stage().plane_count()).is_equal(_stage().theme.layers.size())
	assert_object(_first_fore_sprite()).is_not_null()

#endregion


#region Leaving the tree
## The bus is an autoload and the stage is not. A scene that leaves the tree with its hit
## listener still wired keeps the binding alive on the bus and calls into a freed picture on
## the next damage event, so the connection has to be dropped as the stage exits.
func test_the_stage_unsubscribes_from_the_bus_when_the_scene_leaves() -> void:
	var scene: BattleScene = await _open(true)
	var stage: BattleStage = _stage()
	assert_object(stage).is_not_null()
	var wired: int = EventBus.damage_dealt.get_connections().size()
	assert_int(wired).is_greater(0)
	remove_child(scene)
	await _frames(2)
	assert_int(EventBus.damage_dealt.get_connections().size()).is_less(wired)
	assert_bool(is_instance_valid(stage)).is_true()
#endregion


#region A whole turn is continuous
## The blind spot the suite had: every case inspected one cut in isolation, and none of them
## played a turn. A turn is where the snapping actually happened - the enemy phase chains its
## cuts, and the board used to be handed back with a teleport the moment the player's turn
## resumed. Only real input and a per-frame sample can see that - and a plain skill now moves
## nothing on purpose, so the case opens with a cinematic cut and samples the chain out of it.
func test_a_whole_enemy_phase_never_teleports_the_picture() -> void:
	var scene: BattleScene = await _open(true)
	assert_bool(_is_identity(_overlay().transform)).is_true()
	Engine.time_scale = 1.0
	var enemy: Control = _first_enemy_ui()
	assert_object(enemy).is_not_null()
	scene.stage_binding.focus_ultimate(enemy)
	var previous: float = _overlay().transform.get_scale().x
	var worst_step: float = 0.0
	var furthest: float = 0.0

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.end_turn_button))).is_true()
	var returned: bool = false
	for _i: int in range(MAX_WAIT_FRAMES * 2):
		await get_tree().process_frame
		var transform: Transform2D = _overlay().transform
		var scale: float = transform.get_scale().x
		worst_step = maxf(worst_step, absf(scale - previous))
		furthest = maxf(furthest, transform.origin.length())
		previous = scale
		if scene.is_awaiting_player_action():
			returned = true
			break

	assert_bool(returned).is_true()
	assert_float(furthest).is_greater(1.0)
	assert_float(worst_step).is_less(MAX_TURN_ZOOM_STEP)
	assert_bool(_is_identity(_overlay().transform)).override_failure_message(
		"board handed back at %s (zoom %f, offset %s, cutting %s)" % [
			str(_overlay().transform), _stage().rig.zoom(), str(_stage().rig.camera_offset()),
			str(_stage().rig.is_cutting()),
		]
	).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(enemy))).is_true()
#endregion
