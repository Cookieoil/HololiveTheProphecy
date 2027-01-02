<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitInspectorStyleTest.gd` — `class_name UnitInspectorStyleTest` extends `GdUnitTestSuite`

`398` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the frame's own geometry down: one square surface across the whole HUD, a skill row that starts on the frame's padding, an intent row that steps forward w…

Sections: Helpers · Square geometry · Frame scene · Row insets · Vitals columns · Keywords

Constants:
- L10 `HUD_THEME: Theme`
- L11 `FRAME_SCENE_PATH: String`

Public API:
- L59-74 `test_every_inspector_surface_is_square() -> void` — Every surface the frame draws is square, like `EndTurnButton`, `SettingsRowChrome` and the tooltip slab: one geometry across the HUD, so the frame cannot read a…
- L79-95 `test_the_inspector_theme_variations_are_square() -> void` — The frame's fixed surfaces now come from `HudPanelTheme.tres`, and every one of them is square like the rest of the HUD: the frame cannot read as a guest panel…
- L100-163 `test_the_inspector_boxes_keep_their_tokens() -> void` — The boxes the frame and its rows wear keep the tokens the retired chrome painted: one surface, one accent, one hairline row and one warm intent wash.
- L168-189 `test_the_close_variation_is_a_bare_glyph() -> void` — The close glyph is the frame's bare hit target, never the bordered `HudButton` slab: no fill at rest, no focus ring, a 14 px glyph in the section ink and a whit…
- L194-203 `test_a_glossary_card_is_square_and_marks_its_term_with_a_stripe() -> void` — A chained glossary card wears the same square material as the frame that opened it, and marks its term with a stripe down one edge instead of a rim on all four.
- L210-243 `test_the_frame_scene_carries_every_bound_node() -> void` — Every node the script binds is a `unique_name_in_owner` node of `Scenes/HUD/UnitInspectorPanel.tscn`, so a `%Name` cannot drift back into code.
- L248-289 `test_the_frame_scene_wears_the_shared_theme() -> void` — The scene wears the shared theme on every fixed surface, so a node that loses its variation or its portrait size fails here instead of drifting silently.
- L296-299 `test_an_ordinary_row_starts_on_the_frame_padding() -> void` — An ordinary row leaves no inset, so its pill and prose start on the frame's own padding - the column the portrait and the status chips already start on.
- L304-309 `test_the_intent_row_steps_forward_with_a_stripe() -> void` — The row a rolled intent names steps forward instead: a stripe down its left edge and an inset, never a box drawn inside the box.
- L316-323 `test_both_rails_are_named_from_one_left_edge() -> void` — Both captions start on one left edge - the unit name's - so `HP` cannot float away from the column the other vitals start on.
- L328-340 `test_the_two_rails_share_one_left_column() -> void` — Both rails begin on the same pixel column: the caption opens each row at one width, and both rows keep the same gap between the word and the rail.
- L345-356 `test_both_readouts_claim_one_right_slot() -> void` — Both readouts claim one slot and end on its right edge - the column the close glyph sits on - so `0/20` never drifts away from the rail it belongs to.
- L361-383 `test_the_close_glyph_centers_inside_its_hit_box() -> void` — The close glyph is drawn at the hit box centre as a geometric mark, never a font glyph whose sidebearings shift it left or whose line height stretches the box p…
- L389-397 `test_a_skill_row_draws_its_terms_as_keywords() -> void` — A skill's prose draws its terms as bold keywords, not as browser-style underlined links.

Private:
- L15-22 `_max_radius`
- L25-28 `_vitals`
- L31-35 `_row`
- L38-43 `_box`
- L46-52 `_frame`

Uses: KeywordGlossary, KeywordTooltipStack, UnitInspectorPanel, UnitInspectorSkillRow, UnitInspectorVitals
Used by: —
Loads: res://Scenes/HUD/HudPanelTheme.tres, res://Scenes/HUD/UnitInspectorPanel.tscn

