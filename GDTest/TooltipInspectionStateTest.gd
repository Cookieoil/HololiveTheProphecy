class_name TooltipInspectionStateTest
extends GdUnitTestSuite
## Locks the tooltip's lifecycle down: when a hovered callout may close, when it is frozen, and
## what a pin has to survive.
##
## `TooltipInspectionState` is a pure `RefCounted`: no scene, no input device, no timer, so
## every window here is measured by handing it a frame of game time. That is what makes the
## mouse, the finger and the pad provably one behaviour rather than three that look alike.

#region Helpers
func _open() -> TooltipInspectionState:
	var state: TooltipInspectionState = TooltipInspectionState.new()
	state.open_preview(false)
	return state


# One frame of `delta` seconds.
func _tick(state: TooltipInspectionState, delta: float = 0.05) -> bool:
	return state.step(delta)
#endregion


#region Opening
func test_a_preview_starts_open_on_its_anchor() -> void:
	var state: TooltipInspectionState = _open()
	assert_bool(state.is_open()).is_true()
	assert_bool(state.is_locked()).is_false()
	assert_int(state.phase).is_equal(TooltipInspectionState.Phase.PREVIEWING)
	assert_bool(state.wants_interaction()).is_true()


func test_a_closed_callout_steers_nothing() -> void:
	var state: TooltipInspectionState = TooltipInspectionState.new()
	assert_bool(state.step(0.05)).is_false()
	assert_int(state.phase).is_equal(TooltipInspectionState.Phase.CLOSED)
	assert_bool(state.wants_interaction()).is_false()
#endregion


#region The grace window
## Leaving the anchor does not close the callout on that frame: the pointer needs a corridor
## wide enough to cross into the panel, or the explanation could never be read.
func test_the_callout_outlives_the_pointer_by_its_grace_window() -> void:
	var state: TooltipInspectionState = _open()
	state.set_anchor_hovered(false)
	assert_bool(_tick(state, 0.01)).is_true()
	assert_bool(_tick(state, 0.01)).is_true()
	assert_bool(state.is_open()).is_true()


func test_the_callout_closes_once_the_grace_window_runs_out() -> void:
	var state: TooltipInspectionState = _open()
	state.set_anchor_hovered(false)
	assert_bool(_tick(state, TooltipInspectionState.HOVER_GRACE_SEC + 0.01)).is_false()
	assert_bool(state.is_open()).is_false()
	assert_int(state.phase).is_equal(TooltipInspectionState.Phase.CLOSED)


## Resting inside the panel freezes it: the pointer can stay there indefinitely.
func test_resting_inside_the_callout_keeps_it_open_indefinitely() -> void:
	var state: TooltipInspectionState = _open()
	state.set_anchor_hovered(false)
	state.set_callout_hovered(true)
	for i: int in range(40):
		assert_bool(_tick(state, 0.1)).is_true()
	assert_bool(state.is_open()).is_true()
	assert_int(state.phase).is_equal(TooltipInspectionState.Phase.INSPECTING)


# The walk from the word to the card is a corridor too, and it belongs to neither of them.
func test_crossing_the_gap_to_a_card_is_covered_by_the_window() -> void:
	var state: TooltipInspectionState = _open()
	state.inspect_keyword("gloom", 0)
	state.set_anchor_hovered(false)
	state.set_callout_hovered(false)
	state.release_keyword()
	assert_bool(_tick(state, 0.06)).is_true()
	state.set_sub_tooltip_hovered(true)
	assert_bool(_tick(state, 0.06)).is_true()
	for i: int in range(20):
		assert_bool(_tick(state, 0.1)).is_true()
	assert_str(state.keyword_id).is_equal("gloom")
#endregion


#region Keyword cards
func test_a_hovered_term_names_the_card_and_its_depth() -> void:
	var state: TooltipInspectionState = _open()
	state.inspect_keyword("true_damage", 1)
	assert_str(state.keyword_id).is_equal("true_damage")
	assert_int(state.keyword_depth).is_equal(1)


# The card leaves the moment nothing holds it, and the callout it sits beside stays.
func test_a_card_leaves_while_the_callout_stays() -> void:
	var state: TooltipInspectionState = _open()
	state.inspect_keyword("gloom", 0)
	state.release_keyword()
	state.set_callout_hovered(true)
	assert_bool(_tick(state, 0.05)).is_true()
	assert_str(state.keyword_id).is_equal("gloom")
	assert_bool(_tick(state, TooltipInspectionState.HOVER_GRACE_SEC + 0.01)).is_true()
	assert_str(state.keyword_id).is_empty()
	assert_bool(state.is_open()).is_true()


# The card under the hand keeps its own term alive, which is what lets a definition be read.
func test_a_card_under_the_hand_keeps_its_term() -> void:
	var state: TooltipInspectionState = _open()
	state.inspect_keyword("shield", 1)
	state.release_keyword()
	state.set_sub_tooltip_hovered(true)
	for i: int in range(20):
		_tick(state, 0.1)
	assert_str(state.keyword_id).is_equal("shield")
	assert_int(state.keyword_depth).is_equal(1)


func test_an_empty_term_never_replaces_the_one_being_read() -> void:
	var state: TooltipInspectionState = _open()
	state.inspect_keyword("gloom", 0)
	state.inspect_keyword("   ", 2)
	assert_str(state.keyword_id).is_equal("gloom")
	assert_int(state.keyword_depth).is_equal(0)
#endregion


