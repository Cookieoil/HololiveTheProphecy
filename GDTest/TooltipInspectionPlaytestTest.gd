class_name TooltipInspectionPlaytestTest
extends GdUnitTestSuite
## Drives the player's own route through the shipped scene for the skill callout: what opens
## it, what keeps it on screen while it is being read, and what puts it away.
##
## Every gesture is a real `InputEvent` pushed through Tools/UiInteractionDriver.gd - a pointer
## moved across the words, a finger held on the board, a card dragged onto an ally - and every
## read is the widget the player would be looking at. A headless gate cannot see the pixels, so
## the wiring is proven through the input route instead: a callout that lists every card up
## front, a panel that closes while the pointer is inside it, a card that survives leaving its
## word, or a pin that no tap can release all fail here.
##
## Setup is still allowed to touch the model (a seeded run): the gesture under test is what has
## to go through the pointer.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand and the enemy intents are the same on every run.
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven and a headless run has no
## vsync, so the clock is run faster while the board is being set up.
const TIME_SCALE: float = 8.0
## Board space with no widget under it, so leaving a control is the only thing the move does.
const OFF_BOARD: Vector2 = Vector2(640.0, 400.0)
## Throwaway consent / mix / bind / display files, so playing never overwrites a real answer.
const CONSENT_PATH: String = "user://_playtest_consent.json"
const AUDIO_PATH: String = "user://_playtest_audio.json"
const HOTKEY_PATH: String = "user://_playtest_hotkeys.json"
const DISPLAY_DIR: String = "user://_playtest_display"
## How far apart the pointer steps while it is walked across the callout looking for a link.
## Small enough that an 11 px glyph cannot be stepped over.
const SWEEP_STEP: float = 7.0
## The two windows this suite measures, copied once so every wait is a plain `float`.
const GRACE: float = TooltipInspectionState.HOVER_GRACE_SEC
const LONG_PRESS: float = TooltipInspectionState.LONG_PRESS_SEC
#endregion

#region Private Variables
var _scene: BattleScene
var _driver: UiInteractionDriver
#endregion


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


#region Opening
## A hovered orb opens the callout and lists nothing beside it. The terms are linked inside the
## prose now, so a card appears only for the one the player points at - the old behaviour, a
## column of every card the skill could ever need, is what this pins down as gone.
func test_a_hovered_orb_opens_the_callout_and_lists_no_keyword() -> void:
	var scene: BattleScene = await _open()
	var orb: Control = _enemy_orb(scene)
	assert_object(orb).is_not_null()
	if orb == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		return

	assert_object(_driver.hover_control(orb)).is_not_null()
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_true()
	assert_bool(stack.is_open()).is_false()
	assert_bool(tooltip.is_interactive()).is_true()

	_driver.hover_at(OFF_BOARD)
	await _wait_seconds(GRACE + 0.12)
	assert_bool(tooltip.visible).is_false()
	assert_bool(stack.is_open()).is_false()
#endregion


#region Freezing
## The panel is read, not glimpsed. Crossing from the orb into the callout keeps it open, and it
## stays open for as long as the pointer rests inside - which is the whole point of a pointer
## leaving the thing it describes without taking the explanation with it.
func test_travelling_into_the_callout_freezes_it() -> void:
	var scene: BattleScene = await _open()
	var orb: Control = _enemy_orb(scene)
	assert_object(orb).is_not_null()
	if orb == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	assert_object(tooltip).is_not_null()
	if tooltip == null:
		return

	assert_object(_driver.hover_control(orb)).is_not_null()
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_true()

	var inside: Vector2 = tooltip.get_callout_rect().get_center()
	assert_bool(tooltip.get_callout_rect().has_point(inside)).is_true()
	_driver.move_to(inside)
	# Four times the window it would have had on the orb: a callout that only survived by
	# accident would be gone well before this.
	await _wait_seconds(GRACE * 4.0 + 0.12)
	assert_bool(tooltip.visible).is_true()

	_driver.hover_at(OFF_BOARD)
	await _wait_seconds(GRACE + 0.12)
	assert_bool(tooltip.visible).is_false()
#endregion


