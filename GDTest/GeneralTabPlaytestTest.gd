class_name GeneralTabPlaytestTest
extends GdUnitTestSuite
## Locks the General page the way a player reaches it: the window opens on it, the language
## list is opened with a real click, an entry is taken from the list the dropdown really
## draws, and Cancel puts the previous language back.
##
## Everything here is a real `InputEvent` pushed through Tools/UiInteractionDriver.gd. A
## `show_tab()` or a `pressed.emit()` would prove none of it: it would not build the list,
## and it would not notice a row that a scroll container clipped out of reach. The ten rows
## have to fit the window, which is why the open list is measured against the viewport.
##
## The preview words are the point of the page - the game has no translations yet, so the
## only way to see whether a face draws Vietnamese or Korean is to put the words on screen -
## so the samples are read back from the labels a player is looking at.
##
## Battle Speed is played the same way and pinned the same way: a stop is clicked at the
## coordinates a player would aim at, the pace it publishes is read from the profile every
## animator asks, exactly one stop is left lit, and the record is checked to stay off disk
## until the window is applied.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## Throwaway consent / mix / bind / display records, so a playtest never overwrites a real
## answer. The General page's two records share one folder because the pacing is written
## beside the language choice, inside whatever directory tooling redirected it to.
const CONSENT_PATH: String = "user://_general_consent.json"
const AUDIO_PATH: String = "user://_general_audio.json"
const HOTKEY_PATH: String = "user://_general_hotkeys.json"
const DISPLAY_DIR: String = "user://_general_display"
const GENERAL_DIR: String = "user://_general_page"
const LANGUAGE_PATH: String = GENERAL_DIR + "/language.json"
const GAMEPLAY_PATH: String = GENERAL_DIR + "/" + GameplaySettings.FILE_NAME
## The battle's intro and deal are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))
	_remove_tree(GENERAL_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GENERAL_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	TranslationServer.set_locale(LanguageSettings.DEFAULT_LOCALE)
	BattleSpeedProfile.reset()
	if FileAccess.file_exists(HOTKEY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(HOTKEY_PATH))
	_remove_tree(DISPLAY_DIR)
	_remove_tree(GENERAL_DIR)


## The window opens on the page a player looking for the language would start from, and the
## words on it are the shipped sample copy for English.
func test_the_window_opens_on_the_general_page() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_true()
	assert_str(popup.current_tab_title()).is_equal(GeneralTabView.TAB_TITLE)

	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	var sample: Dictionary = LanguageSettings.samples_for(LanguageSettings.DEFAULT_LOCALE)
	var native: String = sample.get("name", "")
	var tags: String = sample.get("tags", "")
	var body: String = sample.get("body", "")
	assert_str(view.language_dropdown.get_item_text(view.language_dropdown.selected)).is_equal(
		LanguageSettings.title_for(LanguageSettings.DEFAULT_LOCALE)
	)
	assert_bool(view.preview_heading.text.contains(native)).is_true()
	assert_str(view.preview_tags.text).is_equal(tags)
	assert_str(view.preview_body.text).is_equal(body)


## The list a player opens holds every shipped language, fits the window it is drawn over,
## and the entry the pointer lands on is the language the preview redraws in.
func test_the_player_picks_a_language_from_the_list() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(view.language_dropdown))).is_true()
	await _frames(2)
	assert_bool(view.language_dropdown.is_open()).is_true()
	assert_int(view.language_dropdown.item_count).is_equal(LanguageSettings.ALL_LOCALES.size())
	var rows: Node = view.language_dropdown.list_rows()
	assert_object(rows).is_not_null()
	if rows == null:
		return
	assert_int(rows.get_child_count()).is_equal(LanguageSettings.ALL_LOCALES.size())
	var screen: Rect2 = popup.get_viewport_rect()
	for child: Node in rows.get_children():
		var row_control: Control = child as Control
		assert_object(row_control).is_not_null()
		if row_control == null:
			continue
		assert_bool(screen.encloses(row_control.get_global_rect())).override_failure_message(
			"%-8s row %s is outside the window" % [row_control.name, row_control.get_global_rect()]
		).is_true()

	var wanted: int = LanguageSettings.ALL_LOCALES.find("ja")
	var target: Control = rows.get_child(wanted) as Control
	assert_object(target).is_not_null()
	if target == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(target))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(view.language_dropdown.is_open()).is_false()
	assert_str(scene.general_options.settings.locale).is_equal("ja")
	assert_bool(popup.is_dirty()).is_true()
	assert_bool(TranslationServer.get_locale().begins_with("ja")).is_true()
	var japanese: Dictionary = LanguageSettings.samples_for("ja")
	var native: String = japanese.get("name", "")
	assert_bool(view.preview_heading.text.contains(native)).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_str(scene.general_options.settings.locale).is_equal(LanguageSettings.DEFAULT_LOCALE)
	assert_bool(TranslationServer.get_locale().begins_with(LanguageSettings.DEFAULT_LOCALE)).is_true()



