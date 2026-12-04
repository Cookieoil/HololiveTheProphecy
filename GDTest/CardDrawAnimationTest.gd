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


# Minimal HandBar: the real one lives inside BattleScene, which would start a
# whole game, so only the node path HandBar actually needs is built here.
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


# The root viewport outlives this suite, so a test that scaled or resized it must put it back.
func before_test() -> void:
	_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.content_scale_factor = 1.0
	get_tree().root.size = _window_size


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


# Reads one of the fake-3D uniforms, so a test can assert on the card's pose.
func _tilt(ui: CardUI, param: StringName) -> float:
	var material: ShaderMaterial = ui._rig.material
	assert_object(material).is_not_null()
	var raw: Variant = material.get_shader_parameter(param)
	assert_bool(raw is float).is_true()
	var value: float = raw
	return value


func test_every_card_owns_its_fake_3d_material() -> void:
	var first: CardUI = _make_card_ui(Card.new(3))
	var second: CardUI = _make_card_ui(Card.new(4))

	assert_object(first._rig.material).is_not_null()
	assert_object(second._rig.material).is_not_null()
	# A shared material would tilt every card in hand at once.
	assert_object(first._rig.material).is_not_same(second._rig.material)
	# Resting cards stay dead flat, so the warp cannot change how they look.
	assert_float(_tilt(first, "y_rot")).is_equal_approx(0.0, 0.001)
	assert_float(_tilt(second, "x_rot")).is_equal_approx(0.0, 0.001)


func test_dealt_card_starts_face_down_and_lands_flat() -> void:
	var ui: CardUI = _make_card_ui(Card.new(5))
	ui.play_draw_animation(Vector2(740.0, 42.0), 0.0, 0)

	assert_bool(ui.is_drawing()).is_true()
	# It leaves the deck showing its back, i.e. past the 90 degree flip point.
	assert_float(absf(_tilt(ui, "y_rot"))).is_greater(90.0)
	# ...and it starts beyond the right edge of the hand instead of on screen.
	assert_float(ui._visual_root.position.x).is_greater(100.0)

	await await_millis(FLIGHT_SETTLE_MILLIS)

	assert_bool(ui.is_drawing()).is_false()
	assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.01)
	assert_float(_tilt(ui, "x_rot")).is_equal_approx(0.0, 0.01)
	assert_float(ui._visual_root.position.x).is_equal_approx(0.0, 0.01)
	assert_float(ui.modulate.a).is_equal_approx(1.0, 0.001)


func test_card_back_wears_the_emblem_image() -> void:
	# The back a deal flips past is drawn by the shader, and the middle of it is
	# the emblem image rather than the shader's own drawn star. The rig has to
	# hand the shader both the texture and the go-ahead to draw it, or the flip
	# would show a back nobody asked for.
	var ui: CardUI = _make_card_ui(Card.new(3))
	var material: ShaderMaterial = ui._rig.material

	var raw_logo: Variant = material.get_shader_parameter("back_logo")
	assert_bool(raw_logo is Texture2D).is_true()
	var logo: Texture2D = raw_logo
	assert_object(logo).is_same(CardUI.CARD_BACK_LOGO)

	# Drawn far smaller than its source on a moving card, so it has to carry
	# mipmaps: the Compatibility renderer draws a mipmap-filtered texture that
	# has none as solid black.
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
	# What a fast player does by dragging the card before it has settled.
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

	# This refresh runs twice per turn (show_game_state, then
	# show_hand_and_resources) and after every action: it must never tear the row
	# down, or a deal in flight and a hover would both be lost.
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
	# The new card is dealt in from beyond the right edge of the hand.
	assert_bool(row[1].is_drawing()).is_true()
	assert_float(row[1]._visual_root.position.x).is_greater(100.0)


