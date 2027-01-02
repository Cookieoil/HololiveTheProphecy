class_name UnitInspectorPlaytestTest
extends GdUnitTestSuite
## Locks the player's own route into the unit inspector: mount the shipped scene, then click a
## live unit with real pointer input and read the docked panel back.
##
## Nothing here calls `open_for()` on the panel. A click lands on the unit's rect through
## `Tools/UiInteractionDriver.gd` and is read back with `Viewport.gui_get_hovered_control()`,
## which is the only proof that a board click reaches the panel at all.
##
## Two cases are not pointer input by construction: a linked term is a glyph inside a
## `RichTextLabel`, which no driver can hit. Those cases assert the link is rendered and then
## fire the panel's own `keyword_clicked` / `keyword_hover_started` - the signals a real pointer
## on the glyph emits - and read the card stack back through the binding's seam.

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
	var point: Vector2 = AllyKitHitTest.hit_rect(uui).get_center()
	_driver.move_to(point)
	_driver.click_at(point)
	await _frames(SETTLE_FRAMES)


# A point inside the unit's own widget but off its face: the strip the sprite hangs under.
func _off_face_point(uui: UnitUI) -> Vector2:
	var face: Rect2 = AllyKitHitTest.hit_rect(uui)
	var widget: Rect2 = uui.get_global_rect()
	var above: Vector2 = Vector2(face.get_center().x, face.position.y - 6.0)
	if widget.has_point(above) and not face.has_point(above):
		return above
	return Vector2(widget.get_center().x, widget.position.y + 3.0)

## A click on an ally opens the frame on that ally with every skill of its kit already readable,
## beside the unit and never over it, sitting under the top bar and over the hand strip so
## neither is ever covered.
func test_a_click_on_an_ally_opens_the_whole_kit() -> void:
	var scene: BattleScene = await _open(true)
	var ally: Unit = _living_ally()
	await _click_unit(ally)
	var panel: UnitInspectorPanel = _panel()
	assert_bool(_inspector().is_open()).is_true()
	assert_object(panel.selected_unit()).is_same(ally)
	assert_int(panel.rendered_slots().size()).is_equal(3)
	for slot: String in panel.rendered_slots():
		assert_bool(panel.skill_body(slot).is_empty()).is_false()
	var frame: Rect2 = panel.frame_rect()
	var viewport: Vector2 = scene.get_viewport().get_visible_rect().size
	assert_float(frame.position.y).is_greater_equal(UnitInspectorPanel.TOP_BAR_CLEARANCE)
	assert_float(frame.end.y).is_less_equal(viewport.y - UnitInspectorPanel.HAND_BAR_CLEARANCE)
	assert_float(frame.position.x).is_greater_equal(UnitInspectorPanel.RAIL_CLEARANCE)
	assert_float(frame.end.x).is_less_equal(viewport.x - UnitInspectorPanel.RAIL_CLEARANCE)
	assert_bool(frame.intersects(_unit_rect(ally))).is_false()
	assert_float(_horizontal_gap(frame, _unit_rect(ally))).is_less_equal(
		UnitInspectorPanel.ANCHOR_GAP + 2.0
	)
	assert_int(scene.game_manager.state.actions_left).is_greater(0)


## The hand marks what a click means, so it stops where the face stops: the badge strip, the HP
## row and the empty column above them keep the arrow, because a click there closes the frame.
func test_the_hand_cursor_stops_at_the_face() -> void:
	await _open(true)
	var ally: Unit = _living_ally()
	var uui: UnitUI = _scene.battle_overlay.unit_ui_for(ally)
	assert_object(uui).is_not_null()
	if uui == null:
		return
	var face: Rect2 = AllyKitHitTest.hit_rect(uui)
	_driver.move_to(face.get_center())
	await _frames(2)
	assert_int(int(uui.mouse_default_cursor_shape)).is_equal(
		int(Control.CURSOR_POINTING_HAND)
	)
	var off: Vector2 = _off_face_point(uui)
	assert_bool(uui.get_global_rect().has_point(off)).is_true()
	assert_bool(face.has_point(off)).is_false()
	_driver.move_to(off)
	await _frames(2)
	assert_int(int(uui.mouse_default_cursor_shape)).is_equal(int(Control.CURSOR_ARROW))


