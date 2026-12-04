class_name PileViewerPlaytestTest
extends GdUnitTestSuite
## Locks the player's own route into the Deck / Discard pile viewer: mount the shipped scene,
## then click the two top-bar stats with real pointer input and press Escape with real keys.
##
## Nothing here calls `open()` or `show_tab()` directly. The click goes through
## Tools/UiInteractionDriver.gd (a real `InputEvent` at the coordinate a player aims at, read
## back with `Viewport.gui_get_hovered_control()`), which is the only proof that the stat
## widgets are reachable at all - they are HBoxContainers under a HudTooltip, not Buttons.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand and the piles are the same on every run.
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no
## vsync: at the real frame delta a tween would need thousands of frames of game time.
const TIME_SCALE: float = 8.0
## Throwaway consent / mix / bind files, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_pile_playtest_consent.json"
const AUDIO_PATH: String = "user://_pile_playtest_audio.json"
const HOTKEY_PATH: String = "user://_pile_playtest_hotkeys.json"
const CONTROLLER_PATH: String = "user://_pile_playtest_controller.json"
const LANGUAGE_PATH: String = "user://_pile_playtest_language.json"
const DISPLAY_DIR: String = "user://_pile_playtest_display"
## How far the two margins around the grid may differ before the list reads as lopsided.
const CENTRE_TOLERANCE: float = 1.5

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


func _open(viewer_enabled: bool) -> BattleScene:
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
	scene.flag_overrides = {BattleScene.HOTKEY_FLAG: true, PileViewerBinding.FLAG_NAME: viewer_enabled}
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


# The stat widgets are scene nodes, not part of the viewer: resolved from the shipped path
# so a rail rebuild cannot leave the test holding a freed copy.
func _stat(scene: Node, node_name: String) -> Control:
	var path: String = "HUD/TopBar/Margin/HBox/CenterGroup/%s" % node_name
	return scene.get_node_or_null(path) as Control


## The Deck stat opens the draw pile, the list is the deck's own size, and Escape closes it
## again without leaking the press to the board behind the viewer.
func test_the_deck_stat_opens_the_draw_pile_and_escape_closes_it() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()
	assert_bool(popup.is_open()).is_false()

	var report: Dictionary = _driver.click_control(_stat(scene, "DeckStat"))
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	await _frames(SETTLE_FRAMES)

	assert_bool(popup.is_open()).is_true()
	assert_str(popup.current_tab_key()).is_equal(PileViewerPopup.TAB_DECK)
	assert_int(popup.deck_grid.get_child_count()).is_equal(state.deck.size())
	assert_str(popup.title_label.text).is_equal(PileViewerPopup.SOURCE_TITLE_DECK)

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()


## The viewer is modal, so the other pile is reached from its own tab strip; the close
## button is a real target the player can press.
func test_the_discard_tab_switches_the_page_and_the_close_button_shuts_it() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(_stat(scene, "DeckStat")))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(popup.current_tab_key()).is_equal(PileViewerPopup.TAB_DECK)

	var discard_title: String = "Discard (%d)" % state.discard.size()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(popup.tabs, discard_title))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_true()
	assert_str(popup.current_tab_key()).is_equal(PileViewerPopup.TAB_DISCARD)
	assert_int(popup.discard_grid.get_child_count()).is_equal(state.discard.size())
	assert_str(popup.title_label.text).is_equal(PileViewerPopup.SOURCE_TITLE_DISCARD)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.close_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()


## The flag is the kill switch: off for this run, the stat keeps its tooltip but a click on
## it does nothing at all and the pointer stays an arrow.
func test_a_click_does_nothing_when_the_flag_is_off() -> void:
	var scene: BattleScene = await _open(false)
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()

	var deck_stat: Control = _stat(scene, "DeckStat")
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(deck_stat))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_bool(scene.battle_overlay.pile_viewer.is_open()).is_false()
	assert_int(int(deck_stat.mouse_default_cursor_shape)).is_equal(int(Control.CURSOR_ARROW))

	# The tell is part of the feature, not the chrome: with the flag off a hover leaves the
	# stat exactly as it shipped.
	_driver.hover_control(deck_stat)
	await _frames(SETTLE_FRAMES)
	assert_bool(deck_stat.scale.is_equal_approx(Vector2.ONE)).is_true()

	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


