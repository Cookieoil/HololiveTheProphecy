class_name BattleScenePlaytestTest
extends GdUnitTestSuite
## Locks the player's own route through the battle scene: mount the shipped scene, then
## drive it the way a person does.
##
## Nothing here opens a panel through `open_menu()`, switches a tab through `show_tab()`,
## merges a pair through `try_merge()` or presses a button through `pressed.emit()`. Every
## step is a real `InputEvent` aimed at the coordinates a player aims at, read back with
## `Viewport.gui_get_hovered_control()` through Tools/UiInteractionDriver.gd - so a panel
## that opens only because a script called it, a tab that cannot be clicked, a card that
## cannot be dragged onto a unit, or a board a modal leaves blocked all fail here.
##
## Setup is still allowed to touch the model (a seeded run, a filled Moxie gauge): the
## gesture under test is what must go through the pointer.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand and the enemy intents are the same on every run.
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## Board space a card is dropped on to cancel its drag: nothing accepts a drop there.
const EMPTY_BOARD_POINT: Vector2 = Vector2(640.0, 300.0)
## Throwaway consent / mix / bind files, so playing the game never overwrites a real answer.
const CONSENT_PATH: String = "user://_playtest_consent.json"
const AUDIO_PATH: String = "user://_playtest_audio.json"
const HOTKEY_PATH: String = "user://_playtest_hotkeys.json"
const DISPLAY_DIR: String = "user://_playtest_display"
## The intro, the deal and every reaction are animation-driven, and a headless run has no
## vsync: at the real frame delta a tween would need thousands of frames of game time.
## Running the clock faster is how gdUnit's own scene runner handles it - the same frames,
## more game time in them.
const TIME_SCALE: float = 8.0
## How many focus moves the keyboard test will make before it stops looking. Deliberately
## generous: it walks pages and Tab stops instead of hard-coding their count, so a sixth
## page or one more switch does not turn this into a false failure.
const FOCUS_HOPS: int = 12

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	get_tree().root.content_scale_factor = 1.0
	AccessibilityProfile.reset()
	if FileAccess.file_exists(HOTKEY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(HOTKEY_PATH))
	_remove_tree(DISPLAY_DIR)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(name))
	for name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(name))
	DirAccess.remove_absolute(global)


func test_player_moves_the_settings_window_and_cancels_its_edits() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(popup.is_open()).is_false()

	var opened: Dictionary = _driver.click_control(scene.settings_button)
	assert_bool(UiInteractionDriver.report_ok(opened)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_true()

	var position_before: Vector2 = popup.global_position
	var size_before: Vector2 = popup.size
	var moved: Dictionary = _driver.drag_control_by(popup.header, Vector2(120.0, 40.0))
	assert_bool(UiInteractionDriver.report_ok(moved)).is_true()
	assert_bool(popup.global_position.is_equal_approx(position_before + Vector2(120.0, 40.0))).is_true()
	assert_bool(popup.size.is_equal_approx(size_before)).is_true()

	var slider: HSlider = _music_slider(popup)
	assert_object(slider).is_not_null()
	var scrubbed: Dictionary = _driver.drag_slider_to(slider, 0.35)
	assert_bool(UiInteractionDriver.report_ok(scrubbed)).is_true()
	assert_bool(popup.is_dirty()).is_true()

	var cancelled: Dictionary = _driver.click_control(popup.cancel_button)
	assert_bool(UiInteractionDriver.report_ok(cancelled)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_bool(popup.is_dirty()).is_false()


func test_player_previews_the_display_pages_then_cancels_both() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	assert_object(display).is_not_null()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var tabs: TabContainer = _tab_container(popup)
	assert_object(tabs).is_not_null()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(tabs, GraphicsTabView.TAB_TITLE))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(popup.current_tab_title()).is_equal(GraphicsTabView.TAB_TITLE)
	var graphics: GraphicsTabView = popup.graphics_view
	assert_object(graphics).is_not_null()
	var vsync_before: String = display.settings.vsync_mode
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(graphics.vsync_next))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.settings.vsync_mode != vsync_before).is_true()
	assert_bool(popup.is_dirty()).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(tabs, AccessibilityTabView.TAB_TITLE))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(popup.current_tab_title()).is_equal(AccessibilityTabView.TAB_TITLE)
	var page: AccessibilityTabView = popup.accessibility_view
	assert_object(page).is_not_null()
	assert_bool(display.accessibility.reduced_motion).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(page.reduced_motion_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.accessibility.reduced_motion).is_true()
	assert_bool(AccessibilityProfile.reduced_motion).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_bool(popup.is_dirty()).is_false()
	assert_str(display.settings.vsync_mode).is_equal(vsync_before)
	assert_bool(display.accessibility.reduced_motion).is_false()
	assert_bool(AccessibilityProfile.reduced_motion).is_false()


