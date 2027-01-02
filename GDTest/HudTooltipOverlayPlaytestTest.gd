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
const DISCARD_PATH: String = "HUD/TopBar/Margin/HBox/CenterGroup/DiscardStat"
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
const SETTINGS_BUTTON_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup/SettingsButton"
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
	TooltipProfile.reset()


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
	assert_object(slab.get_window()).is_equal(scene.get_window())
	var promised: PackedStringArray = stat.tooltip_text.split("\n")
	assert_int(promised.size()).is_equal(2)
	assert_array(_texts(slab)).contains_exactly([promised[0], promised[1]])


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


## The Settings window no longer pops a floating slab over its own rows: a hover writes the
## control's help into the window's description strip instead, and the overlay's layer still
## clears the window for any board surface that does open one.
func test_a_settings_row_reads_its_help_in_the_description_strip() -> void:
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
	assert_bool(overlay.is_open()).is_false()
	assert_object(overlay.current_anchor()).is_null()
	var promised: PackedStringArray = slider.tooltip_text.split("\n")
	assert_int(promised.size()).is_equal(2)
	assert_str(scene.settings_popup.description_label.text).is_equal(promised[1])
	assert_str(scene.settings_popup.description_label.text).is_not_equal(promised[0])
	assert_int((scene.get_node(OVERLAY_LAYER_PATH) as CanvasLayer).layer).is_greater(
		scene.settings_layer.layer)
	assert_object(_engine_popup()).is_null()


## The kill switch is the control path: with the tooltip_comfort flag off a settings row opens
## the board's floating slab again and the description strip stays empty.
func test_the_flag_off_restores_the_settings_row_slab() -> void:
	var scene: BattleScene = await _open({GeneralOptionBinding.TOOLTIP_FLAG: false})
	var slider: HSlider = await _open_settings_master_slider(scene)
	if slider == null:
		return
	Engine.time_scale = 1.0
	_driver.hover_control(slider)
	await _frames(2)
	assert_bool(scene.settings_popup.is_open()).is_true()
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()
	assert_float(overlay.slab().modulate.a).is_equal(1.0)
	assert_str(scene.settings_popup.description_label.text).is_empty()


## The kill switch also overrides a saved Relaxed + Minimal record: the control run keeps the
## instant slab, every hint and the board slab for settings rows, and hides the Tooltips group.
func test_the_flag_off_overrides_a_stored_relaxed_minimal_record() -> void:
	var record_path: String = DISPLAY_DIR.path_join(TooltipSettings.FILE_NAME)
	var file: FileAccess = FileAccess.open(record_path, FileAccess.WRITE)
	assert_object(file).is_not_null()
	if file == null:
		return
	file.store_string(JSON.stringify({"schema_version": 1, "hover_delay_sec": 0.85, "minimal": true}))
	file.close()
	var scene: BattleScene = await _open({GeneralOptionBinding.TOOLTIP_FLAG: false})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(record_path))
	assert_float(TooltipProfile.hover_delay_sec).is_equal(0.0)
	assert_bool(TooltipProfile.minimal).is_false()
	assert_bool(TooltipProfile.strip_help()).is_false()
	var view: GeneralTabView = scene.settings_popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	assert_bool(view.tooltip_delay_buttons[2].button_pressed).is_true()
	assert_bool(view.minimal_check.button_pressed).is_true()
	var group: Control = view.get_node_or_null("Tooltips") as Control
	assert_object(group).is_not_null()
	if group != null:
		assert_bool(group.visible).is_false()


## A quiet tooltip earns its slab: a pointer that only crosses a widget never opens it, and a
## pointer that rests opens it only once the stop has elapsed.
func test_a_slab_waits_out_the_dwell_and_a_short_pass_never_opens_it() -> void:
	var scene: BattleScene = await _open()
	TooltipProfile.set_hover_delay(TooltipSettings.DEFAULT_DELAY)
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return

	_driver.hover_control(stat)
	await _rest_game_time(TooltipSettings.DEFAULT_DELAY * 0.5)
	assert_bool(overlay.is_open()).is_false()
	_driver.hover_at(OFF_BAR)
	await _rest_game_time(TooltipSettings.DEFAULT_DELAY * 2.0)
	assert_bool(overlay.is_open()).is_false()

	_driver.hover_control(stat)
	await _rest_game_time(TooltipSettings.DEFAULT_DELAY * 1.5)
	assert_bool(overlay.is_open()).is_true()