func test_merged_card_appears_in_place_instead_of_flying_in() -> void:
	var bar: HandBar = _make_hand_bar()
	var merged: Card = Card.new(5)
	merged.is_merged = true

	bar.set_hand([merged])

	var ui: CardUI = _row(bar)[0]
	# Forged in hand: it never leaves its slot for the deck, and it is never
	# warped either.
	assert_bool(ui.is_drawing()).is_false()
	assert_float(absf(ui._visual_root.position.x)).is_less(0.01)
	assert_float(absf(ui._visual_root.position.y)).is_less(0.01)
	assert_float(_tilt(ui, "y_rot")).is_equal_approx(0.0, 0.001)
	assert_float(_tilt(ui, "x_rot")).is_equal_approx(0.0, 0.001)


func test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void:
	# A surface resampled by the shader would no longer line up with its slot.
	var ui: CardUI = _make_card_ui(Card.new(6))
	assert_vector(ui._rig.surface.canvas_transform.get_scale()).is_equal(Vector2.ONE)
	assert_vector(Vector2(ui._rig.surface.size)).is_equal(CardUI.QUAD_SIZE)

	# It is only supersampled while the deal needs the extra resolution.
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
	# The dropped card is consumed and taken out of the row straight away, so the
	# survivors can glide into the gap it left.
	assert_int(row.size()).is_equal(1)
	assert_object(row[0].card).is_same(kept)
	assert_bool(dropped_ui.is_consumed()).is_true()


func test_merged_card_is_placed_at_its_model_slot() -> void:
	# A merge replaces two cards with one, and the row has to show the result
	# where the merge happened, not at the far right.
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
	# A card leaving must not teleport the others: they have to travel to their
	# new slot over SLIDE_TIME.
	var bar: HandBar = _make_hand_bar()
	var first: Card = Card.new(2)
	var second: Card = Card.new(3)
	var third: Card = Card.new(5)
	bar.set_hand([first, second, third])

	# Let the row settle first, so the starting slots are the real ones.
	await await_millis(60)
	var last_ui: CardUI = _row(bar)[2]
	var start_x: float = last_ui.position.x

	bar.remove_card(second)
	await await_millis(30)
	var early_x: float = last_ui.position.x
	await await_millis(400)
	var settled_x: float = last_ui.position.x

	# It is on its way after a couple of frames...
	assert_float(early_x).is_less(start_x)
	# ...and it is still travelling, i.e. it did not snap there in one step.
	assert_float(settled_x).is_less(early_x)


func test_the_card_footprint_matches_its_layout_slot() -> void:
	# The fake-3D rig must not change how big a card is, or the hand spacing
	# would drift. The padded quad has to be exactly the card plus its padding,
	# so the visible card body lines up with the 100x145 layout slot.
	var ui: CardUI = _make_card_ui(Card.new(3))
	assert_vector(ui._rig.quad.size).is_equal(CardUI.QUAD_SIZE)
	assert_vector(ui._rig.quad.position).is_equal(-CardUI.CARD_PADDING)
	assert_vector(CardUI.QUAD_SIZE).is_equal(CardUI.CARD_SIZE + CardUI.CARD_PADDING * 2.0)


func test_hover_scales_the_card_without_warping_it() -> void:
	# Hovering may only scale and lift the card. Any 3D tilt would stretch the
	# near edge past the card's own footprint and make the size and spacing of
	# the hand look wrong, so the warp has to stay flat.
	var ui: CardUI = _make_card_ui(Card.new(4))
	ui._animate_hover(true)

	# Mouse motion across the card - including right at its edge - must be inert.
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

	# It starts showing its back - past the 90 degree flip point - and ends facing the
	# player again, riding the same settle curve at both ends of the flip.
	var first_yaw: float = DRAW_POSE_SAMPLES[0][5]
	var last_yaw: float = DRAW_POSE_SAMPLES[DRAW_POSE_SAMPLES.size() - 1][5]
	assert_float(absf(first_yaw)).is_greater(90.0)
	assert_float(absf(last_yaw)).is_less(1.0)
	assert_float(CardUI._settle(0.0)).is_equal_approx(0.0, 0.0001)
	assert_float(CardUI._settle(1.0)).is_greater(0.99)