## Every control on the display pages has to take a real click at its own coordinates, not
## merely be on screen: the row caption keeps the pointer instead of ignoring it, so a click
## still lands on the switch in the control column - the state that made an option look like
## it had no control at all.
func test_every_display_page_control_takes_a_real_click() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	assert_object(display).is_not_null()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var tabs: TabContainer = _tab_container(popup)
	assert_object(tabs).is_not_null()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(tabs, GraphicsTabView.TAB_TITLE))).is_true()
	await _frames(SETTLE_FRAMES)
	var graphics: GraphicsTabView = popup.graphics_view
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(graphics.fullscreen_check))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(graphics.aspect_option))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(graphics.msaa_next))).is_false()

	var fullscreen_before: bool = display.settings.fullscreen
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(graphics.fullscreen_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.settings.fullscreen != fullscreen_before).is_true()
	# Fullscreen is a mode change, so it is confirmed before it is kept: keep it, and the rest
	# of the page stays clickable.
	var dialog: DisplayRevertDialog = display.revert_dialog
	assert_object(dialog).is_not_null()
	if dialog != null:
		assert_bool(dialog.is_open()).is_true()
		assert_bool(UiInteractionDriver.report_ok(_driver.click_control(dialog.keep_button))).is_true()
		await _frames(SETTLE_FRAMES)
		assert_bool(dialog.is_open()).is_false()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(tabs, AccessibilityTabView.TAB_TITLE))).is_true()
	await _frames(SETTLE_FRAMES)
	var page: AccessibilityTabView = popup.accessibility_view
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(page.high_contrast_check))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(page.scale_next))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(page.intensity_slider))).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(page.colorblind_next))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(page.intensity_slider))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(page.high_contrast_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.accessibility.high_contrast_text).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.settings.fullscreen).is_equal(fullscreen_before)
	assert_bool(display.accessibility.high_contrast_text).is_false()


## The pointer is only used for the icon that opens the window. Everything after that is
## Tab, Left/Right and Space, which is the only route a player without a mouse has - and
## every control in this window used to be FOCUS_NONE, so the accessibility options were on
## screen and untouchable at the same time. The walks below count steps rather than assuming
## a tab order, so a sixth page or one more switch cannot turn this into a false failure.
func test_a_keyboard_drives_the_settings_window_to_the_accessibility_switch() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	assert_object(display).is_not_null()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var tabs: TabContainer = _tab_container(popup)
	assert_object(tabs).is_not_null()
	if tabs == null or display == null:
		return

	# A window that becomes visible focuses nothing on its own, so opening it has to put the
	# keyboard somewhere: otherwise every press below lands on the board behind it.
	var holder: Control = _focused()
	assert_bool(holder != null and popup.is_ancestor_of(holder)).is_true()
	assert_bool(tabs.get_tab_bar().has_focus()).is_true()

	# Left and Right on the strip change page, so every page is reachable from the one the
	# window opens on.
	assert_bool(await _press_until_tab(popup, AccessibilityTabView.TAB_TITLE)).is_true()

	var page: AccessibilityTabView = popup.accessibility_view
	assert_object(page).is_not_null()
	if page == null:
		return
	assert_bool(await _tab_until(page.high_contrast_check)).is_true()
	assert_bool(display.accessibility.high_contrast_text).is_false()
	_driver.press_key(KEY_SPACE)
	await _frames(SETTLE_FRAMES)
	assert_bool(display.accessibility.high_contrast_text).is_true()
	assert_bool(popup.is_dirty()).is_true()

	# Closing hands the keyboard back: a hidden window that kept the focus would swallow
	# the next Escape.
	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_bool(_focused() == null).is_true()


