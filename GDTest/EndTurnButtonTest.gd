class_name EndTurnButtonTest
extends GdUnitTestSuite
## Locks the End Turn plate (`Scenes/HUD/EndTurnButton.gd`): the square HUD chrome it wears, the
## warning ink of its hover, the glow it lights when the turn has no actions left, and the two
## fades that carry it on and off the screen with the turn.
##
## The second half mounts the shipped scene, because the relocation is only true if a player can
## reach the plate where it now stands: a real pointer hovers it and opens the board's own
## tooltip, and a real click on it still ends the turn.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"
## The rail that occupies the right edge above the plate, and the path the plate was moved out of.
const RAIL_PATH: String = "BattleOverlay/MoxieRailsLayer/AllyMoxieRail"
const TOP_BAR_PATH: String = "HUD/TopBar"
const HAND_PATH: String = "HUD/HandBar"
const OLD_BAR_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup/EndTurnButton"
const PLATE_PATH: String = "HUD/EndTurnAnchor/EndTurnButton"
## The plate is parked flush in the corner of `HUD/EndTurnAnchor`, whose own `offset_right` sets
## the gap from the screen edge (50 px). The cap keeps this check about the corner rather than one
## exact anchor value; `ROOM_BELOW_MIN` keeps the corner below the plate free for the next control,
## and `MAX_HEIGHT` the tallest a one-word bar may be.
const RIGHT_MARGIN_MAX: float = 56.0
const ROOM_BELOW_MIN: float = 80.0
const MAX_HEIGHT: float = 60.0
const TITLE_TEXT: String = "End Turn"
const BODY_TEXT: String = "End your turn to start the enemy turn."
## A fixed seed, so the deal behind the plate is the same on every run.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 1800
## The intro, the deal and the fades are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
const SCRATCH_DIR: String = "user://end_turn_button_test"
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
	BattleSpeedProfile.reset()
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


func _make_plate() -> EndTurnButton:
	var plate: EndTurnButton = auto_free(EndTurnButton.new())
	add_child(plate)
	return plate


func _open() -> BattleScene:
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
	scene.flag_overrides = {RunSaveBinding.FLAG_NAME: true}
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


func _wait_until_hidden(plate: EndTurnButton) -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		if not plate.visible:
			return
		await get_tree().process_frame


func _texts(slab: Node) -> Array[String]:
	var texts: Array[String] = []
	if slab == null:
		return texts
	for node: Node in slab.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			texts.append(label.text)
	return texts
#endregion

#region The plate's own chrome
## One language, no second button: the plate is the keycap surface every other HUD control wears,
## with square corners and the palette's warning tone on the hover ink.
func test_the_plate_wears_the_hud_square_chrome() -> void:
	var plate: EndTurnButton = _make_plate()
	plate.set_interactive(false)
	assert_str(plate.text).is_equal(EndTurnButton.TEXT_SOURCE)

	var box: StyleBoxFlat = plate.get_theme_stylebox("normal") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(HotkeysTabView.KEYCAP_BG)).is_true()
	assert_bool(box.border_color.is_equal_approx(HotkeysTabView.KEYCAP_BORDER)).is_true()
	assert_int(box.border_width_left).is_equal(EndTurnButton.BORDER_WIDTH)
	assert_int(box.corner_radius_top_left).is_equal(EndTurnButton.CORNER_RADIUS)
	assert_int(box.corner_radius_bottom_right).is_equal(EndTurnButton.CORNER_RADIUS)

	var hovered: StyleBoxFlat = plate.get_theme_stylebox("hover") as StyleBoxFlat
	assert_bool(hovered != null).is_true()
	if hovered != null:
		assert_bool(hovered.bg_color.is_equal_approx(HotkeysTabView.KEYCAP_HOVER_BG)).is_true()
		assert_bool(hovered.border_color.is_equal_approx(HotkeysTabView.KEYCAP_ACTIVE_BORDER)).is_true()

	assert_bool(plate.get_theme_color("font_color").is_equal_approx(EndTurnButton.INK)).is_true()
	assert_bool(plate.get_theme_color("font_hover_color").is_equal_approx(
		DebugMenuPopup.OVERFLOW_COLOR)).is_true()