## The frame follows the unit instead of a fixed dock: the squad sits on the right, so its frame
## opens on the left, the wave sits on the left, so its frame opens on the right. Either way the
## face the player clicked stays uncovered.
func test_the_frame_opens_beside_the_unit_and_never_over_it() -> void:
	await _open(true)
	var ally: Unit = _living_ally()
	await _click_unit(ally)
	var panel: UnitInspectorPanel = _panel()
	var ally_frame: Rect2 = panel.frame_rect()
	assert_bool(ally_frame.intersects(_unit_rect(ally))).is_false()
	assert_float(_horizontal_gap(ally_frame, _unit_rect(ally))).is_less_equal(
		UnitInspectorPanel.ANCHOR_GAP + 2.0
	)
	assert_bool(panel.docked_right()).is_false()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	var enemy: Unit = _living_enemy()
	await _click_unit(enemy)
	var enemy_frame: Rect2 = panel.frame_rect()
	assert_bool(enemy_frame.intersects(_unit_rect(enemy))).is_false()
	assert_float(_horizontal_gap(enemy_frame, _unit_rect(enemy))).is_less_equal(
		UnitInspectorPanel.ANCHOR_GAP + 2.0
	)
	assert_bool(panel.docked_right()).is_true()
	assert_object(panel.selected_unit()).is_same(enemy)


## A click on another unit switches the frame in place and moves the board's gold ring with it,
## so three identical allies never leave the numbers ambiguous.
func test_a_board_click_switches_the_unit_and_moves_the_gold_ring() -> void:
	var scene: BattleScene = await _open(true)
	var ally: Unit = _living_ally(0)
	var neighbour: Unit = _living_ally(1)
	await _click_unit(ally)
	var panel: UnitInspectorPanel = _panel()
	assert_object(_inspector().inspected_widget()).is_same(
		scene.battle_overlay.unit_ui_for(ally)
	)
	await _click_unit(neighbour)
	assert_bool(_inspector().is_open()).is_true()
	assert_object(panel.selected_unit()).is_same(neighbour)
	assert_object(_inspector().inspected_widget()).is_same(
		scene.battle_overlay.unit_ui_for(neighbour)
	)


## Switching units repaints in place: the frame does not fade itself back in on every click.
func test_switching_units_does_not_fade_the_frame_again() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	await _frames(SETTLE_FRAMES)
	var panel: UnitInspectorPanel = _panel()
	assert_float(panel.modulate.a).is_equal_approx(1.0, 0.001)
	await _click_unit(_living_enemy())
	await _frames(2)
	assert_float(panel.modulate.a).is_equal_approx(1.0, 0.001)


## An ally's kit reads in one pass: every slot's prose is on screen at once, so the surface never
## hides two of three skills behind a tab and leaves its bottom half empty.
func test_every_skill_is_readable_at_once() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	var slots: PackedStringArray = panel.rendered_slots()
	assert_int(slots.size()).is_greater_equal(2)
	assert_array(slots).contains([UnitInspectorPanel.SLOT_SKILL_1])
	assert_array(slots).contains([UnitInspectorPanel.SLOT_SKILL_2])
	assert_bool(
		panel.skill_body(UnitInspectorPanel.SLOT_SKILL_1) != panel.skill_body(UnitInspectorPanel.SLOT_SKILL_2)
	).is_true()
	var parity: Label = panel.find_child("Parity", true, false) as Label
	assert_object(parity).is_not_null()
	if parity != null:
		assert_str(parity.text).is_equal(CardFace.TAG_ODD)


## The enemy's rolled skill is the card the frame marks this turn, and it names its resolved
## value instead of printing a token the player has to compute.
func test_the_intended_skill_is_tagged_with_its_resolved_value() -> void:
	await _open(true)
	await _click_unit(_living_enemy())
	var panel: UnitInspectorPanel = _panel()
	var intended: String = panel.intent_slot()
	assert_bool(intended.is_empty()).is_false()
	assert_array(panel.rendered_slots()).contains([intended])
	var tag: Label = panel.find_child("ThisTurn", true, false) as Label
	assert_object(tag).is_not_null()
	if tag != null:
		assert_bool(tag.visible).is_true()
		assert_str(tag.text).contains(_copy("ui.unit_inspector.this_turn", "This turn"))
	var subtitle: Label = panel.find_child("Subtitle", true, false) as Label
	assert_object(subtitle).is_not_null()
	if subtitle != null:
		assert_bool(subtitle.text.strip_edges().is_empty()).is_false()


