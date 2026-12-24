class_name ConvertButtonTest
extends GdUnitTestSuite
## Locks the Convert plate (`Scenes/HUD/ConvertButton.gd`): the End Turn plate's square chrome in
## a calmer voice, the constraint that disables it once the turn has no actions left, and the two
## fades that carry it on and off the screen with the turn.
##
## The second half mounts the shipped scene, because the relocation is only true if a player can
## reach the plate where it now stands: it hangs under the End Turn plate at the bottom right of
## the hand, a real pointer opens the board's own tooltip, and a real click spends an action for
## a merge.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"
const ANCHOR_PATH: String = "HUD/EndTurnAnchor"
const PLATE_PATH: String = "HUD/EndTurnAnchor/ConvertButton"
const END_TURN_PATH: String = "HUD/EndTurnAnchor/EndTurnButton"
## The top-bar slot the plate was moved out of.
const OLD_BAR_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup/ConvertButton"
## The ally Moxie rail above the corner the plates occupy.
const RAIL_PATH: String = "BattleOverlay/MoxieRailsLayer/AllyMoxieRail"
## The plate is parked in the corner of `HUD/EndTurnAnchor`, whose own `offset_right` sets the gap
## from the screen edge (50 px). The caps keep this check about the corner rather than one exact
## anchor value.
const RIGHT_MARGIN_MAX: float = 56.0
## The breathing room between the two plates: wide enough that a reach for Convert does not land
## on End Turn, narrow enough that the pair still reads as one cluster.
const MIN_GAP: float = 10.0
const MAX_GAP: float = 24.0
const MAX_HEIGHT: float = 48.0
const TITLE_TEXT: String = "Convert"
const BODY_TEXT: String = "Spend 1 action to gain 1 merge."
## A fixed seed, so the deal behind the plate is the same on every run.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 1800
## The intro, the deal and the fades are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
const SCRATCH_DIR: String = "user://convert_button_test"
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


func _make_plate() -> ConvertButton:
	var plate: ConvertButton = auto_free(ConvertButton.new())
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


func _wait_until(condition: Callable) -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		var reached: bool = condition.call()
		if reached:
			return
		await get_tree().process_frame


func _wait_until_hidden(plate: ConvertButton) -> void:
	await _wait_until(func() -> bool: return not plate.visible)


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
## The plate is the End Turn plate's twin, not a second button: the same keycap surface, the same
## square corners, type and padding, told apart only by the accent hover ink instead of the warning
## tone that belongs to the press which hands the turn over.
func test_the_plate_wears_the_end_turn_chrome() -> void:
	var plate: ConvertButton = _make_plate()
	assert_str(plate.text).is_equal(ConvertButton.TEXT_SOURCE)

	var box: StyleBoxFlat = plate.get_theme_stylebox("normal") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(HotkeysTabView.KEYCAP_BG)).is_true()
	assert_bool(box.border_color.is_equal_approx(HotkeysTabView.KEYCAP_BORDER)).is_true()
	assert_int(box.border_width_left).is_equal(ConvertButton.BORDER_WIDTH)
	assert_int(box.corner_radius_top_left).is_equal(ConvertButton.CORNER_RADIUS)
	assert_int(box.corner_radius_bottom_right).is_equal(ConvertButton.CORNER_RADIUS)

	var hovered: StyleBoxFlat = plate.get_theme_stylebox("hover") as StyleBoxFlat
	assert_bool(hovered != null).is_true()
	if hovered != null:
		assert_bool(hovered.bg_color.is_equal_approx(HotkeysTabView.KEYCAP_HOVER_BG)).is_true()
		assert_bool(hovered.border_color.is_equal_approx(
			HotkeysTabView.KEYCAP_ACTIVE_BORDER)).is_true()

	var spent: StyleBoxFlat = plate.get_theme_stylebox("disabled") as StyleBoxFlat
	assert_bool(spent != null).is_true()
	if spent != null:
		assert_bool(spent.bg_color.is_equal_approx(SettingsRowChrome.CONTROL_DISABLED_BG)).is_true()
		assert_bool(spent.border_color.is_equal_approx(
			SettingsRowChrome.CONTROL_DISABLED_BORDER)).is_true()

	assert_bool(plate.get_theme_color("font_color").is_equal_approx(ConvertButton.INK)).is_true()
	assert_bool(plate.get_theme_color("font_hover_color").is_equal_approx(
		HudTooltip.TITLE_COLOR)).is_true()
	assert_int(plate.get_theme_font_size("font_size")).is_equal(ConvertButton.FONT_SIZE)
	assert_int(ConvertButton.FONT_SIZE).is_equal(EndTurnButton.FONT_SIZE)
	assert_int(ConvertButton.PAD_X).is_equal(EndTurnButton.PAD_X)
	assert_int(ConvertButton.PAD_Y).is_equal(EndTurnButton.PAD_Y)
	assert_int(ConvertButton.BORDER_WIDTH).is_equal(EndTurnButton.BORDER_WIDTH)
	assert_int(ConvertButton.CORNER_RADIUS).is_equal(EndTurnButton.CORNER_RADIUS)


