class_name UnitHudReadabilityTest
extends GdUnitTestSuite
## Locks what a unit widget says without a hover: the `current/max` HP reading and the `+N`
## shield reading above the rail, the signed number a change pops off the portrait on the
## impact frame, and the tooltip payload - live count included - a status badge carries.
##
## Headless: the shipped unit scene is mounted on its own or in a fixed-height row, so no
## battle, no pointer and no snapshot runner is involved.

const UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"
const COMBAT_TEXT_LAYER: String = "CombatTextLayer"
const ROW_HEIGHT: float = 300.0


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


func _unit(max_hp: int = 100, is_ally: bool = false) -> Unit:
	var data: UnitData = UnitData.new()
	data.unit_id = "fixture"
	data.display_name = "Normal Enemy!"
	data.max_hp = max_hp
	data.is_enemy = not is_ally
	return Unit.new(data, 0)


func _mount(unit: Unit) -> UnitUI:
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
	ui.setup(unit, null)
	return ui


func _mount_in_row(unit: Unit, row_height: float) -> UnitUI:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = Vector2(300.0, row_height)
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(row)
	row.size = Vector2(300.0, row_height)
	auto_free(row)
	var packed: PackedScene = load(UNIT_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var ui: UnitUI = packed.instantiate() as UnitUI
	assert_object(ui).is_not_null()
	if ui == null:
		return null
	row.add_child(ui)
	ui.setup(unit, null)
	ui.set_staggered(false)
	return ui


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _popups(ui: UnitUI) -> Array[Control]:
	var popups: Array[Control] = []
	var layer: Node = ui.get_node_or_null(COMBAT_TEXT_LAYER)
	if layer == null:
		return popups
	for child: Node in layer.get_children():
		var popup: Control = child as Control
		if popup != null and not popup.is_queued_for_deletion():
			popups.append(popup)
	return popups


func _labels_of(popup: Control) -> Array[Label]:
	var labels: Array[Label] = []
	var own: Label = popup as Label
	if own != null:
		labels.append(own)
	for node: Node in popup.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			labels.append(label)
	return labels


func _combat_texts(ui: UnitUI) -> Array[String]:
	var texts: Array[String] = []
	for popup: Control in _popups(ui):
		for label: Label in _labels_of(popup):
			texts.append(label.text)
	return texts


func _font_size_of(ui: UnitUI, text: String) -> int:
	for popup: Control in _popups(ui):
		for label: Label in _labels_of(popup):
			if label.text == text:
				return label.get_theme_font_size("font_size")
	return 0


func _last_popup(ui: UnitUI) -> Control:
	var popups: Array[Control] = _popups(ui)
	if popups.is_empty():
		return null
	return popups[popups.size() - 1]


func _readings_overlap(ui: UnitUI) -> bool:
	if not ui.shield_label.visible:
		return false
	return ui.hp_label.get_global_rect().intersects(ui.shield_label.get_global_rect())


func _sits_inside(outer: Rect2, inner: Rect2) -> bool:
	# EDGE: Rect2.encloses is strict, so a reading that fills the bar's height needs the grow.
	return outer.grow(0.5).encloses(inner)


func _badge_rects(ui: UnitUI) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for child: Node in ui.status_icons_grid.get_children():
		var badge: Control = child as Control
		if badge != null and not badge.is_queued_for_deletion():
			rects.append(badge.get_global_rect())
	return rects


func _badge_row_count(rects: Array[Rect2]) -> int:
	var ys: Array[float] = []
	for rect: Rect2 in rects:
		var y: float = roundf(rect.position.y)
		if not ys.has(y):
			ys.append(y)
	return ys.size()


## The rail is a strip of pixels with no numbers on it, so the widget has to print the exact
## HP and shield a player is weighing a card against, and the shield reading is marked as an
## overlay (`+N`) rather than a second HP total.
func test_the_widget_prints_the_hp_and_shield_above_the_bar() -> void:
	var unit: Unit = _unit(60)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	await _frames(2)
	assert_str(ui.hp_label.text).is_equal("60/60")
	assert_bool(ui.shield_label.visible).is_false()
	var hp_rect: Rect2 = ui.hp_label.get_global_rect()
	assert_float(hp_rect.size.x).is_greater(20.0)

	unit.take_damage(12)
	await _frames(2)
	assert_str(ui.hp_label.text).is_equal("48/60")

	unit.gain_shield(15)
	await _frames(2)
	assert_bool(ui.shield_label.visible).is_true()
	assert_str(ui.shield_label.text).is_equal("+15")
	assert_bool(_readings_overlap(ui)).is_false()

	unit.take_damage(20)
	await _frames(2)
	assert_str(ui.hp_label.text).is_equal("43/60")
	assert_bool(ui.shield_label.visible).is_false()


## The row is a container, so a three-digit unit with a three-digit shield prints both
## readings inside the widget without one covering the other - the case a full-width centred
## label collided at. The row sits above the rail, so it can never be read over a fill.
func test_three_digit_readings_stay_inside_the_widget_without_touching() -> void:
	var unit: Unit = _unit(999)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	unit.gain_shield(999)
	await _frames(2)
	assert_str(ui.hp_label.text).is_equal("999/999")
	assert_str(ui.shield_label.text).is_equal("+999")
	assert_bool(_readings_overlap(ui)).is_false()

	var bar: Rect2 = ui.health_shield_container.get_global_rect()
	assert_bool(_sits_inside(bar, ui.hp_label.get_global_rect())).is_true()
	assert_bool(_sits_inside(bar, ui.shield_label.get_global_rect())).is_true()
	assert_bool(ui.hp_readout.get_global_rect().intersects(
		ui.health_bar_canvas.get_global_rect()
	)).is_false()
	assert_float(ui.hp_readout.get_global_rect().end.y).is_less_equal(
		ui.health_bar_canvas.get_global_rect().position.y
	)
	var ink_height: float = (
		ui.hp_label.get_combined_minimum_size().y - 2.0 * float(UnitHpReadout.OUTLINE_SIZE)
	)
	assert_float(ui.hp_readout.size.y).is_greater_equal(ink_height)


## The rail is 16px tall so both ink keylines, the bezel band and the fill each keep their pixel,
## and the reading still sits entirely above it.
func test_the_rail_has_room_for_the_bezelled_frame() -> void:
	var unit: Unit = _unit(60)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	await _frames(2)
	var rail: Rect2 = ui.health_bar_canvas.get_global_rect()
	assert_float(rail.size.y).is_equal_approx(16.0, 0.1)
	assert_float(ui.hp_readout.get_global_rect().end.y).is_less_equal(rail.position.y + 0.5)


## The roll description sits directly over the health bar with no empty status slot between
## them, and the status badges stack above the roll description instead.
func test_the_intent_sits_directly_above_the_health_bar_below_the_status_strip() -> void:
	var unit: Unit = _unit(60)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	await _frames(2)
	ui.show_intent("Roll 6: Skill 2 (even)", PackedStringArray())
	await _frames(2)
	var intent: Rect2 = ui.intent_label.get_global_rect()
	var health: Rect2 = ui.health_shield_container.get_global_rect()
	var oval: Rect2 = ui.oval_body.get_global_rect()
	assert_float(intent.end.y).is_less_equal(health.position.y + 0.5)
	assert_float(health.position.y - intent.end.y).is_less_equal(8.0)
	assert_float(health.end.y).is_less_equal(oval.position.y + 0.5)

	ui.set_manual_statuses([
		{"id": "gloom", "count": 3, "is_debuff": true},
		{"id": "regeneration", "count": 2, "is_debuff": false},
	])
	await _frames(2)
	var badges: Array[Rect2] = _badge_rects(ui)
	assert_int(badges.size()).is_equal(2)
	intent = ui.intent_label.get_global_rect()
	for badge: Rect2 in badges:
		assert_float(badge.end.y).is_less_equal(intent.position.y + 0.5)
		assert_float(intent.position.y - badge.end.y).is_less_equal(8.0)


## One badge row fills the slot reserved above the roll description, so a status appearing
## never nudges the health bar or portrait the player is aiming at.
func test_a_status_badge_row_does_not_shift_the_health_bar_or_portrait() -> void:
	var unit: Unit = _unit(60)
	var ui: UnitUI = _mount_in_row(unit, ROW_HEIGHT)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	await _frames(2)
	var health_before: Rect2 = ui.health_shield_container.get_global_rect()
	var oval_before: Rect2 = ui.oval_body.get_global_rect()
	ui.set_manual_statuses([{"id": "gloom", "count": 3, "is_debuff": true}])
	await _frames(2)
	assert_vector(ui.health_shield_container.get_global_rect().position).is_equal_approx(
		health_before.position, Vector2(0.5, 0.5)
	)
	assert_vector(ui.oval_body.get_global_rect().position).is_equal_approx(
		oval_before.position, Vector2(0.5, 0.5)
	)


## The board's status badges wear the HUD's square geometry: every chip, pill, rail and slab a
## player meets in this fight is square, so a rounded badge read as a different surface.
func test_a_status_badge_is_square() -> void:
	var ui: UnitUI = _mount(_unit(60))
	if ui == null:
		return
	await _frames(2)
	ui.set_manual_statuses([
		{"id": "gloom", "count": 3, "is_debuff": true},
		{"id": "regeneration", "count": 2, "is_debuff": false},
	])
	await _frames(2)
	var checked: int = 0
	for child: Node in ui.status_icons_grid.get_children():
		var badge: Control = child as Control
		if badge == null or badge.is_queued_for_deletion():
			continue
		var box: StyleBoxFlat = badge.get_theme_stylebox("panel") as StyleBoxFlat
		assert_object(box).is_not_null()
		if box == null:
			continue
		checked += 1
		assert_int(box.corner_radius_top_left).is_equal(UnitStatusStrip.BADGE_RADIUS)
		assert_int(box.corner_radius_top_right).is_equal(UnitStatusStrip.BADGE_RADIUS)
		assert_int(box.corner_radius_bottom_left).is_equal(UnitStatusStrip.BADGE_RADIUS)
		assert_int(box.corner_radius_bottom_right).is_equal(UnitStatusStrip.BADGE_RADIUS)
	assert_int(checked).is_equal(2)


## Allies have no roll description, so their badge row sits directly over the health bar
## and their health bar and portrait share the enemy row's baseline.
func test_ally_badges_sit_directly_above_the_health_bar_at_the_enemy_baseline() -> void:
	var enemy_ui: UnitUI = _mount_in_row(_unit(60), ROW_HEIGHT)
	var ally_ui: UnitUI = _mount_in_row(_unit(60, true), ROW_HEIGHT)
	assert_object(enemy_ui).is_not_null()
	assert_object(ally_ui).is_not_null()
	if enemy_ui == null or ally_ui == null:
		return
	await _frames(2)
	assert_bool(ally_ui.intent_label.visible).is_false()
	assert_vector(ally_ui.health_shield_container.get_global_rect().position).is_equal_approx(
		enemy_ui.health_shield_container.get_global_rect().position, Vector2(0.5, 0.5)
	)
	assert_vector(ally_ui.oval_body.get_global_rect().position).is_equal_approx(
		enemy_ui.oval_body.get_global_rect().position, Vector2(0.5, 0.5)
	)
	ally_ui.set_manual_statuses([{"id": "regeneration", "count": 2, "is_debuff": false}])
	await _frames(2)
	var badges: Array[Rect2] = _badge_rects(ally_ui)
	assert_int(badges.size()).is_equal(1)
	if badges.size() != 1:
		return
	var health_top: float = ally_ui.health_shield_container.get_global_rect().position.y
	assert_float(badges[0].end.y).is_less_equal(health_top + 0.5)
	assert_float(health_top - badges[0].end.y).is_less_equal(8.0)


## Overhead content past the reserved slot (a second badge row or a wrapped roll description)
## grows upward so the health bar and portrait stay pinned inside the row.
func test_overflowing_overhead_content_grows_upward_above_a_pinned_health_bar() -> void:
	var ui: UnitUI = _mount_in_row(_unit(60), ROW_HEIGHT)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	await _frames(2)
	ui.show_intent("Roll 6: Skill 2 (even)", PackedStringArray())
	await _frames(2)
	var health_before: Vector2 = ui.health_shield_container.get_global_rect().position
	var oval_before: Vector2 = ui.oval_body.get_global_rect().position
	ui.set_manual_statuses([
		{"id": "gloom", "count": 3, "is_debuff": true},
		{"id": "regeneration", "count": 2, "is_debuff": false},
		{"id": "burn", "count": 1, "is_debuff": true},
		{"id": "slow", "count": 1, "is_debuff": true},
		{"id": "ward", "count": 2, "is_debuff": false},
	])
	await _frames(2)
	var badges: Array[Rect2] = _badge_rects(ui)
	assert_int(badges.size()).is_equal(5)
	assert_int(_badge_row_count(badges)).is_equal(2)
	assert_vector(ui.health_shield_container.get_global_rect().position).is_equal_approx(
		health_before, Vector2(0.5, 0.5)
	)
	assert_vector(ui.oval_body.get_global_rect().position).is_equal_approx(
		oval_before, Vector2(0.5, 0.5)
	)
	ui.intent_label.text = "Roll 6: a longer localized enemy intent line that wraps"
	await _frames(2)
	assert_int(ui.intent_label.get_line_count()).is_greater_equal(2)
	assert_vector(ui.health_shield_container.get_global_rect().position).is_equal_approx(
		health_before, Vector2(0.5, 0.5)
	)
	assert_vector(ui.oval_body.get_global_rect().position).is_equal_approx(
		oval_before, Vector2(0.5, 0.5)
	)


## The shield popup's glyph is an authored texture the Inspector can swap, never a pixel mask
## drawn in code: the hand-drawn set (#5) replaces it by pointing this export at the new asset.
func test_the_shield_popup_carries_an_authored_icon() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	unit.gain_shield(5)
	await _frames(2)
	var glyph: TextureRect = null
	for popup: Control in _popups(ui):
		var found: Array[Node] = popup.find_children("*", "TextureRect", true, false)
		if not found.is_empty():
			glyph = found[0] as TextureRect
	assert_object(glyph).is_not_null()
	if glyph == null:
		return
	assert_object(glyph.texture).is_not_null()
	if glyph.texture == null:
		return
	assert_str(glyph.texture.resource_path).is_equal(ui.shield_icon.resource_path)
	assert_bool(glyph.texture.resource_path.begins_with("res://")).is_true()


## The reading leads and the glyph trails it - `+6[shield]`, never `[shield]+6`. The row is a
## plain HBoxContainer, so the child order is the only thing that decides which side it lands on.
func test_a_shield_popup_prints_the_number_before_its_glyph() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	unit.gain_shield(6)
	await _frames(2)
	var gain: Control = _last_popup(ui)
	assert_object(gain).is_not_null()
	if gain == null:
		return
	assert_str(gain.get_child(0).name).is_equal("Number")
	assert_str(gain.get_child(1).name).is_equal("ShieldGlyph")
	var number: Label = gain.get_child(0) as Label
	var glyph: TextureRect = gain.get_child(1) as TextureRect
	assert_object(number).is_not_null()
	assert_object(glyph).is_not_null()
	if number == null or glyph == null:
		return
	assert_float(number.get_global_rect().end.x).is_less_equal(glyph.get_global_rect().position.x)

	unit.reduce_shield(6)
	await _frames(2)
	var loss: Control = _last_popup(ui)
	assert_object(loss).is_not_null()
	if loss == null:
		return
	assert_str(loss.get_child(0).name).is_equal("Number")
	assert_str(loss.get_child(1).name).is_equal("ShieldGlyph")


## A bound unit starts silent - no popup for the numbers it spawned with - and then every
## change pops one signed number, shield readings carrying the shield glyph beside the value.
func test_a_hp_or_shield_change_pops_a_signed_number() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	assert_array(_combat_texts(ui)).is_empty()

	unit.take_damage(7)
	await _frames(2)
	assert_array(_combat_texts(ui)).contains(["-7"])

	unit.gain_shield(4)
	await _frames(1)
	assert_array(_combat_texts(ui)).contains(["+4"])
	unit.heal(5)
	await _frames(1)
	assert_array(_combat_texts(ui)).contains(["+5"])

	var glyphs: int = 0
	for popup: Control in _popups(ui):
		if popup.find_children("*", "TextureRect", true, false).size() > 0:
			glyphs += 1
	assert_int(glyphs).is_equal(1)


## A hit is withheld until the sprite's reaction delay elapses, so the readout and the popped
## number both wait for the impact frame instead of spoiling the hit before it connects.
func test_a_hit_readout_and_popup_wait_for_the_impact_frame() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	ui.hit_flash_delay = 0.35
	unit.take_damage(7)
	ui._refresh_display(0.1)
	assert_str(ui.hp_label.text).is_equal("40/40")
	assert_array(_combat_texts(ui)).is_empty()
	ui._refresh_display(0.1)
	assert_str(ui.hp_label.text).is_equal("40/40")
	assert_array(_combat_texts(ui)).is_empty()
	ui._refresh_display(0.2)
	assert_str(ui.hp_label.text).is_equal("33/40")
	assert_array(_combat_texts(ui)).contains(["-7"])


## A round-end shield expiry is not a hit: the chip leaves and the bar shrinks with no phantom
## `-N` number over a unit that was never struck. A card that removes shield is a hit on the
## shield and still pops its number.
func test_a_shield_expiry_stays_silent_while_a_direct_reduction_pops() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	unit.gain_shield(10)
	await _frames(2)
	var after_gain: int = _popups(ui).size()
	assert_int(after_gain).is_equal(1)
	assert_str(ui.shield_label.text).is_equal("+10")

	unit.reset_shield()
	await _frames(3)
	assert_int(_popups(ui).size()).is_equal(after_gain)
	assert_bool(ui.shield_label.visible).is_false()
	assert_str(ui.hp_label.text).is_equal("40/40")

	unit.gain_shield(5)
	await _frames(1)
	unit.reduce_shield(5)
	await _frames(1)
	assert_array(_combat_texts(ui)).contains(["-5"])


## A burst of popups fans around the portrait in bounded slots, so five numbers from one turn
## cannot pile on the same spot or drift onto the next unit.
func test_a_burst_of_popups_fans_around_the_portrait_in_bounded_slots() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	await _frames(1)
	var anchor_cx: float = ui.oval_body.get_global_rect().get_center().x

	unit.take_damage(10)
	unit.gain_shield(30)
	unit.gain_shield(5)
	unit.heal(2)
	unit.reduce_shield(3)
	await _frames(2)

	var popups: Array[Control] = _popups(ui)
	assert_int(popups.size()).is_equal(5)
	var centres: Array[Vector2] = []
	for popup: Control in popups:
		centres.append(popup.get_global_rect().get_center())
	for centre: Vector2 in centres:
		assert_float(absf(centre.x - anchor_cx)).is_less_equal(48.0)
	for i: int in centres.size():
		for j: int in range(i + 1, centres.size()):
			assert_float(centres[i].distance_to(centres[j])).is_greater_equal(18.0)


## A burst fans out; a lone reading after it lands dead centre again, because the fan restarts
## once nothing is on screen instead of resuming at the previous burst's slot count.
func test_a_lone_reading_after_a_burst_lands_centred() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	await _frames(1)
	Engine.time_scale = 8.0
	unit.take_damage(4)
	unit.gain_shield(4)
	unit.gain_shield(4)
	await _frames(120)
	assert_array(_combat_texts(ui)).is_empty()

	var anchor_cx: float = ui.oval_body.get_global_rect().get_center().x
	unit.take_damage(3)
	await _frames(2)
	var lone: Control = _last_popup(ui)
	assert_object(lone).is_not_null()
	if lone == null:
		return
	assert_float(lone.get_global_rect().get_center().x).is_equal_approx(anchor_cx, 1.5)


## The shatter replaces the bar, so the numbers leave with it instead of hanging over an
## empty frame.
func test_the_readout_leaves_with_the_bar_on_death() -> void:
	var unit: Unit = _unit(30)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	assert_bool(ui.hp_readout.visible).is_true()

	unit.take_damage(30)
	await _frames(2)
	assert_bool(ui.hp_readout.visible).is_false()


## A hit that takes a quarter of the unit or more reads heavier than a chip, and a
## reduced-motion player gets the number without the scale punch or the rise.
func test_a_heavy_hit_reads_larger_and_reduced_motion_skips_the_punch() -> void:
	var unit: Unit = _unit(40)
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	unit.take_damage(12)
	await _frames(2)
	assert_int(_font_size_of(ui, "-12")).is_equal(FloatingCombatText.HEAVY_FONT_SIZE)

	AccessibilityProfile.reduced_motion = true
	unit.gain_shield(4)
	var flattened: Control = _last_popup(ui)
	assert_object(flattened).is_not_null()
	if flattened == null:
		return
	assert_vector(flattened.scale).is_equal_approx(Vector2.ONE, Vector2(0.001, 0.001))

	AccessibilityProfile.reduced_motion = false
	unit.gain_shield(4)
	var punched: Control = _last_popup(ui)
	assert_object(punched).is_not_null()
	if punched == null:
		return
	assert_float(punched.scale.x).is_greater(1.01)


## High-contrast text reaches a unit that is already on screen: the HP ink lifts to pure white,
## the outline thickens and the shield reading follows, not only the next wave.
func test_high_contrast_lifts_the_readout_ink_and_chip() -> void:
	var unit: Unit = _unit(60)
	AccessibilityProfile.high_contrast_text = true
	var ui: UnitUI = _mount(unit)
	assert_object(ui).is_not_null()
	if ui == null:
		return
	assert_float(ui.hp_label.get_theme_color("font_color").r).is_equal_approx(
		UnitHpReadout.HP_CONTRAST.r, 0.001
	)
	assert_int(ui.hp_label.get_theme_constant("outline_size")).is_equal(
		UnitHpReadout.OUTLINE_SIZE_CONTRAST
	)
	assert_float(ui.shield_label.get_theme_color("font_color").r).is_equal_approx(
		UnitHpReadout.SHIELD_CONTRAST.r, 0.001
	)
	assert_int(ui.shield_label.get_theme_constant("outline_size")).is_equal(
		UnitHpReadout.OUTLINE_SIZE_CONTRAST
	)

	AccessibilityProfile.high_contrast_text = false
	ui.refresh_accessibility()
	assert_float(ui.hp_label.get_theme_color("font_color").r).is_equal_approx(
		UnitHpReadout.HP_COLOR.r, 0.001
	)
	assert_int(ui.hp_label.get_theme_constant("outline_size")).is_equal(UnitHpReadout.OUTLINE_SIZE)
	assert_float(ui.shield_label.get_theme_color("font_color").r).is_equal_approx(
		UnitHpReadout.SHIELD_COLOR.r, 0.001
	)


## A badge answers a hover with the glossary name and definition, and with the live count the
## badge itself caps at "99+" - so a deep stack still reveals its real total.
func test_a_status_badge_explains_the_status_and_its_live_count() -> void:
	var gloom: PackedStringArray = UnitStatusStrip.tooltip_for("gloom").split("\n")
	assert_int(gloom.size()).is_equal(2)
	assert_str(gloom[0]).is_equal("Gloom")
	assert_str(gloom[1]).contains(str(StatusRegistry.get_def_int("gloom", "tick_amount", 0)))

	var deep: PackedStringArray = UnitStatusStrip.tooltip_for("gloom", 120).split("\n")
	assert_int(deep.size()).is_equal(2)
	assert_str(deep[0]).is_equal("Gloom ×120")
	assert_str(deep[1]).contains(str(StatusRegistry.get_def_int("gloom", "tick_amount", 0)))

	var regeneration: PackedStringArray = UnitStatusStrip.tooltip_for("regeneration", 2).split("\n")
	assert_int(regeneration.size()).is_equal(2)
	assert_str(regeneration[0]).is_equal("Regeneration (2 round(s))")
	assert_str(regeneration[1]).contains(str(StatusRegistry.get_def_int("regeneration", "tick_amount", 0)))

	assert_str(UnitStatusStrip.tooltip_for("mystery_badge")).is_equal("Mystery Badge")
	assert_str(UnitStatusStrip.tooltip_for("mystery_badge", 3)).is_equal("Mystery Badge ×3")
	assert_str(UnitStatusStrip.tooltip_for("")).is_equal("")
