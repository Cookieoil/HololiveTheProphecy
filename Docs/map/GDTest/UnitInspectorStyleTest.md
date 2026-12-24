<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitInspectorStyleTest.gd` — `class_name UnitInspectorStyleTest` extends `GdUnitTestSuite`

`168` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the frame's own geometry down: one square surface across the whole HUD, a skill row that starts on the frame's padding, an intent row that steps forward w…

Sections: Helpers · Square geometry · Row insets · Vitals columns · Keywords

Public API:
- L38-52 `test_every_inspector_surface_is_square() -> void` — Every surface the frame draws is square, like `EndTurnButton`, `HudOptionsChrome` and the tooltip slab: one geometry across the HUD, so the frame cannot read as…
- L57-66 `test_a_glossary_card_is_square_and_marks_its_term_with_a_stripe() -> void` — A chained glossary card wears the same square material as the frame that opened it, and marks its term with a stripe down one edge instead of a rim on all four.
- L73-76 `test_an_ordinary_row_starts_on_the_frame_padding() -> void` — An ordinary row leaves no inset, so its pill and prose start on the frame's own padding - the column the portrait and the status chips already start on.
- L81-88 `test_the_intent_row_steps_forward_with_a_stripe() -> void` — The row a rolled intent names steps forward instead: a stripe down its left edge and an inset, never a box drawn inside the box.
- L95-102 `test_both_rails_are_named_from_one_left_edge() -> void` — Both captions start on one left edge - the unit name's - so `HP` cannot float away from the column the other vitals start on.
- L107-119 `test_the_two_rails_share_one_left_column() -> void` — Both rails begin on the same pixel column: the caption opens each row at one width, and both rows keep the same gap between the word and the rail.
- L124-135 `test_both_readouts_claim_one_right_slot() -> void` — Both readouts claim one slot and end on its right edge - the column the close glyph sits on - so `0/20` never drifts away from the rail it belongs to.
- L140-153 `test_the_close_glyph_is_pinned_to_its_right_edge() -> void` — The close glyph is pinned to the frame's own right edge, so it shares the readout column instead of floating in the middle of its hit target.
- L159-167 `test_a_skill_row_draws_its_terms_as_keywords() -> void` — A skill's prose draws its terms as bold keywords, not as browser-style underlined links.

Private:
- L11-18 `_max_radius`
- L21-24 `_vitals`
- L27-31 `_row`

Uses: KeywordGlossary, KeywordTooltipStack, UnitInspectorChrome, UnitInspectorPanel, UnitInspectorSkillRow, UnitInspectorVitals
Used by: —
Loads: —

