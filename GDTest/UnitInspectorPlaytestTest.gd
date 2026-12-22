class_name UnitInspectorPlaytestTest
extends GdUnitTestSuite
## Locks the player's own route into the unit inspector: mount the shipped scene, then click a
## live unit with real pointer input and read the docked panel back.
##
## Nothing here calls `open_for()` on the panel. A click lands on the unit's rect through
## `Tools/UiInteractionDriver.gd` and is read back with `Viewport.gui_get_hovered_control()`,
## which is the only proof that a board click reaches the panel at all.
##
## One case is not pointer input by construction: a linked term is a glyph inside a
## `RichTextLabel`, which no driver can hit. That case asserts the link is rendered and then
## fires the panel's own `keyword_clicked` - the signal a real tap on the glyph emits - and
## reads the card stack back through the binding's seam.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand and both rows are the same on every run.
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## A headless run has no vsync, so a tween needs game time rather than frames.
const TIME_SCALE: float = 8.0
const CONSENT_PATH: String = "user://_inspector_playtest_consent.json"
const AUDIO_PATH: String = "user://_inspector_playtest_audio.json"
const HOTKEY_PATH: String = "user://_inspector_playtest_hotkeys.json"
const CONTROLLER_PATH: String = "user://_inspector_playtest_controller.json"
const LANGUAGE_PATH: String = "user://_inspector_playtest_language.json"
const DISPLAY_DIR: String = "user://_inspector_playtest_display"
## A term the shipped glossary already explains, so the card stack has one to open.
const GLOSSARY_TERM: String = "shield"

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	for path: String in [CONSENT_PATH, AUDIO_PATH, HOTKEY_PATH, CONTROLLER_PATH, LANGUAGE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_remove_tree(DISPLAY_DIR)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)


func _open(inspector_enabled: bool) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.controller_settings_path_override = CONTROLLER_PATH
	scene.language_settings_path_override = LANGUAGE_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.flag_overrides = {
		BattleScene.HOTKEY_FLAG: true,
		UnitInspectorBinding.FLAG_NAME: inspector_enabled,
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
	if _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _wait_for_player_action() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


func _inspector() -> UnitInspectorBinding:
	return _scene.battle_overlay.unit_inspector


func _panel() -> UnitInspectorPanel:
	return _inspector().popup


func _living_ally(index: int = 0) -> Unit:
	return _scene.game_manager.state.get_living_allies()[index]


func _living_enemy(index: int = 0) -> Unit:
	return _scene.game_manager.state.get_living_enemies()[index]


func _click_unit(unit: Unit) -> void:
	var uui: UnitUI = _scene.battle_overlay.unit_ui_for(unit)
	assert_object(uui).is_not_null()
	if uui == null:
		return
	var point: Vector2 = uui.get_global_rect().get_center()
	_driver.move_to(point)
	_driver.click_at(point)
	await _frames(SETTLE_FRAMES)

## A click on an ally opens one panel on that ally, with a chip per skill and the first skill
## already readable - no card is being held, and nothing on the board moved.
func test_a_click_on_an_ally_opens_the_panel_on_that_ally() -> void:
	var scene: BattleScene = await _open(true)
	var ally: Unit = _living_ally()
	await _click_unit(ally)
	var panel: UnitInspectorPanel = _panel()
	assert_bool(_inspector().is_open()).is_true()
	assert_str(panel.current_side()).is_equal(UnitInspectorPanel.SIDE_ALLIES)
	assert_object(panel.selected_unit()).is_same(ally)
	assert_bool(panel.detail_is_open()).is_true()
	assert_str(panel.selected_slot()).is_equal(UnitInspectorPanel.SLOT_SKILL_1)
	assert_int(panel.slot_chips().size()).is_greater_equal(2)
	assert_int(scene.game_manager.state.actions_left).is_greater(0)


## The enemy row reaches the same panel, and its pills are that row's units.
func test_a_click_on_an_enemy_opens_the_panel_on_its_row() -> void:
	var scene: BattleScene = await _open(true)
	var enemy: Unit = _living_enemy()
	await _click_unit(enemy)
	var panel: UnitInspectorPanel = _panel()
	assert_bool(_inspector().is_open()).is_true()
	assert_str(panel.current_side()).is_equal(UnitInspectorPanel.SIDE_ENEMIES)
	assert_object(panel.selected_unit()).is_same(enemy)
	assert_int(panel.unit_pills().size()).is_equal(
		scene.game_manager.state.get_living_enemies().size()
	)


## The two side tabs are real buttons: the enemy tab redraws the panel on that row.
func test_the_side_tabs_switch_rows() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	assert_str(panel.current_side()).is_equal(UnitInspectorPanel.SIDE_ALLIES)

	var tabs: Array[Button] = panel.side_tabs()
	assert_int(tabs.size()).is_equal(2)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(tabs[1]))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(panel.current_side()).is_equal(UnitInspectorPanel.SIDE_ENEMIES)
	var first: Unit = panel.selected_unit()
	assert_object(first).is_not_null()
	assert_bool(first.is_ally).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(panel.unit_pills()[0]))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_object(panel.selected_unit()).is_same(first)


