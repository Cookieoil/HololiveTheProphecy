class_name UnitHudPlaytestTest
extends GdUnitTestSuite
## Locks the status badge through the route a player takes: a real pointer on the badge
## opens the `HudTooltip` slab with the status's name and definition, and the same click
## still selects the unit the badge belongs to.
##
## The badge is the one surface on a unit that answers a hover, so it also has to stay out
## of the way of picking that unit as a target - a `mouse_filter` that swallowed the click
## would break targeting the moment a unit carries a status.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"
## A fixed seed, so the deal behind the badge is the same on every run.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 900
## The intro, the deal and every reaction are animation-driven, and a headless run has no
## vsync: at the real frame delta a tween would need thousands of frames of game time.
const TIME_SCALE: float = 8.0
## Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
const CONSENT_PATH: String = "user://_unit_hud_consent.json"
const AUDIO_PATH: String = "user://_unit_hud_audio.json"
const DISPLAY_DIR: String = "user://_unit_hud_display"
const GLOOM_TITLE: String = "Gloom ×120"
const GLOOM_BODY: String = "Loses 1 HP per stack at the end of every round. Stacks never wear off."
const REGENERATION_TITLE: String = "Regeneration (2 round(s))"

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	TranslationServer.set_locale(LanguageSettings.DEFAULT_LOCALE)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


func test_a_status_badge_explains_itself_on_hover() -> void:
	var scene: BattleScene = await _open()
	var ui: UnitUI = _first_ally(scene)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	_show_manual_statuses(ui)
	await _frames(SETTLE_FRAMES)
	var badges: Array[Control] = _badges(ui)
	assert_int(badges.size()).is_equal(2)
	if badges.size() != 2:
		return
	var gloom: Control = badges[0]
	assert_bool(gloom.tooltip_text.begins_with(GLOOM_TITLE + "\n")).is_true()

	_driver.hover_control(gloom)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()
	assert_object(overlay.current_anchor()).is_equal(gloom)
	assert_array(_texts(overlay.slab())).contains_exactly([GLOOM_TITLE, GLOOM_BODY])

	_driver.hover_control(badges[1])
	await _frames(SETTLE_FRAMES)
	assert_object(overlay.current_anchor()).is_equal(badges[1])
	var regeneration: Array[String] = _texts(overlay.slab())
	assert_int(regeneration.size()).is_equal(2)
	if regeneration.size() == 2:
		assert_str(regeneration[0]).is_equal(REGENERATION_TITLE)


func test_clicking_a_badge_still_picks_its_unit() -> void:
	var scene: BattleScene = await _open()
	var ui: UnitUI = _first_ally(scene)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	_show_manual_statuses(ui)
	await _frames(SETTLE_FRAMES)
	var badges: Array[Control] = _badges(ui)
	assert_bool(badges.is_empty()).is_false()
	if badges.is_empty():
		return

	var picked: Array[Unit] = []
	ui.unit_clicked.connect(func(unit: Unit) -> void: picked.append(unit))
	var clicked: Dictionary = _driver.click_control(badges[0])
	assert_bool(UiInteractionDriver.report_ok(clicked)).is_true()
	await _frames(2)
	assert_int(picked.size()).is_equal(1)
	if picked.size() == 1:
		assert_object(picked[0]).is_equal(ui.unit)


## Overhead content past the reserved slot (a second badge row or a two-line wrapped intent)
## must grow upward in the shipped battle scene, leaving the health bar and portrait where
## the player aims on both sides.
func test_overflowing_overhead_content_leaves_both_rows_pinned() -> void:
	var scene: BattleScene = await _open()
	var enemy: UnitUI = _first_enemy(scene)
	var ally: UnitUI = _first_ally(scene)
	assert_object(enemy).is_not_null()
	assert_object(ally).is_not_null()
	if enemy == null or ally == null:
		return
	var enemy_health: Vector2 = enemy.health_shield_container.get_global_rect().position
	var enemy_oval: Vector2 = enemy.oval_body.get_global_rect().position
	var ally_health: Vector2 = ally.health_shield_container.get_global_rect().position
	var ally_oval: Vector2 = ally.oval_body.get_global_rect().position
	var statuses: Array[Dictionary] = [
		{"id": "gloom", "count": 3, "is_debuff": true},
		{"id": "regeneration", "count": 2, "is_debuff": false},
		{"id": "burn", "count": 1, "is_debuff": true},
		{"id": "slow", "count": 1, "is_debuff": true},
		{"id": "ward", "count": 2, "is_debuff": false},
	]
	enemy.set_manual_statuses(statuses)
	ally.set_manual_statuses(statuses)
	enemy.intent_label.text = "Roll 6: a longer localized enemy intent line that wraps"
	await _frames(SETTLE_FRAMES)
	assert_int(_badges(enemy).size()).is_equal(5)
	assert_int(enemy.intent_label.get_line_count()).is_greater_equal(2)
	assert_vector(enemy.health_shield_container.get_global_rect().position).is_equal_approx(
		enemy_health, Vector2(0.5, 0.5)
	)
	assert_vector(enemy.oval_body.get_global_rect().position).is_equal_approx(
		enemy_oval, Vector2(0.5, 0.5)
	)
	assert_vector(ally.health_shield_container.get_global_rect().position).is_equal_approx(
		ally_health, Vector2(0.5, 0.5)
	)
	assert_vector(ally.oval_body.get_global_rect().position).is_equal_approx(
		ally_oval, Vector2(0.5, 0.5)
	)


func _show_manual_statuses(ui: UnitUI) -> void:
	ui.set_manual_statuses([
		{"id": "gloom", "count": 120, "is_debuff": true},
		{"id": "regeneration", "count": 2, "is_debuff": false},
	])


func _badges(ui: UnitUI) -> Array[Control]:
	var badges: Array[Control] = []
	for child: Node in ui.status_icons_grid.get_children():
		var badge: Control = child as Control
		if badge != null and not badge.is_queued_for_deletion():
			badges.append(badge)
	return badges


func _first_ally(scene: BattleScene) -> UnitUI:
	for child: Node in scene.allies_container.get_children():
		var ui: UnitUI = child as UnitUI
		if ui != null and not ui.is_queued_for_deletion():
			return ui
	return null


func _first_enemy(scene: BattleScene) -> UnitUI:
	for child: Node in scene.enemies_container.get_children():
		var ui: UnitUI = child as UnitUI
		if ui != null and not ui.is_queued_for_deletion():
			return ui
	return null


func _texts(slab: Node) -> Array[String]:
	var texts: Array[String] = []
	if slab == null:
		return texts
	for node: Node in slab.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			texts.append(label.text)
	return texts


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.language_settings_path_override = DISPLAY_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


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


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame
