class_name HudTooltipOverlayPlaytestTest
extends GdUnitTestSuite
## Locks where a hovered top-bar widget's tooltip is drawn, through the route a player takes: a
## real pointer at the widget, then the slab that hover opened.
##
## Godot builds its own tooltip inside an embedded `PopupPanel`, a Window whose render target is
## laid out at the canvas scale and then composited onto the board - 238x65 at canvas scale 0.9375
## and 380x104 at 1.5, against a 253x69 tooltip - so the label is resampled before the player sees
## it. Writing a denser `oversampling_override` to that popup cannot fix it, because the write caps
## the target at one atlas pixel per canvas pixel; that is why the slab is drawn on the board
## instead. `HudTooltipTest` holds the content and the chrome, and this holds the surface they land
## on, which is the half a capture of the popup cannot show.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"
## The layer the overlay hangs off, read by path: a child must not walk up to its own parent.
const OVERLAY_LAYER_PATH: String = "HudTooltipLayer"
const MERGES_PATH: String = "HUD/TopBar/Margin/HBox/CenterGroup/MergesStat"
const WAVE_PATH: String = "HUD/TopBar/Margin/HBox/LeftGroup/WaveStat"
## A fixed seed, so the deal behind the tooltip is the same on every run.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 900
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync:
## at the real frame delta a tween would need thousands of frames of game time.
const TIME_SCALE: float = 8.0
## Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
const CONSENT_PATH: String = "user://_playtest_consent.json"
const AUDIO_PATH: String = "user://_playtest_audio.json"
const DISPLAY_DIR: String = "user://_playtest_display"
## Board space with no widget under it, so leaving a stat is the only thing the move does.
const OFF_BAR: Vector2 = Vector2(640.0, 400.0)
const MERGES_TITLE: String = "Merges"
const MERGES_BODY: String = "Merges left this turn. A merge fuses two cards into a stronger one."
const SETTINGS_BUTTON_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup/SettingsButton"
## What the Master slider of the Sound page says: the two-line shape a `HudTooltip` widget uses,
## built by code this time.
const MASTER_TITLE: String = "Master Volume"
const MASTER_BODY: String = "Drag to set the Master channel."
## The one-line shape: every mute button and most tester-palette controls carry it.
const MUTE_MASTER: String = "Mute Master"

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


## The whole point of the overlay: the slab is a child of the board's canvas, so nothing
## resamples it on the way to the screen.
func test_a_hovered_widget_draws_its_slab_on_the_board() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()
	assert_object(overlay.current_anchor()).is_equal(stat)

	var slab: PanelContainer = overlay.slab()
	assert_object(slab).is_not_null()
	if slab == null:
		return
	# `get_window()` is the nearest Window above the slab, so equality with the scene's own window
	# is what proves no embedded subwindow sits between the text and the board.
	assert_object(slab.get_window()).is_equal(scene.get_window())
	assert_array(_texts(slab)).contains_exactly([MERGES_TITLE, MERGES_BODY])


## The engine's own tooltip popup must not be built as well, or the player would see two slabs
## and the soft one would still be there.
func test_the_engine_tooltip_popup_is_never_built() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	assert_object(_engine_popup()).is_null()


## One slab at a time: moving along the bar hands the tooltip to the widget under the pointer
## instead of leaving the previous one on screen.
func test_moving_to_another_widget_hands_the_slab_over() -> void:
	var scene: BattleScene = await _open()
	var merges: Control = scene.get_node_or_null(MERGES_PATH) as Control
	var wave: Control = scene.get_node_or_null(WAVE_PATH) as Control
	assert_object(merges).is_not_null()
	assert_object(wave).is_not_null()
	if merges == null or wave == null:
		return

	_driver.hover_control(merges)
	await _frames(SETTLE_FRAMES)
	_driver.hover_control(wave)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_object(overlay.current_anchor()).is_equal(wave)
	var texts: Array[String] = _texts(overlay.slab())
	assert_int(texts.size()).is_equal(2)
	if texts.size() != 2:
		return
	assert_str(texts[0]).is_equal("Wave")


## Leaving the bar has to take the tooltip with it: a slab that outlives its hover is a tooltip
## the cursor no longer owns.
func test_leaving_the_bar_closes_the_slab() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()

	_driver.hover_at(OFF_BAR)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()


## The Settings window builds its own controls in code, and none of them can answer `_get_tooltip()`
## the way a top-bar `HudTooltip` does - which is exactly the report this suite answers. The overlay
## follows the pointer instead, and its slab has to be painted above the window it belongs to,
## because a tooltip for a control inside that window is otherwise hidden behind it.
func test_a_settings_slider_gets_its_slab_above_the_window() -> void:
	var scene: BattleScene = await _open()
	var slider: HSlider = await _open_settings_master_slider(scene)
	if slider == null:
		return

	_driver.hover_control(slider)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()
	assert_object(overlay.current_anchor()).is_equal(slider)
	assert_array(_texts(overlay.slab())).contains_exactly([MASTER_TITLE, MASTER_BODY])
	assert_object(overlay.slab().get_window()).is_equal(scene.get_window())
	assert_int((scene.get_node(OVERLAY_LAYER_PATH) as CanvasLayer).layer).is_greater(
		scene.settings_layer.layer)
	assert_object(_engine_popup()).is_null()