func test_player_opens_moves_and_tabs_the_tester_palette() -> void:
	var scene: BattleScene = await _open()
	var menu: DebugMenuPopup = scene.debug_menu
	assert_object(menu).is_not_null()
	assert_bool(menu.is_open()).is_false()

	_driver.press_key(KEY_F1)
	await _frames(SETTLE_FRAMES)
	assert_bool(menu.is_open()).is_true()

	var position_before: Vector2 = menu.global_position
	var moved: Dictionary = _driver.drag_control_by(menu.header, Vector2(240.0, -120.0))
	assert_bool(UiInteractionDriver.report_ok(moved)).is_true()
	assert_bool(menu.global_position.is_equal_approx(position_before + Vector2(240.0, -120.0))).is_true()

	var tabs: TabContainer = _tab_container(menu)
	assert_object(tabs).is_not_null()
	var clicked: Dictionary = _driver.click_tab(tabs, "Units")
	assert_bool(UiInteractionDriver.report_ok(clicked)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_int(tabs.current_tab).is_equal(_tab_index(tabs, "Units"))

	# The palette floats over the board, so it must not swallow the controls it covers.
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(scene.end_turn_button))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(_card_ui(0)))).is_true()


func test_player_cancels_a_card_drag_then_merges_two_cards() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var card: CardUI = _card_ui(0)
	assert_object(card).is_not_null()

	_driver.drag_between(card.get_global_rect().get_center(), EMPTY_BOARD_POINT)
	await _frames(SETTLE_FRAMES)
	assert_bool(_driver.is_dragging()).is_false()
	assert_float(card.modulate.a).is_greater(0.99)
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(card))).is_true()

	var pair: Array[Card] = _mergeable_pair(state)
	assert_bool(pair.is_empty()).is_false()
	var source: CardUI = _card_ui_for(pair[0])
	var target: CardUI = _card_ui_for(pair[1])
	assert_object(source).is_not_null()
	assert_object(target).is_not_null()
	var merges_before: int = state.merges_left
	var report: Dictionary = _driver.drag_control_to(source, target)
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_int(state.merges_left).is_equal(merges_before - 1)


func test_player_plays_a_card_on_striker_and_answers_the_target_prompt() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var actions_before: int = state.actions_left
	var enemies_before: String = _enemy_fingerprint(state)
	var card: CardUI = _card_ui(0)
	assert_object(card).is_not_null()

	# The card is played onto the Striker, whose kit damages enemies and therefore asks
	# which enemy to hit. Those prompts are answered by clicking units, as a player does.
	var report: Dictionary = _driver.drag_control_to(card, _ally_control(0))
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	await _frames(SETTLE_FRAMES)
	await _click_living_enemies()
	await _frames(SETTLE_FRAMES * 2)

	assert_int(state.actions_left).is_equal(actions_before - 1)
	assert_bool(_enemy_fingerprint(state) != enemies_before).is_true()


func test_player_casts_an_ally_ultimate_by_clicking_its_orb() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var ally: Unit = state.allies[0]
	assert_object(ally).is_not_null()
	ally.gain_moxie(ally.max_moxie)
	await _frames(SETTLE_FRAMES)
	assert_bool(ally.can_cast_ultimate).is_true()

	var orb: Control = _orb_for(scene, ally)
	assert_object(orb).is_not_null()
	var report: Dictionary = _driver.click_control(orb)
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	await _frames(SETTLE_FRAMES * 3)
	assert_int(ally.moxie).is_equal(0)
	assert_bool(ally.can_cast_ultimate).is_false()


