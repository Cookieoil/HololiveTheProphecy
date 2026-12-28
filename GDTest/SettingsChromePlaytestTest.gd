class_name SettingsChromePlaytestTest
extends GdUnitTestSuite
## Locks the chrome the options window wears above and around its pages: the heading band
## that opens a group, the tab strip, the focus ring and the slider handle.
##
## Mounted on its own rather than inside the battle: this is the window's own surface, and a
## suite that needs no battle mounts and settles faster than one that does. Every gesture is
## still a real `InputEvent` pushed through Tools/UiInteractionDriver.gd, so a band that
## collapsed, a tab the pointer cannot reach or a handle drawn behind something fails here.

const AUDIO_PATH: String = "user://_chrome_playtest_audio.json"
const HOTKEY_PATH: String = "user://_chrome_playtest_hotkeys.json"
const CONTROLLER_PATH: String = "user://_chrome_playtest_controller.json"
const SETTLE_FRAMES: int = 12
const POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"

var _popup: SettingsPopup
var _driver: UiInteractionDriver


func after_test() -> void:
	for path: String in [HOTKEY_PATH, CONTROLLER_PATH, AUDIO_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The window opens with the keyboard parked on the tab strip, so Left and Right work from the
## first press - but the ring that boxed the selected tab on the frame it opened was
## decoration, not a cue: the player had chosen nothing. A ring belongs to the keyboard, so it
## appears the moment a key navigates the strip and never on the frame the window opens.
func test_the_tab_ring_waits_for_the_keyboard() -> void:
	var popup: SettingsPopup = await _mount()
	var tabs: TabContainer = _tabs_of(popup)
	assert_object(tabs).is_not_null()
	if tabs == null:
		return
	assert_bool(tabs.get_tab_bar().has_focus()).is_true()
	assert_bool(tabs.get_theme_stylebox("tab_focus") is StyleBoxEmpty).is_true()

	_driver.press_key(KEY_RIGHT)
	await _frames(SETTLE_FRAMES)
	assert_bool(tabs.get_theme_stylebox("tab_focus") is StyleBoxFlat).is_true()


## A heading is a band, not another caption: every group on the Hotkeys and Controller pages
## opens with one, and neither page repeats its own tab name above its first group any more.
func test_every_options_group_opens_with_a_heading_band() -> void:
	var popup: SettingsPopup = await _mount()
	var tabs: TabContainer = _tabs_of(popup)
	assert_object(tabs).is_not_null()
	if tabs == null:
		return

	_driver.click_tab(tabs, HotkeysTabView.TAB_TITLE)
	await _frames(SETTLE_FRAMES)
	var hotkeys: HotkeysTabView = popup.hotkeys_view
	for title: String in [
		HotkeysTabView.ALLY_GROUP_TITLE, HotkeysTabView.TURN_GROUP_TITLE,
		HotkeysTabView.CARD_GROUP_TITLE, HotkeysTabView.OPTIONS_TITLE,
	]:
		assert_bool(_has_band(hotkeys, title)).is_true()
	assert_bool(_has_label_text(hotkeys, "Primary Hotkeys")).is_false()

	_driver.click_tab(tabs, ControllerTabView.TAB_TITLE)
	await _frames(SETTLE_FRAMES)
	var controller: ControllerTabView = popup.controller_view
	for title: String in [
		ControllerTabView.STEAM_TITLE, ControllerTabView.BATTLE_GROUP_TITLE,
		ControllerTabView.CURSOR_GROUP_TITLE,
	]:
		assert_bool(_has_band(controller, title)).is_true()
	assert_bool(_has_label_text(controller, "Gamepad")).is_false()


## The handle on every mixer slider is drawn at full alpha. The engine's own grabber art is
## semi-transparent, so the one control the player is meant to grab sat on its track like a
## smudge with the panel showing through it.
func test_every_mixer_slider_wears_an_opaque_handle() -> void:
	var popup: SettingsPopup = await _mount()
	for bus: String in AudioSettings.ALL_BUSES:
		var raw: Variant = popup.sound_view.sliders.get(bus)
		assert_bool(raw is HSlider).is_true()
		if not raw is HSlider:
			continue
		var slider: HSlider = raw
		var icon: Texture2D = slider.get_theme_icon("grabber")
		assert_object(icon).is_not_null()
		if icon == null:
			continue
		var image: Image = icon.get_image()
		var centre := Vector2i(
			int(float(image.get_width()) / 2.0), int(float(image.get_height()) / 2.0)
		)
		assert_float(image.get_pixelv(centre).a).is_equal(1.0)


## The two bulk cast buttons explain themselves: a tooltip that only repeats the name of the
## button under it is a guess, not an answer.
func test_the_bulk_cast_buttons_explain_themselves() -> void:
	var popup: SettingsPopup = await _mount()
	var view: HotkeysTabView = popup.hotkeys_view
	var quick: Button = view.quick_cast_all_button
	var normal: Button = view.normal_cast_all_button
	assert_object(quick).is_not_null()
	assert_object(normal).is_not_null()
	if quick == null or normal == null:
		return
	assert_bool(quick.tooltip_text.length() > quick.text.length() + 8).is_true()
	assert_bool(normal.tooltip_text.length() > normal.text.length() + 8).is_true()
	assert_bool(quick.tooltip_text.begins_with(quick.text)).is_true()


func _mount() -> SettingsPopup:
	var packed: PackedScene = load(POPUP_SCENE_PATH) as PackedScene
	_popup = packed.instantiate() as SettingsPopup
	add_child(_popup)
	auto_free(_popup)
	_popup.refresh_hotkeys(HotkeySettings.new(HOTKEY_PATH))
	_popup.refresh_graphics(GraphicsSettings.new(), [])
	_popup.refresh_accessibility(AccessibilitySettings.new())
	_popup.refresh_controller(ControllerSettings.new(CONTROLLER_PATH), {})
	_popup.open_with(AudioSettings.new(AUDIO_PATH).to_dict())
	_driver = UiInteractionDriver.for_scene(_popup)
	await _frames(SETTLE_FRAMES)
	return _popup


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _tabs_of(root: Node) -> TabContainer:
	for node: Node in root.find_children("*", "TabContainer", true, false):
		return node as TabContainer
	return null


func _has_band(root: Node, title: String) -> bool:
	var band: Node = root.find_child("Section" + SettingsRowChrome.node_suffix(title), true, false)
	return band is PanelContainer


func _has_label_text(root: Node, text: String) -> bool:
	for node: Node in root.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null and label.text == text:
			return true
	return false
