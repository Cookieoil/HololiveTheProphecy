class_name AllyKitHitTestTest
extends GdUnitTestSuite
## Locks down which board click opens an ally's kit: the unit under the point, and only when the
## engine's own hit test says that unit is what the pointer is actually on.
##
## The second half is the one worth a suite. A click that lands on a popup or a card in front of
## an ally still arrives as a click on the ally's coordinates, so a reader that only measured
## rectangles would open a panel behind whatever the player was really aiming at.
##
## The third half is the click zone itself: the face, not the widget. A `UnitUI` is a tall column
## holding a badge strip, an intent line, the HP readout and the face, so a widget-wide test made
## a click on the health bar - or on the empty sky above it - count as a click on the unit.

const UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"

#region Helpers
func _ally_ui(x: float, y: float, width: float = 80.0, height: float = 110.0) -> UnitUI:
	var ui: UnitUI = auto_free(UnitUI.new())
	var data: UnitData = UnitData.new()
	data.display_name = "Coach"
	var unit: Unit = auto_free(Unit.new(data))
	ui.unit = unit
	ui.position = Vector2(x, y)
	ui.size = Vector2(width, height)
	return ui

func _enemy_ui(x: float, y: float, width: float = 80.0, height: float = 110.0) -> UnitUI:
	var ui: UnitUI = auto_free(UnitUI.new())
	var data: UnitData = UnitData.new()
	data.display_name = "Slime"
	data.is_enemy = true
	var unit: Unit = auto_free(Unit.new(data))
	ui.unit = unit
	ui.position = Vector2(x, y)
	ui.size = Vector2(width, height)
	return ui


# MOUNT: the shipped scene, so its face, rail and badge strip have real rects.
func _mounted(is_enemy: bool) -> UnitUI:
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
	var data: UnitData = UnitData.new()
	data.display_name = "Slime" if is_enemy else "Coach"
	data.is_enemy = is_enemy
	var unit: Unit = auto_free(Unit.new(data))
	ui.setup(unit, null)
	return ui


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame
#endregion


#region Finding the unit
func test_no_ally_under_a_point_reads_as_nothing() -> void:
	var units: Dictionary[Unit, UnitUI] = {}
	assert_object(AllyKitHitTest.ally_under(units, Vector2(10.0, 10.0))).is_null()


func test_the_ally_whose_rect_holds_the_point_is_the_one_returned() -> void:
	var ui: UnitUI = _ally_ui(100.0, 200.0)
	var units: Dictionary[Unit, UnitUI] = {ui.unit: ui}
	assert_object(AllyKitHitTest.ally_under(units, Vector2(140.0, 250.0))).is_same(ui)
	assert_object(AllyKitHitTest.ally_under(units, Vector2(99.0, 250.0))).is_null()
	assert_object(AllyKitHitTest.ally_under(units, Vector2(140.0, 311.0))).is_null()
#endregion


#region Whether the click is aimed at it
func test_a_click_lands_on_the_unit_itself_or_on_anything_it_draws() -> void:
	var ui: UnitUI = _ally_ui(0.0, 0.0)
	var label: Control = auto_free(Control.new())
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	ui.add_child(label)
	assert_bool(AllyKitHitTest.is_aimed_at(ui, ui)).is_true()
	assert_bool(AllyKitHitTest.is_aimed_at(ui, label)).is_true()


func test_a_click_on_anything_else_is_not_aimed_at_the_unit() -> void:
	var ui: UnitUI = _ally_ui(0.0, 0.0)
	var popup: Control = auto_free(Control.new())
	assert_bool(AllyKitHitTest.is_aimed_at(ui, popup)).is_false()
	assert_bool(AllyKitHitTest.is_aimed_at(ui, null)).is_false()
	assert_bool(AllyKitHitTest.is_aimed_at(null, ui)).is_false()
#endregion