## A pill is the row's unit index: pressing the second one redraws on that unit.
func test_a_unit_pill_switches_the_inspected_unit() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_enemy())
	var panel: UnitInspectorPanel = _panel()
	var pills: Array[Button] = panel.unit_pills()
	assert_int(pills.size()).is_greater_equal(2)
	if pills.size() < 2:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(pills[1]))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_object(panel.selected_unit()).is_same(_living_enemy(1))


## One skill at a time: the Even chip replaces the Odd prose instead of stacking it.
func test_one_skill_is_read_at_a_time() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	assert_str(panel.selected_slot()).is_equal(UnitInspectorPanel.SLOT_SKILL_1)

	var chips: Array[Button] = panel.slot_chips()
	assert_int(chips.size()).is_greater_equal(2)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(chips[1]))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(panel.selected_slot()).is_equal(UnitInspectorPanel.SLOT_SKILL_2)
	assert_bool(panel.detail_is_open()).is_true()

	var body: RichTextLabel = panel.find_child("DetailBody", true, false) as RichTextLabel
	assert_object(body).is_not_null()
	if body == null:
		return
	assert_str(body.text).contains(_copy("ui.skill.parity.even", "Even"))
	var odd_header: String = _copy("ui.skill.header", "Skill %d (%s)") % [
		1, _copy("ui.skill.parity.odd", "Odd")
	]
	assert_str(body.text).not_contains(odd_header)


## A second press on the open chip leaves its prose up: an inspector that folds into empty
## space reads as a broken panel, so the chip is a tab rather than a toggle.
func test_a_second_click_on_the_open_chip_keeps_the_prose() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	var chips: Array[Button] = panel.slot_chips()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(chips[0]))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(panel.is_open()).is_true()
	assert_bool(panel.detail_is_open()).is_true()
	assert_str(panel.selected_slot()).is_equal(UnitInspectorPanel.SLOT_SKILL_1)
	var body: RichTextLabel = panel.find_child("DetailBody", true, false) as RichTextLabel
	assert_object(body).is_not_null()
	if body == null:
		return
	assert_bool(body.text.strip_edges().is_empty()).is_false()


## The frame docks on the row's own side - allies right, enemies left - so a player never
## reads their squad's numbers over the enemy row while the enemies' sit over the allies'.
func test_the_frame_docks_on_the_side_of_the_row_it_describes() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	assert_bool(panel.docked_right()).is_true()

	await _click_unit(_living_enemy())
	assert_bool(_inspector().is_open()).is_true()
	assert_str(panel.current_side()).is_equal(UnitInspectorPanel.SIDE_ENEMIES)
	assert_bool(panel.docked_right()).is_false()