## A stat that opens something has to say so before the click lands: a hovered stat lifts the
## way a Moxie orb does, the other stat stays flat, and the stat whose pile is open stays
## lifted while the pointer sits on the panel instead of over it.
func test_hovering_a_stat_lifts_it_and_the_open_pile_keeps_it_lifted() -> void:
	var scene: BattleScene = await _open(true)
	var binding: PileViewerBinding = scene.battle_overlay.pile_viewer
	var deck_stat: Control = _stat(scene, "DeckStat")
	var discard_stat: Control = _stat(scene, "DiscardStat")
	assert_object(deck_stat).is_not_null()
	assert_object(discard_stat).is_not_null()
	if deck_stat == null or discard_stat == null:
		return

	# At rest the two stats read as plain chrome, the same as the stats beside them.
	assert_bool(deck_stat.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_bool(deck_stat.modulate.is_equal_approx(Color.WHITE)).is_true()

	_driver.hover_control(deck_stat)
	await _frames(SETTLE_FRAMES)
	assert_float(deck_stat.scale.x).is_greater(1.0)
	# A slight white lift, neutral: the three channels rise together, so no hue is cast.
	assert_bool(deck_stat.modulate.is_equal_approx(Color.WHITE)).is_false()
	assert_bool(is_equal_approx(deck_stat.modulate.r, deck_stat.modulate.g)).is_true()
	assert_bool(is_equal_approx(deck_stat.modulate.g, deck_stat.modulate.b)).is_true()
	# Only the stat under the pointer lifts: the pair are separate targets.
	assert_bool(discard_stat.scale.is_equal_approx(Vector2.ONE)).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(deck_stat))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(binding.popup.is_open()).is_true()

	# The click leaves the pointer on the panel, so from here the open pile is the only
	# reason the stat may stay lifted - and the other stat must not join in.
	_driver.move_to(Vector2(4.0, 4.0))
	await _frames(SETTLE_FRAMES)
	assert_float(deck_stat.scale.x).is_greater(1.0)
	assert_bool(discard_stat.scale.is_equal_approx(Vector2.ONE)).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(binding.popup.is_open()).is_false()
	assert_bool(deck_stat.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_bool(deck_stat.modulate.is_equal_approx(Color.WHITE)).is_true()


func _tile_ids(grid: GridContainer) -> Array[int]:
	var ids: Array[int] = []
	for child: Node in grid.get_children():
		var tile: Control = child as Control
		if tile != null:
			ids.append(int(tile.name.trim_prefix("Card")))
	return ids


func _card_ids(cards: Array[Card]) -> Array[int]:
	var ids: Array[int] = []
	for card: Card in cards:
		ids.append(card.id)
	return ids


## A tile answers a hover the way a card in hand does - it grows about its own centre and
## draws over its neighbours - and it settles back down when the pointer leaves it.
func test_a_hovered_tile_lifts_and_settles_back() -> void:
	var scene: BattleScene = await _open(true)
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()
	if popup == null:
		return
	assert_bool(
		UiInteractionDriver.report_ok(_driver.click_control(_stat(scene, "DeckStat")))
	).is_true()
	await _frames(SETTLE_FRAMES)

	var tile: Control = popup.deck_grid.get_child(0) as Control
	assert_object(tile).is_not_null()
	if tile == null:
		return
	assert_bool(tile.scale.is_equal_approx(Vector2.ONE)).is_true()

	_driver.hover_control(tile)
	await _frames(SETTLE_FRAMES)
	assert_float(tile.scale.x).is_greater(1.0)
	assert_int(tile.z_index).is_equal(PileViewerPopup.TILE_HOVER_Z_INDEX)

	_driver.move_to(Vector2(4.0, 4.0))
	await _frames(SETTLE_FRAMES)
	assert_bool(tile.scale.is_equal_approx(Vector2.ONE)).is_true()
	assert_int(tile.z_index).is_equal(0)


## The sort bar re-reads the page it sits on: choosing Value turns the draw pile around, and
## choosing it a second time turns it back.
func test_the_value_sort_button_reads_the_draw_pile_from_either_end() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()
	if popup == null:
		return
	assert_bool(
		UiInteractionDriver.report_ok(_driver.click_control(_stat(scene, "DeckStat")))
	).is_true()
	await _frames(SETTLE_FRAMES)

	var button: Button = popup.sort_button(PileViewerPopup.TAB_DECK, PileSummary.SortKey.VALUE)
	assert_object(button).is_not_null()
	if button == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.sort_is_ascending(PileViewerPopup.TAB_DECK)).is_false()
	assert_array(_tile_ids(popup.deck_grid)).is_equal(
		_card_ids(PileSummary.sort_cards(state.deck, PileSummary.SortKey.VALUE, false))
	)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.sort_is_ascending(PileViewerPopup.TAB_DECK)).is_true()
	assert_array(_tile_ids(popup.deck_grid)).is_equal(
		_card_ids(PileSummary.ordered_deck(state.deck))
	)


