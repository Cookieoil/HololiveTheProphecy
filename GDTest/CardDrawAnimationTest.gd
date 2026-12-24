class_name CardDrawAnimationTest
extends GdUnitTestSuite
## Locks in the fake-3D card draw:
##   - every CardUI owns its own warp material, so tilting one card can never
##     tilt the rest of the hand
##   - a dealt card slices in on one arc, turns face up before it seats and eases
##     dead flat without deforming, so the frame it lands on is already at rest
##   - a lone draw gets the deeper arc and a card of a batch less of it
##   - the hand reconciles incrementally, so a deal in flight is never torn down
##     by the refresh BattleScene fires after every action
##   - a card that has seated never moves again, whatever lands beside it
##   - a card resting in hand is never warped, so its size and the spacing of the
##     hand stay exactly as laid out

const CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"
## The window the game ships at. Pinned for the tests that read the canvas density, because a
## headless runner opens a zero-sized window and would answer a different question.
const WINDOW_SIZE: Vector2i = Vector2i(1280, 720)
## Comfortably longer than CardUI.DRAW_REVEAL_FLIGHT_TIME plus the largest deal
## stagger.
const FLIGHT_SETTLE_MILLIS: int = 1000
## The deal's canonical sample points, pinned as literals so a change to the pose math
## shows up here instead of in a screenshot. Per row: `t`, the position the card is at
## when it started from (700, -40), the bank in radians, the scale on each axis (equal,
## because the card never deforms), the host's alpha, the warp yaw and the warp pitch.
const DRAW_POSE_SAMPLES: Array = [
	[0.00, Vector2(700.000000, -40.000000), 0.261799, 0.800000, 0.800000, 0.000000, 174.000000, -14.000000],
	[0.12, Vector2(345.848015, -43.192681), 0.261799, 0.897989, 0.897989, 1.000000, 174.000000, -14.000000],
	[0.26, Vector2(145.242576, -28.790333), 0.260615, 0.974934, 0.974934, 1.000000, 173.212605, -13.936646],
	[0.40, Vector2(55.976417, -14.208307), 0.196115, 1.018139, 1.018139, 1.000000, 130.343869, -10.487438],
	[0.53, Vector2(19.861737, -5.665127), 0.074218, 1.033158, 1.033158, 1.000000, 49.327382, -3.968870],
	[0.66, Vector2(5.293440, -1.589317), 0.003749, 1.026253, 1.026253, 1.000000, 2.491488, -0.200465],
	[0.80, Vector2(0.627988, -0.191795), 0.000000, 1.003602, 1.003602, 1.000000, 0.000000, -0.000000],
	[0.90, Vector2(0.039203, -0.011999), 0.000000, 0.999980, 0.999980, 1.000000, 0.000000, -0.000000],
	[1.00, Vector2(0.000000, -0.000000), 0.000000, 1.000000, 1.000000, 1.000000, 0.000000, -0.000000],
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
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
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

	# INV: the survivors have to be resting, because a card still being dealt owns its path.
	await await_millis(FLIGHT_SETTLE_MILLIS)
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


## Locks the exact draw-flight pose math at the canonical sample points: the card slices
## in on one arc showing its back, holds the back while it travels, turns face up through
## edge on and lands flat, opaque and at exactly the scale it rests at.
func test_draw_pose_math_matches_pinned_samples() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	var start: Vector2 = Vector2(700.0, -40.0)
	var arc: float = -CardUI.DRAW_ARC_BASE

	for sample: Array in DRAW_POSE_SAMPLES:
		var t: float = sample[0]
		var position: Vector2 = sample[1]
		var roll: float = sample[2]
		var scale_x: float = sample[3]
		var scale_y: float = sample[4]
		var alpha: float = sample[5]
		var yaw: float = sample[6]
		var pitch: float = sample[7]

		ui._apply_draw_pose(t, start, arc)
		assert_vector(ui._visual_root.position).is_equal_approx(position, Vector2(0.01, 0.01))
		assert_float(ui._visual_root.rotation).is_equal_approx(roll, 0.001)
		assert_float(ui._visual_root.scale.x).is_equal_approx(scale_x, 0.001)
		assert_float(ui._visual_root.scale.y).is_equal_approx(scale_y, 0.001)
		assert_float(ui.modulate.a).is_equal_approx(alpha, 0.001)
		assert_float(_tilt(ui, "y_rot")).is_equal_approx(yaw, 0.05)
		assert_float(_tilt(ui, "x_rot")).is_equal_approx(pitch, 0.05)

	var first_yaw: float = DRAW_POSE_SAMPLES[0][6]
	var last_yaw: float = DRAW_POSE_SAMPLES[DRAW_POSE_SAMPLES.size() - 1][6]
	assert_float(absf(first_yaw)).is_greater(90.0)
	assert_float(absf(last_yaw)).is_less(1.0)
	assert_float(CardUI._settle(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(CardUI._settle(1.0)).is_greater(0.99)


## A lone draw is the turn's reward, so it flies longer, cuts a deeper arc and sits a
## hair larger at the crest than a card that is only one of a batch.
func test_a_lone_draw_gets_more_drama_than_a_card_of_a_batch() -> void:
	assert_float(CardAnimator.drama_for(0)).is_equal_approx(1.0, 0.0001)
	assert_float(CardAnimator.drama_for(1)).is_less(1.0)
	assert_float(CardAnimator.drama_for(8)).is_equal_approx(0.0, 0.0001)
	assert_float(CardAnimator.flight_time_for(0)).is_equal_approx(
		CardAnimator.DRAW_REVEAL_FLIGHT_TIME, 0.0001
	)
	assert_float(CardAnimator.flight_time_for(8)).is_equal_approx(
		CardAnimator.DRAW_FLIGHT_TIME, 0.0001
	)

	var ui: CardUI = _make_card_ui(Card.new(4))
	var start: Vector2 = Vector2(700.0, -40.0)
	var batch_arc: float = -CardUI.DRAW_ARC_BASE
	var hero_arc: float = batch_arc - CardAnimator.DRAW_HERO_ARC_LIFT

	ui._apply_draw_pose(0.40, start, hero_arc, 1.0)
	var hero_height: float = ui._visual_root.position.y
	var hero_crest: float = ui._visual_root.scale.x
	ui._apply_draw_pose(0.40, start, batch_arc, 0.0)
	assert_float(hero_height).is_less(ui._visual_root.position.y)
	assert_float(hero_crest).is_greater(ui._visual_root.scale.x)


## The gloss is the card's material, not its pose: a material only carries the parameters
## something wrote to it, and the pose writes none of them - so a card shows no gleam until
## the deal's own sheen tween runs, and a resting card is left with none.
func test_the_deal_pose_lights_nothing_of_its_own() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	var material: ShaderMaterial = ui._rig.material
	var start: Vector2 = Vector2(700.0, -40.0)
	var arc: float = -CardUI.DRAW_ARC_BASE

	for step: int in 101:
		ui._apply_draw_pose(float(step) / 100.0, start, arc)
		assert_object(material.get_shader_parameter("sheen_progress")).is_null()

	ui._animator.apply_flat_pose()
	assert_float(_tilt(ui, "sheen_progress")).is_equal_approx(
		CardAnimator.SHEEN_OFF, 0.0001
	)


## The complaint this covers: the sheen was a wide wash tied to the tilt, so it flashed
## the whole face for a few frames. The deal wipes one narrow stripe across the face now:
## the progress only ever advances, it reaches the far edge, and the card is left at rest
## with no gleam at all.
func test_the_deal_wipes_one_gloss_across_the_face() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	ui.play_draw_animation(Vector2(740.0, 42.0), 0.0, 0)

	var wiped: bool = false
	var peak: float = CardAnimator.SHEEN_OFF
	var previous: float = CardAnimator.SHEEN_OFF
	for frame: int in 240:
		await get_tree().process_frame
		var progress: float = _tilt(ui, "sheen_progress")
		if progress >= 0.0:
			wiped = true
			assert_float(progress).is_greater_equal(previous - 0.0001)
			peak = maxf(peak, progress)
		previous = progress
		if not ui.is_drawing():
			break

	assert_bool(wiped).override_failure_message(
		"the deal never wiped a gloss across the face"
	).is_true()
	assert_float(peak).override_failure_message(
		"the gloss stopped short of the far edge"
	).is_greater_equal(0.9)
	assert_float(_tilt(ui, "sheen_progress")).is_equal_approx(
		CardAnimator.SHEEN_OFF, 0.0001
	)


## The complaint this covers: the cards visibly popped on the frame they landed. The pose at
## the end of the flight was not the resting pose - a hero scale the flat pose then discarded,
## a yaw still easing back to flat - so the hand-over jumped. The last flight frame has to be
## the card already at rest, for every place in the deal.
func test_the_last_flight_frame_is_already_the_card_at_rest() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	var start: Vector2 = Vector2(700.0, -40.0)
	var arc: float = -CardUI.DRAW_ARC_BASE

	for drama: float in [1.0, 0.5, 0.0]:
		ui._apply_draw_pose(1.0, start, arc, drama)
		assert_vector(ui._visual_root.position).is_equal_approx(
			Vector2.ZERO, Vector2(0.001, 0.001)
		)
		assert_float(ui._visual_root.rotation).is_equal_approx(0.0, 0.0001)
		assert_float(ui._visual_root.scale.x).is_equal_approx(1.0, 0.0001)
		assert_float(ui._visual_root.scale.y).is_equal_approx(1.0, 0.0001)
		assert_float(ui.modulate.a).is_equal_approx(1.0, 0.0001)
		assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.0001)
		assert_float(_tilt(ui, "x_rot")).is_equal_approx(0.0, 0.0001)


## The same complaint measured where a player meets it: the pose can be smooth on the curve and
## still jump when the tween hands the card over, so this walks the real flight frame by frame
## and asks how far the card moves, and how much it resizes, on the frame it seats. A 3% scale
## the flat pose discards, or a yaw still on its way back, shows up here as a step.
func test_the_frame_the_deal_lands_on_does_not_jump() -> void:
	var ui: CardUI = _make_card_ui(Card.new(5))
	ui.play_draw_animation(Vector2(740.0, 42.0), 0.0, 0)

	var previous_position: Vector2 = ui._visual_root.position
	var previous_scale: float = ui._visual_root.scale.x
	var landing_step: float = -1.0
	var landing_scale_step: float = -1.0
	for frame: int in 240:
		await get_tree().process_frame
		var position: Vector2 = ui._visual_root.position
		var size: float = ui._visual_root.scale.x
		if not ui.is_drawing():
			landing_step = previous_position.distance_to(position)
			landing_scale_step = absf(previous_scale - size)
			break
		previous_position = position
		previous_scale = size

	assert_float(landing_step).is_greater_equal(0.0).override_failure_message(
		"the deal never landed"
	)
	assert_float(landing_step).is_less(3.0)
	assert_float(landing_scale_step).is_less(0.01)


## The other half of the same complaint: the turn used to be clamped at 82% of the flight and
## a separate detent then pulled the yaw the other way, so the card twitched just before it
## landed. The turn is one uninterrupted curve now - the yaw only ever falls, and it is
## crawling by the time the card seats.
func test_the_turn_never_reverses_and_arrives_slow() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	var start: Vector2 = Vector2(700.0, -40.0)
	var arc: float = -CardUI.DRAW_ARC_BASE

	var previous: float = 1000.0
	for step: int in 101:
		ui._apply_draw_pose(float(step) / 100.0, start, arc)
		var yaw: float = _tilt(ui, "y_rot")
		assert_float(yaw).is_less_equal(previous + 0.0001)
		previous = yaw

	ui._apply_draw_pose(0.94, start, arc)
	assert_float(absf(_tilt(ui, "y_rot"))).is_less(5.0)
	assert_float(absf(1.0 - ui._visual_root.scale.x)).is_less(0.002)


## The card is rigid cardstock: it never stretches along its travel and never squashes on
## impact, and every part of the pose settles at the same time, so nothing is left to
## correct on the frame it seats.
func test_the_card_never_deforms_or_settles_after_it_lands() -> void:
	var ui: CardUI = _make_card_ui(Card.new(4))
	var start: Vector2 = Vector2(700.0, -40.0)
	var arc: float = -CardUI.DRAW_ARC_BASE

	for step: int in 101:
		ui._apply_draw_pose(float(step) / 100.0, start, arc)
		assert_float(ui._visual_root.scale.x).is_equal_approx(
			ui._visual_root.scale.y, 0.0001
		)
		assert_float(ui._visual_root.rotation).is_equal_approx(
			deg_to_rad(CardAnimator.DRAW_START_BANK) * _tilt(ui, "y_rot")
			/ CardAnimator.DRAW_START_YAW, 0.0001
		)

	ui._apply_draw_pose(1.0, start, arc)
	assert_float(ui._visual_root.rotation).is_equal_approx(0.0, 0.0001)
	assert_float(absf(_tilt(ui, "y_rot"))).is_less(0.001)


## The complaint this covers: a landed card "still moved slightly despite being in
## place". Every finished deal used to shove the cards either side of it along the row,
## so in a batch the card that had just seated was twitched a pixel and a half by the
## next one landing beside it - and a lone draw twitched the card already in hand.
## A card that has seated is finished moving, whatever lands next to it.
func test_a_card_that_has_seated_never_moves_again() -> void:
	var bar: HandBar = _make_hand_bar()
	bar.set_hand([Card.new(2)])
	bar.add_card(Card.new(3))
	bar.add_card(Card.new(4))
	bar.add_card(Card.new(5))
	await await_millis(FLIGHT_SETTLE_MILLIS)
	var row: Array[CardUI] = _row(bar)
	assert_int(row.size()).is_equal(4)
	for ui: CardUI in row:
		assert_bool(ui.is_drawing()).is_false()

	var slots: Array[Vector2] = []
	for ui: CardUI in row:
		slots.append(ui.position)
	var worst: float = 0.0
	for frame: int in 40:
		await get_tree().process_frame
		for index: int in row.size():
			worst = maxf(worst, row[index].position.distance_to(slots[index]))
			worst = maxf(worst, row[index]._visual_root.position.length())
	assert_float(worst).override_failure_message(
		"a seated card moved %.3f px afterwards" % worst
	).is_less(0.01)


## The other half of the same complaint: the row re-centres as cards arrive, and that
## new slot used to be tweened under a card that was still flying in, so the flight was
## dragged sideways under the card as it turned. A dealt card takes its layout slot on
## the frame it is added now, and only its flight offset moves until it seats.
func test_a_dealt_card_takes_its_slot_instead_of_being_slid_into_it() -> void:
	var bar: HandBar = _make_hand_bar()
	bar.add_card(Card.new(2))
	bar.add_card(Card.new(3))
	bar.add_card(Card.new(4))
	await _frames(2)

	var row: Array[CardUI] = _row(bar)
	assert_int(row.size()).is_equal(3)
	assert_bool(row[2].is_drawing()).is_true()
	var slots: Array[Vector2] = []
	for ui: CardUI in row:
		slots.append(ui.position)
	var worst: float = 0.0
	for frame: int in 20:
		await get_tree().process_frame
		for index: int in row.size():
			worst = maxf(worst, row[index].position.distance_to(slots[index]))
	assert_float(worst).override_failure_message(
		"a dealt card was slid %.3f px out from under its own flight" % worst
	).is_less(0.01)