## Apply keeps the choice - the record's file names the language and the next window reads it
## back - and Restore Defaults puts English back without closing the window.
func test_applying_the_language_keeps_it_and_defaults_put_english_back() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(await _pick(scene, "vi")).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.apply_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(LANGUAGE_PATH))
	assert_bool(stored is Dictionary).is_true()
	if stored is Dictionary:
		var record: Dictionary = stored
		assert_str(str(record.get("locale", ""))).is_equal("vi")

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	assert_str(view.language_dropdown.get_item_text(view.language_dropdown.selected)).is_equal(
		LanguageSettings.title_for("vi")
	)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.restore_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(scene.general_options.settings.locale).is_equal(LanguageSettings.DEFAULT_LOCALE)
	assert_str(view.language_dropdown.get_item_text(view.language_dropdown.selected)).is_equal(
		LanguageSettings.title_for(LanguageSettings.DEFAULT_LOCALE)
	)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)


## The gauge is five stops a player reaches with the pointer: clicking one publishes that
## pace, Cancel puts the shipped one back and writes nothing, Apply keeps the choice in the
## record's own file, and Restore Defaults returns the gauge to 1x.
func test_the_speed_gauge_is_a_row_of_stops_a_player_can_click() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	assert_int(view.speed_buttons.size()).is_equal(GameplaySettings.SPEEDS.size())
	for stop: Button in view.speed_buttons:
		assert_bool(UiInteractionDriver.report_ok(_driver.interactable(stop))).override_failure_message(
			"%s is not reachable" % stop.text
		).is_true()
	assert_int(_lit_stop(view)).is_equal(0)
	assert_float(BattleSpeedProfile.speed).is_equal(GameplaySettings.DEFAULT_SPEED)

	await _click_stop(view, 2)
	assert_bool(popup.is_dirty()).is_true()
	assert_float(scene.general_options.gameplay.battle_speed).is_equal(1.5)
	assert_float(BattleSpeedProfile.speed).is_equal(1.5)
	assert_int(_lit_stop(view)).is_equal(2)
	assert_bool(FileAccess.file_exists(GAMEPLAY_PATH)).override_failure_message(
		"a preview of the speed wrote the record before Apply"
	).is_false()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_float(scene.general_options.gameplay.battle_speed).is_equal(
		GameplaySettings.DEFAULT_SPEED
	)
	assert_float(BattleSpeedProfile.speed).is_equal(GameplaySettings.DEFAULT_SPEED)


## Applied, the stop outlives the window: the file names the speed, the next opening lights
## the same stop, and Restore Defaults puts the shipped pace back without closing the window.
func test_applying_a_stop_keeps_it_and_defaults_put_the_shipped_pace_back() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	await _click_stop(view, 1)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.apply_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_bool(FileAccess.file_exists(GAMEPLAY_PATH)).is_true()
	var stored: GameplaySettings = GameplaySettings.new(GAMEPLAY_PATH)
	stored.load_from_path()
	assert_float(stored.battle_speed).is_equal(1.25)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_int(_lit_stop(view)).is_equal(1)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.restore_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_float(scene.general_options.gameplay.battle_speed).is_equal(
		GameplaySettings.DEFAULT_SPEED
	)
	assert_float(BattleSpeedProfile.speed).is_equal(GameplaySettings.DEFAULT_SPEED)
	assert_int(_lit_stop(view)).is_equal(0)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)