## A bonus line names its own rule once: the card strips the label the source text already
## opens with, so a player never reads "Merged" stacked directly over "Merged: ...".
func test_a_bonus_line_never_repeats_its_own_label() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	var checked: int = 0
	for slot: String in panel.rendered_slots():
		var bonus: String = panel.skill_bonus(slot)
		if bonus.is_empty():
			continue
		checked += 1
		assert_str(bonus).not_contains("Merged:")
		assert_str(bonus).not_contains("Roll ≥ 6:")
	assert_int(checked).is_greater(0)


## A linked term docks its card on the far side of the frame and level with the line it explains:
## the definition never lands on the face the frame is describing, and never jumps to a fixed
## spot at the top of the kit.
func test_a_linked_term_opens_its_card_beside_the_term() -> void:
	await _open(true)
	var ally: Unit = _living_ally()
	await _click_unit(ally)
	var panel: UnitInspectorPanel = _panel()
	assert_str(panel.skill_body(UnitInspectorPanel.SLOT_SKILL_1)).contains("[url=")

	var stack: KeywordTooltipStack = _inspector().keyword_stack_for()
	assert_object(stack).is_not_null()
	assert_bool(stack.is_open()).is_false()
	var frame: Rect2 = panel.frame_rect()
	var band: Rect2 = Rect2(
		frame.position.x, frame.position.y + frame.size.y * 0.5, frame.size.x, 20.0
	)
	panel.keyword_clicked.emit(GLOSSARY_TERM, band)
	await _frames(SETTLE_FRAMES)
	assert_bool(stack.is_open()).is_true()
	assert_int(stack.card_count()).is_equal(1)
	assert_array(stack.showing_ids()).contains([GLOSSARY_TERM])
	assert_float(panel.panel_edge_rect().size.x).is_greater(0.0)
	var card: Rect2 = stack.get_stack_rect()
	assert_float(card.position.y).is_greater_equal(band.position.y - 2.0)
	assert_bool(card.intersects(_unit_rect(ally))).is_false()


## The third slot wears a badge in the same rhythm as the hand's ODD and EVEN, so the Ultimate
## is not the one row a player has to pick out by reading.
func test_the_ultimate_row_wears_its_own_badge() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	var row: Node = panel.find_child("CardUltimate", true, false)
	assert_object(row).is_not_null()
	if row == null:
		return
	var pill: Label = row.find_child("Parity", true, false) as Label
	assert_object(pill).is_not_null()
	if pill != null:
		assert_str(pill.text).is_equal(_copy("ui.unit_inspector.pill.ult", "ULT"))


## A beginner reads which rail is which from the frame itself: both are named, and the two
## carrying hidden mechanics explain themselves on hover. HP is the one word every player
## already reads, so its row carries no slab and the pair that do survive Minimal Tooltips.
func test_the_rails_name_themselves() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	var vitals: UnitInspectorVitals = panel.find_child("Vitals", true, false) as UnitInspectorVitals
	assert_object(vitals).is_not_null()
	if vitals == null:
		return
	assert_int(vitals.captions.size()).is_equal(2)
	assert_str(vitals.captions[0].text).is_equal(_copy("ui.unit_inspector.stat.hp", "HP"))
	assert_str(vitals.captions[1].text).is_equal(_copy("ui.unit_inspector.stat.moxie", "Moxie"))
	var hp_row: Control = vitals.get_node("HpRow") as Control
	assert_object(hp_row).is_not_null()
	if hp_row != null:
		assert_str(hp_row.tooltip_text).is_empty()
	for rail: Control in [vitals.get_node("MoxieRow"), vitals.shield_chip]:
		assert_object(rail).is_not_null()
		if rail == null:
			continue
		assert_str(rail.tooltip_text).contains("\n")
		assert_bool(rail.has_meta(HudTooltipOverlay.TOOLTIP_ESSENTIAL_META)).is_true()


