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

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## Throwaway consent / mix / bind / display / language records, so a playtest never
## overwrites a real answer.
const CONSENT_PATH: String = "user://_general_consent.json"
const AUDIO_PATH: String = "user://_general_audio.json"
const HOTKEY_PATH: String = "user://_general_hotkeys.json"
const DISPLAY_DIR: String = "user://_general_display"
const LANGUAGE_PATH: String = "user://_general_language.json"
## The battle's intro and deal are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## `体`, a codepoint every CJK script draws as a different glyph, so the face that supplies it
## says which language the interface is actually rendering in.
const SHARED_HANZI: int = 0x4F53

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))
	if FileAccess.file_exists(LANGUAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LANGUAGE_PATH))


func after_test() -> void:
	Engine.time_scale = 1.0
	TranslationServer.set_locale(LanguageSettings.DEFAULT_LOCALE)
	# A test that picked a CJK language moved the project theme's fallback order, and the theme
	# is one resource for the whole run: put it back where it shipped.
	FontFallbackPlan.apply_locale(ThemeDB.get_project_theme(), LanguageSettings.DEFAULT_LOCALE)
	for path: String in [HOTKEY_PATH, LANGUAGE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_remove_tree(DISPLAY_DIR)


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


## A language pick reaches the font chain and not only the labels. Han unification means `体`
## is a different glyph in Japanese and Chinese, so a chain that always tried Japanese first
## drew most of a Simplified Chinese sentence out of `Yu Gothic` and the rest out of
## `Microsoft YaHei` - two families whose Regular cuts are different weights, which is what made
## the preview read as half of it blurred. Cancel puts the shipped chain back.
##
## The order is asserted on every machine. The glyph itself only where the platform ships a
## Chinese family, because this repository cannot install one the OS does not have.
func test_picking_simplified_chinese_draws_it_in_the_chinese_face() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(await _pick(scene, "zh_CN")).is_true()
	assert_str(_live_chain_order()).is_equal("sc,ja,ko,tc")
	assert_bool(TranslationServer.get_locale().begins_with("zh")).is_true()
	var chinese_layer: Font = _live_layer(&"sc")
	if chinese_layer != null and chinese_layer.has_char(SHARED_HANZI):
		assert_str(String(_live_drawer_of(SHARED_HANZI))).is_equal("sc")
	else:
		print("GeneralTabPlaytestTest: SKIPPED 体 - no installed family draws it")

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_str(_live_chain_order()).is_equal("ja,ko,sc,tc")


# The platform scripts the running project theme tries, in order, with the bundled symbol layer
# left out - it carries the star and the arrow, not a CJK script.
func _live_chain_order() -> String:
	var order: PackedStringArray = PackedStringArray()
	for layer: Font in _live_fallbacks():
		var script_id: StringName = FontFallbackPlan.script_of(layer)
		if script_id != &"":
			order.append(String(script_id))
	return ",".join(order)


func _live_layer(script_id: StringName) -> Font:
	for layer: Font in _live_fallbacks():
		if FontFallbackPlan.script_of(layer) == script_id:
			return layer
	return null


# The script whose face the running project theme would draw `code` with first.
func _live_drawer_of(code: int) -> StringName:
	for layer: Font in _live_fallbacks():
		if layer.has_char(code):
			return FontFallbackPlan.script_of(layer)
	return &""


func _live_fallbacks() -> Array[Font]:
	var empty: Array[Font] = []
	var theme: Theme = ThemeDB.get_project_theme()
	if theme == null:
		return empty
	var raw: Font = theme.get_font(&"normal_font", FontFallbackPlan.RICH_TEXT_TYPE)
	var chain: FontVariation = raw as FontVariation
	if chain == null:
		return empty
	return chain.fallbacks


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


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.language_settings_path_override = LANGUAGE_PATH
	# The page is canaried, so a test that needs it says so instead of depending on the seed.
	scene.flag_overrides = {GeneralOptionBinding.FLAG_NAME: true}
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
	for name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(name))
	for name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(name))
	DirAccess.remove_absolute(global)

