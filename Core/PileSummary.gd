class_name PileSummary
extends RefCounted
## Read-only views of the cards a battle is holding, for the pile viewer.
##
## Pure on purpose, like the rest of `Core/`: no nodes and no rendering, so the sort and the
## counts are unit-testable headlessly. Nothing here mutates the array it is handed, because
## the draw pile's order is the deck's own - a viewer that sorted it in place would change
## the next draw.

#region Public Methods
## A copy of `cards` sorted by effective value, lowest first, with the printed value and the
## id as tie-breakers. The draw pile is read this way instead of in draw order, so the viewer
## never reveals what is coming next.
## @param cards - the draw pile to read, left untouched
## @return Array[Card] - a new array, sorted
static func ordered_deck(cards: Array[Card]) -> Array[Card]:
	var ordered: Array[Card] = []
	for card: Card in cards:
		if card != null:
			ordered.append(card)
	var order := func(a: Card, b: Card) -> bool: return _comes_before(a, b)
	ordered.sort_custom(order)
	return ordered


## A copy of `cards` in reverse, so the most recently discarded card reads first.
## @param cards - the discard pile to read, left untouched
## @return Array[Card] - a new array, most recent first
static func ordered_discard(cards: Array[Card]) -> Array[Card]:
	var ordered: Array[Card] = []
	for index: int in range(cards.size() - 1, -1, -1):
		var card: Card = cards[index]
		if card != null:
			ordered.append(card)
	return ordered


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
static func _comes_before(a: Card, b: Card) -> bool:
	var a_value: int = a.get_effective_value()
	var b_value: int = b.get_effective_value()
	if a_value != b_value:
		return a_value < b_value
	if a.base_value != b.base_value:
		return a.base_value < b.base_value
	return a.id < b.id


static func _to_int(raw: Variant) -> int:
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0
#endregion