## The one fold the draw pile may never offer is the order it draws in, so its bar carries no
## Recent button; the discard pile's own chronology is exactly what a player plans against.
func test_only_the_discard_page_offers_the_chronology() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()
	if popup == null:
		return
	assert_bool(
		UiInteractionDriver.report_ok(_driver.click_control(_stat(scene, "DeckStat")))
	).is_true()
	await _frames(SETTLE_FRAMES)
	assert_int(popup.sort_buttons_for(PileViewerPopup.TAB_DECK).size()).is_equal(3)
	assert_object(popup.sort_button(PileViewerPopup.TAB_DECK, PileSummary.SortKey.RECENT)).is_null()

	var discard_title: String = "Discard (%d)" % state.discard.size()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(popup.tabs, discard_title))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_int(popup.sort_buttons_for(PileViewerPopup.TAB_DISCARD).size()).is_equal(4)

	var recent: Button = popup.sort_button(PileViewerPopup.TAB_DISCARD, PileSummary.SortKey.RECENT)
	assert_object(recent).is_not_null()
	if recent == null:
		return
	assert_bool(popup.sort_is_ascending(PileViewerPopup.TAB_DISCARD)).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(recent))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.sort_is_ascending(PileViewerPopup.TAB_DISCARD)).is_true()
	assert_array(_tile_ids(popup.discard_grid)).is_equal(
		_card_ids(PileSummary.sort_cards(state.discard, PileSummary.SortKey.RECENT, true, true))
	)


## The list hangs from the middle of its page with the same slack on both sides, instead of
## sitting against the left edge with the rest of the width left empty.
func test_the_grid_is_centred_in_its_page() -> void:
	var scene: BattleScene = await _open(true)
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()
	if popup == null:
		return
	assert_bool(
		UiInteractionDriver.report_ok(_driver.click_control(_stat(scene, "DeckStat")))
	).is_true()
	await _frames(SETTLE_FRAMES)

	var grid: GridContainer = popup.deck_grid
	assert_object(grid).is_not_null()
	if grid == null:
		return
	var scroll: ScrollContainer = popup.deck_scroll
	assert_object(scroll).is_not_null()
	if scroll == null:
		return
	var grid_rect: Rect2 = grid.get_global_rect()
	var page_rect: Rect2 = scroll.get_global_rect()
	var left: float = grid_rect.position.x - page_rect.position.x
	var right: float = page_rect.end.x - grid_rect.end.x
	assert_float(left).is_greater(float(PileViewerPopup.GRID_HOVER_PADDING) - CENTRE_TOLERANCE)
	assert_float(absf(right - left)).is_less_equal(CENTRE_TOLERANCE)

## A tile in a list is the hand's own card face: the same frame, the same size, the same
## value line, the same stars and the same parity word, so a pile never draws a card
## differently from the hand it came from.
func test_the_list_tiles_are_the_hand_card_face() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var popup: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(popup).is_not_null()
	if popup == null:
		return

	assert_bool(
		UiInteractionDriver.report_ok(_driver.click_control(_stat(scene, "DeckStat")))
	).is_true()
	await _frames(SETTLE_FRAMES)

	# The tiles are the deck sorted by value, so the order is the list's own promise.
	var ordered: Array[Card] = PileSummary.ordered_deck(state.deck)
	assert_int(popup.deck_grid.get_child_count()).is_equal(ordered.size())
	for index: int in ordered.size():
		var tile: Control = popup.deck_grid.get_child(index) as Control
		assert_object(tile).is_not_null()
		if tile == null:
			continue
		assert_bool(tile.custom_minimum_size.is_equal_approx(CardUI.CARD_SIZE)).is_true()
		var value: Label = tile.get_node_or_null("Margin/VBox/ValueLabel") as Label
		assert_object(value).is_not_null()
		if value != null:
			assert_str(value.text).is_equal(CardFace.value_text(ordered[index]))
		var art: TextureRect = tile.get_node_or_null("Margin/VBox/Art") as TextureRect
		assert_object(art).is_not_null()
		if art != null:
			assert_object(art.texture).is_not_null()
		var row: HBoxContainer = tile.get_node_or_null("Margin/VBox/IconRow") as HBoxContainer
		assert_object(row).is_not_null()
		if row != null:
			# The star row and the parity word, the same two labels the hand draws.
			assert_int(row.get_child_count()).is_equal(2)