func test_player_opens_the_hotkeys_page_and_rebinds_a_key() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)

	var tabs: TabContainer = _tab_container(popup)
	assert_object(tabs).is_not_null()
	var switched: Dictionary = _driver.click_tab(tabs, HotkeysTabView.TAB_TITLE)
	assert_bool(UiInteractionDriver.report_ok(switched)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(popup.current_tab_title()).is_equal(HotkeysTabView.TAB_TITLE)

	var view: HotkeysTabView = popup.hotkeys_view
	assert_object(view).is_not_null()
	var keycap: Button = view.keycap_for(HotkeySettings.ACTION_END_TURN)
	assert_object(keycap).is_not_null()
	assert_str(keycap.text).is_equal("F")

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(keycap))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(view.is_capturing()).is_true()

	_driver.press_key(KEY_SPACE)
	await _frames(SETTLE_FRAMES)
	assert_bool(view.is_capturing()).is_false()
	assert_bool(popup.is_dirty()).is_true()
	assert_str(keycap.text).is_equal("Spc")
	assert_int(int(scene.hotkey_settings.get_key(HotkeySettings.ACTION_END_TURN))).is_equal(int(KEY_SPACE))

	# Cancel is the whole point of the staged edit: every key goes back.
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_int(int(scene.hotkey_settings.get_key(HotkeySettings.ACTION_END_TURN))).is_equal(int(KEY_F))


func test_escape_drops_a_rebind_and_backspace_unbinds_a_slot() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	_driver.click_control(scene.settings_button)
	await _frames(SETTLE_FRAMES)
	_driver.click_tab(_tab_container(popup), HotkeysTabView.TAB_TITLE)
	await _frames(SETTLE_FRAMES)
	var view: HotkeysTabView = popup.hotkeys_view
	var keycap: Button = view.keycap_for(HotkeySettings.ACTION_ALLY_1)
	assert_object(keycap).is_not_null()

	_driver.click_control(keycap)
	await _frames(SETTLE_FRAMES)
	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(view.is_capturing()).is_false()
	assert_bool(popup.is_open()).is_true()
	assert_bool(popup.is_dirty()).is_false()
	assert_int(int(scene.hotkey_settings.get_key(HotkeySettings.ACTION_ALLY_1))).is_equal(int(KEY_Q))

	_driver.click_control(keycap)
	await _frames(SETTLE_FRAMES)
	_driver.press_key(KEY_BACKSPACE)
	await _frames(SETTLE_FRAMES)
	assert_str(keycap.text).is_equal(HotkeySettings.UNBOUND_LABEL)
	assert_bool(scene.hotkey_settings.is_bound(HotkeySettings.ACTION_ALLY_1)).is_false()


func test_player_lights_a_quick_cast_bolt_on_the_hotkeys_page() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	_driver.click_control(scene.settings_button)
	await _frames(SETTLE_FRAMES)
	_driver.click_tab(_tab_container(popup), HotkeysTabView.TAB_TITLE)
	await _frames(SETTLE_FRAMES)

	var view: HotkeysTabView = popup.hotkeys_view
	var bolt: Button = view.quick_cast_for(HotkeySettings.ACTION_CARD_1)
	assert_object(bolt).is_not_null()
	assert_bool(bolt.button_pressed).is_false()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(bolt))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(bolt.button_pressed).is_true()
	assert_bool(scene.hotkey_settings.is_quick_cast(HotkeySettings.ACTION_CARD_1)).is_true()
	assert_bool(popup.is_dirty()).is_true()

	# A turn action wears a bolt like every other slot, and it is a real click target.
	var turn_bolt: Button = view.quick_cast_for(HotkeySettings.ACTION_END_TURN)
	assert_object(turn_bolt).is_not_null()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(turn_bolt))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkey_settings.is_quick_cast(HotkeySettings.ACTION_END_TURN)).is_true()
	assert_int(int(scene.hotkey_settings.get_key(HotkeySettings.ACTION_END_TURN))).is_equal(int(KEY_F))

	var all_bolt: Button = view.quick_cast_all_button
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(all_bolt))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkey_settings.is_quick_cast(HotkeySettings.ACTION_ALLY_2)).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkey_settings.is_quick_cast(HotkeySettings.ACTION_CARD_1)).is_false()
	assert_bool(scene.hotkey_settings.is_quick_cast(HotkeySettings.ACTION_ALLY_2)).is_false()