#region Pinning
## A finger has no hover, so the pin is what keeps the panel reachable on a touchscreen: it
## ignores every surface and only the player drops it.
func test_a_pin_survives_the_pointer_leaving_everything() -> void:
	var state: TooltipInspectionState = _open()
	state.lock()
	assert_bool(state.is_locked()).is_true()
	state.set_anchor_hovered(false)
	state.set_callout_hovered(false)
	state.set_sub_tooltip_hovered(false)
	for i: int in range(40):
		assert_bool(_tick(state, 0.1)).is_true()
	assert_bool(state.is_open()).is_true()


# A tap on a term pins the callout and opens that term's card, which is the whole touch route:
# tap the word, read the card, tap outside. A stale hover release must not take it away.
func test_a_tapped_term_pins_the_callout_and_names_its_card() -> void:
	var state: TooltipInspectionState = _open()
	state.lock()
	state.pin_keyword("moxie", 0)
	state.release_keyword()
	for i: int in range(20):
		_tick(state, 0.1)
	assert_str(state.keyword_id).is_equal("moxie")
	assert_bool(state.is_locked()).is_true()


## A hovered term is only being read while the pointer is on the words: a pointer that has left
## them is not reading anything, and the card it opened has no business staying on screen. This is
## the bug that survived on `meta_hover_ended` alone, which a pointer leaving the label never fires.
func test_a_hovered_terms_card_leaves_when_the_pointer_leaves_the_words() -> void:
	var state: TooltipInspectionState = _open()
	state.set_callout_hovered(true)
	state.set_body_hovered(true)
	state.inspect_keyword("gloom", 0)
	assert_bool(_tick(state, 0.05)).is_true()
	assert_str(state.keyword_id).is_equal("gloom")

	# Off the words but still over the panel: not reading a term any more.
	state.set_body_hovered(false)
	state.release_keyword()
	for i: int in range(20):
		_tick(state, 0.1)
	assert_str(state.keyword_id).is_equal("")


## The grace window is the corridor from the word into the card: leaving the words is a release,
## but the card survives long enough to be walked into, and stays while it is being hovered.
func test_the_card_survives_the_walk_from_the_word_into_the_card() -> void:
	var state: TooltipInspectionState = _open()
	state.set_callout_hovered(true)
	state.set_body_hovered(true)
	state.inspect_keyword("shield", 0)
	_tick(state, 0.05)

	state.set_body_hovered(false)
	state.release_keyword()
	assert_bool(_tick(state, TooltipInspectionState.HOVER_GRACE_SEC * 0.5)).is_true()
	assert_str(state.keyword_id).is_equal("shield")

	state.set_sub_tooltip_hovered(true)
	for i: int in range(20):
		_tick(state, 0.1)
	assert_str(state.keyword_id).is_equal("shield")

	# And once the card is left too, it goes.
	state.set_sub_tooltip_hovered(false)
	for i: int in range(20):
		_tick(state, 0.1)
	assert_str(state.keyword_id).is_equal("")


func test_a_dismiss_clears_the_pin_the_term_and_the_phase() -> void:
	var state: TooltipInspectionState = _open()
	state.lock()
	state.inspect_keyword("shield", 0)
	state.dismiss()
	assert_bool(state.is_open()).is_false()
	assert_bool(state.is_locked()).is_false()
	assert_str(state.keyword_id).is_empty()
	assert_int(state.keyword_depth).is_equal(0)
#endregion


#region Holding
## The hold is the touch gesture: the callout has to survive the wait for the pin, or it would
## expire before the finger that opened it finished counting.
func test_a_held_finger_keeps_the_callout_open_until_it_pins() -> void:
	var state: TooltipInspectionState = _open()
	state.set_anchor_hovered(false)
	state.begin_hold()
	var elapsed: float = 0.0
	while elapsed < TooltipInspectionState.LONG_PRESS_SEC:
		assert_bool(_tick(state, 0.05)).is_true()
		elapsed += 0.05
	assert_bool(state.is_locked()).is_true()


## A tap is not a hold: letting go early leaves a plain preview, which then expires normally.
func test_letting_go_before_the_pin_matures_leaves_a_plain_preview() -> void:
	var state: TooltipInspectionState = _open()
	state.set_anchor_hovered(false)
	state.begin_hold()
	_tick(state, 0.1)
	state.cancel_hold()
	assert_bool(state.is_locked()).is_false()
	assert_bool(_tick(state, TooltipInspectionState.HOVER_GRACE_SEC + 0.01)).is_false()
	assert_bool(state.is_open()).is_false()


func test_hold_progress_runs_from_nothing_to_the_pin() -> void:
	var state: TooltipInspectionState = _open()
	assert_float(state.hold_progress()).is_equal_approx(0.0, 0.001)
	state.begin_hold()
	assert_float(state.hold_progress()).is_equal_approx(0.0, 0.001)
	_tick(state, TooltipInspectionState.LONG_PRESS_SEC * 0.5)
	assert_float(state.hold_progress()).is_equal_approx(0.5, 0.05)
#endregion


#region Card drags
## A drag holds the button down, so the pointer can never reach the panel: it must not freeze,
## and it must not take a click aimed at a drop target.
func test_a_dragged_card_callout_never_takes_the_pointer() -> void:
	var state: TooltipInspectionState = TooltipInspectionState.new()
	state.open_preview(true)
	assert_bool(state.is_open()).is_true()
	assert_bool(state.wants_interaction()).is_false()
	# Even if the panels report a hover - a card dragged over them - it stays read-only.
	state.set_callout_hovered(true)
	assert_bool(state.wants_interaction()).is_false()


func test_a_dragged_card_callout_still_closes_when_the_drag_leaves() -> void:
	var state: TooltipInspectionState = TooltipInspectionState.new()
	state.open_preview(true)
	state.set_anchor_hovered(false)
	assert_bool(_tick(state, TooltipInspectionState.HOVER_GRACE_SEC + 0.01)).is_false()
	assert_bool(state.is_open()).is_false()
#endregion