## An open slab follows its anchor: a changed tooltip_text reads at once, and a warm hand-off
## onto a neighbouring stat keeps the slab opaque and names the new anchor.
func test_an_open_slab_refreshes_its_text_without_blinking() -> void:
	var scene: BattleScene = await _open()
	Engine.time_scale = 1.0
	TooltipProfile.set_hover_delay(TooltipSettings.DEFAULT_DELAY)
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	var wave: Control = scene.get_node_or_null(WAVE_PATH) as Control
	assert_object(stat).is_not_null()
	assert_object(wave).is_not_null()
	if stat == null or wave == null:
		return
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	var original: String = stat.tooltip_text
	_driver.hover_control(stat)
	await _rest_game_time(TooltipSettings.DEFAULT_DELAY * 1.5)
	assert_bool(overlay.is_open()).is_true()

	stat.tooltip_text = "Merges\nTwo of a kind make one rank up."
	await _frames(2)
	assert_array(_texts(overlay.slab())).contains("Two of a kind make one rank up.")
	stat.tooltip_text = original

	_driver.hover_control(wave)
	var waited: float = 0.0
	var handed: bool = false
	while waited < HudTooltipOverlay.WARM_HANDOFF_SEC * 2.5:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if overlay.is_open() and overlay.current_anchor() == wave:
			handed = true
			assert_float(overlay.slab().modulate.a).is_equal(1.0)
			break
	assert_bool(handed).is_true()


## Minimal mode keeps only the tooltips that explain hidden state: a plain top-bar stat stays
## silent however long the pointer rests, and a hidden-state tip still opens.
func test_minimal_mode_keeps_a_plain_stat_shut_and_an_essential_tip_open() -> void:
	var scene: BattleScene = await _open()
	TooltipProfile.set_minimal(true)
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	var layer: CanvasLayer = scene.get_node_or_null(OVERLAY_LAYER_PATH) as CanvasLayer
	assert_object(layer).is_not_null()
	if layer == null:
		return
	var essential: Control = Control.new()
	essential.tooltip_text = "Shield\nAbsorbs damage."
	essential.set_meta(HudTooltipOverlay.TOOLTIP_ESSENTIAL_META, true)
	essential.mouse_filter = Control.MOUSE_FILTER_STOP
	essential.position = Vector2(600.0, 360.0)
	essential.size = Vector2(48.0, 24.0)
	layer.add_child(essential)
	await _frames(1)

	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()
	_driver.hover_control(essential)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_true()


## A payload without a line break is a description only, so the slab must not demand a title
## line to lay out. Driven through a bare control on the overlay's own layer so it is the
## single-line shape at issue, not a settings row that now reads in the description strip.
func test_a_single_line_payload_draws_one_line() -> void:
	var scene: BattleScene = await _open()
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	var layer: CanvasLayer = scene.get_node_or_null(OVERLAY_LAYER_PATH) as CanvasLayer
	assert_object(layer).is_not_null()
	if layer == null:
		return
	var anchor: Control = Control.new()
	anchor.tooltip_text = MUTE_MASTER
	anchor.mouse_filter = Control.MOUSE_FILTER_STOP
	anchor.position = Vector2(600.0, 360.0)
	anchor.size = Vector2(48.0, 24.0)
	layer.add_child(anchor)
	await _frames(1)

	_driver.hover_control(anchor)
	await _frames(SETTLE_FRAMES)
	assert_array(_texts(overlay.slab())).contains_exactly([MUTE_MASTER])


## A held pointer must take the slab away: it is a gesture, and the tip comes back once the
## button is released over the same widget.
func test_a_held_button_takes_the_tooltip_away() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return
	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()

	var centre: Vector2 = stat.get_global_rect().get_center()
	_driver.press_button_at(MOUSE_BUTTON_LEFT, centre)
	await _frames(2)
	assert_bool(overlay.is_open()).is_false()

	_driver.release_button_at(MOUSE_BUTTON_LEFT, centre)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_true()


## Escape is a player's way out of a slab, and the hover it dismissed has to stay quiet until
## the pointer leaves it: a slab that re-opens on the next dwell is the key press doing nothing.
## Combat hotkeys are off so Escape reaches the overlay alone - the scene spends it on the
## options window otherwise.
func test_escape_closes_the_slab_and_the_same_hover_stays_quiet() -> void:
	var scene: BattleScene = await _open({BattleScene.HOTKEY_FLAG: false})
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return
	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()

	_driver.hover_at(OFF_BAR)
	await _frames(2)
	_driver.hover_control(stat)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_true()


