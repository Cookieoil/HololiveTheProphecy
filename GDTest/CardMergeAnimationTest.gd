class_name CardMergeAnimationTest
extends GdUnitTestSuite
## Locks in the merge: the card the player was carrying is picked up from the
## exact point they released it, the two cards drift into each other and fold
## closed into one edge, and the merged card opens back out of that edge.
##   - the merge starts where the card was released, at the drag preview's size,
##     and not from the slot it was dragged out of
##   - the two cards are never taken off screen before the merged card is on it
##     (they are children of the node that used to be dimmed to hide it)
##   - the two cards fold over and the merged card takes over from that exact pose,
##     angle and faintness, unfolding out of it into the card they became
##   - the fold runs all the way to edge on, but its last stretch is faded rather
##     than drawn, so it never ends in a thin bright line
##   - the merged card is drawn in front of both, flat again and back on the
##     layout grid once it is over
##   - the survivors of the merge glide into the gap it left
##   - the hand refresh BattleScene fires after every action reuses the merging
##     card instead of interrupting it
##   - grabbing the card mid-merge leaves it flat, visible and grabbable
##   - a double merge produces a free-play card, and every card in hand wears the
##     same frame whatever it has been through

## Comfortably longer than CardUI's converge + reveal.
const MERGE_SETTLE_MILLIS: int = 900
## The window the game ships at: the resting surface is asserted 1:1 with the slot at this
## size, and a headless runner would otherwise open a zero-sized window and answer differently.
const WINDOW_SIZE: Vector2i = Vector2i(1280, 720)
## Just past the point the two cards have folded away and the merged card has
## taken over from the edge they left: CardUI.MERGE_CONVERGE_TIME plus a margin.
const FOLDED_MILLIS: int = 360
## Part way through CardUI.MERGE_CONVERGE_TIME, for looking at cards mid-drift.
const HALF_WAY_MILLIS: int = 150
## Long enough for the hand layout to settle, so slot positions are real.
const LAYOUT_SETTLE_MILLIS: int = 60
## The real card scene, for the one check that needs a card built by hand instead of by
## the bar it would belong to.
const CARD_SCENE: PackedScene = preload("res://Scenes/Cards/CardUI.tscn")
## The converge's canonical sample points, pinned as literals. Per row: `u`, the fraction
## of the way from the release point to the merged card's slot, the travelling plate's
## scale, its yaw, its pitch and its alpha.
const CONVERGE_POSE_SAMPLES: Array = [
	[0.0, 0.0, 1.040000, 0.000000, 0.000000, 1.000000],
	[0.5, 0.5, 1.020000, 2.049587, 0.877258, 1.000000],
	[0.85, 0.9865, 1.000540, 71.933884, 6.511499, 0.967852],
	[1.0, 1.0, 1.000000, 88.000000, 0.000000, 0.000000],
]
## The reveal's canonical sample points, pinned as literals. Per row: `u`, the merged
## card's scale, its alpha, the warp yaw and the warp pitch.
const REVEAL_POSE_SAMPLES: Array = [
	[0.0, 1.100000, 0.000000, 88.000000, 0.000000],
	[0.4, 1.000000, 1.000000, 19.008000, 6.276914],
	[1.0, 1.000205, 1.000000, 0.000000, 0.000000],
]

#region Private Variables
var _window_size: Vector2i = Vector2i.ZERO
#endregion


func before_test() -> void:
	_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _window_size


func _make_hand_bar(parent: Node = null) -> HandBar:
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
	if parent == null:
		add_child(bar)
	else:
		parent.add_child(bar)
	return bar


func _row(bar: HandBar) -> Array[CardUI]:
	var result: Array[CardUI] = []
	for child: Node in bar.cards_row.get_children():
		var ui: CardUI = child as CardUI
		if ui != null:
			result.append(ui)
	return result


func _card_ui(bar: HandBar, card: Card) -> CardUI:
	var ui: CardUI = bar._find_card_ui(card)
	assert_object(ui).is_not_null()
	return ui


func _plates(ui: CardUI) -> Array[ForgePlate]:
	var result: Array[ForgePlate] = []
	for child: Node in ui.bounds.get_children():
		var plate: ForgePlate = child as ForgePlate
		if plate != null:
			result.append(plate)
	result.sort_custom(
		func(a: ForgePlate, b: ForgePlate) -> bool:
			return String(a.name) < String(b.name)
	)
	return result


