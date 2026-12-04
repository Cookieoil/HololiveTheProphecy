class_name CombatPreviewAndGlossaryPlaytestTest
extends GdUnitTestSuite
## Drives the player's own route through the shipped scene for the two staged hovers: the
## keyword cards a skill callout chains into, and the damage a hover projects onto the
## health bars.
##
## Every gesture is a real `InputEvent` pushed through Tools/UiInteractionDriver.gd - a card
## picked up and held over an ally, the pointer moved off the board again - and every read
## is the widget the player would be looking at. A headless gate cannot see the pixels, so
## the wiring is proven through the input route instead: a stack that only opens because a
## script called it, a bar that paints numbers for the wrong side, or a projection left
## behind after the pointer leaves all fail here.
##
## Setup is still allowed to touch the model (a seeded run, an enemy's HP): the gesture
## under test is what has to go through the pointer.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand and the enemy intents are the same on every run.
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven and a headless run has no
## vsync, so the clock is run faster rather than waiting thousands of frames.
const TIME_SCALE: float = 8.0
## Board space with no widget under it, so leaving a control is the only thing the move does.
const OFF_BOARD: Vector2 = Vector2(640.0, 400.0)
## Throwaway consent / mix / bind / display files, so playing never overwrites a real answer.
const CONSENT_PATH: String = "user://_playtest_consent.json"
const AUDIO_PATH: String = "user://_playtest_audio.json"
const HOTKEY_PATH: String = "user://_playtest_hotkeys.json"
const DISPLAY_DIR: String = "user://_playtest_display"

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	get_tree().root.content_scale_factor = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	if FileAccess.file_exists(HOTKEY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(HOTKEY_PATH))
	_remove_tree(DISPLAY_DIR)


#region Flag off
## Behind the control path the callout is all there is: no keyword stack, and no bar
## promises a number the game has not resolved. A preview leaking past its flag would be a
## balance change nobody signed up for.
func test_with_the_flag_off_a_dragged_card_is_a_callout_alone() -> void:
	var scene: BattleScene = await _open(false)
	var card: CardUI = _card_at(0)
	var ally: Control = _ally_at(0)
	assert_object(card).is_not_null()
	assert_object(ally).is_not_null()
	if card == null or ally == null:
		return

	assert_bool(UiInteractionDriver.report_ok(_driver.begin_drag(card, ally))).is_true()
	# Read on the frame the drop hover lands on: `UnitUI` cancels a drag hover on the next
	# frame when the OS cursor is elsewhere, and a synthesised event never moves it.
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		_driver.end_drag(OFF_BOARD)
		return
	assert_bool(tooltip.visible).is_true()
	assert_bool(stack.is_open()).is_false()
	assert_int(_previewing(scene.game_manager.state.enemies)).is_equal(0)
	assert_int(_previewing(scene.game_manager.state.allies)).is_equal(0)

	_driver.end_drag(OFF_BOARD)
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_false()
	assert_bool(stack.is_open()).is_false()
#endregion


