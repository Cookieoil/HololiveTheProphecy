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
	var values_before: Array[int] = _values(deck)

	var ordered: Array[Card] = PileSummary.ordered_deck(deck)

	assert_array(_values(ordered)).contains_exactly([2, 2, 3, 5])
	assert_array(_values(deck)).is_equal(values_before)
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


func test_a_value_sort_reads_from_either_end() -> void:
	Card.reset_id_counter()
	var cards: Array[Card] = [Card.new(5), Card.new(2), Card.new(3)]
	var key: PileSummary.SortKey = PileSummary.SortKey.VALUE

	assert_array(_values(PileSummary.sort_cards(cards, key, true))).is_equal([2, 3, 5])
	assert_array(_values(PileSummary.sort_cards(cards, key, false))).is_equal([5, 3, 2])
	assert_array(_values(cards)).is_equal([5, 2, 3])


func test_a_parity_sort_groups_the_two_skills_and_flips_with_the_direction() -> void:
	Card.reset_id_counter()
	var cards: Array[Card] = [Card.new(2), Card.new(5), Card.new(4), Card.new(3)]
	var key: PileSummary.SortKey = PileSummary.SortKey.PARITY

	assert_array(_values(PileSummary.sort_cards(cards, key, true))).is_equal([3, 5, 2, 4])
	assert_array(_values(PileSummary.sort_cards(cards, key, false))).is_equal([4, 2, 5, 3])


func test_a_merge_sort_reads_the_ladder_from_either_end() -> void:
	Card.reset_id_counter()
	var base: Card = Card.new(4)
	var merged: Card = Card.new(4)
	merged.is_merged = true
	var double: Card = Card.new(4)
	double.is_double_merged = true
	var cards: Array[Card] = [double, base, merged]
	var key: PileSummary.SortKey = PileSummary.SortKey.MERGE

	var ascending: Array[Card] = PileSummary.sort_cards(cards, key, true)
	var descending: Array[Card] = PileSummary.sort_cards(cards, key, false)

	assert_int(PileSummary.merge_tier(ascending[0])).is_equal(0)
	assert_int(PileSummary.merge_tier(ascending[1])).is_equal(1)
	assert_int(PileSummary.merge_tier(ascending[2])).is_equal(2)
	assert_int(PileSummary.merge_tier(descending[0])).is_equal(2)


func test_a_discard_chronology_reads_the_newest_card_either_way_round() -> void:
	Card.reset_id_counter()
	var discard: Array[Card] = [Card.new(2), Card.new(3), Card.new(5)]
	var key: PileSummary.SortKey = PileSummary.SortKey.RECENT

	var newest_first: Array[Card] = PileSummary.sort_cards(discard, key, false, true)
	var oldest_first: Array[Card] = PileSummary.sort_cards(discard, key, true, true)

	assert_array(_values(newest_first)).is_equal([5, 3, 2])
	assert_array(_values(oldest_first)).is_equal([2, 3, 5])
	assert_array(_values(discard)).is_equal([2, 3, 5])


func test_a_draw_pile_refuses_the_chronology_it_must_never_print() -> void:
	Card.reset_id_counter()
	var deck: Array[Card] = [Card.new(5), Card.new(2), Card.new(3)]

	# Without the caller's permission the chronology falls back to value, so the draw order
	# cannot be read out of a sort that was never offered for this pile.
	var ordered: Array[Card] = PileSummary.sort_cards(deck, PileSummary.SortKey.RECENT, false)

	assert_array(_values(ordered)).is_equal([5, 3, 2])
	assert_array(_values(deck)).is_equal([5, 2, 3])


func test_a_new_sort_opens_at_the_end_a_player_reads_first() -> void:
	assert_bool(PileSummary.opens_ascending(PileSummary.SortKey.VALUE)).is_true()
	assert_bool(PileSummary.opens_ascending(PileSummary.SortKey.PARITY)).is_true()
	assert_bool(PileSummary.opens_ascending(PileSummary.SortKey.MERGE)).is_true()
	assert_bool(PileSummary.opens_ascending(PileSummary.SortKey.RECENT)).is_false()
