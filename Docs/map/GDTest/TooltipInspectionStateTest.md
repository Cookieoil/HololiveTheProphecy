<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipInspectionStateTest.gd` — `class_name TooltipInspectionStateTest` extends `GdUnitTestSuite`

`261` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the tooltip's lifecycle down: when a hovered callout may close, when it is frozen, and what a pin has to survive. `TooltipInspectionState` is a pure `RefC…

Sections: Helpers · Opening · The grace window · Keyword cards · Pinning · Holding · Card drags

Public API:
- L23-28 `test_a_preview_starts_open_on_its_anchor() -> void`
- L31-35 `test_a_closed_callout_steers_nothing() -> void`
- L42-47 `test_the_callout_outlives_the_pointer_by_its_grace_window() -> void` — Leaving the anchor does not close the callout on that frame: the pointer needs a corridor wide enough to cross into the panel, or the explanation could never be…
- L50-55 `test_the_callout_closes_once_the_grace_window_runs_out() -> void`
- L59-66 `test_resting_inside_the_callout_keeps_it_open_indefinitely() -> void` — Resting inside the panel freezes it: the pointer can stay there indefinitely.
- L69-80 `test_crossing_the_gap_to_a_card_is_covered_by_the_window() -> void`
- L85-89 `test_a_hovered_term_names_the_card_and_its_depth() -> void`
- L92-101 `test_a_card_leaves_while_the_callout_stays() -> void`
- L104-112 `test_a_card_under_the_hand_keeps_its_term() -> void`
- L115-120 `test_an_empty_term_never_replaces_the_one_being_read() -> void`
- L127-136 `test_a_pin_survives_the_pointer_leaving_everything() -> void` — A finger has no hover, so the pin is what keeps the panel reachable on a touchscreen: it ignores every surface and only the player drops it.
- L140-148 `test_a_tapped_term_pins_the_callout_and_names_its_card() -> void`
- L154-166 `test_a_hovered_terms_card_leaves_when_the_pointer_leaves_the_words() -> void` — A hovered term is only being read while the pointer is on the words: a pointer that has left them is not reading anything, and the card it opened has no busines…
- L171-191 `test_the_card_survives_the_walk_from_the_word_into_the_card() -> void` — The grace window is the corridor from the word into the card: leaving the words is a release, but the card survives long enough to be walked into, and stays whi…
- L194-202 `test_a_dismiss_clears_the_pin_the_term_and_the_phase() -> void`
- L209-217 `test_a_held_finger_keeps_the_callout_open_until_it_pins() -> void` — The hold is the touch gesture: the callout has to survive the wait for the pin, or it would expire before the finger that opened it finished counting.
- L221-229 `test_letting_go_before_the_pin_matures_leaves_a_plain_preview() -> void` — A tap is not a hold: letting go early leaves a plain preview, which then expires normally.
- L232-238 `test_hold_progress_runs_from_nothing_to_the_pin() -> void`
- L245-251 `test_a_dragged_card_callout_never_takes_the_pointer() -> void` — A drag holds the button down, so the pointer can never reach the panel: it must not freeze, and it must not take a click aimed at a drop target.
- L254-259 `test_a_dragged_card_callout_still_closes_when_the_drag_leaves() -> void`

Private:
- L11-14 `_open`
- L17-18 `_tick`

Uses: TooltipInspectionState
Used by: —
Loads: —

