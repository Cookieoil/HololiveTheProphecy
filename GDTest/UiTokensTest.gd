class_name UiTokensTest
extends GdUnitTestSuite
## Pins the two UI tables so the promise each one makes in prose cannot drift: the band order
## `UiLayers` documents, the scene-owned CanvasLayers that have to match it, and the
## palette aliases the older widgets still carry for `GDTest/`.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const OVERLAY_SCENE_PATH: String = "res://Scenes/HUD/BattleOverlayController.tscn"
const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")


func test_the_band_table_is_strictly_ordered() -> void:
	var bands: Array[int] = [
		UiLayers.STAGE_BACK,
		UiLayers.STAGE_FORE,
		UiLayers.HUD,
		UiLayers.MOXIE_RAILS,
		UiLayers.SKILL_TOOLTIP,
		UiLayers.DEBUG_PALETTE,
		UiLayers.COMBAT_WINDOW,
		UiLayers.SETTINGS,
		UiLayers.RESUME_OFFER,
		UiLayers.SETTINGS_DROPDOWN,
		UiLayers.RESULT_CUTSCENE,
		UiLayers.CONSENT_GATE,
		UiLayers.HUD_TOOLTIP,
		UiLayers.COLORBLIND_FILTER,
		UiLayers.CARD_DRAG_RETURN,
	]
	for index: int in range(1, bands.size()):
		assert_int(bands[index]).is_greater(bands[index - 1])


func test_the_scene_layers_match_the_band_table() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: Node = auto_free(packed.instantiate())
	assert_int((scene.get_node("HUD") as CanvasLayer).layer).is_equal(UiLayers.HUD)
	assert_int((scene.get_node("DebugLayer") as CanvasLayer).layer).is_equal(UiLayers.DEBUG_PALETTE)
	assert_int(
		(scene.get_node("HudTooltipLayer") as CanvasLayer).layer
	).is_equal(UiLayers.HUD_TOOLTIP)
	assert_int((scene.get_node("SettingsLayer") as CanvasLayer).layer).is_equal(UiLayers.SETTINGS)
	assert_int((scene.get_node("ResultLayer") as CanvasLayer).layer).is_equal(UiLayers.RESULT_CUTSCENE)


func test_the_overlay_scene_layers_match_the_band_table() -> void:
	var packed: PackedScene = load(OVERLAY_SCENE_PATH) as PackedScene
	var overlay: Node = auto_free(packed.instantiate())
	var rails_layer: CanvasLayer = overlay.get_node("MoxieRailsLayer") as CanvasLayer
	var tooltip_layer: CanvasLayer = overlay.get_node("TooltipLayer") as CanvasLayer
	assert_int(rails_layer.layer).is_equal(UiLayers.MOXIE_RAILS)
	assert_int(tooltip_layer.layer).is_equal(UiLayers.SKILL_TOOLTIP)


func test_the_debug_palette_aliases_match_the_table() -> void:
	assert_that(DebugMenuPopup.PANEL_BG).is_equal(UiPalette.PANEL_BG)
	assert_that(DebugMenuPopup.PANEL_BORDER).is_equal(UiPalette.PANEL_BORDER)
	assert_that(DebugMenuPopup.TITLE_COLOR).is_equal(UiPalette.TITLE_COLOR)
	assert_that(DebugMenuPopup.SECTION_COLOR).is_equal(UiPalette.SECTION_COLOR)
	assert_that(DebugMenuPopup.READOUT_COLOR).is_equal(UiPalette.READOUT_COLOR)
	assert_that(DebugMenuPopup.OVERFLOW_COLOR).is_equal(UiPalette.OVERFLOW_COLOR)
	assert_that(DebugMenuPopup.READY_COLOR).is_equal(UiPalette.READY_COLOR)
	assert_that(DebugMenuPopup.LOCKED_COLOR).is_equal(UiPalette.LOCKED_COLOR)


func test_the_hotkeys_aliases_match_the_table() -> void:
	assert_that(HotkeysTabView.KEYCAP_BG).is_equal(UiPalette.KEYCAP_BG)
	assert_that(HotkeysTabView.KEYCAP_HOVER_BG).is_equal(UiPalette.KEYCAP_HOVER_BG)
	assert_that(HotkeysTabView.KEYCAP_PRESSED_BG).is_equal(UiPalette.KEYCAP_PRESSED_BG)
	assert_that(HotkeysTabView.KEYCAP_BORDER).is_equal(UiPalette.KEYCAP_BORDER)
	assert_that(HotkeysTabView.KEYCAP_ACTIVE_BORDER).is_equal(UiPalette.KEYCAP_ACTIVE_BORDER)
	assert_that(HotkeysTabView.BOLT_ON_BG).is_equal(UiPalette.BOLT_ON_BG)
	assert_that(HotkeysTabView.BOLT_ON_BORDER).is_equal(UiPalette.BOLT_ON_BORDER)
	assert_that(HotkeysTabView.CAPTION_COLOR).is_equal(UiPalette.CAPTION_COLOR)
	assert_that(HotkeysTabView.QUICK_CAST_ON_COLOR).is_equal(UiPalette.QUICK_CAST_ON_COLOR)
	assert_that(HotkeysTabView.CAPTURE_COLOR).is_equal(UiPalette.CAPTURE_COLOR)


