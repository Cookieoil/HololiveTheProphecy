class_name AllyKitHitTestTest
extends GdUnitTestSuite
## Locks down which board click opens an ally's kit: the unit under the point, and only when the
## engine's own hit test says that unit is what the pointer is actually on.
##
## The second half is the one worth a suite. A click that lands on a popup or a card in front of
## an ally still arrives as a click on the ally's coordinates, so a reader that only measured
## rectangles would open a panel behind whatever the player was really aiming at.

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

