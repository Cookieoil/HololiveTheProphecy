<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/PileSummary.gd` — `class_name PileSummary` extends `RefCounted`

`87` lines · [back to the map](../../CODEBASE_MAP.md)

> Read-only views of the cards a battle is holding, for the pile viewer. Pure on purpose, like the rest of `Core/`: no nodes and no rendering, so the sort and the…

Sections: Public Methods · Private Methods

Public API:
- L16-23 `static ordered_deck(cards: Array[Card]) -> Array[Card]` — A copy of `cards` sorted by effective value, lowest first, with the printed value and the id as tie-breakers. The draw pile is read this way instead of in draw…
- L29-35 `static ordered_discard(cards: Array[Card]) -> Array[Card]` — A copy of `cards` in reverse, so the most recently discarded card reads first.
- L41-48 `static count_by_value(cards: Array[Card]) -> Dictionary` — How many cards carry each effective value.
- L54-63 `static parity_counts(cards: Array[Card]) -> Dictionary` — How a pile splits across the two skills a card can play.

Private:
- L68-75 `_comes_before`
- L78-85 `_to_int`

Uses: Card
Used by: GDTest/PileSummaryTest.gd, GDTest/PileViewerPlaytestTest.gd, Scenes/HUD/PileViewerPopup.gd
Loads: —

