<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipIconCatalogTest.gd` — `class_name TooltipIconCatalogTest` extends `GdUnitTestSuite`

`208` lines · [back to the map](../../CODEBASE_MAP.md)

> Tests for the inline tooltip icon system (TooltipIconCatalog + TooltipIconEntry). Covers: left-of-keyword icons (LoR style), pure glyphs (Riftbound style), expl…

Constants:
- L7 `CATALOG_PATH: String`

Public API:
- L18-36 `test_authored_catalog_resolves_both_sample_statuses() -> void`
- L39-47 `test_gloom_icon_is_placed_left_of_the_keyword() -> void`
- L50-58 `test_regeneration_icon_is_placed_left_of_the_keyword() -> void`
- L61-69 `test_keyword_matching_ignores_case_but_not_partial_words() -> void`
- L72-82 `test_icon_only_mode_replaces_the_keyword_with_a_pure_glyph() -> void`
- L85-94 `test_explicit_tokens_honor_the_requested_mode() -> void`
- L97-101 `test_unknown_token_is_stripped_instead_of_leaking_raw_text() -> void`
- L104-115 `test_card_category_token_falls_back_to_a_pure_glyph() -> void`
- L118-126 `test_existing_bbcode_and_image_paths_are_never_rewritten() -> void`
- L129-140 `test_output_is_consumed_by_a_rich_text_label() -> void`
- L161-164 `test_a_han_keyword_links_inside_a_sentence_without_spaces() -> void` — A CJK sentence has no spaces, so a translated keyword inside one has to match as a substring: the `\b` boundary a Latin keyword relies on never fires between tw…
- L168-171 `test_a_kana_keyword_links_inside_prose() -> void` — The same for a katakana keyword sitting inside kana prose.
- L176-181 `test_an_accented_keyword_links_and_stays_whole_word() -> void` — A keyword written with accents links, and still refuses to link inside a longer word: the two things the ASCII boundary already got right for English.
- L185-207 `test_formatter_threads_the_catalog_into_the_tooltip_body() -> void`

Private:
- L10-11 `_fresh_catalog`
- L14-15 `_authored_catalog`
- L145-155 `_catalog_with_keyword`

Uses: Card, SkillData, SkillPreviewFormatter, TooltipIconCatalog, TooltipIconEntry, Unit, UnitData
Used by: —
Loads: res://Scenes/BattleScene/Assets/TooltipIcons.tres, res://art/gloom.png