#region Card drag
## The whole feature in one gesture: the callout explains the skill, the glossary chains the
## terms it names beside it, and every enemy bar reads the loss the play would take. The
## numbers are checked against the block the skill actually resolves, not against another
## call to the preview, so a binding that fed the wrong skill or the wrong value fails.
func test_a_dragged_card_chains_its_keywords_and_projects_its_damage() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var card: CardUI = _card_at(0)
	var ally: Control = _ally_at(0)
	assert_object(card).is_not_null()
	assert_object(ally).is_not_null()
	if card == null or ally == null:
		return

	var expected: int = _plain_damage(state.allies[0], card.card)
	assert_bool(UiInteractionDriver.report_ok(_driver.begin_drag(card, ally))).is_true()

	# Same-frame read: `UnitUI` cancels a drag hover on the next frame when the OS cursor
	# is elsewhere, and a synthesised event never moves it.
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		_driver.end_drag(OFF_BOARD)
		return
	assert_bool(tooltip.visible).is_true()
	assert_bool(stack.is_open()).is_true()
	assert_int(stack.card_count()).is_greater(0)

	# The stack belongs beside the callout on the far side from the anchor, and never on
	# top of it: two slabs read together have to stay readable.
	assert_bool(_inside(stack.get_global_rect(), stack.get_viewport_rect())).is_true()
	assert_bool(stack.get_global_rect().intersects(tooltip.get_callout_rect())).is_false()

	var enemy: Unit = state.get_living_enemies()[0]
	var row: Dictionary = _preview_of(scene, enemy)
	assert_bool(row.is_empty()).is_false()
	if row.is_empty():
		_driver.end_drag(OFF_BOARD)
		return
	var hp_lost: int = _int_field(row, "hp_damage")
	assert_int(hp_lost).is_greater(0)
	assert_int(hp_lost).is_equal(mini(expected, enemy.current_hp))
	assert_int(_int_field(row, "remaining_hp")).is_equal(enemy.current_hp - hp_lost)

	_driver.end_drag(OFF_BOARD)
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_false()
	assert_bool(stack.is_open()).is_false()
	assert_int(_previewing(state.enemies)).is_equal(0)


## A drag cancelled over empty board hands the card back and takes the projection with it,
## so nothing is left promising damage for a play that never happened.
func test_a_cancelled_drag_drops_the_projection() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var card: CardUI = _card_at(0)
	var ally: Control = _ally_at(0)
	if card == null or ally == null:
		return

	_driver.begin_drag(card, ally)
	# Same-frame read, for the reason above: the hover is gone by the next frame.
	assert_int(_previewing(state.enemies)).is_greater(0)

	_driver.move_to(OFF_BOARD)
	_driver.end_drag(OFF_BOARD)
	await _frames(SETTLE_FRAMES)
	assert_int(_previewing(state.enemies)).is_equal(0)
	assert_bool(is_instance_valid(card)).is_true()
	if is_instance_valid(card):
		assert_bool(card.is_visible_in_tree()).is_true()


## One HP left is a kill the hover has to name, because the player is deciding whether to
## spend the action. The lethal flag rides the same row the number comes from.
func test_a_lethal_drag_marks_the_enemy_bar() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var enemy: Unit = state.get_living_enemies()[0]
	enemy.current_hp = 1
	var card: CardUI = _card_at(0)
	var ally: Control = _ally_at(0)
	if card == null or ally == null:
		return

	assert_int(_plain_damage(state.allies[0], card.card)).is_greater_equal(1)
	_driver.begin_drag(card, ally)

	# Same-frame read, again: the drop hover does not survive the next frame.
	var row: Dictionary = _preview_of(scene, enemy)
	assert_bool(row.is_empty()).is_false()
	if not row.is_empty():
		assert_bool(_bool_field(row, "is_lethal")).is_true()
		assert_int(_int_field(row, "remaining_hp")).is_equal(0)
		assert_str(LethalPreviewBadge.label(row)).is_equal("LETHAL")

	_driver.end_drag(OFF_BOARD)
	await _frames(SETTLE_FRAMES)
	assert_int(_previewing(state.enemies)).is_equal(0)
#endregion


#region Orb & intent hovers
## Hovering an ultimate orb is the other route into the same read: the callout chains the
## ultimate's keywords and the bars show what it would take off the other side.
func test_hovering_an_ultimate_orb_previews_it() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var enemy: Unit = state.get_living_enemies()[0]
	var orb: Control = _orb_for(scene, enemy)
	assert_object(orb).is_not_null()
	if orb == null:
		return

	assert_object(_driver.hover_control(orb)).is_not_null()
	await _frames(SETTLE_FRAMES)
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		return
	assert_bool(tooltip.visible).is_true()
	assert_bool(stack.is_open()).is_true()
	assert_int(_previewing(state.allies)).is_greater(0)

	_driver.hover_at(OFF_BOARD)
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_false()
	assert_bool(stack.is_open()).is_false()
	assert_int(_previewing(state.allies)).is_equal(0)