func test_player_selects_a_card_and_plays_it_by_keyboard() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var actions_before: int = state.actions_left
	var enemies_before: String = _enemy_fingerprint(state)

	_press_slot_key(scene, HotkeySettings.ACTION_CARD_1)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_true()

	_press_slot_key(scene, HotkeySettings.ACTION_ALLY_1)
	# The Striker's kit asks which enemy to hit, so the prompt is answered with a
	# slot key too instead of a click.
	assert_bool(await _answer_target_prompts_by_key(scene)).is_true()
	await _frames(SETTLE_FRAMES)

	assert_bool(scene.hotkeys.is_selection_active()).is_false()
	assert_int(state.actions_left).is_equal(actions_before - 1)
	assert_bool(_enemy_fingerprint(state) != enemies_before).is_true()


func test_player_converts_and_ends_the_turn_by_keyboard() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var actions_before: int = state.actions_left
	var merges_before: int = state.merges_left

	_press_slot_key(scene, HotkeySettings.ACTION_CONVERT)
	await _frames(SETTLE_FRAMES)
	assert_int(state.actions_left).is_equal(actions_before - 1)
	assert_int(state.merges_left).is_equal(merges_before + 1)

	var turn_before: int = state.turn_number
	_press_slot_key(scene, HotkeySettings.ACTION_END_TURN)
	assert_bool(await _wait_for_turn(turn_before)).is_true()


