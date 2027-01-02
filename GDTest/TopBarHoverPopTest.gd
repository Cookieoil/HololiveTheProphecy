class_name TopBarHoverPopTest
extends GdUnitTestSuite
## Locks the top bar's one hover language: the four items that do something (the Deck and
## Discard stats, the Inventory icon and the Menu icon) pop with the Moxie orb's two-phase
## curve, while the four read-only stat counters stay flat. The scene cases drive a real
## pointer through Tools/UiInteractionDriver.gd; the two-phase shape is read off HoverPopCurve.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The chrome intro and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
const OFF_POINTER: Vector2 = Vector2(4.0, 4.0)
## Throwaway consent file, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_top_bar_pop_consent.json"
## The counted stats sit either side of the bar's centre; the two icon buttons sit right.
const STAT_GROUPS: Array[String] = ["CenterGroup", "LeftGroup"]
const RIGHT_GROUP: String = "HUD/TopBar/Margin/HBox/RightGroup/%s"
const READ_ONLY_STATS: Array[String] = ["WaveStat", "DiceStat", "ActionsStat", "MergesStat"]
## The neutral hover lift the stats and icon buttons wear.
const TINT: Color = Color(1.25, 1.25, 1.25, 1.0)

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	Engine.time_scale = TIME_SCALE


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	if FileAccess.file_exists(CONSENT_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CONSENT_PATH))


# WHY: HUD-only boot; the bar is up with the first turn, so it touches no shared record.
func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.consent_path_override = CONSENT_PATH
	scene.flag_overrides = {
		PileViewerBinding.FLAG_NAME: true,
		InventoryBinding.FLAG_NAME: true,
	}
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	if scene.consent_popup != null and scene.consent_popup.is_open():
		await _driver.click_control(scene.consent_popup.decline_button)
	await _wait_for_turn()
	await _frames(SETTLE_FRAMES)
	return scene


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _wait_for_turn() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.actions_left > 0:
			return
		await get_tree().process_frame


func _stat(scene: Node, stat_name: String) -> Control:
	for group: String in STAT_GROUPS:
		var found: Control = scene.get_node_or_null(
			"HUD/TopBar/Margin/HBox/%s/%s" % [group, stat_name]
		) as Control
		if found != null:
			return found
	return null


func _icon_button(scene: Node, button_name: String) -> Button:
	return scene.get_node_or_null(RIGHT_GROUP % button_name) as Button


func _icon() -> Control:
	var icon: Control = Control.new()
	icon.size = Vector2(28.0, 28.0)
	add_child(icon)
	auto_free(icon)
	return icon


# WHY: a real hover, click and pointer-exit across the panel the click opened, in one step.
func _click_keeps_it_popped(control: Control, open_flag: Callable) -> void:
	_driver.hover_control(control)
	await _frames(SETTLE_FRAMES)
	assert_float(control.scale.x).is_equal_approx(HoverPopCurve.ICON_HOVER_SCALE, 0.01)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(control))).is_true()
	await _frames(2)
	var opened: bool = open_flag.call()
	assert_bool(opened).is_true()

	_driver.move_to(OFF_POINTER)
	await _frames(2)
	assert_float(control.scale.x).is_equal_approx(HoverPopCurve.ICON_HOVER_SCALE, 0.01)

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(control.scale.is_equal_approx(Vector2.ONE)).is_true()