## A click on the stop that is already lit changes nothing, so the window must not report an
## edit: the stops are one ButtonGroup and the engine still fires `pressed` for the stop that
## was already on, which lit Apply over a change nobody made.
func test_clicking_the_stop_already_lit_does_not_mark_the_window_dirty() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	assert_int(_lit_stop(view)).is_equal(0)
	assert_bool(popup.is_dirty()).is_false()

	await _click_stop(view, 0)
	assert_int(_lit_stop(view)).is_equal(0)
	assert_bool(popup.is_dirty()).override_failure_message(
		"a click on the stop already lit marked the window as changed"
	).is_false()
	assert_float(BattleSpeedProfile.speed).is_equal(GameplaySettings.DEFAULT_SPEED)

	# A different stop still reports the edit, so the guard is not swallowing a real pick.
	await _click_stop(view, 3)
	assert_int(_lit_stop(view)).is_equal(3)
	assert_bool(popup.is_dirty()).is_true()
	assert_float(BattleSpeedProfile.speed).is_equal(1.75)
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)


## Off for a run, the gauge goes with the Gameplay group and the battle plays at the pace it
## shipped at whatever the record holds: a kill switch that hides a control while still
## applying its stored value is not a kill switch.
func test_the_flag_off_hides_the_gauge_and_forces_the_shipped_pace() -> void:
	var stored: GameplaySettings = GameplaySettings.new(GAMEPLAY_PATH)
	stored.set_battle_speed(2.0)
	assert_bool(stored.save_to_path()).is_true()

	var scene: BattleScene = await _open(false)
	var popup: SettingsPopup = scene.settings_popup
	assert_float(scene.general_options.gameplay.battle_speed).override_failure_message(
		"the record was not read, so the check below proves nothing"
	).is_equal(2.0)
	assert_float(BattleSpeedProfile.speed).is_equal(GameplaySettings.DEFAULT_SPEED)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	for stop: Button in view.speed_buttons:
		assert_bool(stop.is_visible_in_tree()).override_failure_message(
			"%s is on a page whose experiment is off" % stop.text
		).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)


## The wave signal belongs to an autoload and the General page's binding is a plain
## RefCounted, so the listener has to come off with the battle: a stale one kept writing a
## finished run's pace into the profile on every later wave, ahead of the next battle's own.
func test_freeing_the_battle_drops_its_listener_from_the_wave_signal() -> void:
	var scene: BattleScene = await _open()
	var binding: GeneralOptionBinding = scene.general_options
	assert_int(_wave_listeners(binding)).override_failure_message(
		"the battle never subscribed to the wave signal"
	).is_equal(1)

	scene.queue_free()
	await _frames(SETTLE_FRAMES)
	assert_int(_wave_listeners(binding)).override_failure_message(
		"a freed battle is still listening to every later wave"
	).is_equal(0)


# How many of the wave signal's listeners belong to one binding. The bus carries a listener
# per battle subsystem, so counting the whole list would say nothing about this one.
func _wave_listeners(binding: GeneralOptionBinding) -> int:
	var count: int = 0
	for connection: Dictionary in EventBus.wave_started.get_connections():
		var callable: Variant = connection.get("callable")
		if callable is Callable:
			var bound: Callable = callable
			if bound.get_object() == binding:
				count += 1
	return count


# One stop of the gauge, clicked once the General page is the one on screen.
func _click_stop(view: GeneralTabView, index: int) -> void:
	if view == null or index < 0 or index >= view.speed_buttons.size():
		return
	var stop: Button = view.speed_buttons[index]
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(stop))).is_true()
	await _frames(SETTLE_FRAMES)


