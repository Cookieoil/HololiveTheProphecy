class_name CardDrawAnimationTest
extends GdUnitTestSuite
## Locks in the fake-3D card draw:
##   - every CardUI owns its own warp material, so tilting one card can never
##     tilt the rest of the hand
##   - a dealt card leaves the deck showing its back and lands perfectly flat
##   - the hand reconciles incrementally, so a deal that is still in flight is
##     never torn down by the refresh BattleScene fires after every action
##   - a card resting in hand is never warped, so its size and the spacing of the
##     hand stay exactly as laid out

const CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"
## The window the game ships at. Pinned for the tests that read the canvas density, because a
## headless runner opens a zero-sized window and would answer a different question.
const WINDOW_SIZE: Vector2i = Vector2i(1280, 720)
## Comfortably longer than CardUI.DRAW_FLIGHT_TIME plus the largest deal stagger.
const FLIGHT_SETTLE_MILLIS: int = 900
## The deal's canonical sample points, pinned as literals so a change to the pose math
## shows up here instead of in a screenshot. Per row: `t`, the position the card is at
## when it started from (700, -40), the bank in radians, the scale, the host's alpha, the
## warp yaw and the warp pitch.
const DRAW_POSE_SAMPLES: Array = [
	[0.0, Vector2(700.0, -40.0), 0.261799, 0.740000, 0.000000, 168.000000, 20.000000],
	[0.25, Vector2(173.034668, -37.746277), 0.110447, 0.779542, 1.000000, 158.441079, 13.912286],
	[0.5, Vector2(30.625000, -9.296875), 0.032725, 1.041621, 1.000000, -4.278239, -7.509314],
	[0.85, Vector2(0.241032, -0.078945), 0.000884, 1.015532, 1.000000, 0.230842, -3.150452],
	[1.0, Vector2(0.0, 0.0), 0.000000, 0.999467, 1.000000, 0.344506, 0.041013],
]

#region Private Variables
var _window_size: Vector2i = Vector2i.ZERO
#endregion


func _make_card_ui(card: Card) -> CardUI:
	var scene: PackedScene = load(CARD_UI_SCENE_PATH) as PackedScene
	var node: Node = scene.instantiate()
	add_child(node)
	var ui: CardUI = node as CardUI
	ui.setup(card, null)
	return ui


func _make_hand_bar() -> HandBar:
	var bar: HandBar = HandBar.new()
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "MarginContainer"
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "VBox"
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "CardsRow"
	bar.add_child(margin)
	margin.add_child(column)
	column.add_child(row)
	add_child(bar)
	return bar


func _row(bar: HandBar) -> Array[CardUI]:
	var result: Array[CardUI] = []
	for child: Node in bar.cards_row.get_children():
		var ui: CardUI = child as CardUI
		if ui != null:
			result.append(ui)
	return result


func before_test() -> void:
	_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.content_scale_factor = 1.0
	get_tree().root.size = _window_size


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _tilt(ui: CardUI, param: StringName) -> float:
	var material: ShaderMaterial = ui._rig.material
	assert_object(material).is_not_null()
	var raw: Variant = material.get_shader_parameter(param)
	assert_bool(raw is float).is_true()
	var value: float = raw
	return value


func _assert_face_fits_the_surface(face: Control, rig: CardSurfaceRig) -> void:
	assert_int(face.grow_horizontal).is_equal(Control.GROW_DIRECTION_END)
	assert_int(face.grow_vertical).is_equal(Control.GROW_DIRECTION_END)
	assert_vector(face.position).is_equal(CardSurfaceRig.CARD_PADDING)
	assert_vector(face.size).is_equal(CardSurfaceRig.CARD_SIZE)
	# SCALE: surface.size is physical pixels; the face's rect is logical. Compare in one space.
	var surface_rect := Rect2(Vector2.ZERO, Vector2(rig.surface.size))
	var drawn: Rect2 = rig.surface.canvas_transform * face.get_rect()
	assert_bool(surface_rect.encloses(drawn)).override_failure_message(
		"the face lands at %s inside a %s surface" % [str(drawn), str(surface_rect)]
	).is_true()


func test_every_card_owns_its_fake_3d_material() -> void:
	var first: CardUI = _make_card_ui(Card.new(3))
	var second: CardUI = _make_card_ui(Card.new(4))

	assert_object(first._rig.material).is_not_null()
	assert_object(second._rig.material).is_not_null()
	assert_object(first._rig.material).is_not_same(second._rig.material)
	assert_float(_tilt(first, "y_rot")).is_equal_approx(0.0, 0.001)
	assert_float(_tilt(second, "x_rot")).is_equal_approx(0.0, 0.001)


