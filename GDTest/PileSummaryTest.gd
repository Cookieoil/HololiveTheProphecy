class_name PileSummaryTest
extends GdUnitTestSuite
## Locks the read-only views the pile viewer renders (Core/PileSummary.gd).
##
## The draw pile is the one pile a viewer must not read back in order: its order is what the
## next draw takes, so a sort that happened in place - or a list handed back with the deck's
## own order - would leak what is coming. Every case below therefore checks the copy *and*
## the array it came from.

func _values(cards: Array[Card]) -> Array[int]:
	var values: Array[int] = []
	for card: Card in cards:
		values.append(card.get_effective_value())
	return values


func test_the_draw_pile_reads_lowest_first_and_leaves_the_deck_alone() -> void:
	Card.reset_id_counter()
	var deck: Array[Card] = [Card.new(5), Card.new(2), Card.new(3), Card.new(2)]
	var before: Array[int] = _values(deck)

	var ordered: Array[Card] = PileSummary.ordered_deck(deck)

	assert_array(_values(ordered)).contains_exactly([2, 2, 3, 5])
	assert_array(_values(deck)).is_equal(before)
	assert_int(ordered[0].id).is_less(ordered[1].id)


func test_a_buff_and_a_debuff_are_read_into_the_sort() -> void:
	Card.reset_id_counter()
	var deck: Array[Card] = [Card.new(4), Card.new(6), Card.new(3)]
	deck[0].value_buff = 4
	deck[1].value_debuff = 5

	var ordered: Array[Card] = PileSummary.ordered_deck(deck)

	assert_array(_values(ordered)).contains_exactly([1, 3, 8])


func test_the_discard_pile_reads_most_recent_first() -> void:
	Card.reset_id_counter()
	var discard: Array[Card] = [Card.new(2), Card.new(3), Card.new(5)]

	var ordered: Array[Card] = PileSummary.ordered_discard(discard)

	assert_array(_values(ordered)).contains_exactly([5, 3, 2])
	assert_array(_values(discard)).contains_exactly([2, 3, 5])


func test_the_counts_split_a_pile_by_value_and_parity() -> void:
	Card.reset_id_counter()
	var cards: Array[Card] = [Card.new(2), Card.new(2), Card.new(3), Card.new(5)]
	var empty: Array[Card] = []

	assert_that(PileSummary.count_by_value(cards)).is_equal({2: 2, 3: 1, 5: 1})
	assert_that(PileSummary.parity_counts(cards)).is_equal({"total": 4, "odd": 2, "even": 2})
	assert_that(PileSummary.parity_counts(empty)).is_equal({"total": 0, "odd": 0, "even": 0})