## An enemy's rolled intent is readable on the boards it would hit, which is the read the
## whole turn is planned around.
func test_hovering_an_intent_previews_it_against_the_ally_row() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var enemy: Unit = state.get_living_enemies()[0]
	var uui: UnitUI = scene.battle_overlay.unit_ui_for(enemy)
	assert_object(uui).is_not_null()
	if uui == null:
		return
	assert_bool(uui.intent_label.text.is_empty()).is_false()

	assert_object(_driver.hover_control(uui.intent_label)).is_not_null()
	await _frames(SETTLE_FRAMES)
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	assert_object(tooltip).is_not_null()
	if tooltip == null:
		return
	assert_bool(tooltip.visible).is_true()
	assert_int(_previewing(state.allies)).is_greater(0)

	_driver.hover_at(OFF_BOARD)
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_false()
	assert_int(_previewing(state.allies)).is_equal(0)
#endregion


#region Helpers
func _open(preview_on: bool) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	# Redirected so a stored pace or language on the developer's machine cannot reach this run.
	scene.language_settings_path_override = DISPLAY_DIR.path_join("language.json")
	scene.flag_overrides = {
		SkillPreviewFormatter.KEYWORD_FLAG: preview_on,
		DamagePreviewBinding.FLAG_NAME: preview_on,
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


func _wait_for_player_action() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _card_at(index: int) -> CardUI:
	var row: Node = _scene.hand_bar.cards_row
	if row == null or index >= row.get_child_count():
		return null
	return row.get_child(index) as CardUI


func _ally_at(index: int) -> Control:
	if index >= _scene.allies_container.get_child_count():
		return null
	return _scene.allies_container.get_child(index) as Control


func _orb_for(scene: BattleScene, unit: Unit) -> Control:
	for node: Node in scene.battle_overlay.find_children("*", "MoxieOrbUI", true, false):
		var orb: MoxieOrbUI = node as MoxieOrbUI
		if orb != null and orb.unit == unit:
			return orb
	return null


# How many bars of one row are carrying a projection.
func _previewing(units: Array[Unit]) -> int:
	var count: int = 0
	for unit: Unit in units:
		if not _preview_of(_scene, unit).is_empty():
			count += 1
	return count


func _preview_of(scene: BattleScene, unit: Unit) -> Dictionary:
	var uui: UnitUI = scene.battle_overlay.unit_ui_for(unit)
	if uui == null or uui.health_bar == null or not uui.health_bar.has_damage_preview():
		return {}
	var raw: Variant = uui.health_bar._preview
	if not (raw is Dictionary):
		return {}
	var row: Dictionary = raw
	return row


# The damage the base half of `caster`'s own skill deals for `card`, worked out from the
# block the game resolves rather than from the preview it is being compared against.
func _plain_damage(caster: Unit, card: Card) -> int:
	var skill: SkillData = caster.data.skill_1 if card.is_odd() else caster.data.skill_2
	if skill == null:
		return 0
	var value: int = card.get_effective_value() + _scene.game_manager.state.next_skill_bonus
	for effect: SkillEffect in skill.get_active_effects(false):
		var block: EffectBlock = effect as EffectBlock
		if block == null:
			continue
		if block.action_type != EffectBlock.Action.DEAL_DAMAGE:
			continue
		if block.value_source != EffectBlock.ValueSource.CARD_VALUE:
			continue
		return maxi(1, value + block.value_offset)
	return 0


func _inside(rect: Rect2, area: Rect2) -> bool:
	return area.encloses(rect)


func _int_field(source: Dictionary, key: String) -> int:
	var raw: Variant = source.get(key, 0)
	if raw is int:
		var int_value: int = raw
		return int_value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0


func _bool_field(source: Dictionary, key: String) -> bool:
	var raw: Variant = source.get(key, false)
	if raw is bool:
		var flag: bool = raw
		return flag
	return false


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)
#endregion