func test_dealt_card_starts_face_down_and_lands_flat() -> void:
	var ui: CardUI = _make_card_ui(Card.new(5))
	ui.play_draw_animation(Vector2(740.0, 42.0), 0.0, 0)

	assert_bool(ui.is_drawing()).is_true()
	assert_float(absf(_tilt(ui, "y_rot"))).is_greater(90.0)
	assert_float(ui._visual_root.position.x).is_greater(100.0)

	await await_millis(FLIGHT_SETTLE_MILLIS)

	assert_bool(ui.is_drawing()).is_false()
	assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.01)
	assert_float(_tilt(ui, "x_rot")).is_equal_approx(0.0, 0.01)
	assert_float(ui._visual_root.position.x).is_equal_approx(0.0, 0.01)
	assert_float(ui.modulate.a).is_equal_approx(1.0, 0.001)


func test_card_back_wears_the_emblem_image() -> void:
	var ui: CardUI = _make_card_ui(Card.new(3))
	var material: ShaderMaterial = ui._rig.material

	var raw_logo: Variant = material.get_shader_parameter("back_logo")
	assert_bool(raw_logo is Texture2D).is_true()
	var logo: Texture2D = raw_logo
	assert_object(logo).is_same(CardUI.CARD_BACK_LOGO)

	assert_bool(logo.get_image().has_mipmaps()).is_true()

	var raw_draw: Variant = material.get_shader_parameter("draw_logo")
	assert_bool(raw_draw is bool).is_true()
	assert_bool(raw_draw).is_true()

	var raw_size: Variant = material.get_shader_parameter("back_logo_size")
	assert_bool(raw_size is float).is_true()
	assert_float(raw_size).is_equal_approx(CardUI.CARD_BACK_LOGO_SIZE, 0.001)


func test_grabbing_a_card_mid_flight_snaps_it_flat() -> void:
	var ui: CardUI = _make_card_ui(Card.new(6))
	ui.play_draw_animation(Vector2(740.0, 42.0), 0.0, 0)
	ui._finish_draw_immediate()

	assert_bool(ui.is_drawing()).is_false()
	assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.001)
	assert_float(ui._visual_root.position.x).is_equal_approx(0.0, 0.001)
	assert_float(ui.modulate.a).is_equal_approx(1.0, 0.001)


func test_set_hand_reuses_the_cards_already_in_the_row() -> void:
	var bar: HandBar = _make_hand_bar()
	var hand: Array[Card] = [Card.new(2), Card.new(3), Card.new(5)]
	bar.set_hand(hand)
	var first_row: Array[CardUI] = _row(bar)
	assert_int(first_row.size()).is_equal(3)

	# INV: refresh twice per turn + after actions; never tear the row (deal/hover).
	bar.set_hand(hand)

	var second_row: Array[CardUI] = _row(bar)
	assert_int(second_row.size()).is_equal(3)
	for index: int in first_row.size():
		assert_object(second_row[index]).is_same(first_row[index])
		assert_bool(second_row[index].is_drawing()).is_true()


func test_set_hand_only_deals_the_new_cards() -> void:
	var bar: HandBar = _make_hand_bar()
	var kept: Card = Card.new(2)
	bar.set_hand([kept])
	var original: CardUI = _row(bar)[0]

	var drawn: Card = Card.new(6)
	bar.set_hand([kept, drawn])

	var row: Array[CardUI] = _row(bar)
	assert_int(row.size()).is_equal(2)
	assert_object(row[0]).is_same(original)
	assert_bool(row[1].is_drawing()).is_true()
	assert_float(row[1]._visual_root.position.x).is_greater(100.0)


func test_merged_card_appears_in_place_instead_of_flying_in() -> void:
	var bar: HandBar = _make_hand_bar()
	var merged: Card = Card.new(5)
	merged.is_merged = true

	bar.set_hand([merged])

	var ui: CardUI = _row(bar)[0]
	assert_bool(ui.is_drawing()).is_false()
	assert_float(absf(ui._visual_root.position.x)).is_less(0.01)
	assert_float(absf(ui._visual_root.position.y)).is_less(0.01)
	assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.001)
	assert_float(_tilt(ui, "x_rot")).is_equal_approx(0.0, 0.001)


