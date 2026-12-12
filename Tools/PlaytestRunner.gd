extends Node
## Opens the real battle scene and plays it with real mouse and keyboard input, reporting every step.
##
##   godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://Tools/playtest_runner.tscn
##   ... -- --dump-ui | -- --scenario Tools/playtest_scenario.txt | -- --output-dir reports/ui-playtest | -- --screenshot shot.png | -- --flag name=true
##
## With no arguments it plays a canonical smoke pass: the consent gate blocks the top bar and
## releases it, hovering a stat opens a tooltip slab, the pause menu's Settings path opens the
## options window and a slider is dragged with a real pointer, F1 opens the tester palette, a
## card dragged into empty space is handed back, and one dragged onto its partner merges.
## `--dump-ui` audits every control's reachability; `--scenario <file>` runs an action script.
##
## Every step goes through Tools/UiInteractionDriver.gd: real events at real coordinates, read
## back with the engine's own hit test - the layer the headless gates and the pixel snapshots
## cannot see. A scene on purpose, not a `--script`: a main-loop script compiles its dependencies
## before the autoload singletons exist, and BattleScene needs EventBus and ColorUtils.
##
## Exit code 0 = every step passed. The step list and the control audit are written to manifest.json.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## The layer `HudTooltipOverlay` hangs off, so a step can check it paints above the Settings window.
const TOOLTIP_LAYER_PATH: String = "HudTooltipLayer"
const OUTPUT_DIR: String = "res://reports/ui-playtest"
const MANIFEST_NAME: String = "manifest.json"
## Throwaway consent/audio/bind/language files and the run checkpoint: playing the game must
## never overwrite a real `user://` answer, mix, set of keybinds, language choice or stored run.
const CONSENT_FILE_NAME: String = "_playtest_consent.json"
const AUDIO_FILE_NAME: String = "_playtest_audio.json"
const HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"
const CONTROLLER_FILE_NAME: String = "_playtest_controller.json"
const LANGUAGE_FILE_NAME: String = "_playtest_language.json"
const DISPLAY_DIR_NAME: String = "display"
## A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs -
## a step that fails then fails for the same reason twice.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 600
## Where on the Music slider the pointer is dragged to: far enough to move the value,
## not so far that it pins at either end.
const SLIDER_RATIO: float = 0.35
## The point a card is dragged to and released on: board space, where nothing accepts a
## drop, which is exactly the cancel path.
const CARD_LIFT: Vector2 = Vector2(640.0, 300.0)
const ARG_OUTPUT_DIR: String = "--output-dir"
const ARG_SCENARIO: String = "--scenario"
const ARG_DUMP: String = "--dump-ui"
## Captures the exercised board to `<name>` in the output directory when the run finishes.
const ARG_SCREENSHOT: String = "--screenshot"
#endregion

#region Private Variables
var _output_abs: String = ""
var _failures: PackedStringArray = PackedStringArray()
var _steps: Array[Dictionary] = []
var _scene: BattleScene
var _driver: UiInteractionDriver
var _shots: PackedStringArray = PackedStringArray()
var _recorder: PlaytestRecorder
var _record_follows: bool = false
#endregion

#region Lifecycle Methods
func _ready() -> void:
	_output_abs = ReportsDir.prepare(_arg_value(ARG_OUTPUT_DIR, OUTPUT_DIR))
	_scene = _open_scene()
	if _scene == null:
		_finish()
		return
	_driver = UiInteractionDriver.for_scene(_scene)
	_recorder = PlaytestRecorder.new()
	_recorder.setup(_output_abs, Callable(self, "_resolve_trace"), get_viewport())
	await _wait_for_consent()
	if ARG_DUMP in OS.get_cmdline_user_args():
		await _frames(SETTLE_FRAMES)
		await _run_dump()
	elif not _scenario_path().is_empty():
		await _run_scenario(_scenario_path())
	else:
		await _run_smoke()
	# After the mode, so the frame is the exercised board - every step already waited for its draw.
	var capture_name: String = _arg_value(ARG_SCREENSHOT, "")
	if not capture_name.is_empty():
		_shot(capture_name)
	_finish()
#endregion