## The bar is its own word and padding, never a fixed frame: it is exactly its content minimum,
## it never wraps to a second line, and a longer word makes it wider rather than taller.
func test_the_plate_wraps_its_own_word() -> void:
	var plate: EndTurnButton = _make_plate()
	assert_bool(plate.autowrap_mode == TextServer.AUTOWRAP_OFF).is_true()
	assert_float(plate.size.x).is_greater(plate.size.y * 1.5)
	assert_float(plate.size.y).is_less(MAX_HEIGHT)
	assert_float(plate.size.x).is_equal_approx(plate.get_combined_minimum_size().x, 0.01)
	assert_float(plate.size.y).is_equal_approx(plate.get_combined_minimum_size().y, 0.01)

	var snug: Vector2 = plate.size
	plate.text = "A considerably longer end turn label"
	plate._fit_to_text()
	assert_float(plate.size.x).is_greater(snug.x + 40.0)
	assert_float(absf(plate.size.y - snug.y)).override_failure_message(
		"the bar grew taller instead of wider: %s -> %s" % [str(snug), str(plate.size)]
	).is_less(1.0)


## The plate names itself on hover, and the engine's own popup stays out of the way: an empty
## `_get_tooltip()` is what leaves `HudTooltipOverlay` as the only slab on screen.
func test_the_plate_keeps_the_engine_tooltip_out() -> void:
	var plate: EndTurnButton = _make_plate()
	assert_str(plate._get_tooltip(Vector2.ZERO)).is_empty()

	plate.tooltip_text = TITLE_TEXT + "\n" + BODY_TEXT
	var content: Control = HudTooltip.build_tooltip_content(plate.tooltip_text)
	assert_object(content).is_not_null()
	if content == null:
		return
	add_child(content)
	auto_free(content)
	assert_array(_texts(content)).contains_exactly([TITLE_TEXT, BODY_TEXT])
#endregion

#region The two states of a turn
## Zero actions means ending the turn is the only move left, so the plate lights; a disabled plate
## never does, because there is nothing a press could do.
func test_the_plate_lights_only_when_no_actions_are_left_and_a_press_is_allowed() -> void:
	var plate: EndTurnButton = _make_plate()
	plate.set_interactive(true)
	plate.set_actions_left(2)
	assert_bool(plate.is_ready_lit()).is_false()

	plate.set_actions_left(0)
	assert_bool(plate.is_ready_lit()).is_true()
	assert_object(plate._glow).is_not_null()
	if plate._glow != null:
		assert_bool(plate._glow.visible).is_true()

	plate.set_interactive(false)
	assert_bool(plate.is_ready_lit()).is_false()
	plate.set_interactive(true)
	assert_bool(plate.is_ready_lit()).is_true()


## The plate arrives with the turn and leaves with the press that spends it, so the enemy phase
## has no button left to press and the next turn opens on a button that fades back in.
func test_the_plate_fades_out_and_comes_back_with_the_next_turn() -> void:
	var plate: EndTurnButton = _make_plate()
	plate.set_interactive(true)
	plate.appear()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_true()
	assert_float(plate.modulate.a).is_greater(0.9)

	plate.disappear()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_false()
	assert_float(plate.modulate.a).is_less(0.1)

	plate.appear()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_true()
	assert_float(plate.modulate.a).is_greater(0.9)


## A reduced-motion player gets the plate on the next frame instead of watching it arrive.
func test_a_reduced_motion_player_skips_the_fade() -> void:
	AccessibilityProfile.reduced_motion = true
	var plate: EndTurnButton = _make_plate()
	plate.appear()
	await _frames(2)
	assert_bool(plate.visible).is_true()
	assert_float(plate.modulate.a).is_greater(0.9)


## The plate is the source of its own text, so a language change has to reach it in place.
func test_the_plate_takes_its_word_from_the_locale_catalog() -> void:
	var plate: EndTurnButton = _make_plate()
	plate.text = "stale"
	plate.refresh_text()
	assert_str(plate.text).is_equal(EndTurnButton.TEXT_SOURCE)
#endregion