func _tilt(ui: CardUI, param: StringName) -> float:
	var material: ShaderMaterial = ui._rig.material
	assert_object(material).is_not_null()
	var raw: Variant = material.get_shader_parameter(param)
	assert_bool(raw is float).is_true()
	var value: float = raw
	return value


func _ready_hand(bar: HandBar, values: Array[int]) -> GameState:
	var state: GameState = GameState.new()
	var hand: Array[Card] = []
	for value: int in values:
		hand.append(Card.new(value))
	state.hand = hand
	bar.set_hand(state.hand)
	return state


func _merge_on_state(bar: HandBar, state: GameState, index_a: int, index_b: int) -> Card:
	var card_a: Card = state.hand[index_a]
	var card_b: Card = state.hand[index_b]
	var merged: Card = state.try_merge(card_a, card_b)
	assert_object(merged).is_not_null()
	bar.play_merge(card_a, card_b, merged, state.hand)
	return merged



func test_the_two_cards_are_mounted_where_they_were_and_the_layout_never_moves() -> void:
	var bar: HandBar = _make_hand_bar()
	var a: Card = Card.new(2)
	var b: Card = Card.new(3)
	var last: Card = Card.new(5)
	bar.set_hand([a, b, last])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var a_centre: Vector2 = _card_ui(bar, a).centre()
	var b_centre: Vector2 = _card_ui(bar, b).centre()
	var merged_slot: Vector2 = _card_ui(bar, a).position

	var merged: Card = Card.new(5)
	merged.is_merged = true
	bar.play_merge(a, b, merged, [merged, last])

	var merged_ui: CardUI = _card_ui(bar, merged)
	assert_bool(merged_ui.is_merging()).is_true()
	assert_bool(merged_ui._visual_root.visible).is_false()
	assert_float(merged_ui.modulate.a).is_equal_approx(1.0, 0.001)
	assert_int(merged_ui.get_index()).is_equal(0)

	var plates: Array[ForgePlate] = _plates(merged_ui)
	assert_int(plates.size()).is_equal(2)
	assert_float(plates[0].centre().distance_to(a_centre)).is_less(0.5)
	assert_float(plates[1].centre().distance_to(b_centre)).is_less(0.5)
	assert_float(plates[0].scale.x).is_equal_approx(1.0, 0.001)
	assert_float(absf(plates[0].tilt().x)).is_less(1.0)

	await await_millis(LAYOUT_SETTLE_MILLIS)
	assert_vector(merged_ui.position).is_equal(merged_slot)
	assert_int(bar.cards_row.get_child_count()).is_equal(2)
	assert_object(_card_ui(bar, last)).is_not_null()


## The point of the whole animation: the card the player was carrying is picked
## up where they let go of it, not where it was dragged out of.
func test_the_merge_starts_from_where_the_card_was_released() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var dragged: Card = state.hand[1]
	var target: Card = state.hand[2]
	var slot_centre: Vector2 = _card_ui(bar, dragged).centre()
	var target_centre: Vector2 = _card_ui(bar, target).centre()
	var released: Vector2 = slot_centre + Vector2(-140.0, -90.0)

	bar.note_merge_release(dragged, released)
	var merged: Card = state.try_merge(dragged, target)
	assert_object(merged).is_not_null()
	bar.play_merge(dragged, target, merged, state.hand)

	var merged_ui: CardUI = _card_ui(bar, merged)
	var plates: Array[ForgePlate] = _plates(merged_ui)
	assert_int(plates.size()).is_equal(2)
	assert_float(plates[0].centre().distance_to(released)).is_less(0.5)
	assert_float(plates[0].centre().distance_to(slot_centre)).is_greater(100.0)
	assert_float(plates[0].scale.x).is_equal_approx(CardUI.DRAG_PREVIEW_SCALE, 0.001)
	assert_float(plates[1].centre().distance_to(target_centre)).is_less(0.5)

	await await_millis(HALF_WAY_MILLIS)
	var live: Array[ForgePlate] = _plates(merged_ui)
	assert_int(live.size()).is_equal(2)
	var landing: Vector2 = merged_ui.centre()
	var travelled: float = live[0].centre().distance_to(released)
	assert_float(travelled).is_greater(5.0)
	assert_float(travelled).is_less(released.distance_to(landing) - 5.0)

	await await_millis(MERGE_SETTLE_MILLIS)
	assert_bool(merged_ui.is_merging()).is_false()
	assert_object(_card_ui(bar, merged)).is_same(merged_ui)