func test_player_quick_casts_a_card_onto_the_hovered_ally() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	scene.hotkey_settings.set_quick_cast(HotkeySettings.ACTION_CARD_1, true)
	scene.settings_popup.refresh_hotkeys(scene.hotkey_settings)

	var actions_before: int = state.actions_left
	var hovered: Control = _driver.hover_control(_ally_control(0))
	assert_bool(hovered != null).is_true()
	await _frames(SETTLE_FRAMES)
	_press_slot_key(scene, HotkeySettings.ACTION_CARD_1)
	# Quick cast commits the play without ever selecting the card by hand.
	assert_bool(scene.hotkeys.is_selection_active()).is_false()
	assert_bool(await _answer_target_prompts_by_key(scene)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_int(state.actions_left).is_equal(actions_before - 1)


## The page has to be reachable *and* look reachable: every keycap and every
## quick-cast chip hit-testable, the chip's glyph centred, its box framed on every
## state, and the chip sitting directly under its own keycap. `audit_interactables`
## names the blocker when something is not, which is the failure a screenshot of a
## perfect-looking page cannot show.
##
## The page is taller than the space the window gives it - before it scrolled, the last two
## options were drawn outside the window altogether - so the audit runs with the page at its
## top and again at its bottom, and only a control that is blocked at both ends is blocked.
func test_every_control_on_the_hotkeys_page_is_reachable_and_framed() -> void:
	var scene: BattleScene = await _open()
	var view: HotkeysTabView = await _open_hotkeys_page(scene)
	assert_int(view.keycap_buttons.size()).is_equal(HotkeySettings.ACTIONS.size())
	assert_int(view.quick_cast_buttons.size()).is_equal(HotkeySettings.CAST_ACTIONS.size())

	var scroll: ScrollContainer = _tab_page(scene.settings_popup, HotkeysTabView.TAB_TITLE) as ScrollContainer
	assert_object(scroll).is_not_null()
	if scroll == null:
		return
	var at_top: Dictionary = _audit_paths(view)
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _frames(SETTLE_FRAMES)
	var at_bottom: Dictionary = _audit_paths(view)

	var blocked: PackedStringArray = PackedStringArray()
	for path: String in at_top:
		if at_top[path] != "" and at_bottom.get(path, "") != "":
			blocked.append("%s (%s)" % [path, at_top[path]])
	assert_int(at_top.size()).is_greater(10)
	assert_str(", ".join(blocked)).is_empty()

	for action_id: String in HotkeySettings.CAST_ACTIONS:
		var keycap: Button = view.keycap_for(action_id)
		var chip: Button = view.quick_cast_for(action_id)
		assert_object(keycap).is_not_null()
		assert_object(chip).is_not_null()
		if keycap == null or chip == null:
			continue
		assert_int(int(chip.icon_alignment)).is_equal(int(HORIZONTAL_ALIGNMENT_CENTER))
		assert_float(chip.get_global_rect().size.x).is_equal_approx(keycap.get_global_rect().size.x, 0.5)
		assert_float(chip.get_global_rect().get_center().x) \
			.is_equal_approx(keycap.get_global_rect().get_center().x, 0.5)
		assert_bool(chip.get_global_rect().position.y > keycap.get_global_rect().position.y).is_true()
		for state: String in HotkeysTabView.BOLT_STATES:
			var flat: StyleBoxFlat = chip.get_theme_stylebox(state) as StyleBoxFlat
			assert_object(flat).is_not_null()
			if flat != null:
				assert_int(flat.border_width_top).is_greater(0)


## A rebind is only worth anything if it reaches the board: Apply, then the new key
## ends the turn and the old one does nothing at all.
func test_a_rebind_through_apply_ends_the_turn_on_the_new_key_only() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var view: HotkeysTabView = await _open_hotkeys_page(scene)
	var keycap: Button = view.keycap_for(HotkeySettings.ACTION_END_TURN)
	assert_object(keycap).is_not_null()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(keycap))).is_true()
	await _frames(SETTLE_FRAMES)
	_driver.press_key(KEY_SPACE)
	await _frames(SETTLE_FRAMES)
	assert_int(int(scene.hotkey_settings.get_key(HotkeySettings.ACTION_END_TURN))).is_equal(int(KEY_SPACE))

	var applied: Dictionary = _driver.click_control(scene.settings_popup.apply_button)
	assert_bool(UiInteractionDriver.report_ok(applied)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_false()
	assert_bool(FileAccess.file_exists(HOTKEY_PATH)).is_true()

	var turn_before: int = state.turn_number
	_driver.press_key(KEY_F)
	await _frames(SETTLE_FRAMES * 2)
	assert_int(state.turn_number).is_equal(turn_before)
	_driver.press_key(KEY_SPACE)
	assert_bool(await _wait_for_turn(turn_before)).is_true()


## The chord a physical keyboard sends for `Shift+2` is `!` on key `2`; reading only
## the character made the merge work in a synthetic test and do nothing for a player.
func test_a_shifted_slot_key_merges_two_cards() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var pair: Array[Card] = _mergeable_pair(state)
	assert_bool(pair.is_empty()).is_false()
	if pair.is_empty():
		return
	var merges_before: int = state.merges_left
	var first_slot: int = state.hand.find(pair[0])
	var second_slot: int = state.hand.find(pair[1])
	assert_int(first_slot).is_greater(-1)
	assert_int(second_slot).is_greater(-1)

	_press_slot_key(scene, HotkeySettings.slot_action(first_slot, false))
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_true()

	var partner_key: Key = scene.hotkey_settings.get_key(
		HotkeySettings.slot_action(second_slot, false)
	)
	_driver.press_physical_key(partner_key, true)
	await _frames(SETTLE_FRAMES * 2)
	assert_int(state.merges_left).is_less(merges_before)


## The two option checkboxes have to change the keyboard, or they are decoration. They sit
## at the bottom of a page that is taller than the window, so the page is scrolled to them
## first - the click itself is a real one, at the coordinates the switch ends up on.
func test_turning_off_switch_on_press_makes_a_second_slot_merge() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var view: HotkeysTabView = await _open_hotkeys_page(scene)
	assert_object(view.switch_card_check).is_not_null()
	var scroll: ScrollContainer = _tab_page(scene.settings_popup, HotkeysTabView.TAB_TITLE) as ScrollContainer
	assert_object(scroll).is_not_null()
	if scroll == null:
		return
	scroll.ensure_control_visible(view.switch_card_check)
	await _frames(SETTLE_FRAMES)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(view.switch_card_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkey_settings.switch_card_on_press).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_popup.apply_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_false()

	var pair: Array[Card] = _mergeable_pair(state)
	assert_bool(pair.is_empty()).is_false()
	if pair.is_empty():
		return
	var merges_before: int = state.merges_left
	var first_slot: int = state.hand.find(pair[0])
	var second_slot: int = state.hand.find(pair[1])
	_press_slot_key(scene, HotkeySettings.slot_action(first_slot, false))
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_true()
	_press_slot_key(scene, HotkeySettings.slot_action(second_slot, false))
	await _frames(SETTLE_FRAMES * 2)
	assert_int(state.merges_left).is_less(merges_before)


func test_the_indicator_option_decides_what_a_missed_quick_cast_does() -> void:
	var scene: BattleScene = await _open()
	scene.hotkey_settings.set_quick_cast(HotkeySettings.ACTION_CARD_1, true)
	scene.settings_popup.refresh_hotkeys(scene.hotkey_settings)
	_driver.hover_at(EMPTY_BOARD_POINT)
	await _frames(SETTLE_FRAMES)

	_press_slot_key(scene, HotkeySettings.ACTION_CARD_1)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_false()

	scene.hotkey_settings.show_cast_indicator = false
	scene.settings_popup.refresh_hotkeys(scene.hotkey_settings)
	_press_slot_key(scene, HotkeySettings.ACTION_CARD_1)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_false()


func test_escape_gives_back_a_held_card_before_it_opens_settings() -> void:
	var scene: BattleScene = await _open()
	assert_bool(scene.settings_popup.is_open()).is_false()
	_press_slot_key(scene, HotkeySettings.ACTION_CARD_1)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hotkeys.is_selection_active()).is_false()
	assert_bool(scene.settings_popup.is_open()).is_false()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_true()
	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_false()