#region Private Methods
func _open_scene() -> BattleScene:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	if packed == null:
		_fail("cannot load %s" % SCENE_PATH)
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	if scene == null:
		_fail("the root of %s is not a BattleScene" % SCENE_PATH)
		return null
	scene.fixed_seed_override = SEED
	scene.consent_path_override = _output_abs.path_join(CONSENT_FILE_NAME)
	scene.audio_settings_path_override = _output_abs.path_join(AUDIO_FILE_NAME)
	scene.hotkey_settings_path_override = _fresh_scratch_path(HOTKEY_FILE_NAME)
	scene.controller_settings_path_override = _fresh_scratch_path(CONTROLLER_FILE_NAME)
	scene.display_settings_dir_override = _output_abs.path_join(DISPLAY_DIR_NAME)
	DirAccess.make_dir_recursive_absolute(scene.display_settings_dir_override)
	scene.language_settings_path_override = _fresh_scratch_path(LANGUAGE_FILE_NAME)
	_fresh_scratch_path(GameplaySettings.FILE_NAME)
	scene.steam_input_override = 0
	RunSaveStore.set_storage_override(RunSaveStore.clear_path(_fresh_scratch_path("_playtest_run_save.json")))
	# Hotkeys, the pad, the General page, the speed gauge and the parallax stage sit behind kill switches; this pass plays them on purpose.
	var flags: Dictionary = {BattleScene.HOTKEY_FLAG: true, BattleScene.CONTROLLER_FLAG: true, GeneralOptionBinding.FLAG_NAME: true, GeneralOptionBinding.SPEED_FLAG: true, PileViewerBinding.FLAG_NAME: true, InventoryBinding.FLAG_NAME: true, BattleStage.FLAG_NAME: true}
	for problem: String in PlaytestFlags.apply(flags, OS.get_cmdline_user_args()):
		_fail(problem)
	scene.flag_overrides = flags
	add_child(scene)
	return scene


func _frames(count: int) -> void:
	for i: int in range(count):
		await RenderingServer.frame_post_draw


# The gesture before a record hands over at once: a settle would spend its 0.12-0.42s tween.
func _settle_after() -> void:
	if _record_follows:
		return
	await _frames(SETTLE_FRAMES)