#region Keyword cards
## A linked term opens exactly the card that explains it, and only that one. The term is found
## by walking the pointer across the prose and reading what the callout did, so a body that
## never linked its own words comes back empty here.
##
## The gesture is a tap rather than a hover, which is the same handler a finger and a pad reach
## and the only one a headless run can deliver: `RichTextLabel` resolves `meta_hover_started`
## from the tracked cursor, and there is no cursor to track.
func test_a_tapped_term_opens_only_its_own_card() -> void:
	var scene: BattleScene = await _open()
	var orb: Control = _enemy_orb(scene)
	assert_object(orb).is_not_null()
	if orb == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		return

	assert_object(_driver.hover_control(orb)).is_not_null()
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_true()
	assert_bool(stack.is_open()).is_false()

	var found: PackedStringArray = await _tap_a_term(tooltip, stack)
	assert_int(found.size()).is_equal(1)
	if found.is_empty():
		return
	# One card, for a term the glossary knows, and nothing else listed beside it.
	assert_str(found[0]).is_not_empty()
	assert_bool(KeywordGlossary.KEYWORDS.has(found[0])).is_true()

	# A tap is also the pin, so the panel and its card survive the pointer leaving everything -
	# which is what makes the route usable on a touchscreen at all.
	_driver.move_to(OFF_BOARD)
	await _wait_seconds(GRACE * 4.0 + 0.12)
	assert_bool(tooltip.visible).is_true()
	assert_bool(stack.is_open()).is_true()
	assert_array(stack.showing_ids()).contains_exactly(found)

	# And a tap outside drops both.
	_driver.click_at(OFF_BOARD)
	await _frames(3)
	assert_bool(tooltip.visible).is_false()
	assert_bool(stack.is_open()).is_false()
#endregion


#region Pinning
## A finger has no hover, so a press held on the board pins the callout: it then survives the
## pointer leaving every surface, and a tap outside is what puts it - and its card - away. This
## is the touch route the same state machine serves a mouse and a pad with.
func test_holding_the_board_pins_the_callout_until_a_tap_outside() -> void:
	var scene: BattleScene = await _open()
	var orb: Control = _enemy_orb(scene)
	assert_object(orb).is_not_null()
	if orb == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	assert_object(tooltip).is_not_null()
	if tooltip == null:
		return

	assert_object(_driver.hover_control(orb)).is_not_null()
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_true()
	assert_bool(tooltip.is_locked()).is_false()

	# Off the orb, then a finger rests on the board. Without the pin the callout would be gone
	# by the end of the grace window, well before the hold matures.
	_driver.move_to(OFF_BOARD)
	_driver.press_touch(OFF_BOARD)
	await _wait_seconds(LONG_PRESS + 0.15)
	assert_bool(tooltip.is_locked()).is_true()
	_driver.release_touch(OFF_BOARD)

	await _wait_seconds(GRACE * 4.0 + 0.12)
	assert_bool(tooltip.visible).is_true()

	_driver.press_touch(OFF_BOARD)
	await _frames(3)
	_driver.release_touch(OFF_BOARD)
	await _frames(3)
	assert_bool(tooltip.visible).is_false()
	assert_bool(tooltip.is_locked()).is_false()