## Closing the merge window as the decision returns must not wipe the point the merge it just
## emitted folds from: BattleScene does that before the turn loop runs `play_merge`, and a
## cleared point is what made a dropped merge fold out of its slot instead of from the cursor.
func test_closing_the_window_keeps_the_point_the_emitted_merge_folds_from() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var dragged: Card = state.hand[1]
	var target: Card = state.hand[2]
	var released: Vector2 = _card_ui(bar, dragged).centre() + Vector2(-140.0, -90.0)
	bar.note_merge_release(dragged, released)
	bar.set_merge_input_enabled(false)

	var merged: Card = state.try_merge(dragged, target)
	assert_object(merged).is_not_null()
	bar.play_merge(dragged, target, merged, state.hand)

	var plates: Array[ForgePlate] = _plates(_card_ui(bar, merged))
	assert_int(plates.size()).is_equal(2)
	assert_float(plates[0].centre().distance_to(released)).is_less(0.5)
	assert_float(plates[0].scale.x).is_equal_approx(CardUI.DRAG_PREVIEW_SCALE, 0.001)


## A merge queued while an ally's skill played folds from the hand, not from the point it was
## dropped at: the card has been back in its slot for the whole cast, so the stale point would
## snap it out of the row into mid-air when the turn loop finally runs it.
func test_a_queued_merge_folds_from_the_hand_instead_of_the_stale_drop_point() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	state.merges_left = 1
	bar.game_state = state
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var dragged: Card = state.hand[1]
	var target: Card = state.hand[2]
	var slot_centre: Vector2 = _card_ui(bar, dragged).centre()
	var released: Vector2 = slot_centre + Vector2(-140.0, -90.0)
	bar.note_merge_release(dragged, released)
	assert_bool(bar.buffer_merge(dragged, target)).is_true()
	assert_bool(bar.take_pending_merge(state).is_empty()).is_false()

	var merged: Card = state.try_merge(dragged, target)
	assert_object(merged).is_not_null()
	bar.play_merge(dragged, target, merged, state.hand)

	var plates: Array[ForgePlate] = _plates(_card_ui(bar, merged))
	assert_int(plates.size()).is_equal(2)
	assert_float(plates[0].centre().distance_to(slot_centre)).is_less(0.5)
	assert_float(plates[0].centre().distance_to(released)).is_greater(100.0)
	assert_float(plates[0].scale.x).is_equal_approx(1.0, 0.001)


## A merge driven on the model rather than by a drag has no release point to pick
## up from, so the carried card starts from its own slot instead.
func test_a_merge_with_no_release_starts_from_the_cards_own_slot() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var dragged: Card = state.hand[1]
	var slot_centre: Vector2 = _card_ui(bar, dragged).centre()

	var merged: Card = _merge_on_state(bar, state, 1, 2)

	var plates: Array[ForgePlate] = _plates(_card_ui(bar, merged))
	assert_int(plates.size()).is_equal(2)
	assert_float(plates[0].centre().distance_to(slot_centre)).is_less(0.5)
	assert_float(plates[0].scale.x).is_equal_approx(1.0, 0.001)


