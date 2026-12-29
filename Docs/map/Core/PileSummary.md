<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/PileSummary.gd` — `class_name PileSummary` extends `RefCounted`

`144` lines · [back to the map](../../CODEBASE_MAP.md)

> Read-only views of the cards a battle is holding, for the pile viewer. Pure on purpose, like the rest of `Core/`: no nodes and no rendering, so the sort and the…

Sections: Enums · Public Methods · Private Methods
- L13 `enum SortKey` = VALUE, PARITY, MERGE, RECENT

Public API:
- L22-23 `static opens_ascending(key: SortKey) -> bool` — The order a sort key reads in when it is first chosen: a value or parity list starts at its low end, a chronology starts at its most recent end.
- L34-50 `static sort_cards(cards: Array[Card], key: SortKey, ascending: bool, allow_chronology: bool = false) -> Array[Card]` — A copy of `cards` read `key`-wise, in the direction asked for. The array handed in is never reordered, because the draw pile's order is the deck's own - a viewe…
- L58-59 `static ordered_deck(cards: Array[Card]) -> Array[Card]` — A copy of `cards` sorted by effective value, lowest first, with the printed value and the id as tie-breakers. The draw pile opens this way instead of in draw or…
- L65-66 `static ordered_discard(cards: Array[Card]) -> Array[Card]` — A copy of `cards` in reverse, so the most recently discarded card reads first.
- L73-80 `static merge_tier(p_card: Card) -> int` — 0 for an unmerged card, 1 for a merged one, 2 for a double merge: the ladder a face draws its stars from, and the order a merge sort reads.
- L86-93 `static count_by_value(cards: Array[Card]) -> Dictionary` — How many cards carry each effective value.
- L99-108 `static parity_counts(cards: Array[Card]) -> Dictionary` — How a pile splits across the two skills a card can play.

Private:
- L113-130 `_reads_before`
- L133-138 `_without_holes`
- L141-142 `_to_int`

Uses: Card, JsonCoerce
Used by: GDTest/PileSummaryTest.gd, GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/PileViewerPopup.gd
Loads: —