func test_a_ready_ultimate_previews_then_casts_on_the_second_press() -> void:
	var scene: BattleScene = await _open()
	var ally: Unit = scene.game_manager.state.allies[0]
	ally.gain_moxie(ally.max_moxie)
	await _frames(SETTLE_FRAMES)
	assert_bool(ally.can_cast_ultimate).is_true()

	_press_slot_key(scene, HotkeySettings.ACTION_ALLY_1)
	await _frames(SETTLE_FRAMES)
	assert_int(ally.moxie).is_greater(0)
	assert_int(ally.moxie).is_equal(ally.max_moxie)

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_false()
	assert_int(ally.moxie).is_equal(ally.max_moxie)

	_press_slot_key(scene, HotkeySettings.ACTION_ALLY_1)
	await _frames(SETTLE_FRAMES)
	_press_slot_key(scene, HotkeySettings.ACTION_ALLY_1)
	await _frames(SETTLE_FRAMES * 3)
	assert_int(ally.moxie).is_equal(0)


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	# The combat hotkeys stay behind a kill switch, so the test forces the flag on
	# and plays the key path deliberately instead of depending on a rollout bucket.
	scene.flag_overrides = {BattleScene.HOTKEY_FLAG: true}
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


# The disclosure is shown once per launch and never in a headless run (BattleScene skips it
# so an automated gate cannot block on a modal), so this is only a click when it is up.
func _dismiss_consent() -> void:
	if _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _focused() -> Control:
	if _scene == null or not _scene.is_inside_tree():
		return null
	return _scene.get_viewport().gui_get_focus_owner()


func _press_until_tab(popup: SettingsPopup, title: String) -> bool:
	for i: int in range(FOCUS_HOPS):
		if popup.current_tab_title() == title:
			return true
		_driver.press_key(KEY_RIGHT)
		await _frames(2)
	return popup.current_tab_title() == title


func _tab_until(target: Control) -> bool:
	for i: int in range(FOCUS_HOPS):
		if _focused() == target:
			return true
		_driver.press_key(KEY_TAB)
		await _frames(2)
	return _focused() == target


func _wait_for_player_action() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


func _wait_for_turn(turn_before: int) -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.turn_number > turn_before:
			return true
		await get_tree().process_frame
	return false