# A scratch file per run, never a leftover: a rebind saved by an earlier scenario would otherwise
# change the keycaps (and the pixels) this run captures.
func _fresh_scratch_path(file_name: String) -> String:
	var path: String = _output_abs.path_join(file_name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return path


func _wait_for_consent() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		if _scene.consent_popup != null and _scene.consent_popup.is_open():
			await _frames(SETTLE_FRAMES)
			return
		await RenderingServer.frame_post_draw
	_fail("the consent disclosure never opened (run without --headless)")


func _wait_for_player_action(state: GameState) -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		if state.hand.size() > 0 and state.actions_left > 0:
			await _frames(SETTLE_FRAMES)
			return true
		await RenderingServer.frame_post_draw
	return false


func _run_smoke() -> void:
	await _step_consent_gate()
	var state: GameState = _scene.game_manager.state
	if state == null or not await _wait_for_player_action(state):
		_fail("the board never reached the player-action state")
		return
	await _step_hover_stat()
	await _step_settings_window()
	await _step_display_pages()
	await _step_hotkeys_page()
	await _step_hotkey()
	await _step_cancelled_card_drag()
	await _step_card_merge(state)
	await _run_dump()


func _record(step_name: String, ok: bool, detail: String) -> void:
	_steps.append({"step": step_name, "ok": ok, "detail": detail})
	if ok:
		print("[playtest] ok   %s %s" % [step_name, detail])
		return
	push_error("[playtest] FAIL %s %s" % [step_name, detail])


func _fail(message: String) -> void:
	_failures.append(message)
	push_error("[playtest] %s" % message)


func _check(step_name: String, report: Dictionary) -> bool:
	var ok: bool = UiInteractionDriver.report_ok(report)
	if not ok:
		_record(step_name, false, UiInteractionDriver.report_reason(report))
	return ok


func _step_consent_gate() -> void:
	var blocked: Dictionary = _driver.interactable(_scene.end_turn_button)
	_record("the consent gate blocks the top bar", not UiInteractionDriver.report_ok(blocked),
		"blocked by " + str(blocked.get("hit", "")))
	if not _check("decline the disclosure", _driver.click_control(_scene.consent_popup.decline_button)):
		return
	await _frames(SETTLE_FRAMES)
	_record("the disclosure closes on its own button", not _scene.consent_popup.is_open(), "")


func _step_hover_stat() -> void:
	var target: Control = _resolve("#WaveStat")
	if target == null:
		_record("hover the wave stat", false, "there is no WaveStat node")
		return
	var hovered: Control = _driver.hover_control(target)
	var reached: bool = hovered != null and (hovered == target or target.is_ancestor_of(hovered))
	_record("the wave stat keeps its own hover", reached, _path_of(hovered))
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = PlaytestTooltips.overlay(get_tree().root)
	if overlay == null:
		_record("the hovered tooltip is drawn on the board", false, "there is no HudTooltipOverlay")
		return
	var on_board: bool = overlay.is_open() and overlay.slab() != null \
		and overlay.slab().get_window() == _scene.get_window()
	_record("the hovered tooltip is drawn on the board", on_board, _path_of(overlay.slab()))
	_record("the hovered tooltip names the widget",
		PlaytestTooltips.title(overlay) == "Wave", PlaytestTooltips.title(overlay))
	_record("no embedded tooltip popup was built",
		PlaytestTooltips.visible_popup(get_tree().root) == null, "")


# The Sound page is built in code, so the engine would have drawn its own popup over it.
func _step_settings_tooltip(slider: HSlider) -> void:
	_driver.hover_control(slider)
	await _frames(SETTLE_FRAMES)
	var overlay: HudTooltipOverlay = PlaytestTooltips.overlay(get_tree().root)
	if overlay == null:
		_record("a Settings row gets a tooltip", false, "there is no HudTooltipOverlay")
		return
	var on_board: bool = overlay.is_open() and overlay.slab() != null \
		and overlay.slab().get_window() == _scene.get_window()
	_record("the Settings tooltip is drawn on the board", on_board, _path_of(overlay.slab()))
	_record("the Settings tooltip names the slider",
		PlaytestTooltips.title(overlay) == "Music Volume", PlaytestTooltips.title(overlay))
	var layer: CanvasLayer = _scene.get_node_or_null(TOOLTIP_LAYER_PATH) as CanvasLayer
	var above: bool = layer != null and layer.layer > _scene.settings_layer.layer
	_record("the Settings tooltip is painted above the window", above, "")
	_record("no embedded tooltip popup was built in Settings",
		PlaytestTooltips.visible_popup(get_tree().root) == null, "")


func _step_settings_window() -> void:
	var reached: Dictionary = await _driver.reach_options(_scene.settings_button,
		_scene.pause_menu.overlay.settings_button, _scene.pause_menu.is_open())
	if not _check("open the options window from the pause menu", reached):
		return
	await _frames(SETTLE_FRAMES)
	var opened: bool = _scene.settings_popup.is_open()
	_record("the Settings window opens on the General page",
		opened and _scene.settings_popup.current_tab_title() == GeneralTabView.TAB_TITLE, "")
	if not opened:
		return
	if not _check("switch to the Sound tab",
			_driver.click_tab(_tabs_of("SettingsPopup"), SoundTabView.TAB_TITLE)):
		return
	await _frames(SETTLE_FRAMES)
	var raw: Variant = _scene.settings_popup.sound_view.sliders.get(AudioSettings.BUS_MUSIC)
	if not raw is HSlider:
		_record("drag the Music slider", false, "there is no Music slider")
		return
	var slider: HSlider = raw
	await _step_settings_tooltip(slider)
	if not _check("drag the Music slider", _driver.interactable(slider)):
		return
	var rect: Rect2 = slider.get_global_rect()
	var to_position: Vector2 = Vector2(rect.position.x + rect.size.x * SLIDER_RATIO, rect.get_center().y)
	_driver.drag_between(rect.get_center(), to_position)
	await _frames(SETTLE_FRAMES)
	_record("dragging the Music slider marks the mix dirty", _scene.settings_popup.is_dirty(), "")
	var cancelled: Dictionary = _driver.click_control(_scene.settings_popup.cancel_button)
	await _frames(SETTLE_FRAMES)
	_record("cancel closes the Settings window", UiInteractionDriver.report_ok(cancelled) and not _scene.settings_popup.is_open(), "")


func _step_display_pages() -> void:
	var reached: Dictionary = await _driver.reach_options(_scene.settings_button,
		_scene.pause_menu.overlay.settings_button, _scene.pause_menu.is_open())
	if not _check("open the options window from the pause menu", reached):
		return
	var tabs: TabContainer = _tabs_of("SettingsPopup")
	if tabs == null:
		_record("the Settings window has tabs", false, "no tab container")
		return
	if not _check("switch to the Graphics tab", _driver.click_tab(tabs, GraphicsTabView.TAB_TITLE)):
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	await _frames(SETTLE_FRAMES)
	_record("the Graphics tab is showing",
		_scene.settings_popup.current_tab_title() == GraphicsTabView.TAB_TITLE, "")

	var view: GraphicsTabView = _scene.settings_popup.graphics_view
	var vsync_before: String = _scene.display_options.settings.vsync_mode
	if not _check("step the VSync control", _driver.click_control(view.vsync_next)):
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	await _frames(SETTLE_FRAMES)
	_record("the VSync step marks the settings dirty", _scene.settings_popup.is_dirty() and _scene.display_options.settings.vsync_mode != vsync_before, "")

	var fullscreen_before: bool = _scene.display_options.settings.fullscreen
	if not _check("tick Fullscreen", _driver.click_control(view.fullscreen_check)):
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	await _frames(SETTLE_FRAMES)
	var revert: DisplayRevertDialog = _scene.display_options.revert_dialog
	_record("a display-mode change opens the revert countdown",
		revert != null and revert.is_open(), "")
	if revert == null:
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	_record("the countdown covers the window it is asking about",
		not UiInteractionDriver.report_ok(_driver.interactable(_scene.settings_popup.cancel_button)), "")
	if not _check("revert the display mode", _driver.click_control(revert.revert_button)):
		return
	await _frames(SETTLE_FRAMES)
	_record("Revert puts the previous display mode back",
		not revert.is_open()
			and _scene.display_options.settings.fullscreen == fullscreen_before
			and _scene.settings_popup.is_open(), "")

	if not _check("switch to the Accessibility tab",
		_driver.click_tab(tabs, AccessibilityTabView.TAB_TITLE)):
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	await _frames(SETTLE_FRAMES)
	_record("the Accessibility tab is showing",
		_scene.settings_popup.current_tab_title() == AccessibilityTabView.TAB_TITLE, "")

	var page: AccessibilityTabView = _scene.settings_popup.accessibility_view
	if not _check("tick Reduced Motion", _driver.click_control(page.reduced_motion_check)):
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	await _frames(SETTLE_FRAMES)
	_record("Reduced Motion reaches the accessibility record",
		_scene.display_options.accessibility.reduced_motion and AccessibilityProfile.reduced_motion, "")

	var cancelled: Dictionary = _driver.click_control(_scene.settings_popup.cancel_button)
	await _frames(SETTLE_FRAMES)
	_record("Cancel rolls both display pages back",
		UiInteractionDriver.report_ok(cancelled)
			and not _scene.settings_popup.is_open()
			and _scene.display_options.settings.vsync_mode == vsync_before
			and not _scene.display_options.accessibility.reduced_motion, "")


func _step_hotkey() -> void:
	_driver.press_key(KEY_F1)
	await _frames(SETTLE_FRAMES)
	var opened: bool = _scene.debug_menu != null and _scene.debug_menu.is_open()
	_record("F1 opens the tester palette", opened, "")
	if not opened:
		return
	_driver.press_key(KEY_F1)
	await _frames(SETTLE_FRAMES)
	_record("F1 closes the tester palette", not _scene.debug_menu.is_open(), "")


func _step_hotkeys_page() -> void:
	var reached: Dictionary = await _driver.reach_options(_scene.settings_button,
		_scene.pause_menu.overlay.settings_button, _scene.pause_menu.is_open())
	if not _check("open the options window from the pause menu", reached):
		return
	var tabs: TabContainer = _tabs_of("SettingsPopup")
	if tabs == null:
		_record("the Settings window has tabs", false, "no tab container")
		return
	if not _check("switch to the Hotkeys tab", _driver.click_tab(tabs, HotkeysTabView.TAB_TITLE)):
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	await _frames(SETTLE_FRAMES)
	_record("the Hotkeys tab is showing",
		_scene.settings_popup.current_tab_title() == HotkeysTabView.TAB_TITLE, "")

	var keycap: Button = _resolve_widget("keycap:" + HotkeySettings.ACTION_END_TURN) as Button
	if not _check("click the End Turn keycap", _driver.click_control(keycap)):
		_driver.click_control(_scene.settings_popup.cancel_button)
		return
	await _frames(SETTLE_FRAMES)
	_record("the keycap waits for a key", _scene.settings_popup.hotkeys_view.is_capturing(), "")
	_driver.press_key(KEY_SPACE)
	await _frames(SETTLE_FRAMES)
	_record("the keycap shows the new key",
		keycap != null and keycap.text == HotkeySettings.format_keycode(KEY_SPACE), "")
	_record("the rebind marks the settings dirty", _scene.settings_popup.is_dirty(), "")

	var cancelled: Dictionary = _driver.click_control(_scene.settings_popup.cancel_button)
	await _frames(SETTLE_FRAMES)
	_record("Cancel closes the Hotkeys page",
		UiInteractionDriver.report_ok(cancelled) and not _scene.settings_popup.is_open(), "")


func _step_cancelled_card_drag() -> void:
	var card: CardUI = _card_ui(0)
	if card == null:
		_record("a cancelled drag hands the card back", false, "the hand has no card")
		return
	if not _check("a cancelled drag hands the card back", _driver.interactable(card)):
		return
	var before: float = card.modulate.a
	_driver.drag_between(card.get_global_rect().get_center(), CARD_LIFT)
	await _frames(SETTLE_FRAMES)
	_record("a cancelled drag hands the card back",
		card.modulate.a > 0.9 and not _driver.is_dragging(),
		"alpha %.2f -> %.2f" % [before, card.modulate.a])


func _step_card_merge(state: GameState) -> void:
	var pair: Array[Card] = _mergeable_pair(state)
	if pair.is_empty():
		_record("a dropped card merges", false, "the seeded hand has no mergeable pair")
		return
	var source: CardUI = _card_ui_for(pair[0])
	var target: CardUI = _card_ui_for(pair[1])
	if source == null or target == null:
		_record("a dropped card merges", false, "no CardUI for the merge pair")
		return
	var before: int = state.merges_left
	if not _check("a dropped card merges", _driver.interactable(source)):
		return
	_driver.drag_control_to(source, target)
	await _frames(SETTLE_FRAMES)
	_record("the drop merges the pair", state.merges_left < before,
		"merges %d -> %d" % [before, state.merges_left])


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


func _run_dump() -> void:
	var rows: Array[Dictionary] = _dump_rows()
	var blocked: int = _blocked_count(rows)
	print("[playtest] %d interactive control(s), %d unreachable" % [rows.size(), blocked])
	for row: Dictionary in rows:
		if row.get("ok", true) == false:
			print("[playtest]   unreachable: %s -> %s" % [
				str(row.get("path", "")), str(row.get("reason", ""))
			])
	_record("audit every interactive control", true, "%d control(s), %d unreachable" % [
		rows.size(), blocked
	])


func _dump_rows() -> Array[Dictionary]:
	if _driver == null or _scene == null:
		return []
	return _driver.audit_interactables(_scene)


func _blocked_count(rows: Array[Dictionary]) -> int:
	var count: int = 0
	for row: Dictionary in rows:
		if row.get("ok", true) == false:
			count += 1
	return count


func _run_scenario(path: String) -> void:
	var text: String = FileAccess.get_file_as_string(_script_path(path))
	if text.is_empty():
		_fail("cannot read the action script '%s'" % path)
		return
	var parsed: Dictionary = PlaytestActions.parse(text)
	if not PlaytestActions.ok(parsed):
		_fail("action script: %s" % PlaytestActions.error_of(parsed))
		return
	await _answer_consent()
	var state: GameState = _scene.game_manager.state
	if state == null or not await _wait_for_player_action(state):
		_fail("the board never reached the player-action state")
		return
	var steps: Array[Dictionary] = PlaytestActions.steps_of(parsed)
	for index: int in range(steps.size()):
		_record_follows = index + 1 < steps.size() \
			and str(steps[index + 1].get("action", "")) == "record"
		await _run_step(steps[index])
	_record_follows = false


func _answer_consent() -> void:
	if _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	_driver.click_control(_scene.consent_popup.decline_button)
	await _frames(SETTLE_FRAMES)


func _run_step(step: Dictionary) -> void:
	var action: String = str(step.get("action", ""))
	match action:
		"click":
			_do_target(action, step, true)
		"hover":
			_do_target(action, step, false)
		"assert_clickable":
			_do_assert(action, step, true)
		"assert_blocked":
			_do_assert(action, step, false)
		"drag":
			await _do_drag(step)
		"drag_by":
			await _do_drag_by(step)
		"scrub":
			await _do_scrub(step)
		"tab":
			await _do_tab(step)
		"key":
			await _do_key(step)
		"wait":
			await _frames(PlaytestActions.int_of(step, "frames"))
		"shot":
			_shot(str(step.get("file", "shot.png")))
		"record":
			await _record_step(step)
		"dump":
			await _run_dump()
		_:
			_record(action, false, "unknown action")


func _do_target(action: String, step: Dictionary, click: bool) -> void:
	var target: Control = _resolve(str(step.get("target", "")))
	if target == null:
		_record(action, false, "no node matches '%s'" % str(step.get("target", "")))
		return
	var described: String = "%s %s" % [action, _path_of(target)]
	var report: Dictionary = _driver.interactable(target)
	if click and UiInteractionDriver.report_ok(report):
		report = _driver.click_control(target)
	_record_report(described, report)


func _do_assert(action: String, step: Dictionary, expect_ok: bool) -> void:
	var target: Control = _resolve(str(step.get("target", "")))
	if target == null:
		_record(action, false, "no node matches '%s'" % str(step.get("target", "")))
		return
	var described: String = "%s %s" % [action, _path_of(target)]
	var report: Dictionary = _driver.interactable(target)
	var reached: bool = UiInteractionDriver.report_ok(report)
	if reached == expect_ok:
		# A blocked control is a pass, so the reason is kept as the evidence that says what
		# blocked it - reporting reachability here would log every successful
		# assert_blocked as a failure.
		_record(described, true, "" if expect_ok else UiInteractionDriver.report_reason(report))
		return
	_record(action, false, "expected reachable=%s, got %s" % [expect_ok, reached])


func _do_drag(step: Dictionary) -> void:
	var from_text: String = str(step.get("from", ""))
	var to_text: String = str(step.get("to", ""))
	var from: Dictionary = _grab_point(from_text)
	var to: Dictionary = _grab_point(to_text)
	if from.get("ok", false) != true or to.get("ok", false) != true:
		_record("drag", false, "unresolved endpoint in '%s' -> '%s'" % [from_text, to_text])
		return
	var described: String = "drag %s -> %s" % [str(from.get("name", "")), str(to.get("name", ""))]
	var report: Dictionary = _reachable(_resolve(from_text))
	if UiInteractionDriver.report_ok(report):
		_driver.drag_between(_vector_of(from, "point"), _vector_of(to, "point"))
	await _settle_after()
	_record_report(described, report)


func _do_drag_by(step: Dictionary) -> void:
	var target: Control = _resolve(str(step.get("target", "")))
	if target == null:
		_record("drag_by", false, "no node matches '%s'" % str(step.get("target", "")))
		return
	var delta: Vector2 = PlaytestActions.delta_of(step)
	var report: Dictionary = _driver.drag_control_by(target, delta)
	await _settle_after()
	_record_report("drag_by %s by %s" % [_path_of(target), str(delta)], report)


func _do_scrub(step: Dictionary) -> void:
	var target: Control = _resolve(str(step.get("target", "")))
	var slider: Range = target as Range
	if slider == null:
		_record("scrub", false, "no range widget matches '%s'" % str(step.get("target", "")))
		return
	var ratio: float = PlaytestActions.ratio_of(step)
	var report: Dictionary = _driver.drag_slider_to(slider, ratio)
	await _settle_after()
	_record_report("scrub %s to %.2f" % [_path_of(slider), ratio], report)


func _do_tab(step: Dictionary) -> void:
	var text: String = str(step.get("target", ""))
	var parts: PackedStringArray = text.split(":", false)
	if parts.size() != 2:
		_record("tab", false, "expected '<Popup>:<Title>', got '%s'" % text)
		return
	var tabs: TabContainer = _tabs_of(parts[0])
	if tabs == null:
		_record("tab %s" % text, false, "no tabs under '%s'" % parts[0])
		return
	var report: Dictionary = _driver.click_tab(tabs, parts[1])
	await _settle_after()
	_record_report("tab %s" % text, report)


func _do_key(step: Dictionary) -> void:
	var key_name: String = str(step.get("key", ""))
	var key: Key = _keycode(key_name)
	if int(key) == 0:
		_record("key %s" % key_name, false, "unknown key name")
		return
	_driver.press_key(key)
	await _settle_after()
	_record("key %s" % key_name, true, "")


func _keycode(key_name: String) -> Key:
	var found: int = OS.find_keycode_from_string(key_name)
	if found == 0 and key_name.length() == 1:
		return key_name.to_upper().unicode_at(0) as Key
	return found as Key


func _record_report(step_name: String, report: Dictionary) -> void:
	_record(step_name, UiInteractionDriver.report_ok(report), UiInteractionDriver.report_reason(report))


func _resolve_trace(text: String) -> CanvasItem:
	var control: Control = _resolve(text)
	if control != null:
		return control
	if text.begins_with("$"):
		return _scene.get_node_or_null(text.substr(1)) as CanvasItem
	return null


func _resolve(text: String) -> Control:
	if text.begins_with("#"):
		return _scene.find_child(text.substr(1), true, false) as Control
	if text.begins_with("$"):
		return _scene.get_node_or_null(text.substr(1)) as Control
	return _resolve_widget(text)


# The player-facing shorthands: a card in hand, a unit slot, an Ultimate orb, a Settings
# channel widget, a floating panel's drag handle. They exist so a script reads like the
# gesture a player makes instead of like a node tree.
func _resolve_widget(text: String) -> Control:
	if text.begins_with("card:"):
		return _card_ui(text.trim_prefix("card:").to_int())
	if text.begins_with("ally:"):
		return _container_child(_scene.allies_container, text.trim_prefix("ally:").to_int())
	if text.begins_with("enemy:"):
		return _container_child(_scene.enemies_container, text.trim_prefix("enemy:").to_int())
	if text.begins_with("orb:"):
		return _orb_for_text(text)
	if text.begins_with("slider:"):
		return _settings_widget(_scene.settings_popup.sound_view.sliders, text.trim_prefix("slider:"))
	if text.begins_with("mute:"):
		return _settings_widget(_scene.settings_popup.sound_view.mute_buttons, text.trim_prefix("mute:"))
	if text.begins_with("field:"):
		return _field_of(text)
	if text.begins_with("keycap:"):
		return _keycap_for(text.trim_prefix("keycap:"))
	if text.begins_with("quickcast:"):
		return _quick_cast_for(text.trim_prefix("quickcast:"))
	return null


func _keycap_for(action_id: String) -> Control:
	if _scene.settings_popup == null or _scene.settings_popup.hotkeys_view == null:
		return null
	return _scene.settings_popup.hotkeys_view.keycap_for(action_id)


func _quick_cast_for(action_id: String) -> Control:
	if _scene.settings_popup == null or _scene.settings_popup.hotkeys_view == null:
		return null
	return _scene.settings_popup.hotkeys_view.quick_cast_for(action_id)


func _popup_of(popup_name: String) -> Control:
	if popup_name == "SettingsPopup":
		return _scene.settings_popup
	if popup_name == "DebugMenuPopup":
		return _scene.debug_menu
	return null


func _field_of(text: String) -> Control:
	var parts: PackedStringArray = text.trim_prefix("field:").split(":", false)
	if parts.size() != 2:
		return null
	var host_control: Control = _popup_of(parts[0])
	if host_control == null:
		return null
	# A dotted path walks into a public widget's own public widget - `graphics_view
	# .fullscreen_check` - so a scenario can reach one control on one page without spelling
	# out a node path that any layout change would break.
	var raw: Variant = host_control
	for property_name: String in parts[1].split(".", false):
		if not raw is Object:
			return null
		var host: Object = raw
		raw = host.get(property_name)
	if raw is Control:
		var control: Control = raw
		return control
	return null


func _orb_for_text(text: String) -> Control:
	var rest: String = text.trim_prefix("orb:")
	var allies: bool = rest.begins_with("ally:")
	var index: int = rest.trim_prefix("ally:" if allies else "enemy:").to_int()
	var state: GameState = _scene.game_manager.state
	if state == null:
		return null
	var row: Array[Unit] = state.allies if allies else state.enemies
	if index < 0 or index >= row.size():
		return null
	return _orb_for(row[index])


func _orb_for(unit: Unit) -> Control:
	for node: Node in _scene.battle_overlay.find_children("*", "MoxieOrbUI", true, false):
		var orb: MoxieOrbUI = node as MoxieOrbUI
		if orb != null and orb.unit == unit:
			return orb
	return null


func _settings_widget(widgets: Dictionary, bus: String) -> Control:
	var raw: Variant = widgets.get(bus)
	if raw is Control:
		var control: Control = raw
		return control
	return null


func _tabs_of(popup_name: String) -> TabContainer:
	var host_control: Control = _popup_of(popup_name)
	if host_control == null:
		return null
	for node: Node in host_control.find_children("*", "TabContainer", true, false):
		return node as TabContainer
	return null


func _point_of(text: String) -> Vector2:
	var parts: PackedStringArray = text.trim_prefix("@").split(",", false)
	if parts.size() != 2:
		return Vector2.ZERO
	return Vector2(parts[0].to_float(), parts[1].to_float())


# Where a gesture starts or ends: a resolved control, or a raw `@x,y` point for the empty
# space a player can drop a card onto.
func _grab_point(text: String) -> Dictionary:
	var control: Control = _resolve(text)
	if control != null:
		return {"ok": true, "point": control.get_global_rect().get_center(), "name": _path_of(control)}
	if text.begins_with("@"):
		return {"ok": true, "point": _point_of(text), "name": text}
	return {"ok": false, "point": Vector2.ZERO, "name": text}


func _vector_of(entry: Dictionary, key: String) -> Vector2:
	var raw: Variant = entry.get(key, Vector2.ZERO)
	if raw is Vector2:
		var point: Vector2 = raw
		return point
	return Vector2.ZERO


func _reachable(control: Control) -> Dictionary:
	if control == null:
		return {"ok": true, "reason": "", "hit": ""}
	return _driver.interactable(control)


func _container_child(container: Node, index: int) -> Control:
	if container == null or index < 0 or index >= container.get_child_count():
		return null
	return container.get_child(index) as Control


# The path of a node, or "" for null and for anything already freed. A node that an
# interaction destroyed (a card the merge consumed, a popup that closed itself) must not
# take the report down with it - the step already has its answer by then.
func _path_of(node: Variant) -> String:
	if node == null or not is_instance_valid(node):
		return ""
	var control: Node = node
	return str(control.get_path())


func _record_step(step: Dictionary) -> void:
	var result: Dictionary = await _recorder.record(step)
	var ok: bool = result.get("ok", false) == true
	_record("record %s" % PlaytestActions.record_name_of(step), ok, str(result.get("detail", "")))


func _shot(file_name: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	if image == null:
		_fail("no frame to save for %s (run without --headless)" % file_name)
		return
	var path: String = _output_abs.path_join(file_name)
	var err: Error = image.save_png(path)
	if err != OK:
		_fail("cannot save %s (%s)" % [file_name, error_string(err)])
		return
	_shots.append(file_name)
	print("[playtest] shot %s" % file_name)


func _scenario_path() -> String:
	return _arg_value(ARG_SCENARIO, "")


func _script_path(path: String) -> String:
	if path.contains(":"):
		return path
	return "res://" + path


func _arg_value(flag_name: String, fallback: String) -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for index: int in range(args.size()):
		if args[index] == flag_name and index + 1 < args.size():
			return args[index + 1]
	return fallback


func _write_manifest() -> void:
	var manifest: Dictionary = {
		"seed": SEED,
		"steps": _steps,
		"failures": _failures,
		"shots": _shots,
		"flags": _scene.flag_overrides if _scene != null else {},
		"records": _recorder.records() if _recorder != null else [],
		"interactables": _dump_rows(),
	}
	var file: FileAccess = FileAccess.open(_output_abs.path_join(MANIFEST_NAME), FileAccess.WRITE)
	if file == null:
		_fail("cannot write %s" % MANIFEST_NAME)
		return
	file.store_string(JSON.stringify(manifest, "  "))
	file.close()


func _failed_step_count() -> int:
	var count: int = 0
	for row: Dictionary in _steps:
		if row.get("ok", true) == false:
			count += 1
	return count


func _finish() -> void:
	_write_manifest()
	var failed: int = _failed_step_count()
	if _failures.is_empty() and failed == 0:
		print("[playtest] every step passed (%d step(s))" % _steps.size())
		get_tree().quit(0)
		return
	if failed > 0:
		_failures.append("%d step(s) failed" % failed)
	print("[playtest] FAILED: %d problem(s)" % _failures.size())
	get_tree().quit(1)
#endregion