# Which stop is drawn lit, or -1 when the gauge is not showing exactly one. Two lit stops is
# the state a silent refresh would leave behind, and a gauge with nothing lit tells a player
# nothing about the pace they are on.
func _lit_stop(view: GeneralTabView) -> int:
	if view == null:
		return -1
	var lit: int = -1
	for index: int in range(view.speed_buttons.size()):
		if not view.speed_buttons[index].button_pressed:
			continue
		if lit >= 0:
			return -1
		lit = index
	return lit


## The preview takes a copy of the theme's chain with the chosen script's face first, and the
## chain the rest of the window draws with is left alone. `体` is a different glyph in Japanese
## and Chinese, so a chain that always tried Japanese first drew most of a Simplified Chinese
## sentence out of `Yu Gothic` and the rest out of `Microsoft YaHei` - two families whose Regular
## cuts are different weights, which is what made the preview read as half of it blurred.
##
## The pick is Japanese: the runner may have no Chinese family at all, and a script it cannot draw
## is reported by `UiFontCoverageTest` rather than rendered here.
func test_the_preview_draws_with_the_chosen_scripts_own_face() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(await _pick(scene, "ja")).is_true()
	var view: GeneralTabView = popup.general_view
	assert_object(view).is_not_null()
	if view == null:
		return
	var theme: Theme = ThemeDB.get_project_theme()
	assert_object(theme).is_not_null()
	if theme == null:
		return
	var shipped: Font = theme.get_font(&"normal_font", FontFallbackPlan.RICH_TEXT_TYPE)
	assert_bool(view.preview_heading.get_theme_font(&"font") != shipped).override_failure_message(
		"the preview still draws with the window's own chain"
	).is_true()
	assert_bool(view.preview_body.get_theme_font(&"bold_font") != theme.get_font(
		&"bold_font", FontFallbackPlan.RICH_TEXT_TYPE
	)).override_failure_message("a [b] run still draws with the window's own chain").is_true()
	assert_str(_face_order(view.preview_heading.get_theme_font(&"font"))).is_equal("ja,ko,sc,tc")

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(_face_order(shipped)).override_failure_message(
		"the page rewrote the chain the rest of the window draws with"
	).is_equal("ja,ko,sc,tc")


# The platform scripts a font tries, in order, with the bundled symbol layer left out - it
# carries the star and the arrow, not a CJK script.
func _face_order(font: Font) -> String:
	var order: PackedStringArray = PackedStringArray()
	var chain: FontVariation = font as FontVariation
	if chain == null:
		return ""
	for layer: Font in chain.fallbacks:
		var script_id: StringName = FontFallbackPlan.script_of(layer)
		if script_id != &"":
			order.append(String(script_id))
	return ",".join(order)


func _pick(scene: BattleScene, locale: String) -> bool:
	var popup: SettingsPopup = scene.settings_popup
	if not UiInteractionDriver.report_ok(_driver.click_control(scene.settings_button)):
		return false
	await _frames(SETTLE_FRAMES)
	var view: GeneralTabView = popup.general_view
	if view == null:
		return false
	if not UiInteractionDriver.report_ok(_driver.click_control(view.language_dropdown)):
		return false
	await _frames(2)
	var rows: Node = view.language_dropdown.list_rows()
	if rows == null:
		return false
	var index: int = LanguageSettings.ALL_LOCALES.find(locale)
	if index < 0 or index >= rows.get_child_count():
		return false
	var row: Control = rows.get_child(index) as Control
	if row == null:
		return false
	if not UiInteractionDriver.report_ok(_driver.click_control(row)):
		return false
	await _frames(SETTLE_FRAMES)
	return true


func _open(speed_on: bool = true) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.language_settings_path_override = LANGUAGE_PATH
	# The two groups are canaried, so a test that needs them says so instead of depending on
	# the seed. `speed_on` turns the pacing experiment off for the run that checks the kill
	# switch really stops it applying.
	scene.flag_overrides = {
		GeneralOptionBinding.FLAG_NAME: true, GeneralOptionBinding.SPEED_FLAG: speed_on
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


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)