## A click on another unit while the frame is open switches it in place: closing first and
## reopening is the two-click hunt this surface exists to remove.
func test_a_board_click_switches_the_unit_without_closing() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	assert_object(panel.selected_unit()).is_same(_living_ally())

	var enemy: Unit = _living_enemy()
	await _click_unit(enemy)
	assert_bool(_inspector().is_open()).is_true()
	assert_object(panel.selected_unit()).is_same(enemy)
	assert_str(panel.current_side()).is_equal(UnitInspectorPanel.SIDE_ENEMIES)


## An enemy's rolled intent is named on the frame, and it is the skill the chips open on.
func test_the_intended_skill_is_tagged_this_turn() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_enemy())
	var panel: UnitInspectorPanel = _panel()
	var intended: String = panel.intent_slot()
	assert_bool(intended.is_empty()).is_false()
	assert_str(panel.selected_slot()).is_equal(intended)
	var tag: Label = panel.find_child("IntentLabel", true, false) as Label
	assert_object(tag).is_not_null()
	if tag == null:
		return
	assert_bool(tag.visible).is_true()
	assert_str(tag.text).contains(_copy("ui.unit_inspector.this_turn", "This turn"))


## A linked term inside the prose docks its card beside the panel, on the panel's own layer.
func test_a_linked_term_opens_its_card_beside_the_panel() -> void:
	var scene: BattleScene = await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	var body: RichTextLabel = panel.find_child("DetailBody", true, false) as RichTextLabel
	assert_object(body).is_not_null()
	if body == null:
		return
	assert_str(body.text).contains("[url=")

	var stack: KeywordTooltipStack = _inspector().keyword_stack_for()
	assert_object(stack).is_not_null()
	assert_bool(stack.is_open()).is_false()
	panel.keyword_clicked.emit(GLOSSARY_TERM, panel.detail_rect())
	await _frames(SETTLE_FRAMES)
	assert_bool(stack.is_open()).is_true()
	assert_int(stack.card_count()).is_equal(1)
	assert_array(stack.showing_ids()).contains([GLOSSARY_TERM])
	assert_float(panel.detail_rect().size.x).is_greater(0.0)


## Escape and a click on the dimmed backdrop both close it, and neither spends an action.
func test_escape_and_a_blank_click_close_it_without_playing_a_card() -> void:
	var scene: BattleScene = await _open(true)
	var actions_before: int = scene.game_manager.state.actions_left
	await _click_unit(_living_ally())
	assert_bool(_inspector().is_open()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(_inspector().is_open()).is_false()

	await _click_unit(_living_ally())
	assert_bool(_inspector().is_open()).is_true()
	var blank: Vector2 = _panel().frame_rect().position + Vector2(-10.0, 24.0)
	_driver.move_to(blank)
	_driver.click_at(blank)
	await _frames(SETTLE_FRAMES)
	assert_bool(_inspector().is_open()).is_false()
	assert_int(scene.game_manager.state.actions_left).is_equal(actions_before)


## A board waiting for a skill target keeps the click: no panel may cover the units it names.
func test_a_target_prompt_leaves_the_panel_closed() -> void:
	var scene: BattleScene = await _open(true)
	scene.target_candidates = [_living_enemy()]
	await _click_unit(_living_ally())
	assert_bool(_inspector().is_open()).is_false()
	scene.target_candidates = []


## With the flag off the shipped ally-kit callout is the route, and an enemy click is inert.
func test_the_flag_off_route_keeps_the_callout_and_leaves_enemies_inert() -> void:
	var scene: BattleScene = await _open(false)
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	assert_object(tooltip).is_not_null()

	await _click_unit(_living_ally())
	assert_bool(_inspector().is_open()).is_false()
	assert_bool(tooltip.visible).is_true()

	scene.battle_overlay.dismiss_tooltip()
	await _frames(SETTLE_FRAMES)
	await _click_unit(_living_enemy())
	assert_bool(_inspector().is_open()).is_false()
	assert_bool(tooltip.visible).is_false()


func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)