## The same dismiss from a keyboard: Escape releases the pin, so a pad or a keyboard player is
## never left with a panel only a pointer can clear - and the key is swallowed whole, so its
## release cannot fall through to the hotkey route and open the settings window instead.
func test_escape_dismisses_a_pinned_callout() -> void:
	var scene: BattleScene = await _open()
	var orb: Control = _enemy_orb(scene)
	assert_object(orb).is_not_null()
	if orb == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	assert_object(tooltip).is_not_null()
	if tooltip == null:
		return

	assert_object(_driver.hover_control(orb)).is_not_null()
	await _frames(SETTLE_FRAMES)
	_driver.move_to(OFF_BOARD)
	_driver.press_touch(OFF_BOARD)
	await _wait_seconds(LONG_PRESS + 0.15)
	_driver.release_touch(OFF_BOARD)
	assert_bool(tooltip.is_locked()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(3)
	assert_bool(tooltip.visible).is_false()
	assert_bool(tooltip.is_locked()).is_false()
	assert_bool(scene.settings_popup.is_open()).is_false()
#endregion


#region Card drag
## A held card opens a callout that is read-only: the pointer is pinning the button, so the
## panel must never freeze and must never sit between the card and the ally it is aimed at.
func test_a_held_card_opens_a_callout_that_never_freezes() -> void:
	var scene: BattleScene = await _open()
	var card: CardUI = _card_at(scene, 0)
	var ally: Control = scene.allies_container.get_child(0) as Control
	assert_object(card).is_not_null()
	assert_object(ally).is_not_null()
	if card == null or ally == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		return

	assert_bool(UiInteractionDriver.report_ok(_driver.begin_drag(card, ally))).is_true()
	# Same-frame read: `UnitUI` cancels a drag hover on the next frame when the OS cursor is
	# elsewhere, and a synthesised event never moves it.
	assert_bool(tooltip.visible).is_true()
	assert_bool(tooltip.is_interactive()).is_false()
	assert_bool(stack.is_open()).is_false()

	# Off the ally first, so the release hands the card back instead of playing it.
	_driver.move_to(OFF_BOARD)
	_driver.end_drag(OFF_BOARD)
	await _wait_seconds(GRACE + 0.12)
	assert_bool(tooltip.visible).is_false()
	assert_bool(is_instance_valid(card)).is_true()
	if is_instance_valid(card):
		assert_bool(card.is_visible_in_tree()).is_true()
#endregion


#region An ally's own kit
## An ally's two skills are only readable while a card is held over it, which is the hole this
## closes. They arrive on a click rather than under a passing pointer: a kit is far too much text
## to flash over the board because the mouse crossed an ally on its way to the hand.
func test_a_click_on_an_ally_opens_its_kit_and_a_passing_hover_opens_nothing() -> void:
	var scene: BattleScene = await _open()
	var ally: Control = _first_ally(scene)
	assert_object(ally).is_not_null()
	if ally == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		return

	assert_object(_driver.hover_control(ally)).is_not_null()
	await _frames(SETTLE_FRAMES)
	assert_bool(tooltip.visible).is_false()

	_driver.click_at(ally.get_global_rect().get_center())
	await _frames(3)
	assert_bool(tooltip.visible).is_true()
	assert_bool(tooltip.is_interactive()).is_true()
	assert_bool(tooltip.is_locked()).is_true()
	assert_bool(stack.is_open()).is_false()

	_driver.move_to(_body_rect(tooltip).get_center())
	await _wait_seconds(GRACE * 4.0 + 0.12)
	assert_bool(tooltip.visible).is_true()

	var found: PackedStringArray = await _tap_a_term(tooltip, stack)
	assert_int(found.size()).is_equal(1)
	if not found.is_empty():
		assert_bool(KeywordGlossary.KEYWORDS.has(found[0])).is_true()

	_driver.click_at(OFF_BOARD)
	await _frames(3)
	assert_bool(tooltip.visible).is_false()
	assert_bool(stack.is_open()).is_false()


## The pin is what makes the kit readable at all: the pointer has to leave the ally to reach the
## panel's own words, so a panel that closed on that walk would explain nothing. Escape is the way
## out, and it is the only one a keyboard has.
func test_a_clicked_kit_survives_the_pointer_leaving_until_escape() -> void:
	var scene: BattleScene = await _open()
	var ally: Control = _first_ally(scene)
	assert_object(ally).is_not_null()
	if ally == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	assert_object(tooltip).is_not_null()
	if tooltip == null:
		return

	_driver.click_at(ally.get_global_rect().get_center())
	await _frames(3)
	assert_bool(tooltip.visible).is_true()
	assert_bool(tooltip.is_locked()).is_true()

	_driver.move_to(OFF_BOARD)
	await _wait_seconds(GRACE * 4.0 + 0.12)
	assert_bool(tooltip.visible).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(3)
	assert_bool(tooltip.visible).is_false()
	assert_bool(tooltip.is_locked()).is_false()
	assert_bool(scene.settings_popup.is_open()).is_false()


## A tapped term pins its card - a finger has no hover to hold it - so Escape is the way out of
## one, and it has to take the card with the panel instead of leaving it stranded beside the board.
func test_escape_puts_a_tapped_terms_card_away_with_the_kit() -> void:
	var scene: BattleScene = await _open()
	var ally: Control = _first_ally(scene)
	assert_object(ally).is_not_null()
	if ally == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		return

	_driver.click_at(ally.get_global_rect().get_center())
	await _frames(3)
	assert_bool(tooltip.visible).is_true()

	var found: PackedStringArray = await _tap_a_term(tooltip, stack)
	assert_int(found.size()).is_equal(1)
	assert_bool(stack.is_open()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(3)
	assert_bool(stack.is_open()).is_false()
	assert_bool(tooltip.visible).is_false()


## The release a card gets when a reader walks off the words rests on one thing the label cannot be
## asked for: its own report. So the pointer has to reach the state machine from a real move, and
## leave it again from a real move away. What that report does to a hovered card is pinned in
## GDTest/TooltipInspectionStateTest; this is the wiring in the shipped scene.
func test_the_pointer_feed_reports_the_words_and_the_move_off_them() -> void:
	var scene: BattleScene = await _open()
	var ally: Control = _first_ally(scene)
	assert_object(ally).is_not_null()
	if ally == null:
		return
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var inspection: TooltipInspectionState = scene.battle_overlay.get_inspection()
	assert_object(tooltip).is_not_null()
	assert_object(inspection).is_not_null()
	if tooltip == null or inspection == null:
		return

	_driver.click_at(ally.get_global_rect().get_center())
	await _frames(3)
	assert_bool(tooltip.visible).is_true()
	assert_bool(inspection.is_body_hovered()).is_false()

	_driver.move_to(_body_rect(tooltip).get_center())
	await _frames(3)
	assert_bool(inspection.is_body_hovered()).is_true()

	_driver.move_to(OFF_BOARD)
	await _frames(3)
	assert_bool(inspection.is_body_hovered()).is_false()
	assert_bool(tooltip.visible).is_true()
#endregion


#region Helpers
func _open() -> BattleScene:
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
	scene.flag_overrides = {SkillPreviewFormatter.KEYWORD_FLAG: true}
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	# The clock ran fast so the intro and the deal did not cost thousands of frames. From here
	# the tooltip's own seconds are what is measured, so the pace goes back to real time.
	Engine.time_scale = 1.0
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


# Real elapsed time rather than a frame count: a headless run has no vsync, so a frame says
# nothing about how much of the grace window has passed.
func _wait_seconds(seconds: float) -> void:
	var deadline: int = Time.get_ticks_msec() + int(ceilf(seconds * 1000.0))
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _body_rect(tooltip: SkillTooltipPopup) -> Rect2:
	for node: Node in tooltip.find_children("*", "RichTextLabel", true, false):
		var body: RichTextLabel = node as RichTextLabel
		if body != null and body.mouse_filter == Control.MOUSE_FILTER_STOP:
			return body.get_global_rect()
	return Rect2()


# Taps the pointer across the words themselves - the frame around the body is transparent, so a
# point outside it belongs to the board behind it - and reports the terms whose cards opened on
# the way. The link is found by the real hit test rather than by asking the widget where it thinks
# its words are, so a body that never linked its own prose comes back empty.
func _tap_a_term(tooltip: SkillTooltipPopup, stack: KeywordTooltipStack) -> PackedStringArray:
	var area: Rect2 = _body_rect(tooltip)
	var y: float = area.position.y + 2.0
	while y < area.end.y:
		var x: float = area.position.x + 2.0
		while x < area.end.x:
			_driver.click_at(Vector2(x, y))
			if stack.is_open():
				return stack.showing_ids()
			x += SWEEP_STEP
		y += SWEEP_STEP
	return PackedStringArray()


func _first_ally(scene: BattleScene) -> Control:
	for child: Node in scene.allies_container.get_children():
		var ui: UnitUI = child as UnitUI
		if ui != null and ui.is_visible_in_tree():
			return ui
	return null


func _enemy_orb(scene: BattleScene) -> Control:
	for node: Node in scene.battle_overlay.find_children("*", "MoxieOrbUI", true, false):
		var orb: MoxieOrbUI = node as MoxieOrbUI
		if orb != null and orb.unit != null and not orb.unit.is_ally:
			return orb
	return null


func _card_at(scene: BattleScene, index: int) -> CardUI:
	var row: Node = scene.hand_bar.cards_row
	if row == null or index >= row.get_child_count():
		return null
	return row.get_child(index) as CardUI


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

