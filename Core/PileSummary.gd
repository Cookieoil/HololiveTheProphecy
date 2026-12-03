class_name PileSummary
extends RefCounted
## Read-only views of the cards a battle is holding, for the pile viewer.
##
## Pure on purpose, like the rest of `Core/`: no nodes and no rendering, so the sort and the
## counts are unit-testable headlessly. Nothing here mutates the array it is handed, because
## the draw pile's order is the deck's own - a viewer that sorted it in place would change
## the next draw.

#region Enums
## How a pile is read. `RECENT` is a pile's own chronology - the order the cards arrived in -
## and is refused for the draw pile, where printing it would print the draw order.
enum SortKey { VALUE, PARITY, MERGE, RECENT }
#endregion


#region Public Methods
## The order a sort key reads in when it is first chosen: a value or parity list starts at
## its low end, a chronology starts at its most recent end.
## @param key - the sort key
## @return bool - true when the key opens ascending
static func opens_ascending(key: SortKey) -> bool:
	return key != SortKey.RECENT


## A copy of `cards` read `key`-wise, in the direction asked for. The array handed in is never
## reordered, because the draw pile's order is the deck's own - a viewer that sorted it in
## place would change the next draw.
## @param cards            - the pile to read, left untouched
## @param key              - how to read it
## @param ascending        - false reads the same key from the other end
## @param allow_chronology - false refuses SortKey.RECENT (the draw pile must never show it)
## @return Array[Card] - a new array, sorted
static func sort_cards(
	cards: Array[Card],
	key: SortKey,
	ascending: bool,
	allow_chronology: bool = false
) -> Array[Card]:
	var ordered: Array[Card] = _without_holes(cards)
	if key == SortKey.RECENT:
		if not allow_chronology:
			return sort_cards(ordered, SortKey.VALUE, ascending)
		if not ascending:
			ordered.reverse()
		return ordered
	var order := func(a: Card, b: Card) -> bool:
		return _reads_before(b, a, key) if not ascending else _reads_before(a, b, key)
	ordered.sort_custom(order)
	return ordered


## A copy of `cards` sorted by effective value, lowest first, with the printed value and the
## id as tie-breakers. The draw pile opens this way instead of in draw order, so the viewer
## never reveals what is coming next.
## @param cards - the draw pile to read, left untouched
## @return Array[Card] - a new array, sorted
static func ordered_deck(cards: Array[Card]) -> Array[Card]:
	return sort_cards(cards, SortKey.VALUE, true)


## A copy of `cards` in reverse, so the most recently discarded card reads first.
## @param cards - the discard pile to read, left untouched
## @return Array[Card] - a new array, most recent first
static func ordered_discard(cards: Array[Card]) -> Array[Card]:
	return sort_cards(cards, SortKey.RECENT, false, true)


## 0 for an unmerged card, 1 for a merged one, 2 for a double merge: the ladder a face draws
## its stars from, and the order a merge sort reads.
## @param p_card - the card to read, left untouched
## @return int - the merge depth
static func merge_tier(p_card: Card) -> int:
	if p_card == null:
		return 0
	if p_card.is_double_merged:
		return 2
	if p_card.is_merged:
		return 1
	return 0


## How many cards carry each effective value.
## @param cards - the pile to count, left untouched
## @return Dictionary - { value: count }
static func count_by_value(cards: Array[Card]) -> Dictionary:
	var counts: Dictionary = {}
	for card: Card in cards:
		if card == null:
			continue
		var value: int = card.get_effective_value()
		counts[value] = _to_int(counts.get(value, 0)) + 1
	return counts


## How a pile splits across the two skills a card can play.
## @param cards - the pile to count, left untouched
## @return Dictionary - { total, odd, even }
static func parity_counts(cards: Array[Card]) -> Dictionary:
	var total: int = 0
	var odd: int = 0
	for card: Card in cards:
		if card == null:
			continue
		total += 1
		if card.is_odd():
			odd += 1
	return {"total": total, "odd": odd, "even": total - odd}
#endregion


#region Private Methods
# One comparator per key: the key's own grouping first, then the printed value and the id,
# so two cards that tie on the key never swap places between two identical sorts.
static func _reads_before(a: Card, b: Card, key: SortKey) -> bool:
	match key:
		SortKey.PARITY:
			var a_odd: bool = a.is_odd()
			if a_odd != b.is_odd():
				return a_odd
		SortKey.MERGE:
			var a_tier: int = merge_tier(a)
			var b_tier: int = merge_tier(b)
			if a_tier != b_tier:
				return a_tier < b_tier
	var a_value: int = a.get_effective_value()
	var b_value: int = b.get_effective_value()
	if a_value != b_value:
		return a_value < b_value
	if a.base_value != b.base_value:
		return a.base_value < b.base_value
	return a.id < b.id


static func _without_holes(cards: Array[Card]) -> Array[Card]:
	var ordered: Array[Card] = []
	for card: Card in cards:
		if card != null:
			ordered.append(card)
	return ordered


static func _to_int(raw: Variant) -> int:
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0
#endregion