## A payload without a line break is a description only - the shape every mute button wears - so
## the slab must not demand a title line to lay out.
func test_a_single_line_payload_draws_one_line() -> void:
	var scene: BattleScene = await _open()
	var slider: HSlider = await _open_settings_master_slider(scene)
	if slider == null:
		return
	var mute_raw: Variant = scene.settings_popup.sound_view.mute_buttons.get(AudioSettings.BUS_MASTER)
	assert_bool(mute_raw is Button).is_true()
	if not mute_raw is Button:
		return
	var mute: Button = mute_raw

	_driver.hover_control(mute)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_array(_texts(overlay.slab())).contains_exactly([MUTE_MASTER])


## Scrubbing a slider must not drag along the slab that describes it: a held button is a gesture,
## and the tooltip comes back once the pointer is released over the same control.
func test_a_held_button_takes_the_tooltip_away() -> void:
	var scene: BattleScene = await _open()
	var slider: HSlider = await _open_settings_master_slider(scene)
	if slider == null:
		return
	_driver.hover_control(slider)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()

	var centre: Vector2 = slider.get_global_rect().get_center()
	_driver.press_button_at(MOUSE_BUTTON_LEFT, centre)
	await _frames(2)
	assert_bool(overlay.is_open()).is_false()

	_driver.release_button_at(MOUSE_BUTTON_LEFT, centre)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_true()
	# The press moved the slider, so Cancel rolls the previewed mix back into the throwaway file.
	_driver.click_control(scene.settings_popup.cancel_button)
	await _frames(SETTLE_FRAMES)


func _overlay(scene: BattleScene) -> HudTooltipOverlay:
	return scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay


# Opens the window with the button a player uses, which is also the only way the page is built.
func _open_settings_master_slider(scene: BattleScene) -> HSlider:
	var button: Control = scene.get_node_or_null(SETTINGS_BUTTON_PATH) as Control
	assert_object(button).is_not_null()
	if button == null:
		return null
	_driver.click_control(button)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_true()
	if not await _show_sound_page(scene.settings_popup):
		return null
	var raw: Variant = scene.settings_popup.sound_view.sliders.get(AudioSettings.BUS_MASTER)
	assert_bool(raw is HSlider).is_true()
	if not raw is HSlider:
		return null
	return raw


# The mixer lives on its own page, and the window opens on General, so the tab is clicked the
# way a player reaches it - the slider is not on screen until it is.
func _show_sound_page(popup: SettingsPopup) -> bool:
	for node: Node in popup.find_children("*", "TabContainer", true, false):
		var tabs: TabContainer = node as TabContainer
		if tabs == null:
			continue
		assert_bool(UiInteractionDriver.report_ok(
			_driver.click_tab(tabs, SoundTabView.TAB_TITLE))).is_true()
		await _frames(SETTLE_FRAMES)
		return true
	return false


func _open(extra_flags: Dictionary = {}) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	# Redirected so a stored pace or language on the developer's machine cannot reach this run.
	scene.language_settings_path_override = DISPLAY_DIR.path_join("language.json")
	scene.flag_overrides = extra_flags
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


# The disclosure is shown once per launch and never in a headless run, so this is only a click
# when it is up.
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


func _texts(slab: Node) -> Array[String]:
	var texts: Array[String] = []
	if slab == null:
		return texts
	for node: Node in slab.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			texts.append(label.text)
	return texts


# Any visible `PopupPanel` in the tree: the shape of the popup the engine would have built.
func _engine_popup() -> Window:
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is PopupPanel and (node as Window).visible:
			return node as Window
		for child: Node in node.get_children(true):
			stack.append(child)
	return null


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


## The chained glossary and the projected damage are proven the way a player meets them: a
## card is picked up and held over an ally, then read back on the frame the drop hover
## lands on. `UnitUI` cancels a drag hover on the next frame when the OS cursor is
## elsewhere, and a synthesised event never moves it, so the check cannot wait.
func test_a_held_card_chains_its_keywords_and_projects_its_damage() -> void:
	var scene: BattleScene = await _open({
		SkillPreviewFormatter.KEYWORD_FLAG: true,
		DamagePreviewBinding.FLAG_NAME: true,
	})
	var state: GameState = scene.game_manager.state
	var cards_row: Node = scene.hand_bar.cards_row
	assert_int(cards_row.get_child_count()).is_greater(0)
	if cards_row.get_child_count() == 0:
		return
	var card: CardUI = cards_row.get_child(0) as CardUI
	var ally: Control = scene.allies_container.get_child(0) as Control
	assert_object(card).is_not_null()
	assert_object(ally).is_not_null()
	if card == null or ally == null:
		return

	var report: Dictionary = _driver.begin_drag(card, ally)
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()

	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(stack).is_not_null()
	if stack == null:
		_driver.end_drag(OFF_BAR)
		return
	assert_bool(stack.is_open()).is_true()
	assert_int(stack.card_count()).is_greater(0)
	assert_object(stack.get_window()).is_equal(scene.get_window())

	var previewing: int = 0
	for enemy: Unit in state.get_living_enemies():
		var uui: UnitUI = scene.battle_overlay.unit_ui_for(enemy)
		if uui != null and uui.health_bar != null and uui.health_bar.has_damage_preview():
			previewing += 1
	assert_int(previewing).is_greater(0)

	_driver.end_drag(OFF_BAR)
	await _frames(SETTLE_FRAMES * 2)
	assert_bool(stack.is_open()).is_false()