## The bar is its own word and padding, never a fixed frame: it is exactly its content minimum,
## it never wraps to a second line, and a longer word makes it wider rather than taller.
func test_the_plate_wraps_its_own_word() -> void:
	var plate: ConvertButton = _make_plate()
	assert_bool(plate.autowrap_mode == TextServer.AUTOWRAP_OFF).is_true()
	assert_float(plate.size.x).is_equal_approx(plate.get_combined_minimum_size().x, 0.01)
	assert_float(plate.size.y).is_equal_approx(plate.get_combined_minimum_size().y, 0.01)
	assert_float(plate.size.y).is_less(MAX_HEIGHT)

	var snug: Vector2 = plate.size
	plate.text = "Convert a considerably longer label"
	plate.reset_size()
	assert_float(plate.size.x).is_greater(snug.x + 40.0)
	assert_float(absf(plate.size.y - snug.y)).override_failure_message(
		"the bar grew taller instead of wider: %s -> %s" % [str(snug), str(plate.size)]
	).is_less(1.0)


## The plate names itself on hover, and the engine's own popup stays out of the way: an empty
## `_get_tooltip()` is what leaves `HudTooltipOverlay` as the only slab on screen.
func test_the_plate_keeps_the_engine_tooltip_out() -> void:
	var plate: ConvertButton = _make_plate()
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
## A press costs an action, so the plate needs both an action to spend and an open turn - the dead
## click `_handle_convert()` would only answer with a message never reaches it.
func test_the_plate_needs_an_action_left_and_an_open_turn() -> void:
	var plate: ConvertButton = _make_plate()
	plate.set_actions_left(2)
	assert_bool(plate.disabled).is_true()

	plate.set_interactive(true)
	assert_bool(plate.disabled).is_false()
	assert_bool(plate.is_pressable()).is_true()

	plate.set_actions_left(0)
	assert_bool(plate.disabled).is_true()
	assert_bool(plate.is_pressable()).is_false()

	plate.set_actions_left(1)
	assert_bool(plate.disabled).is_false()

	plate.set_interactive(false)
	assert_bool(plate.disabled).is_true()


## The plate arrives with the turn and leaves with the press that spends it, so the enemy phase
## has no button left to press and the next turn opens on a button that fades back in.
func test_the_plate_fades_in_and_out_with_the_turn() -> void:
	var plate: ConvertButton = _make_plate()
	plate.set_interactive(true)
	plate.set_actions_left(1)
	plate.appear()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_true()
	assert_float(plate.modulate.a).is_greater(0.9)

	plate.disappear()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_false()
	assert_float(plate.modulate.a).is_less(0.1)
#endregion