## The curve lands the snap share at the end of phase 1, then creeps up to 1.0 without ever
## overshooting: that front-loaded shape is what makes the orb and the top bar feel instant.
func test_the_pop_curve_snaps_most_of_the_growth_then_glides() -> void:
	var snap_end: float = HoverPopCurve.SNAP_DURATION
	var landed: float = HoverPopCurve.SNAP_DURATION + HoverPopCurve.SETTLE_DURATION
	assert_float(HoverPopCurve.sample(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(HoverPopCurve.sample(snap_end)).is_equal_approx(HoverPopCurve.SNAP_SHARE, 0.0001)
	assert_float(HoverPopCurve.sample(landed)).is_equal_approx(1.0, 0.0001)

	var previous: float = 0.0
	for step: int in range(1, 40):
		var value: float = HoverPopCurve.sample(float(step) * 0.01)
		assert_bool(value >= previous).is_true()
		assert_bool(value <= 1.0).is_true()
		previous = value
	assert_float(previous).is_equal_approx(1.0, 0.0001)


## The tween wraps the same two phases: at the end of phase 1 the widget sits at the snap
## share, and the glide carries it to the full hover scale.
func test_the_icon_tween_snaps_then_glides_to_the_hover_scale() -> void:
	var icon: Control = _icon()

	var tween: Tween = HoverPopCurve.tween_control(
		icon, true, HoverPopCurve.ICON_HOVER_SCALE, TINT, "self_modulate", null
	)
	assert_object(tween).is_not_null()
	if tween == null:
		return

	tween.pause()
	tween.custom_step(HoverPopCurve.SNAP_DURATION)
	assert_float(icon.scale.x).is_equal_approx(
		1.0 + (HoverPopCurve.ICON_HOVER_SCALE - 1.0) * HoverPopCurve.SNAP_SHARE, 0.002
	)
	assert_float(icon.self_modulate.r).is_greater(1.0)

	tween.custom_step(HoverPopCurve.SETTLE_DURATION)
	assert_float(icon.scale.x).is_equal_approx(HoverPopCurve.ICON_HOVER_SCALE, 0.002)
	assert_float(icon.scale.y).is_equal_approx(HoverPopCurve.ICON_HOVER_SCALE, 0.002)


## A refresh that lands while the pointer never moved must keep a lit widget up: an instant
## refresh jumps to the end state it was asked for, and reduced motion alone pins the scale at
## one while the tint still marks the hover.
func test_an_instant_refresh_keeps_a_lit_widget_popped() -> void:
	var icon: Control = _icon()
	var full: Vector2 = Vector2.ONE * HoverPopCurve.ICON_HOVER_SCALE

	var lit: Tween = HoverPopCurve.tween_control(
		icon, true, HoverPopCurve.ICON_HOVER_SCALE, TINT, "self_modulate", null, true
	)
	assert_object(lit).is_null()
	assert_bool(icon.scale.is_equal_approx(full)).is_true()

	HoverPopCurve.tween_control(
		icon, false, HoverPopCurve.ICON_HOVER_SCALE, TINT, "self_modulate", null, true
	)
	assert_bool(icon.scale.is_equal_approx(Vector2.ONE)).is_true()

	AccessibilityProfile.reduced_motion = true
	HoverPopCurve.tween_control(
		icon, true, HoverPopCurve.ICON_HOVER_SCALE, TINT, "self_modulate", null
	)
	assert_bool(icon.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_float(icon.self_modulate.r).is_greater(1.0)


## A widget already up the curve is never walked back down it: a second lit call on a popped
## widget only tints, and one caught at the snap scale glides on from there.
func test_a_lit_widget_only_keeps_growing() -> void:
	var icon: Control = _icon()
	var full: Vector2 = Vector2.ONE * HoverPopCurve.ICON_HOVER_SCALE

	var first: Tween = HoverPopCurve.tween_control(
		icon, true, HoverPopCurve.ICON_HOVER_SCALE, TINT, "self_modulate", null
	)
	assert_object(first).is_not_null()
	if first == null:
		return
	first.pause()
	first.custom_step(
		HoverPopCurve.SNAP_DURATION + HoverPopCurve.SETTLE_DURATION
		+ AccessibilityProfile.NEAR_INSTANT
	)
	assert_bool(icon.scale.is_equal_approx(full)).is_true()

	var again: Tween = HoverPopCurve.tween_control(
		icon, true, HoverPopCurve.ICON_HOVER_SCALE, TINT, "self_modulate", first
	)
	assert_object(again).is_null()
	assert_bool(icon.scale.is_equal_approx(full)).is_true()

	var snap_scale: Vector2 = Vector2.ONE * lerpf(
		1.0, HoverPopCurve.ICON_HOVER_SCALE, HoverPopCurve.SNAP_SHARE
	)
	icon.scale = snap_scale
	var glide: Tween = HoverPopCurve.tween_control(
		icon, true, HoverPopCurve.ICON_HOVER_SCALE, TINT, "self_modulate", null
	)
	assert_object(glide).is_not_null()
	if glide == null:
		return
	glide.pause()
	glide.custom_step(0.06)
	assert_float(icon.scale.x).is_greater(snap_scale.x)
	assert_float(icon.scale.x).is_less(HoverPopCurve.ICON_HOVER_SCALE)
	glide.custom_step(HoverPopCurve.SETTLE_DURATION)
	assert_bool(icon.scale.is_equal_approx(full)).is_true()


## Hovering a stat with a real pointer pops it up to the shared hover scale and tints it;
## leaving settles it back to its resting scale, so the two widgets share one hover language.
func test_hovering_the_pile_stats_pops_them_and_leaving_settles_them_back() -> void:
	var scene: BattleScene = await _open()
	for stat_name: String in ["DeckStat", "DiscardStat"]:
		var stat: Control = _stat(scene, stat_name)
		assert_object(stat).is_not_null()
		if stat == null:
			continue
		assert_bool(stat.scale.is_equal_approx(Vector2.ONE)).is_true()
		_driver.hover_control(stat)
		await _frames(SETTLE_FRAMES)
		assert_float(stat.scale.x).is_equal_approx(HoverPopCurve.ICON_HOVER_SCALE, 0.01)
		assert_float(stat.scale.y).is_equal_approx(HoverPopCurve.ICON_HOVER_SCALE, 0.01)
		assert_float(stat.modulate.r).is_greater(1.0)

		_driver.move_to(OFF_POINTER)
		await _frames(SETTLE_FRAMES)
		assert_bool(stat.scale.is_equal_approx(Vector2.ONE)).is_true()
		assert_bool(stat.modulate.is_equal_approx(Color.WHITE)).is_true()


## The two icon buttons answer the pointer the same way the stats do: pop, tint, settle back.
func test_hovering_the_icon_buttons_pops_them_and_leaving_settles_them_back() -> void:
	var scene: BattleScene = await _open()
	for button_name: String in ["InventoryButton", "SettingsButton"]:
		var button: Button = _icon_button(scene, button_name)
		assert_object(button).is_not_null()
		if button == null:
			continue
		assert_bool(button.visible).is_true()
		assert_bool(button.scale.is_equal_approx(Vector2.ONE)).is_true()
		_driver.hover_control(button)
		await _frames(SETTLE_FRAMES)
		assert_float(button.scale.x).is_equal_approx(HoverPopCurve.ICON_HOVER_SCALE, 0.01)
		assert_float(button.self_modulate.r).is_greater(1.0)

		_driver.move_to(OFF_POINTER)
		await _frames(SETTLE_FRAMES)
		assert_bool(button.scale.is_equal_approx(Vector2.ONE)).is_true()
		assert_bool(button.self_modulate.is_equal_approx(Color.WHITE)).is_true()


## The four counted stats only describe the turn: nothing to open, so the pointer must leave
## them exactly as it found them instead of promising a click.
func test_the_read_only_stat_counters_stay_flat_on_hover() -> void:
	var scene: BattleScene = await _open()
	for stat_name: String in READ_ONLY_STATS:
		var stat: Control = _stat(scene, stat_name)
		assert_object(stat).is_not_null()
		if stat == null:
			continue
		_driver.hover_control(stat)
		await _frames(SETTLE_FRAMES)
		assert_bool(stat.scale.is_equal_approx(Vector2.ONE)).is_true()
		assert_bool(stat.modulate.is_equal_approx(Color.WHITE)).is_true()
		_driver.move_to(OFF_POINTER)
		await _frames(SETTLE_FRAMES)


## A reduced-motion player keeps the top bar still and still reads the hover in the tint.
func test_a_reduced_motion_player_keeps_the_top_bar_still() -> void:
	var scene: BattleScene = await _open()
	AccessibilityProfile.reduced_motion = true
	var stat: Control = _stat(scene, "DeckStat")
	var button: Button = _icon_button(scene, "SettingsButton")
	assert_object(stat).is_not_null()
	assert_object(button).is_not_null()
	if stat == null or button == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	assert_bool(stat.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_float(stat.modulate.r).is_greater(1.0)

	_driver.hover_control(button)
	await _frames(SETTLE_FRAMES)
	assert_bool(button.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_float(button.self_modulate.r).is_greater(1.0)


## Clicking a popped stat or icon opens its panel and leaves the widget at full scale: the
## pointer leaving it for the panel it just opened may not dip it back down the curve.
func test_clicking_a_popped_widget_keeps_it_popped() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = _stat(scene, "DeckStat")
	var button: Button = _icon_button(scene, "InventoryButton")
	assert_object(stat).is_not_null()
	assert_object(button).is_not_null()
	if stat == null or button == null:
		return

	await _click_keeps_it_popped(stat, scene.battle_overlay.pile_viewer.is_open)
	await _click_keeps_it_popped(button, scene.battle_overlay.inventory_panel.is_open)