func test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void:
	var ui: CardUI = _make_card_ui(Card.new(6))
	assert_vector(ui._rig.surface.canvas_transform.get_scale()).is_equal(Vector2.ONE)
	assert_vector(Vector2(ui._rig.surface.size)).is_equal(CardUI.QUAD_SIZE)

	ui.play_draw_animation(Vector2(740.0, 42.0), 0.0, 0)
	assert_float(ui._rig.surface.canvas_transform.get_scale().x).is_equal_approx(
		CardUI.RENDER_SUPERSAMPLE, 0.001
	)

	ui._finish_draw_immediate()
	assert_vector(ui._rig.surface.canvas_transform.get_scale()).is_equal(Vector2.ONE)
	assert_vector(Vector2(ui._rig.surface.size)).is_equal(CardUI.QUAD_SIZE)


## The complaint this covers: a card face is composited into an offscreen surface and then
## stretched over its slot by the canvas transform, so a surface built at the design density is
## magnified once the window is bigger than 1280x720 and minified on a 1200-wide monitor. That
## is the one thing on screen that went soft on a monitor hop or a resolution change while every
## plain label stayed crisp - the accessibility UI scale arrives the same way, because it moves
## the canvas density too.
func test_the_card_face_follows_the_density_the_canvas_is_drawn_at() -> void:
	var ui: CardUI = _make_card_ui(Card.new(6))
	await _frames(2)
	assert_int(ui._rig.surface.size.x).is_equal(roundi(CardUI.QUAD_SIZE.x))

	get_tree().root.content_scale_factor = 1.5
	await _frames(3)
	var wide_surface: Vector2i = ui._rig.surface.size
	var wide_scale: float = ui._rig.surface.canvas_transform.get_scale().x
	get_tree().root.content_scale_factor = 1.0
	await _frames(3)
	var reset_surface: Vector2i = ui._rig.surface.size

	assert_float(wide_scale).is_equal_approx(1.5, 0.01)
	assert_int(wide_surface.x).is_equal(roundi(CardUI.QUAD_SIZE.x * 1.5))
	assert_int(wide_surface.y).is_equal(roundi(CardUI.QUAD_SIZE.y * 1.5))
	assert_int(reset_surface.x).is_equal(roundi(CardUI.QUAD_SIZE.x))
	ui.play_draw_animation(Vector2(740.0, 42.0), 0.0, 0)
	assert_float(ui._rig.surface.canvas_transform.get_scale().x).is_equal_approx(
		CardUI.RENDER_SUPERSAMPLE, 0.001
	)


## A merge plate is the same card face on the same warp, so it has to be sized by the same rule:
## a plate rendered at the design density would magnify the text the rest of the board draws on
## the pixel grid, which is exactly the softness the resting cards no longer have.
func test_a_merge_plate_is_rendered_at_the_canvas_density() -> void:
	var ui: CardUI = _make_card_ui(Card.new(8))
	await _frames(2)
	var plate: ForgePlate = ui.make_merge_plate()
	ui._mount_merge_plate(plate, Vector2(200.0, 500.0), CardUI.FORGE_PLATE_A)
	await _frames(2)
	assert_int(plate._rig.surface.size.x).is_equal(roundi(ForgePlate.QUAD_SIZE.x))


func test_removed_card_leaves_the_row_at_once() -> void:
	var bar: HandBar = _make_hand_bar()
	var kept: Card = Card.new(2)
	var dropped: Card = Card.new(3)
	bar.set_hand([kept, dropped])
	var dropped_ui: CardUI = _row(bar)[1]

	bar.set_hand([kept])

	var row: Array[CardUI] = _row(bar)
	assert_int(row.size()).is_equal(1)
	assert_object(row[0].card).is_same(kept)
	assert_bool(dropped_ui.is_consumed()).is_true()


func test_merged_card_is_placed_at_its_model_slot() -> void:
	var bar: HandBar = _make_hand_bar()
	var first: Card = Card.new(2)
	var eaten: Card = Card.new(3)
	var last: Card = Card.new(5)
	bar.set_hand([first, eaten, last])

	var merged: Card = Card.new(8)
	merged.is_merged = true
	bar.set_hand([first, merged, last])

	var row: Array[CardUI] = _row(bar)
	assert_int(row.size()).is_equal(3)
	assert_object(row[0].card).is_same(first)
	assert_object(row[1].card).is_same(merged)
	assert_object(row[2].card).is_same(last)


func test_survivors_glide_instead_of_snapping_into_place() -> void:
	# INV: a leaving card slides the others over SLIDE_TIME; no teleport.
	var bar: HandBar = _make_hand_bar()
	var first: Card = Card.new(2)
	var second: Card = Card.new(3)
	var third: Card = Card.new(5)
	bar.set_hand([first, second, third])

	await await_millis(60)
	var last_ui: CardUI = _row(bar)[2]
	var start_x: float = last_ui.position.x

	bar.remove_card(second)
	await await_millis(30)
	var early_x: float = last_ui.position.x
	await await_millis(400)
	var settled_x: float = last_ui.position.x

	assert_float(early_x).is_less(start_x)
	assert_float(settled_x).is_less(early_x)