#region The plate where a player now finds it
## The relocation itself: the bar no longer carries the button, and the plate in the hand's free
## corner is the one the scene drives. It hugs the right edge, stands clear of the ally moxie rail
## above it and of every card, and leaves the corner below it free for the next control.
func test_the_plate_sits_at_the_bottom_right_of_the_hand() -> void:
	var scene: BattleScene = await _open()
	assert_object(scene.get_node_or_null(OLD_BAR_PATH)).is_null()
	assert_object(scene.get_node_or_null(PLATE_PATH)).is_equal(scene.end_turn_button)

	var plate: EndTurnButton = scene.end_turn_button
	var rect: Rect2 = plate.get_global_rect()
	var view: Rect2 = scene.get_viewport().get_visible_rect()
	for child: Node in scene.hand_bar.cards_row.get_children():
		var card: Control = child as Control
		if card == null:
			continue
		assert_bool(rect.intersects(card.get_global_rect())).override_failure_message(
			"the plate covers a card at %s" % str(card.get_global_rect())
		).is_false()
	var rail: Control = scene.get_node_or_null(RAIL_PATH) as Control
	assert_object(rail).is_not_null()
	if rail != null:
		assert_bool(rect.intersects(rail.get_global_rect())).override_failure_message(
			"the plate reaches into the ally moxie rail at %s" % str(rail.get_global_rect())
		).is_false()
	assert_bool(rect.position.x > view.size.x * 0.5).is_true()
	assert_bool(rect.position.y > view.size.y * 0.5).is_true()
	assert_bool(view.encloses(rect)).is_true()
	var right_margin: float = view.size.x - rect.end.x
	var room_below: float = view.size.y - rect.end.y
	assert_float(right_margin).override_failure_message(
		"the plate stands %s px from the right edge" % str(right_margin)
	).is_less(RIGHT_MARGIN_MAX)
	assert_float(room_below).override_failure_message(
		"only %s px are left below the plate for the next control" % str(room_below)
	).is_greater(ROOM_BELOW_MIN)
	assert_float(rect.size.y).override_failure_message(
		"the plate is %s px tall, taller than a bar wrapping one word" % str(rect.size)
	).is_less(MAX_HEIGHT)
	var report: Dictionary = _driver.interactable(plate)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		str(report)
	).is_true()


## The action count the plate reads is the top bar's own, pushed through the scene's refresh
## rather than the plate polling the run.
func test_the_plate_reads_the_turns_action_count() -> void:
	var scene: BattleScene = await _open()
	var plate: EndTurnButton = scene.end_turn_button
	assert_int(plate.actions_left()).is_equal(scene.game_manager.state.actions_left)
	assert_int(plate.actions_left()).is_greater(0)
	assert_bool(plate.is_ready_lit()).is_false()


## A real pointer on the plate opens the slab the board draws, with the two lines the plate
## promised - the hover text a player reads before spending the turn.
func test_hovering_the_plate_opens_its_tooltip_on_the_board() -> void:
	var scene: BattleScene = await _open()
	var plate: EndTurnButton = scene.end_turn_button
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return

	_driver.hover_control(plate)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_true()
	assert_object(overlay.current_anchor()).is_equal(plate)
	var promised: PackedStringArray = plate.tooltip_text.split("\n")
	assert_int(promised.size()).is_equal(2)
	assert_array(_texts(overlay.slab())).contains_exactly([promised[0], promised[1]])


## The press still ends the turn from where the plate now stands: it leaves the screen while the
## enemy acts and fades back in with the player's next turn.
func test_pressing_the_plate_hands_the_turn_over_and_takes_it_off_screen() -> void:
	var scene: BattleScene = await _open()
	var plate: EndTurnButton = scene.end_turn_button
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(plate))).is_true()
	assert_bool(plate.disabled).is_true()

	await _wait_until_hidden(plate)
	assert_bool(plate.visible).is_false()

	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_true()
	assert_float(plate.modulate.a).is_greater(0.9)


## The opening fade is over before the turn is handed over, so the bar and the hand stand opaque
## and a real pointer on the Settings icon still reaches it - a half-faded HUD that swallowed a
## click would be worse than the hard cut it replaced.
func test_the_chrome_is_opaque_and_reachable_when_the_turn_is_handed_over() -> void:
	var scene: BattleScene = await _open()
	var top_bar: Control = scene.get_node_or_null(TOP_BAR_PATH) as Control
	var hand: Control = scene.get_node_or_null(HAND_PATH) as Control
	assert_object(top_bar).is_not_null()
	assert_object(hand).is_not_null()
	if top_bar == null or hand == null:
		return
	assert_float(top_bar.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(hand.modulate.a).is_equal_approx(1.0, 0.001)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.pause_menu.is_open()).is_true()
#endregion
