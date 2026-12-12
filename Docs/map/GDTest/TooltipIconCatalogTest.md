<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipIconCatalogTest.gd` — `class_name TooltipIconCatalogTest` extends `GdUnitTestSuite`

`199` lines · [back to the map](../../CODEBASE_MAP.md)

> Tests for the inline tooltip icon system (TooltipIconCatalog + TooltipIconEntry). Covers: left-of-keyword icons (LoR style), pure glyphs (Riftbound style), expl…

Constants:
- L7 `CATALOG_PATH: String`

Public API:
- L17-34 `test_authored_catalog_resolves_both_sample_statuses() -> void`
- L37-45 `test_gloom_icon_is_placed_left_of_the_keyword() -> void`
- L48-56 `test_regeneration_icon_is_placed_left_of_the_keyword() -> void`
- L59-66 `test_keyword_matching_ignores_case_but_not_partial_words() -> void`
- L69-79 `test_icon_only_mode_replaces_the_keyword_with_a_pure_glyph() -> void`
- L82-91 `test_explicit_tokens_honor_the_requested_mode() -> void`
- L94-98 `test_unknown_token_is_stripped_instead_of_leaking_raw_text() -> void`
- L101-110 `test_card_category_token_falls_back_to_a_pure_glyph() -> void`
- L113-121 `test_existing_bbcode_and_image_paths_are_never_rewritten() -> void`
- L124-134 `test_output_is_consumed_by_a_rich_text_label() -> void`
- L153-156 `test_a_han_keyword_links_inside_a_sentence_without_spaces() -> void` — A CJK sentence has no spaces, so a translated keyword inside one has to match as a substring: the `\b` boundary a Latin keyword relies on never fires between tw…
- L160-163 `test_a_kana_keyword_links_inside_prose() -> void` — The same for a katakana keyword sitting inside kana prose.
- L168-173 `test_an_accented_keyword_links_and_stays_whole_word() -> void` — A keyword written with accents links, and still refuses to link inside a longer word: the two things the ASCII boundary already got right for English.
- L177-198 `test_formatter_threads_the_catalog_into_the_tooltip_body() -> void`

Private:
- L9-10 `_fresh_catalog`
- L13-14 `_authored_catalog`
- L137-147 `_catalog_with_keyword`

Uses: Card, SkillData, SkillPreviewFormatter, TooltipIconCatalog, TooltipIconEntry, Unit, UnitData
Used by: —
Loads: res://Scenes/BattleScene/Assets/TooltipIcons.tres, res://art/gloom.png