## The two cards fold over as they arrive, and the merged card takes over from
## that exact pose - the same angle and the same faintness - and unfolds out of
## it. The fold goes all the way to edge on; the last stretch of it is faded
## rather than drawn, because a card near edge on is a thin bright line.
func test_the_cards_fold_over_and_the_merged_card_unfolds_out_of_the_same_pose() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	await await_millis(LAYOUT_SETTLE_MILLIS)
	var merged: Card = _merge_on_state(bar, state, 1, 2)
	var merged_ui: CardUI = _card_ui(bar, merged)

	var first_fold: float = -1.0
	var deepest_fold: float = 0.0
	var opaque_fold: float = 0.0
	var last_plate_alpha: float = 1.0
	var first_open_yaw: float = -1.0
	var became_visible: bool = false
	for _sample: int in 120:
		await await_millis(8)
		var plates: Array[ForgePlate] = _plates(merged_ui)
		if not plates.is_empty():
			var yaw: float = plates[0].tilt().x
			if first_fold < 0.0:
				first_fold = yaw
			deepest_fold = maxf(deepest_fold, yaw)
			last_plate_alpha = plates[0].modulate.a
			if plates[0].modulate.a > 0.99:
				opaque_fold = maxf(opaque_fold, yaw)
		if merged_ui._visual_root.visible and not became_visible:
			became_visible = true
			first_open_yaw = _tilt(merged_ui, "y_rot")
		if not merged_ui.is_merging():
			break

	assert_float(first_fold).is_less(5.0)
	assert_float(deepest_fold).is_equal_approx(CardUI.MERGE_FOLD_YAW, 2.0)
	assert_float(opaque_fold).is_less_equal(CardUI.MERGE_FADE_FROM_YAW + 2.0)
	assert_float(last_plate_alpha).is_less(0.15)

	assert_bool(became_visible).is_true()
	assert_float(first_open_yaw).is_greater(40.0)

	await await_millis(MERGE_SETTLE_MILLIS)
	assert_float(_tilt(merged_ui, "y_rot")).is_equal_approx(0.0, 0.01)
	assert_float(_tilt(merged_ui, "x_rot")).is_equal_approx(0.0, 0.01)
	assert_float(merged_ui.modulate.a).is_equal_approx(1.0, 0.01)
	assert_bool(merged_ui._visual_root.visible).is_true()
	assert_float(merged_ui._visual_root.scale.x).is_equal_approx(1.0, 0.01)
	assert_int(_plates(merged_ui).size()).is_equal(0)


## A card at the fold angle must not be drawn at all. This curve is the whole
## reason the fold can run all the way to edge on without ending in a thin bright
## line, and both sides of the hand over read it, so this is what keeps them in
## step: at the fold angle the two cards and the card they become are all equally
## invisible.
func test_a_card_at_the_fold_angle_is_not_drawn_at_all() -> void:
	assert_float(CardUI._fold_visibility(0.0)).is_equal_approx(1.0, 0.001)
	assert_float(CardUI._fold_visibility(CardUI.MERGE_FADE_FROM_YAW)).is_equal_approx(1.0, 0.001)
	assert_float(CardUI._fold_visibility(CardUI.MERGE_FOLD_YAW)).is_equal_approx(0.0, 0.001)
	var middle: float = (CardUI.MERGE_FADE_FROM_YAW + CardUI.MERGE_FOLD_YAW) * 0.5
	var half_way: float = CardUI._fold_visibility(middle)
	assert_float(half_way).is_greater(0.3)
	assert_float(half_way).is_less(0.7)
	assert_float(CardUI._fold_visibility(-middle)).is_equal_approx(half_way, 0.001)