#region The plate where a player now finds it
## The relocation itself: the bar no longer carries the button, and the plate hangs under the End
## Turn plate in the hand's free corner. The pair stands one size on one pair of edges - the stack
## is as wide as its widest word, so both plates fill it - with a gap wide enough that a reach for
## Convert cannot land on End Turn between them, and neither card nor Moxie rail is under them.
func test_the_plate_sits_under_the_end_turn_plate_at_the_bottom_right_of_the_hand() -> void:
	var scene: BattleScene = await _open()
	assert_object(scene.get_node_or_null(OLD_BAR_PATH)).is_null()
	assert_object(scene.get_node_or_null(PLATE_PATH)).is_equal(scene.convert_button)
	var anchor: Control = scene.get_node_or_null(ANCHOR_PATH) as Control
	assert_object(anchor).is_not_null()
	if anchor != null:
		assert_bool(anchor.is_ancestor_of(scene.convert_button)).is_true()

	var plate: ConvertButton = scene.convert_button
	var above: EndTurnButton = scene.end_turn_button
	var rect: Rect2 = plate.get_global_rect()
	var above_rect: Rect2 = above.get_global_rect()
	var view: Rect2 = scene.get_viewport().get_visible_rect()

	assert_bool(rect.position.y >= above_rect.end.y).override_failure_message(
		"the Convert plate %s is not under the End Turn plate %s" % [str(rect), str(above_rect)]
	).is_true()
	var gap: float = rect.position.y - above_rect.end.y
	assert_float(gap).override_failure_message(
		"only %s px separate the plates" % str(gap)
	).is_greater_equal(MIN_GAP)
	assert_float(gap).override_failure_message(
		"%s px separate the plates, too far to read as one cluster" % str(gap)
	).is_less_equal(MAX_GAP)
	assert_float(absf(rect.end.x - above_rect.end.x)).override_failure_message(
		"the plates do not share a right edge: %s vs %s" % [str(rect), str(above_rect)]
	).is_less(1.0)
	assert_float(absf(rect.position.x - above_rect.position.x)).override_failure_message(
		"the plates do not share a left edge: %s vs %s" % [str(rect), str(above_rect)]
	).is_less(1.0)
	assert_float(absf(rect.size.x - above_rect.size.x)).override_failure_message(
		"the plates are not one width: %s vs %s" % [str(rect), str(above_rect)]
	).is_less(1.0)
	assert_float(absf(rect.size.y - above_rect.size.y)).override_failure_message(
		"the plates are not one height: %s vs %s" % [str(rect), str(above_rect)]
	).is_less(1.0)
	assert_bool(view.encloses(rect)).is_true()
	assert_float(view.size.x - rect.end.x).is_less(RIGHT_MARGIN_MAX)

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
	var report: Dictionary = _driver.interactable(plate)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		str(report)
	).is_true()


## A real pointer on the plate opens the slab the board draws, with the two lines the plate
## promised: the action it spends and the merge it buys.
func test_hovering_the_plate_opens_its_tooltip_on_the_board() -> void:
	var scene: BattleScene = await _open()
	var plate: ConvertButton = scene.convert_button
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
	assert_str(promised[0]).is_equal(TITLE_TEXT)
	assert_str(promised[1]).is_equal(BODY_TEXT)
	assert_array(_texts(overlay.slab())).contains_exactly([promised[0], promised[1]])


## The press still reaches the turn loop from where the plate now stands: one action leaves and
## one merge arrives, and the turn stays open on the plate a player can press again.
func test_pressing_the_plate_spends_one_action_for_one_merge() -> void:
	var scene: BattleScene = await _open()
	var plate: ConvertButton = scene.convert_button
	var before_actions: int = scene.game_manager.state.actions_left
	var before_merges: int = scene.game_manager.state.merges_left
	assert_int(before_actions).is_greater(0)

	_driver.hover_control(plate)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(plate))).is_true()
	var spent: int = before_actions - 1
	await _wait_until(func() -> bool: return scene.game_manager.state.actions_left == spent)
	assert_int(scene.game_manager.state.actions_left).is_equal(spent)
	assert_int(scene.game_manager.state.merges_left).is_equal(before_merges + 1)

	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_true()
	assert_bool(plate.disabled).is_false()


## The constraint the plate exists to hold: once the last action is spent, Convert is off and the
## End Turn plate is the only leaf still lit, so the way out of the turn cannot be missed.
func test_spending_the_last_action_turns_the_plate_off() -> void:
	var scene: BattleScene = await _open()
	var plate: ConvertButton = scene.convert_button
	var actions: int = scene.game_manager.state.actions_left
	for _i: int in range(actions):
		await _wait_for_player_action()
		await _frames(SETTLE_FRAMES)
		assert_bool(UiInteractionDriver.report_ok(_driver.click_control(plate))).is_true()
		await _wait_until(func() -> bool: return plate.actions_left() == 0)

	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	assert_int(scene.game_manager.state.actions_left).is_equal(0)
	assert_bool(plate.disabled).is_true()
	assert_bool(scene.end_turn_button.is_ready_lit()).is_true()


## Ending the turn takes the plate off screen with the End Turn plate, and the next player phase
## brings it back pressable.
func test_the_plate_leaves_with_the_turn_and_returns_with_the_next() -> void:
	var scene: BattleScene = await _open()
	var plate: ConvertButton = scene.convert_button
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.end_turn_button)
	)).is_true()
	assert_bool(plate.disabled).is_true()

	await _wait_until_hidden(plate)
	assert_bool(plate.visible).is_false()

	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	assert_bool(plate.visible).is_true()
	assert_float(plate.modulate.a).is_greater(0.9)
	assert_bool(plate.disabled).is_false()
#endregion