#region Finding either side
func test_no_unit_under_a_point_reads_as_nothing() -> void:
	var units: Dictionary[Unit, UnitUI] = {}
	assert_object(AllyKitHitTest.unit_under(units, Vector2(10.0, 10.0))).is_null()


func test_an_enemy_rect_holds_the_point_for_the_inspector() -> void:
	var ui: UnitUI = _enemy_ui(300.0, 120.0)
	var units: Dictionary[Unit, UnitUI] = {ui.unit: ui}
	assert_object(AllyKitHitTest.unit_under(units, Vector2(340.0, 150.0))).is_same(ui)
	assert_object(AllyKitHitTest.unit_under(units, Vector2(299.0, 150.0))).is_null()
	assert_object(AllyKitHitTest.ally_under(units, Vector2(340.0, 150.0))).is_null()


func test_a_dead_unit_still_owning_its_rect_is_not_under_the_point() -> void:
	var ui: UnitUI = _enemy_ui(0.0, 0.0)
	ui.unit.current_hp = 0
	var units: Dictionary[Unit, UnitUI] = {ui.unit: ui}
	assert_object(AllyKitHitTest.unit_under(units, Vector2(20.0, 20.0))).is_null()
#endregion


#region The click zone is the face
## A click reaches a unit on its face and nowhere else: the badge strip and the HP readout above
## the art are the board, so a click there closes a frame instead of opening one.
func test_a_click_reaches_the_unit_only_on_its_face() -> void:
	var ui: UnitUI = _mounted(false)
	if ui == null:
		return
	await _frames(2)
	var widget: Rect2 = ui.get_global_rect()
	var face: Rect2 = AllyKitHitTest.hit_rect(ui)
	assert_bool(face.size.x > 0.0).is_true()
	assert_bool(widget.grow(1.0).encloses(face)).is_true()
	assert_float(face.size.y).is_less(widget.size.y)
	var units: Dictionary[Unit, UnitUI] = {ui.unit: ui}
	assert_object(AllyKitHitTest.unit_under(units, face.get_center())).is_same(ui)
	assert_object(AllyKitHitTest.ally_under(units, face.get_center())).is_same(ui)
	var rail: Vector2 = ui.health_shield_container.get_global_rect().get_center()
	assert_bool(face.has_point(rail)).is_false()
	assert_object(AllyKitHitTest.unit_under(units, rail)).is_null()
	assert_object(AllyKitHitTest.ally_under(units, rail)).is_null()


## The empty column above the face is not the unit either, and the frame still anchors to the
## wider well the face sits in: narrowing the click zone never moved where the frame docks.
func test_the_sky_above_the_face_is_not_the_unit() -> void:
	var ui: UnitUI = _mounted(true)
	if ui == null:
		return
	await _frames(2)
	var face: Rect2 = AllyKitHitTest.hit_rect(ui)
	var sky: Vector2 = Vector2(face.get_center().x, ui.get_global_rect().position.y + 2.0)
	assert_bool(face.has_point(sky)).is_false()
	var units: Dictionary[Unit, UnitUI] = {ui.unit: ui}
	assert_object(AllyKitHitTest.unit_under(units, sky)).is_null()
	assert_float(AllyKitHitTest.body_rect(ui).size.y).is_greater(face.size.y)


## A widget with no scene behind it keeps the behaviour it had before the zone was narrowed:
## the fallback is the frame's own rect, so a headless unit still answers its own clicks.
func test_a_widget_with_no_face_falls_back_to_its_own_rect() -> void:
	var ui: UnitUI = _ally_ui(100.0, 200.0)
	assert_vector(AllyKitHitTest.hit_rect(ui).size).is_equal(Vector2(80.0, 110.0))
	var units: Dictionary[Unit, UnitUI] = {ui.unit: ui}
	assert_object(AllyKitHitTest.ally_under(units, Vector2(140.0, 250.0))).is_same(ui)
#endregion