func _press_slot_key(scene: BattleScene, action_id: String) -> void:
	_driver.press_key(scene.hotkey_settings.get_key(action_id))


func _open_hotkeys_page(scene: BattleScene) -> HotkeysTabView:
	var popup: SettingsPopup = scene.settings_popup
	_driver.click_control(scene.settings_button)
	await _frames(SETTLE_FRAMES)
	_driver.click_tab(_tab_container(popup), HotkeysTabView.TAB_TITLE)
	await _frames(SETTLE_FRAMES)
	return popup.hotkeys_view


func _answer_target_prompts_by_key(scene: BattleScene) -> bool:
	var picks: int = 0
	var quiet: int = 0
	for i: int in range(MAX_WAIT_FRAMES):
		await get_tree().process_frame
		if scene.target_candidates.is_empty():
			quiet += 1
			if picks > 0 and quiet >= SETTLE_FRAMES:
				return true
			continue
		quiet = 0
		if picks >= 3:
			return false
		_press_slot_key(scene, HotkeySettings.slot_action(picks, false))
		picks += 1
	return false


func _music_slider(popup: SettingsPopup) -> HSlider:
	var raw: Variant = popup.sound_view.sliders.get(AudioSettings.BUS_MUSIC)
	if raw is HSlider:
		var slider: HSlider = raw
		return slider
	return null


func _tab_container(root: Node) -> TabContainer:
	for node: Node in root.find_children("*", "TabContainer", true, false):
		return node as TabContainer
	return null


func _tab_page(root: Node, title: String) -> Control:
	var tabs: TabContainer = _tab_container(root)
	if tabs == null:
		return null
	var index: int = _tab_index(tabs, title)
	if index < 0:
		return null
	return tabs.get_tab_control(index)


func _audit_paths(root: Node) -> Dictionary:
	var reasons: Dictionary = {}
	for row: Dictionary in _driver.audit_interactables(root):
		var reason: String = ""
		if row.get("ok", false) != true:
			reason = str(row.get("reason", ""))
		reasons[str(row.get("path", ""))] = reason
	return reasons


func _tab_index(tabs: TabContainer, title: String) -> int:
	for index: int in range(tabs.get_tab_count()):
		if str(tabs.get_tab_title(index)) == title:
			return index
	return -1


func _card_ui(index: int) -> CardUI:
	var row: Node = _scene.hand_bar.cards_row
	if row == null or index >= row.get_child_count():
		return null
	return row.get_child(index) as CardUI


func _card_ui_for(card: Card) -> CardUI:
	var row: Node = _scene.hand_bar.cards_row
	if row == null:
		return null
	for child: Node in row.get_children():
		var ui: CardUI = child as CardUI
		if ui != null and ui.card == card:
			return ui
	return null


func _mergeable_pair(state: GameState) -> Array[Card]:
	var pair: Array[Card] = []
	for first: int in range(state.hand.size()):
		for second: int in range(first + 1, state.hand.size()):
			if state.can_merge_pair(state.hand[first], state.hand[second]):
				pair.append(state.hand[first])
				pair.append(state.hand[second])
				return pair
	return pair


func _ally_control(index: int) -> Control:
	return _scene.allies_container.get_child(index) as Control


func _click_living_enemies() -> void:
	var state: GameState = _scene.game_manager.state
	for index: int in range(state.enemies.size()):
		if state.enemies[index].is_dead:
			continue
		_driver.click_control(_scene.enemies_container.get_child(index) as Control)
		await _frames(4)


func _enemy_fingerprint(state: GameState) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for enemy: Unit in state.enemies:
		parts.append("%d/%d/%d/%d" % [
			enemy.current_hp, enemy.shield, enemy.moxie, enemy.statuses.size()
		])
	return ",".join(parts)


func _orb_for(scene: BattleScene, unit: Unit) -> Control:
	for node: Node in scene.battle_overlay.find_children("*", "MoxieOrbUI", true, false):
		var orb: MoxieOrbUI = node as MoxieOrbUI
		if orb != null and orb.unit == unit:
			return orb
	return null

