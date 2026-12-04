<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipInspectionStateTest.gd` — `class_name TooltipInspectionStateTest` extends `GdUnitTestSuite`

`269` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the tooltip's lifecycle down: when a hovered callout may close, when it is frozen, and what a pin has to survive. `TooltipInspectionState` is a pure `RefC…

Sections: Helpers · Opening · The grace window · Keyword cards · Pinning · Holding · Card drags

Public API:
- L24-29 `test_a_preview_starts_open_on_its_anchor() -> void`
- L32-36 `test_a_closed_callout_steers_nothing() -> void`
- L43-48 `test_the_callout_outlives_the_pointer_by_its_grace_window() -> void` — Leaving the anchor does not close the callout on that frame: the pointer needs a corridor wide enough to cross into the panel, or the explanation could never be…
- L51-56 `test_the_callout_closes_once_the_grace_window_runs_out() -> void`
- L60-67 `test_resting_inside_the_callout_keeps_it_open_indefinitely() -> void` — Resting inside the panel freezes it: the pointer can stay there indefinitely.
- L71-82 `test_crossing_the_gap_to_a_card_is_covered_by_the_window() -> void`
- L87-91 `test_a_hovered_term_names_the_card_and_its_depth() -> void`
- L95-104 `test_a_card_leaves_while_the_callout_stays() -> void`
- L108-116 `test_a_card_under_the_hand_keeps_its_term() -> void`
- L119-124 `test_an_empty_term_never_replaces_the_one_being_read() -> void`
- L131-140 `test_a_pin_survives_the_pointer_leaving_everything() -> void` — A finger has no hover, so the pin is what keeps the panel reachable on a touchscreen: it ignores every surface and only the player drops it.
- L145-153 `test_a_tapped_term_pins_the_callout_and_names_its_card() -> void`
- L159-172 `test_a_hovered_terms_card_leaves_when_the_pointer_leaves_the_words() -> void` — A hovered term is only being read while the pointer is on the words: a pointer that has left them is not reading anything, and the card it opened has no busines…
- L177-198 `test_the_card_survives_the_walk_from_the_word_into_the_card() -> void` — The grace window is the corridor from the word into the card: leaving the words is a release, but the card survives long enough to be walked into, and stays whi…
- L201-209 `test_a_dismiss_clears_the_pin_the_term_and_the_phase() -> void`
- L216-224 `test_a_held_finger_keeps_the_callout_open_until_it_pins() -> void` — The hold is the touch gesture: the callout has to survive the wait for the pin, or it would expire before the finger that opened it finished counting.
- L228-236 `test_letting_go_before_the_pin_matures_leaves_a_plain_preview() -> void` — A tap is not a hold: letting go early leaves a plain preview, which then expires normally.
- L239-245 `test_hold_progress_runs_from_nothing_to_the_pin() -> void`
- L252-259 `test_a_dragged_card_callout_never_takes_the_pointer() -> void` — A drag holds the button down, so the pointer can never reach the panel: it must not freeze, and it must not take a click aimed at a drop target.
- L262-267 `test_a_dragged_card_callout_still_closes_when_the_drag_leaves() -> void`

Private:
- L11-14 `_open`
- L18-19 `_tick`

Uses: TooltipInspectionState
Used by: —
Loads: —

