class_name BattleSceneStyleTest
extends GdUnitTestSuite
## Locks the battle scene's furniture to its scene and the shared HUD theme: the top bar, the
## hand bar and the message log wear `HudPanelTheme.tres`, the four `Hud*` variations carry the
## numbers the scene used to override inline, the settings layer and the result cutscene layer
## are scene nodes, and every value the script binds is a `unique_name_in_owner` node.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const GENERAL_DIR: String = "user://_battle_scene_style"

const STAT_VALUES: Array[String] = [
	"HUD/TopBar/Margin/HBox/LeftGroup/WaveStat/WaveValue",
	"HUD/TopBar/Margin/HBox/LeftGroup/DiceStat/DiceValue",
	"HUD/TopBar/Margin/HBox/CenterGroup/ActionsStat/ActionsValue",
	"HUD/TopBar/Margin/HBox/CenterGroup/MergesStat/MergesValue",
	"HUD/TopBar/Margin/HBox/CenterGroup/DeckStat/DeckValue",
	"HUD/TopBar/Margin/HBox/CenterGroup/DiscardStat/DiscardValue",
]


#region Helpers
func _mount() -> BattleScene:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	assert_object(scene).is_not_null()
	if scene == null:
		return null
	scene.language_settings_path_override = GENERAL_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	return scene
#endregion


#region Theme variations
## The three HUD roots wear the shared theme, so a descendant resolves a variation through it.
func test_the_hud_roots_wear_the_shared_theme() -> void:
	var scene: BattleScene = _mount()
	if scene == null:
		return
	for path: String in ["HUD/TopBar", "HUD/HandBar", "HUD/MessageLog"]:
		var control: Control = scene.get_node_or_null(path) as Control
		assert_object(control).is_not_null()
		if control == null:
			continue
		assert_object(control.theme).is_same(HUD_THEME)


## Every inline chrome override became a variation on the node it used to sit on.
func test_the_chrome_variations_sit_on_the_hud_nodes() -> void:
	var scene: BattleScene = _mount()
	if scene == null:
		return
	var variations: Dictionary = {
		"HUD/TopBar/Margin/HBox/RightGroup/SettingsButton": &"HudIconButton",
		"HUD/HandBar/MarginContainer/VBox/CardsBracketHeader/CardsTitle": &"HudHandTitle",
		"HUD/MessageLog": &"HudMessageLog",
	}
	for path: String in variations:
		var node: Control = scene.get_node_or_null(path) as Control
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.theme_type_variation == variations[path]).is_true()
	for path: String in STAT_VALUES:
		var label: Control = scene.get_node_or_null(path) as Control
		assert_object(label).is_not_null()
		if label == null:
			continue
		assert_bool(label.theme_type_variation == &"HudStatValue").is_true()
#endregion


#region Theme numbers
## The theme carries the exact numbers the scene used to override inline.
func test_the_theme_carries_the_retired_override_values() -> void:
	assert_int(HUD_THEME.get_font_size("font_size", "HudStatValue")).is_equal(22)
	assert_int(HUD_THEME.get_font_size("font_size", "HudHandTitle")).is_equal(15)
	assert_int(HUD_THEME.get_font_size("normal_font_size", "HudMessageLog")).is_equal(18)
	assert_bool(
		HUD_THEME.get_color("font_color", "HudHandTitle").is_equal_approx(
			Color(0.85, 0.88, 0.92, 0.9)
		)
	).is_true()


## The icon button still draws no button chrome on any of its four states.
func test_the_icon_button_styles_are_all_empty() -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box: StyleBox = HUD_THEME.get_stylebox(state, "HudIconButton")
		assert_object(box).is_not_null()
		assert_object(box as StyleBoxEmpty).is_not_null()
#endregion



#region Scene furniture
## The settings layer and the result cutscene layer are scene nodes, at the layers `UiLayers`
## documents.
func test_the_scene_owns_the_settings_and_result_layers() -> void:
	var scene: BattleScene = _mount()
	if scene == null:
		return
	assert_object(scene.settings_layer).is_same(scene.get_node_or_null("%SettingsLayer"))
	assert_int(scene.settings_layer.layer).is_equal(UiLayers.SETTINGS)
	assert_object(scene.settings_popup).is_same(scene.get_node_or_null("%SettingsPopup"))
	assert_object(scene.settings_layer.get_node_or_null("SettingsPopup")).is_same(scene.settings_popup)
	assert_bool(scene.settings_popup.visible).is_false()
	assert_object(scene.result_layer).is_same(scene.get_node_or_null("%ResultLayer"))
	assert_int(scene.result_layer.layer).is_equal(UiLayers.RESULT_CUTSCENE)
	assert_object(scene.result_back_buffer).is_same(scene.get_node_or_null("%ResultBackBuffer"))
	assert_bool(
		scene.result_back_buffer.copy_mode == BackBufferCopy.COPY_MODE_VIEWPORT
	).is_true()
	assert_object(scene.result_overlay).is_same(scene.get_node_or_null("%BattleResultOverlay"))
	assert_object(scene.result_layer.get_node_or_null("BattleResultOverlay")).is_same(scene.result_overlay)
	assert_bool(scene.result_overlay.visible).is_false()
#endregion


#region Bindings
## Every `%Name` the script reads resolves to a node the scene marks unique, so a rename cannot
## leave the scene holding a null handle.
func test_every_bound_node_is_a_unique_name() -> void:
	var scene: BattleScene = _mount()
	if scene == null:
		return
	var bound: Dictionary = {
		"HandBar": scene.hand_bar,
		"AlliesRow": scene.allies_container,
		"EnemiesRow": scene.enemies_container,
		"BattleOverlay": scene.battle_overlay,
		"WaveValue": scene.wave_value_label,
		"DiceValue": scene.dice_value_label,
		"ActionsValue": scene.actions_value_label,
		"MergesValue": scene.merges_value_label,
		"DeckValue": scene.deck_value_label,
		"DiscardValue": scene.discard_value_label,
		"ConvertButton": scene.convert_button,
		"EndTurnButton": scene.end_turn_button,
		"SettingsButton": scene.settings_button,
		"MessageLog": scene.log_label,
		"DebugLayer": scene.debug_layer,
		"DebugButton": scene.debug_button,
		"SettingsLayer": scene.settings_layer,
		"SettingsPopup": scene.settings_popup,
		"ResultLayer": scene.result_layer,
		"ResultBackBuffer": scene.result_back_buffer,
		"BattleResultOverlay": scene.result_overlay,
	}
	for unique_name: String in bound:
		var node: Node = scene.get_node_or_null("%" + unique_name)
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.unique_name_in_owner).is_true()
		assert_object(bound[unique_name]).is_same(node)
#endregion