func test_the_tooltip_aliases_match_the_table() -> void:
	assert_that(HudTooltip.TITLE_COLOR).is_equal(UiPalette.TITLE_COLOR)
	assert_that(HudTooltip.BODY_COLOR).is_equal(UiPalette.READOUT_COLOR)


func test_the_row_variations_match_the_table() -> void:
	assert_that(HUD_THEME.get_color("font_color", "HudRowCaption")).is_equal(UiPalette.CAPTION_COLOR)
	assert_that(HUD_THEME.get_color("font_color", "HudRowReadout")).is_equal(UiPalette.READOUT_COLOR)
	assert_that(HUD_THEME.get_color("font_color", "HudSectionLabel")).is_equal(
		Color(0.74, 0.86, 0.97, 1)
	)
	var band: StyleBoxFlat = HUD_THEME.get_stylebox("panel", "HudSectionBand") as StyleBoxFlat
	assert_object(band).is_not_null()
	if band == null:
		return
	assert_that(band.bg_color).is_equal(UiPalette.SECTION_BG)
	assert_that(band.border_color).is_equal(UiPalette.KEYCAP_BORDER)


func test_the_row_controls_match_the_control_tokens() -> void:
	var fills: Dictionary = {
		"normal": UiPalette.KEYCAP_BG,
		"hover": UiPalette.KEYCAP_HOVER_BG,
		"pressed": UiPalette.KEYCAP_PRESSED_BG,
		"hover_pressed": UiPalette.KEYCAP_PRESSED_BG,
		"disabled": UiPalette.KEYCAP_DISABLED_BG,
	}
	var edges: Dictionary = {
		"normal": UiPalette.KEYCAP_BORDER,
		"hover": UiPalette.KEYCAP_ACTIVE_BORDER,
		"pressed": UiPalette.KEYCAP_ACTIVE_BORDER,
		"hover_pressed": UiPalette.KEYCAP_ACTIVE_BORDER,
		"disabled": UiPalette.KEYCAP_DISABLED_BORDER,
	}
	_assert_states("HudRowControl", fills, edges, 4.0)
	_assert_states("HudRowCheck", fills, edges, 4.0)
	_assert_states("HudRowDropdown", fills, edges, 16.0)


func test_the_segment_button_matches_the_quick_cast_chip() -> void:
	var fills: Dictionary = {
		"normal": UiPalette.KEYCAP_BG,
		"hover": UiPalette.KEYCAP_HOVER_BG,
		"pressed": UiPalette.BOLT_ON_BG,
		"hover_pressed": UiPalette.BOLT_ON_BG,
		"disabled": UiPalette.KEYCAP_DISABLED_BG,
	}
	var edges: Dictionary = {
		"normal": UiPalette.KEYCAP_BORDER,
		"hover": UiPalette.KEYCAP_ACTIVE_BORDER,
		"pressed": UiPalette.BOLT_ON_BORDER,
		"hover_pressed": UiPalette.BOLT_ON_BORDER,
		"disabled": UiPalette.KEYCAP_DISABLED_BORDER,
	}
	_assert_states("HudSegmentButton", fills, edges, 4.0)
	for state: String in ["font_color", "font_disabled_color"]:
		assert_that(HUD_THEME.get_color(state, "HudSegmentButton")).is_equal(UiPalette.CAPTION_COLOR)
	for state: String in ["font_hover_color", "font_focus_color"]:
		assert_that(HUD_THEME.get_color(state, "HudSegmentButton")).is_equal(UiPalette.READOUT_COLOR)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		assert_that(HUD_THEME.get_color(state, "HudSegmentButton")).is_equal(
			UiPalette.QUICK_CAST_ON_COLOR
		)


func test_the_hud_theme_disabled_box_matches_the_table() -> void:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox(&"disabled", &"HudButton") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_that(box.bg_color).is_equal(UiPalette.KEYCAP_DISABLED_BG)
	assert_that(box.border_color).is_equal(UiPalette.KEYCAP_DISABLED_BORDER)


func _assert_states(
	variation: String, fills: Dictionary, edges: Dictionary, right_margin: float
) -> void:
	for state: String in fills:
		var box: StyleBoxFlat = HUD_THEME.get_stylebox(state, variation) as StyleBoxFlat
		assert_object(box).is_not_null()
		if box == null:
			continue
		assert_that(box.bg_color).is_equal(fills[state])
		assert_that(box.border_color).is_equal(edges[state])
		assert_float(box.get_content_margin(SIDE_RIGHT)).is_equal_approx(right_margin, 0.01)
