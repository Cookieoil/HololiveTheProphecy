class_name SettingsRowStyleTest
extends GdUnitTestSuite
## Locks the record-backed options pages to the shared HUD theme: every row caption, readout,
## control, section band and speed stop the pages build wears a `HudRow*`, `HudSection*` or
## `HudSegmentButton` variation on `HudPanelTheme.tres` and carries no style or colour override
## of its own.
##
## Mounted on its own rather than inside the battle, so a variation that went missing from the
## theme or a page that styled itself again fails here without the board.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"
const VARIATIONS: Dictionary = {
	"HudSectionBand": "PanelContainer",
	"HudSectionLabel": "Label",
	"HudRowCaption": "Label",
	"HudRowReadout": "Label",
	"HudRowControl": "Button",
	"HudRowStepButton": "HudRowControl",
	"HudRowCheck": "CheckBox",
	"HudRowDropdown": "Button",
	"HudSegmentButton": "Button",
}


func test_every_row_variation_is_in_the_theme() -> void:
	for variation: String in VARIATIONS:
		assert_str(str(HUD_THEME.get_type_variation_base(variation))).override_failure_message(
			"`%s` is missing from HudPanelTheme.tres" % variation
		).is_equal(VARIATIONS[variation])


func test_the_live_pages_wear_the_row_variations() -> void:
	var popup: SettingsPopup = await _mount()
	if popup == null:
		return
	var dropdown: CanvasDropdown = popup.general_view.language_dropdown
	assert_bool(dropdown.theme_type_variation == &"HudRowDropdown").is_true()
	assert_bool(dropdown.has_theme_stylebox_override("normal")).is_false()
	assert_int(dropdown.mouse_default_cursor_shape).is_equal(Control.CURSOR_POINTING_HAND)
	var stop: Button = popup.general_view.speed_buttons[0]
	assert_bool(stop.theme_type_variation == &"HudSegmentButton").is_true()
	assert_bool(stop.has_theme_stylebox_override("normal")).is_false()
	assert_bool(stop.has_theme_color_override("font_pressed_color")).is_false()
	var check: CheckBox = popup.accessibility_view.high_contrast_check
	assert_bool(check.theme_type_variation == &"HudRowCheck").is_true()
	assert_bool(check.has_theme_stylebox_override("normal")).is_false()
	var step: Button = popup.graphics_view.vsync_prev
	assert_bool(step.theme_type_variation == &"HudRowStepButton").is_true()
	assert_bool(step.has_theme_stylebox_override("normal")).is_false()
	assert_bool(step.has_theme_font_size_override("font_size")).is_false()
	var readout: Label = popup.accessibility_view.intensity_readout
	assert_bool(readout.theme_type_variation == &"HudRowReadout").is_true()
	assert_bool(readout.has_theme_color_override("font_color")).is_false()
	var caption: Label = _label_with_text(popup.accessibility_view, "Correction Strength")
	assert_object(caption).is_not_null()
	if caption == null:
		return
	assert_bool(caption.theme_type_variation == &"HudRowCaption").is_true()
	assert_bool(caption.has_theme_color_override("font_color")).is_false()


func test_every_section_band_comes_from_the_theme() -> void:
	var popup: SettingsPopup = await _mount()
	if popup == null:
		return
	var band: PanelContainer = popup.accessibility_view.find_child(
		"SectionVision", false, false
	) as PanelContainer
	assert_object(band).is_not_null()
	if band == null:
		return
	assert_bool(band.theme_type_variation == &"HudSectionBand").is_true()
	assert_bool(band.has_theme_stylebox_override("panel")).is_false()
	var label: Label = band.get_child(0) as Label
	assert_object(label).is_not_null()
	if label == null:
		return
	assert_bool(label.theme_type_variation == &"HudSectionLabel").is_true()
	assert_bool(label.has_theme_font_size_override("font_size")).is_false()


func test_a_live_row_control_resolves_its_box_through_the_theme() -> void:
	var popup: SettingsPopup = await _mount()
	if popup == null:
		return
	var check: CheckBox = popup.accessibility_view.high_contrast_check
	var box: StyleBoxFlat = check.get_theme_stylebox("normal") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_that(box.bg_color).is_equal(UiPalette.KEYCAP_BG)
	assert_that(box.border_color).is_equal(UiPalette.KEYCAP_BORDER)
	var step: Button = popup.graphics_view.vsync_prev
	var step_box: StyleBoxFlat = step.get_theme_stylebox("normal") as StyleBoxFlat
	assert_object(step_box).is_not_null()
	if step_box != null:
		assert_that(step_box.bg_color).is_equal(UiPalette.KEYCAP_BG)
		assert_that(step_box.border_color).is_equal(UiPalette.KEYCAP_BORDER)
	assert_int(step.get_theme_font_size("font_size")).is_equal(12)


func test_the_display_revert_dialog_wears_the_theme() -> void:
	var dialog: DisplayRevertDialog = DisplayRevertDialog.new()
	add_child(dialog)
	auto_free(dialog)
	assert_object(dialog.theme).is_not_null()
	for button: Button in [dialog.revert_button, dialog.keep_button]:
		assert_bool(button.theme_type_variation == &"HudRowControl").is_true()
		assert_bool(button.has_theme_stylebox_override("normal")).is_false()
		var box: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
		assert_object(box).is_not_null()
		if box == null:
			continue
		assert_that(box.bg_color).is_equal(UiPalette.KEYCAP_BG)


func _mount() -> SettingsPopup:
	var packed: PackedScene = load(POPUP_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var popup: SettingsPopup = packed.instantiate() as SettingsPopup
	add_child(popup)
	auto_free(popup)
	await get_tree().process_frame
	return popup


func _label_with_text(root: Node, text: String) -> Label:
	for node: Node in root.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null and label.text == text:
			return label
	return null
