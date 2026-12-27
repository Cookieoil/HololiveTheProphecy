class_name UnitUIStyleTest
extends GdUnitTestSuite
## Locks the unit widget's furniture to its scene and the shared HUD theme: the oval body, the
## hover glow and the intent badge are `HudUnit*` variations on `HudPanelTheme.tres`, the scene
## owns the tree through `%Name` binds, and the retired code factories are gone rather than
## duplicated.
##
## Nothing here boots a battle - the widget is mounted on its own - so a variation, a corner
## radius or a unique name cannot drift back into code silently.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"
const SPRITE_PATH: String = "VBox/OvalBody/BodyVBox/CharacterSprite"


#region Helpers
func _retired_glow_style() -> StyleBoxFlat:
	var glow_style: StyleBoxFlat = StyleBoxFlat.new()
	glow_style.bg_color = Color(1.0, 1.0, 1.0, 0.05)
	glow_style.border_width_left = 2
	glow_style.border_width_top = 2
	glow_style.border_width_right = 2
	glow_style.border_width_bottom = 2
	glow_style.border_color = Color(1.0, 0.9, 0.4, 0.95)
	glow_style.corner_radius_top_left = 8
	glow_style.corner_radius_top_right = 8
	glow_style.corner_radius_bottom_left = 8
	glow_style.corner_radius_bottom_right = 8
	return glow_style


func _mount() -> UnitUI:
	var packed: PackedScene = load(UNIT_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var ui: UnitUI = packed.instantiate() as UnitUI
	assert_object(ui).is_not_null()
	if ui == null:
		return null
	add_child(ui)
	auto_free(ui)
	return ui
#endregion


#region Theme variations
## The oval body still paints nothing: `_ready` used to hand it an empty box.
func test_the_unit_body_box_is_empty() -> void:
	var box: StyleBox = HUD_THEME.get_stylebox("panel", "HudUnitBody")
	assert_object(box).is_not_null()
	assert_object(box as StyleBoxEmpty).is_not_null()
	if box == null:
		return
	var reference: StyleBoxEmpty = StyleBoxEmpty.new()
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_float(box.get_content_margin(side)).is_equal_approx(
			reference.get_content_margin(side), 0.01
		)


## The glow keeps the numbers `_setup_glow_style` wrote while it lived in the script, margins
## included.
func test_the_hover_glow_matches_the_retired_factory() -> void:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox("panel", "HudUnitHoverGlow") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	var reference: StyleBoxFlat = _retired_glow_style()
	assert_bool(box.bg_color.is_equal_approx(reference.bg_color)).is_true()
	assert_bool(box.border_color.is_equal_approx(reference.border_color)).is_true()
	assert_int(box.border_width_left).is_equal(reference.border_width_left)
	assert_int(box.border_width_top).is_equal(reference.border_width_top)
	assert_int(box.border_width_right).is_equal(reference.border_width_right)
	assert_int(box.border_width_bottom).is_equal(reference.border_width_bottom)
	assert_int(box.corner_radius_top_left).is_equal(reference.corner_radius_top_left)
	assert_int(box.corner_radius_top_right).is_equal(reference.corner_radius_top_right)
	assert_int(box.corner_radius_bottom_left).is_equal(reference.corner_radius_bottom_left)
	assert_int(box.corner_radius_bottom_right).is_equal(reference.corner_radius_bottom_right)
	assert_int(box.shadow_size).is_equal(reference.shadow_size)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_float(box.get_content_margin(side)).is_equal_approx(
			reference.get_content_margin(side), 0.01
		)


## The badge box is empty too; its ink and outline stay in code because they follow the
## accessibility profile and the ult-warning flag.
func test_the_intent_badge_box_is_empty() -> void:
	var box: StyleBox = HUD_THEME.get_stylebox("normal", "HudUnitIntentBadge")
	assert_object(box).is_not_null()
	assert_object(box as StyleBoxEmpty).is_not_null()
#endregion


#region Scene furniture
## The mounted widget wears the shared theme and the three variations.
func test_the_scene_wears_the_unit_variations() -> void:
	var ui: UnitUI = _mount()
	if ui == null:
		return
	assert_object(ui.theme).is_same(HUD_THEME)
	var variations: Dictionary = {
		"VBox/OvalBody": &"HudUnitBody",
		"HoverGlow": &"HudUnitHoverGlow",
		"VBox/IntentLabel": &"HudUnitIntentBadge",
	}
	for path: String in variations:
		var node: Control = ui.get_node_or_null(path) as Control
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.theme_type_variation == variations[path]).is_true()


## The sprite path another suite pins by string survives the `%Name` conversion.
func test_the_scene_keeps_the_sprite_path() -> void:
	var ui: UnitUI = _mount()
	if ui == null:
		return
	assert_object(ui.get_node_or_null("VBox")).is_not_null()
	assert_object(ui.get_node_or_null("HoverGlow")).is_not_null()
	assert_object(ui.get_node_or_null(SPRITE_PATH)).is_not_null()


## Every descendant already ignores the mouse in the scene, so the deleted tree walk leaves the
## badge as the one control a pointer can reach.
func test_every_descendant_ignores_the_mouse_except_the_badge() -> void:
	var ui: UnitUI = _mount()
	if ui == null:
		return
	assert_int(ui.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_int(ui.intent_label.mouse_filter).is_equal(Control.MOUSE_FILTER_PASS)
	for node: Node in ui.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control == null or control == ui.intent_label:
			continue
		assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
#endregion


#region Bindings
## Every `%Name` the script reads resolves to a node the scene marks unique, so a rename cannot
## leave the widget holding a null handle.
func test_every_bound_node_is_a_unique_name() -> void:
	var ui: UnitUI = _mount()
	if ui == null:
		return
	var bound: Dictionary = {
		"VBox": ui.v_box,
		"IntentLabel": ui.intent_label,
		"StatusSection": ui.status_section,
		"StatusIconsGrid": ui.status_icons_grid,
		"SkillPreview": ui.skill_preview_box,
		"Skill1Row": ui.skill_1_row,
		"Skill1Icons": ui.skill_1_icons,
		"Skill2Row": ui.skill_2_row,
		"Skill2Icons": ui.skill_2_icons,
		"BarCanvas": ui.health_bar_canvas,
		"HealthShieldContainer": ui.health_shield_container,
		"HpReadout": ui.hp_readout,
		"HpLabel": ui.hp_label,
		"ShieldLabel": ui.shield_label,
		"OvalBody": ui.oval_body,
		"CharacterSprite": ui.sprite,
		"NameLabel": ui.name_label,
		"HoverGlow": ui.hover_glow,
	}
	for unique_name: String in bound:
		var node: Node = ui.get_node_or_null("%" + unique_name)
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.unique_name_in_owner).is_true()
		assert_object(bound[unique_name]).is_same(node)
#endregion