func test_the_card_footprint_matches_its_layout_slot() -> void:
	# INV: quad = card + padding exactly; rig never changes size (100x145 slot).
	var ui: CardUI = _make_card_ui(Card.new(3))
	assert_vector(ui._rig.quad.size).is_equal(CardUI.QUAD_SIZE)
	assert_vector(ui._rig.quad.position).is_equal(-CardUI.CARD_PADDING)
	assert_vector(CardUI.QUAD_SIZE).is_equal(CardUI.CARD_SIZE + CardUI.CARD_PADDING * 2.0)


## The complaint this covers: an idle hand was invisible while the cards being dealt, merged or
## dragged still showed. A control that grows in both directions re-centres itself on every size
## change, and the face is resized from a fresh SubViewport's height down to the card's own on
## the way in, so it settled at (226, 203.5) inside a 140x185 surface - entirely outside it.
## Every resting card composited an empty surface; only the copies taken before the rig, and the
## card backs the warp draws a moving card, were ever visible.
func test_the_card_face_lands_inside_the_surface_it_is_composited_into() -> void:
	var ui: CardUI = _make_card_ui(Card.new(6))
	await _frames(2)
	_assert_face_fits_the_surface(ui.hover_visual, ui._rig)

	ui._rig.set_multiplier(2.0)
	_assert_face_fits_the_surface(ui.hover_visual, ui._rig)
	ui._rig.set_multiplier(0.5)
	_assert_face_fits_the_surface(ui.hover_visual, ui._rig)
	ui._rig.set_multiplier(1.0)
	_assert_face_fits_the_surface(ui.hover_visual, ui._rig)

	var plate: ForgePlate = ui.make_merge_plate()
	ui._mount_merge_plate(plate, Vector2(200.0, 500.0), CardUI.FORGE_PLATE_A)
	await _frames(2)
	var plate_face: Control = plate._rig.surface.get_child(0) as Control
	_assert_face_fits_the_surface(plate_face, plate._rig)
	ui._clear_merge_plates()


func test_hover_scales_the_card_without_warping_it() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	ui._animate_hover(true)

	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(2.0, 2.0)
	ui._gui_input(motion)

	assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.001)
	assert_float(_tilt(ui, "x_rot")).is_equal_approx(0.0, 0.001)

	await await_millis(300)

	assert_float(ui._visual_root.scale.x).is_equal_approx(CardUI.HOVER_SCALE, 0.01)
	assert_float(ui._visual_root.scale.y).is_equal_approx(CardUI.HOVER_SCALE, 0.01)
	assert_float(ui._visual_root.position.y).is_equal_approx(-CardUI.HOVER_LIFT, 0.5)
	assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.001)
	assert_float(_tilt(ui, "x_rot")).is_equal_approx(0.0, 0.001)


## Locks the exact draw-flight pose math at the canonical sample points: the card leaves
## the deck past the flip point, oversized and transparent, travels the arc while it flips
## and banks back to level, and lands in its slot flat and opaque.
func test_draw_pose_math_matches_pinned_samples() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	var start: Vector2 = Vector2(700.0, -40.0)
	var arc: float = -CardUI.DRAW_ARC_BASE

	for sample: Array in DRAW_POSE_SAMPLES:
		var t: float = sample[0]
		var position: Vector2 = sample[1]
		var bank: float = sample[2]
		var scale: float = sample[3]
		var alpha: float = sample[4]
		var yaw: float = sample[5]
		var pitch: float = sample[6]

		ui._apply_draw_pose(t, start, arc)
		assert_vector(ui._visual_root.position).is_equal_approx(position, Vector2(0.01, 0.01))
		assert_float(ui._visual_root.rotation).is_equal_approx(bank, 0.001)
		assert_float(ui._visual_root.scale.x).is_equal_approx(scale, 0.001)
		assert_float(ui.modulate.a).is_equal_approx(alpha, 0.001)
		assert_float(_tilt(ui, "y_rot")).is_equal_approx(yaw, 0.05)
		assert_float(_tilt(ui, "x_rot")).is_equal_approx(pitch, 0.05)

	var first_yaw: float = DRAW_POSE_SAMPLES[0][5]
	var last_yaw: float = DRAW_POSE_SAMPLES[DRAW_POSE_SAMPLES.size() - 1][5]
	assert_float(absf(first_yaw)).is_greater(90.0)
	assert_float(absf(last_yaw)).is_less(1.0)
	assert_float(CardUI._settle(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(CardUI._settle(1.0)).is_greater(0.99)