## The frame is one grid: both captions start on the name's left edge, both rails begin and end
## on one column each, and the numbers end where the close glyph does.
func test_the_header_is_one_grid() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	await _frames(SETTLE_FRAMES)
	var panel: UnitInspectorPanel = _panel()
	var vitals: UnitInspectorVitals = panel.find_child("Vitals", true, false) as UnitInspectorVitals
	var close: Button = panel.find_child("CloseButton", true, false) as Button
	assert_object(vitals).is_not_null()
	assert_object(close).is_not_null()
	if vitals == null or close == null:
		return
	assert_float(absf(
		vitals.captions[1].get_global_rect().position.x
			- vitals.captions[0].get_global_rect().position.x
	)).is_less_equal(1.0)
	assert_float(absf(
		vitals.moxie_rail.get_global_rect().position.x - vitals.hp_bar.get_global_rect().position.x
	)).is_less_equal(1.0)
	assert_float(absf(
		vitals.moxie_rail.get_global_rect().end.x - vitals.hp_bar.get_global_rect().end.x
	)).is_less_equal(1.0)
	assert_float(absf(
		close.get_global_rect().end.x - vitals.moxie_value.get_global_rect().end.x
	)).is_less_equal(2.0)
	assert_bool(close.draw.is_connected(panel._on_close_button_draw)).is_true()


## The frame ends on its last line instead of on a dead strip: the gap under the Ultimate is the
## frame's own padding, the same one it leaves above the unit's name.
func test_the_frame_ends_on_its_last_line() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	await _frames(SETTLE_FRAMES)
	var panel: UnitInspectorPanel = _panel()
	var frame: Rect2 = panel.frame_rect()
	var last_row: Control = panel.find_child("CardUltimate", true, false) as Control
	assert_object(last_row).is_not_null()
	if last_row == null:
		return
	assert_float(frame.end.y - last_row.get_global_rect().end.y).is_equal_approx(
		float(UnitInspectorPanel.PADDING), 2.0
	)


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
	var viewport: Vector2 = scene.get_viewport().get_visible_rect().size
	var blank: Vector2 = Vector2(
		viewport.x - 120.0, UnitInspectorPanel.TOP_BAR_CLEARANCE + 4.0
	)
	assert_bool(_panel().frame_rect().has_point(blank)).is_false()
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

## The shield pill only exists above zero, and a status only draws a chip when there is one: a
## readout of nothing is the "No statuses" clutter this frame was rebuilt to drop.
func test_the_shield_and_status_readouts_only_exist_when_they_carry_something() -> void:
	await _open(true)
	var ally: Unit = _living_ally()
	ally.shield = 0
	await _click_unit(ally)
	var panel: UnitInspectorPanel = _panel()
	assert_bool(panel.shield_visible()).is_false()
	assert_bool(panel.statuses_visible()).is_false()

	ally.shield = 3
	ally.apply_status("gloom", 2)
	_inspector().sync_rows(_allies(), _enemies(), _units())
	await _frames(SETTLE_FRAMES)
	assert_bool(panel.shield_visible()).is_true()
	assert_bool(panel.statuses_visible()).is_true()
	var chip: Control = panel.find_child("StatusGloom", true, false) as Control
	assert_object(chip).is_not_null()
	var pill: Control = panel.find_child("ParityPill", true, false) as Control
	assert_object(pill).is_not_null()
	if chip == null or pill == null:
		return
	assert_float(absf(
		chip.get_global_rect().position.x - pill.get_global_rect().position.x
	)).is_less_equal(1.0)


## A dismiss click is spent on the frame: it never presses End Turn behind it, and no action is
## paid for closing a panel.
func test_a_dismiss_click_never_presses_end_turn() -> void:
	var scene: BattleScene = await _open(true)
	var turn_before: int = scene.game_manager.state.turn_number
	var actions_before: int = scene.game_manager.state.actions_left
	await _click_unit(_living_ally())
	assert_bool(_inspector().is_open()).is_true()

	var point: Vector2 = scene.end_turn_button.get_global_rect().get_center()
	_driver.move_to(point)
	_driver.click_at(point)
	await _frames(SETTLE_FRAMES)
	assert_bool(_inspector().is_open()).is_false()
	assert_int(scene.game_manager.state.turn_number).is_equal(turn_before)
	assert_int(scene.game_manager.state.actions_left).is_equal(actions_before)


## A widget freed between the click and the deferred open leaves nothing open and no ring behind:
## a wave that clears in that same frame is the case this invariant exists for.
func test_a_widget_freed_before_the_deferred_open_leaves_nothing_open() -> void:
	await _open(true)
	var ally: Unit = _living_ally()
	var uui: UnitUI = _scene.battle_overlay.unit_ui_for(ally)
	assert_object(uui).is_not_null()
	if uui == null:
		return
	var point: Vector2 = uui.get_global_rect().get_center()
	_driver.move_to(point)
	await _frames(2)
	assert_bool(_inspector().open_at(point, _units())).is_true()
	uui.free()
	await _frames(4)
	assert_bool(_inspector().is_open()).is_false()
	assert_object(_inspector().inspected_widget()).is_null()