## Reading an open slab leaves its exit grace armed. The grace is the window in which crossing
## a one-pixel gutter between two widgets must not flash the slab shut, so a player who reads
## for longer than that window still gets it. Set on the Normal stop: the instant one ships no
## grace at all, by design.
func test_reading_an_open_slab_keeps_the_exit_grace_armed() -> void:
	var scene: BattleScene = await _open()
	TooltipProfile.set_hover_delay(TooltipSettings.DEFAULT_DELAY)
	var stat: Control = scene.get_node_or_null(MERGES_PATH) as Control
	assert_object(stat).is_not_null()
	if stat == null:
		return
	_driver.hover_control(stat)
	await _rest_game_time(TooltipSettings.DEFAULT_DELAY)
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	assert_bool(overlay.is_open()).is_true()

	await _rest_game_time(HudTooltipOverlay.WARM_GRACE_SEC * 2.0)
	assert_bool(overlay.is_open()).is_true()
	_driver.hover_at(OFF_BAR)
	await _frames(1)
	assert_bool(overlay.is_open()).is_true()


## The middle/top-left stat slabs and the right-side icon button slabs share one panel; both
## must land on whole physical pixels with anti-aliasing off so their 2 px borders match.
func test_middle_and_right_tooltip_slabs_share_physical_pixel_snapping() -> void:
	var scene: BattleScene = await _open()
	var discard: Control = scene.get_node_or_null(DISCARD_PATH) as Control
	var settings: Control = scene.get_node_or_null(SETTINGS_BUTTON_PATH) as Control
	assert_object(discard).is_not_null()
	assert_object(settings).is_not_null()
	if discard == null or settings == null:
		return
	var overlay: HudTooltipOverlay = _overlay(scene)
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	var window: Window = scene.get_window()
	var snap: Transform2D = window.get_final_transform() * overlay.get_global_transform_with_canvas()
	var scale: Vector2 = snap.get_scale()
	for anchor: Control in [discard, settings]:
		_driver.hover_control(anchor)
		await _frames(SETTLE_FRAMES)
		assert_bool(overlay.is_open()).is_true()
		var slab: PanelContainer = overlay.slab()
		var box: StyleBoxFlat = slab.get_theme_stylebox(HudTooltipOverlay.THEME_ITEM) as StyleBoxFlat
		assert_object(box).is_not_null()
		if box != null:
			assert_bool(box.anti_aliasing).is_false()
		assert_float(_pixel_error(slab.position.x, scale.x, snap.origin.x)).is_less(0.01)
		assert_float(_pixel_error(slab.position.y, scale.y, snap.origin.y)).is_less(0.01)
		assert_float(_pixel_error(slab.position.x + slab.size.x, scale.x, snap.origin.x)).is_less(0.01)
		assert_float(_pixel_error(slab.position.y + slab.size.y, scale.y, snap.origin.y)).is_less(0.01)


func _pixel_error(canvas_coord: float, scale: float, origin: float) -> float:
	var phys: float = origin + canvas_coord * scale
	return absf(phys - roundf(phys))


func _overlay(scene: BattleScene) -> HudTooltipOverlay:
	return scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay


func _open_settings_master_slider(scene: BattleScene) -> HSlider:
	var button: Control = scene.get_node_or_null(SETTINGS_BUTTON_PATH) as Control
	assert_object(button).is_not_null()
	if button == null:
		return null
	var bar: Dictionary = _driver.click_control(button)
	await _frames(SETTLE_FRAMES)
	if UiInteractionDriver.report_ok(bar):
		_driver.click_control(scene.pause_menu.overlay.settings_button)
		await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_true()
	if not await _show_sound_page(scene.settings_popup):
		return null
	var raw: Variant = scene.settings_popup.sound_view.sliders.get(AudioSettings.BUS_MASTER)
	assert_bool(raw is HSlider).is_true()
	if not raw is HSlider:
		return null
	return raw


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


# CLOCK: the overlay counts in scaled seconds, so a wait is measured the way it measures.
func _rest_game_time(seconds: float) -> void:
	var elapsed: float = 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		elapsed += get_process_delta_time()


## The glossary slab is a board surface too: a card held over an ally opens the callout on the
## same window as the board, and nothing is listed beside it until the player points at a term.
## `UnitUI` cancels a drag hover on the next frame when the OS cursor is elsewhere, and a
## synthesised event never moves it, so the check cannot wait.
func test_a_held_card_chains_no_keyword_slab_until_one_is_asked_for() -> void:
	var scene: BattleScene = await _open({SkillPreviewFormatter.KEYWORD_FLAG: true})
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

	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var stack: KeywordTooltipStack = scene.battle_overlay.get_keyword_stack()
	assert_object(tooltip).is_not_null()
	assert_object(stack).is_not_null()
	if tooltip == null or stack == null:
		_driver.end_drag(OFF_BAR)
		return
	assert_bool(tooltip.visible).is_true()
	assert_bool(stack.is_open()).is_false()
	assert_object(tooltip.get_window()).is_equal(scene.get_window())

	_driver.end_drag(OFF_BAR)
	await _frames(SETTLE_FRAMES * 2)
	assert_bool(tooltip.visible).is_false()
	assert_bool(stack.is_open()).is_false()