func test_the_merged_card_settles_flat_and_the_merge_is_cleaned_up() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	var merged: Card = _merge_on_state(bar, state, 1, 2)
	var merged_ui: CardUI = _card_ui(bar, merged)
	assert_bool(merged_ui.is_merging()).is_true()

	await await_millis(MERGE_SETTLE_MILLIS)

	assert_bool(merged_ui.is_merging()).is_false()
	assert_int(_plates(merged_ui).size()).is_equal(0)
	assert_bool(merged_ui._visual_root.visible).is_true()
	assert_float(merged_ui.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(merged_ui._visual_root.position.x).is_equal_approx(0.0, 0.01)
	assert_float(merged_ui._visual_root.position.y).is_equal_approx(0.0, 0.01)
	assert_float(merged_ui._visual_root.scale.x).is_equal_approx(1.0, 0.01)
	assert_float(_tilt(merged_ui, "x_rot")).is_equal_approx(0.0, 0.01)
	assert_float(_tilt(merged_ui, "y_rot")).is_equal_approx(0.0, 0.01)
	assert_vector(merged_ui._rig.surface.canvas_transform.get_scale()).is_equal(Vector2.ONE)
	assert_vector(Vector2(merged_ui._rig.surface.size)).is_equal(CardUI.QUAD_SIZE)


func test_the_merged_card_takes_the_slot_the_merge_produced() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	var merged: Card = _merge_on_state(bar, state, 1, 2)

	var row: Array[CardUI] = _row(bar)
	assert_int(row.size()).is_equal(2)
	assert_object(row[1].card).is_same(merged)
	assert_int(row[1].card.get_effective_value()).is_equal(8)

	await await_millis(MERGE_SETTLE_MILLIS)
	assert_object(_row(bar)[1].card).is_same(merged)
	assert_int(bar.cards_row.get_child_count()).is_equal(2)



func test_the_hand_refresh_reuses_the_merging_card() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	await await_millis(LAYOUT_SETTLE_MILLIS)
	var merged: Card = _merge_on_state(bar, state, 1, 2)
	var merged_ui: CardUI = _card_ui(bar, merged)

	# INV: post-action hand refresh must not tear the merge down.
	bar.set_hand(state.hand)

	assert_object(_card_ui(bar, merged)).is_same(merged_ui)
	assert_bool(merged_ui.is_merging()).is_true()
	assert_int(_plates(merged_ui).size()).is_equal(2)

	await await_millis(MERGE_SETTLE_MILLIS)
	assert_bool(merged_ui.is_merging()).is_false()
	assert_int(_plates(merged_ui).size()).is_equal(0)


func test_the_hand_refresh_never_slides_the_merging_card() -> void:
	var bar: HandBar = _make_hand_bar()
	var first: Card = Card.new(2)
	var second: Card = Card.new(3)
	var third: Card = Card.new(5)
	bar.set_hand([first, second, third])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var merged_slot: Vector2 = _card_ui(bar, second).position
	var merged: Card = Card.new(8)
	merged.is_merged = true
	bar.play_merge(second, third, merged, [first, merged])
	var merged_ui: CardUI = _card_ui(bar, merged)

	bar.set_hand([first, merged])
	await await_millis(HALF_WAY_MILLIS)

	assert_bool(merged_ui.is_merging()).is_true()
	assert_int(_plates(merged_ui).size()).is_equal(2)
	assert_vector(merged_ui.position).is_equal(merged_slot)


func test_grabbing_a_merging_card_snaps_it_flat() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	var merged: Card = _merge_on_state(bar, state, 1, 2)
	var merged_ui: CardUI = _card_ui(bar, merged)

	merged_ui._finish_merge_immediate()

	assert_bool(merged_ui.is_merging()).is_false()
	assert_int(_plates(merged_ui).size()).is_equal(0)
	assert_bool(merged_ui._visual_root.visible).is_true()
	assert_float(merged_ui.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(merged_ui._visual_root.position.x).is_equal_approx(0.0, 0.001)
	assert_float(merged_ui._visual_root.scale.x).is_equal_approx(1.0, 0.001)
	assert_float(_tilt(merged_ui, "x_rot")).is_equal_approx(0.0, 0.001)
	assert_float(_tilt(merged_ui, "y_rot")).is_equal_approx(0.0, 0.001)


func test_the_survivors_glide_into_the_gap_the_merge_left() -> void:
	var bar: HandBar = _make_hand_bar()
	var first: Card = Card.new(2)
	var second: Card = Card.new(3)
	var third: Card = Card.new(5)
	bar.set_hand([first, second, third])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var merged_slot_x: float = _card_ui(bar, second).position.x
	var third_start_x: float = _card_ui(bar, third).position.x

	var merged: Card = Card.new(8)
	merged.is_merged = true
	bar.play_merge(second, third, merged, [first, merged])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	assert_float(_card_ui(bar, merged).position.x).is_less(third_start_x)
	assert_float(_card_ui(bar, merged).position.x).is_equal_approx(merged_slot_x, 0.5)
	assert_float(_card_ui(bar, first).position.x).is_equal_approx(0.0, 0.5)
	assert_int(_row(bar).size()).is_equal(2)



func test_a_double_merge_merges_a_free_play_card() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [4, 2, 2, 6])
	await await_millis(LAYOUT_SETTLE_MILLIS)

	var first_merge: Card = _merge_on_state(bar, state, 0, 1)
	assert_bool(first_merge.is_merged).is_true()
	await await_millis(MERGE_SETTLE_MILLIS)

	var target: Card = state.hand[2]
	var doubled: Card = state.try_merge(first_merge, target)
	assert_object(doubled).is_not_null()
	assert_bool(doubled.is_double_merged).is_true()
	bar.play_merge(first_merge, target, doubled, state.hand)

	var merged_ui: CardUI = _card_ui(bar, doubled)
	assert_bool(merged_ui.is_merging()).is_true()
	assert_int(_plates(merged_ui).size()).is_equal(2)

	await await_millis(MERGE_SETTLE_MILLIS)
	assert_bool(merged_ui.is_merging()).is_false()
	assert_int(merged_ui.card.get_effective_value()).is_equal(13)
	assert_bool(merged_ui.card.costs_action()).is_false()


## Every card wears the same frame, whatever it has been through. Merging used to
## repaint the frame, which made a merged card look like a different object
## rather than the card it came from.
func test_every_card_wears_the_same_frame() -> void:
	var bar: HandBar = _make_hand_bar()
	var base: Card = Card.new(3)
	var merged: Card = Card.new(8)
	merged.is_merged = true
	var doubled: Card = Card.new(13)
	doubled.is_merged = true
	doubled.is_double_merged = true
	bar.set_hand([base, merged, doubled])

	for card: Card in [base, merged, doubled]:
		var frame: StyleBoxFlat = _card_ui(bar, card).frame_style()
		assert_object(frame).is_not_null()
		assert_bool(frame.bg_color.is_equal_approx(CardUI.CARD_BG_COLOR)).is_true()
		assert_bool(frame.border_color.is_equal_approx(CardUI.CARD_BORDER_COLOR)).is_true()
		assert_int(frame.border_width_left).is_equal(CardUI.CARD_BORDER_WIDTH)


## The user-visible contract: the two cards must never be taken off screen before
## the merged card is on it. They are children of the very node that used to be
## dimmed to hide it, so this samples the whole merge and checks that neither the
## dimming nor an early hand over can come back.
func test_the_two_cards_are_never_hidden_before_the_merged_card() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	await await_millis(LAYOUT_SETTLE_MILLIS)
	var merged: Card = _merge_on_state(bar, state, 1, 2)
	var merged_ui: CardUI = _card_ui(bar, merged)

	var dimmed_frames: int = 0
	var blank_frames: int = 0
	var travel_frames: int = 0
	var became_visible: bool = false
	for _sample: int in 80:
		await await_millis(5)
		var plates: Array[ForgePlate] = _plates(merged_ui)
		if merged_ui.modulate.a < 1.0 and not plates.is_empty():
			dimmed_frames += 1
		if merged_ui._visual_root.visible:
			became_visible = true
			continue
		if plates.size() == 2:
			if plates[0].modulate.a > 0.99 and plates[1].modulate.a > 0.99:
				travel_frames += 1
		else:
			blank_frames += 1

	assert_bool(became_visible).is_true()
	assert_int(dimmed_frames).is_equal(0)
	assert_int(blank_frames).is_equal(0)
	assert_int(travel_frames).is_greater(10)


## The card that comes out of the merge has to be the thing the player watches,
## so both cards that made it are parked behind it in the draw order.
func test_the_merged_card_is_drawn_in_front_of_the_two_cards_that_made_it() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	var merged: Card = _merge_on_state(bar, state, 1, 2)
	var merged_ui: CardUI = _card_ui(bar, merged)

	var plates: Array[ForgePlate] = _plates(merged_ui)
	assert_int(plates.size()).is_equal(2)
	for plate: ForgePlate in plates:
		assert_int(plate.get_index()).is_less(merged_ui._visual_root.get_index())


## The two cards are drawn in viewport space, detached from the hand's layout, so
## the merge can glide between the point of release and the slot it lands in
## without either having to be expressed in the card's own local pixels.
func test_the_two_cards_are_drawn_detached_from_the_hand_layout() -> void:
	var bar: HandBar = _make_hand_bar()
	var state: GameState = _ready_hand(bar, [2, 3, 5])
	var merged: Card = _merge_on_state(bar, state, 1, 2)

	for plate: ForgePlate in _plates(_card_ui(bar, merged)):
		assert_bool(plate.top_level).is_true()


## A stand-in for the live scene: the node an upward walk used to reach the state
## through, by reading `game_manager.state` off a parent chain. It answers both
## properties, so a check can prove nothing reads them on the way down.
class StubSceneRoot extends Node:
	## What an upward walk looked for on every ancestor.
	var game_manager: Node
	var state: GameState


## The hand is told its state, it does not go looking for one: a GameState one node up
## is invisible, and only the push from the scene's show_game_state() makes merge rules
## available. That is the whole wiring contract - nothing here walks up the tree.
func test_the_hand_takes_its_state_from_the_scene_pushing_it_down() -> void:
	var root := StubSceneRoot.new()
	var state: GameState = GameState.new()
	root.state = state
	root.game_manager = root
	add_child(root)
	var bar: HandBar = _make_hand_bar(root)

	assert_object(bar._get_game_state()).is_null()

	bar.game_state = state
	assert_object(bar._get_game_state()).is_equal(state)


## A card belongs to the bar that handed it one and to no other: a card sitting under a
## real HandBar it was never handed to claims nothing, because the link is the
## reference passed into `setup()` rather than a search of the card's ancestors.
func test_a_card_claims_only_the_bar_it_was_handed_to() -> void:
	var bar: HandBar = _make_hand_bar()
	var hand: Array[Card] = [Card.new(4)]
	bar.set_hand(hand)
	assert_object(_card_ui(bar, hand[0]).hand_bar).is_equal(bar)

	var orphan: CardUI = CARD_SCENE.instantiate()
	bar.add_child(orphan)
	orphan.setup(Card.new(5))
	assert_object(orphan._resolve_hand_bar()).is_null()


## Locks the exact converge and reveal pose math at the canonical sample points: the two
## cards travel flat, bank and fold to edge on, and the card they become takes over from
## that pose and unfolds out of it into the card the two of them made.
func test_merge_pose_math_matches_pinned_samples() -> void:
	var ui: CardUI = CARD_SCENE.instantiate()
	add_child(ui)
	ui.setup(Card.new(8))
	var plate_a: ForgePlate = ui.make_merge_plate()
	var plate_b: ForgePlate = ui.make_merge_plate()
	var start_a: Vector2 = Vector2(200.0, 500.0)
	var start_b: Vector2 = Vector2(400.0, 500.0)
	ui._animator.merge_plate_a = plate_a
	ui._animator.merge_plate_b = plate_b
	ui._mount_merge_plate(plate_a, start_a, CardUI.FORGE_PLATE_A)
	ui._mount_merge_plate(plate_b, start_b, CardUI.FORGE_PLATE_B)
	ui._animator.merge_start_a = start_a
	ui._animator.merge_start_b = start_b
	ui._animator.merge_start_scale_a = CardUI.DRAG_PREVIEW_SCALE

	var landing: Vector2 = ui.centre()

	for sample: Array in CONVERGE_POSE_SAMPLES:
		var u: float = sample[0]
		var eased: float = sample[1]
		var scale: float = sample[2]
		var yaw: float = sample[3]
		var pitch: float = sample[4]
		var alpha: float = sample[5]

		ui._pose_converge(u)
		assert_float(plate_a.centre().distance_to(start_a.lerp(landing, eased))).is_less(0.5)
		assert_float(plate_a.scale.x).is_equal_approx(scale, 0.001)
		assert_float(plate_a.tilt().x).is_equal_approx(yaw, 0.05)
		assert_float(plate_a.tilt().y).is_equal_approx(pitch, 0.05)
		assert_float(plate_a.modulate.a).is_equal_approx(alpha, 0.001)

	for sample: Array in REVEAL_POSE_SAMPLES:
		var u: float = sample[0]
		var scale: float = sample[1]
		var alpha: float = sample[2]
		var yaw: float = sample[3]
		var pitch: float = sample[4]

		ui._pose_reveal(u)
		assert_float(ui._visual_root.scale.x).is_equal_approx(scale, 0.001)
		assert_float(ui.modulate.a).is_equal_approx(alpha, 0.001)
		assert_float(_tilt(ui, "y_rot")).is_equal_approx(yaw, 0.05)
		assert_float(_tilt(ui, "x_rot")).is_equal_approx(pitch, 0.05)

	ui._clear_merge_plates()