## The frame closes from anywhere that is not the unit's face: the health rail, the badge strip
## and the empty column above the art belong to the board, so a click there dismisses instead of
## counting as a second hit on the unit the frame is already reading.
func test_a_click_above_the_face_closes_the_frame() -> void:
	var scene: BattleScene = await _open(true)
	var ally: Unit = _living_ally()
	var uui: UnitUI = scene.battle_overlay.unit_ui_for(ally)
	assert_object(uui).is_not_null()
	if uui == null:
		return
	await _click_unit(ally)
	assert_bool(_inspector().is_open()).is_true()

	var rail: Vector2 = uui.health_shield_container.get_global_rect().get_center()
	assert_bool(AllyKitHitTest.hit_rect(uui).has_point(rail)).is_false()
	assert_bool(_panel().frame_rect().has_point(rail)).is_false()
	_driver.move_to(rail)
	_driver.click_at(rail)
	await _frames(SETTLE_FRAMES)
	assert_bool(_inspector().is_open()).is_false()

	await _click_unit(ally)
	assert_bool(_inspector().is_open()).is_true()
	var sky: Vector2 = Vector2(rail.x, uui.get_global_rect().position.y + 2.0)
	assert_bool(AllyKitHitTest.hit_rect(uui).has_point(sky)).is_false()
	_driver.move_to(sky)
	_driver.click_at(sky)
	await _frames(SETTLE_FRAMES)
	assert_bool(_inspector().is_open()).is_false()


## Pointing at a linked term peeks its card without a click, and the click is what keeps it: a
## moved pointer drops a peek, while a pinned card stays for reading and for following a term.
func test_a_hovered_term_peeks_its_card_and_a_click_pins_it() -> void:
	await _open(true)
	await _click_unit(_living_ally())
	var panel: UnitInspectorPanel = _panel()
	var stack: KeywordTooltipStack = _inspector().keyword_stack_for()
	assert_object(stack).is_not_null()
	if stack == null:
		return
	assert_bool(stack.is_open()).is_false()
	var frame: Rect2 = panel.frame_rect()
	var band: Rect2 = Rect2(frame.position.x, frame.position.y + frame.size.y * 0.5, frame.size.x, 20.0)

	panel.keyword_hover_started.emit(GLOSSARY_TERM, band)
	await _frames(SETTLE_FRAMES)
	assert_bool(stack.is_open()).is_true()
	assert_array(stack.showing_ids()).contains([GLOSSARY_TERM])
	panel.keyword_hover_ended.emit(GLOSSARY_TERM)
	await _frames(SETTLE_FRAMES)
	assert_bool(stack.is_open()).is_false()

	panel.keyword_clicked.emit(GLOSSARY_TERM, band)
	await _frames(SETTLE_FRAMES)
	assert_bool(stack.is_open()).is_true()
	panel.keyword_hover_ended.emit(GLOSSARY_TERM)
	await _frames(SETTLE_FRAMES)
	assert_bool(stack.is_open()).is_true()
	assert_array(stack.showing_ids()).contains([GLOSSARY_TERM])


func _allies() -> Array[Unit]:
	return _scene.game_manager.state.get_living_allies()


func _enemies() -> Array[Unit]:
	return _scene.game_manager.state.get_living_enemies()


func _units() -> Dictionary[Unit, UnitUI]:
	var out: Dictionary[Unit, UnitUI] = {}
	for unit: Unit in _allies():
		out[unit] = _scene.battle_overlay.unit_ui_for(unit)
	for unit: Unit in _enemies():
		out[unit] = _scene.battle_overlay.unit_ui_for(unit)
	return out


func _unit_rect(unit: Unit) -> Rect2:
	var uui: UnitUI = _scene.battle_overlay.unit_ui_for(unit)
	assert_object(uui).is_not_null()
	return AllyKitHitTest.body_rect(uui)


static func _horizontal_gap(a: Rect2, b: Rect2) -> float:
	if a.end.x <= b.position.x:
		return b.position.x - a.end.x
	if b.end.x <= a.position.x:
		return a.position.x - b.end.x
	return 0.0




func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)

