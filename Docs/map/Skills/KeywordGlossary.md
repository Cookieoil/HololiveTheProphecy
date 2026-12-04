<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/KeywordGlossary.gd` — `class_name KeywordGlossary` extends `RefCounted`

`459` lines · [back to the map](../../CODEBASE_MAP.md)

> The keyword cards a skill callout chains into. One table names every term the interface can explain in prose, and one walk turns a skill into the ordered cards…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L20 `MAX_DEPTH: int = 2` — How many definition hops a chain follows ("Gloom" -> "True Damage" -> "Shield").
- L22 `MAX_CARDS: int = 4` — The most cards one stack holds, so a long chain cannot cover the board.
- L24 `META_PREFIX: String = "kw:"` — The `[url]` meta prefix a linked term carries in a rich-text body.
- L27 `BOUNDED_PATTERN: String` — The two shapes a prose term is matched in, matching TooltipIconCatalog's: a spaced script is bounded by a letter or digit on each side, a CJK one has to match a…
- L28 `UNBOUNDED_PATTERN: String = "(%s)"`
- L32 `KEYWORDS: Dictionary = {` — The registry: term id -> `{title, body, values, icon_id, accent, aliases}`. `values` fills the body's `%d` placeholders in order; `aliases` are the prose forms…

State:
- L87 `_alias_patterns: Dictionary[String, RegEx] = {}`
- L88 `_link_pattern: RegEx = null`
- L89 `_alias_ids: Dictionary[String, String] = {}`

Public API:
- L99-123 `static collect(skill: SkillData, is_merged: bool, catalog: TooltipIconCatalog = null) -> Array[Dictionary]` — The cards `skill` chains into, in the order they should be read.
- L128-129 `static names_status(text: String, status_id: String) -> bool` — True when `text` names `status_id` in prose, so a test can hold the aliases to the copy the game draws.
- L136-141 `static card_for(id: String, catalog: TooltipIconCatalog = null, depth: int = 0) -> Dictionary` — The card explaining one term, or `{}` when the glossary has no entry for it.
- L145-146 `static meta_for(id: String) -> String` — The `[url]` meta id a linked term carries, so a rich-text body can name the card it wants.
- L150-156 `static id_of_meta(meta: Variant) -> String` — The term a `[url]` meta id names, or "" when the id is not one of ours.
- L165-169 `static linkify(text: String) -> String` — Wraps every term `text` names in a `[url=kw:<id>]` link, so the callout can open that term's card on hover or tap without listing every card up front. Walks the…

Private:
- L176-185 `_seed_queue`
- L190-199 `_effect_ids`
- L204-219 `_block_ids`
- L222-233 `_mentioned_ids`
- L236-238 `_mentions`
- L244-251 `_alias_regex`
- L254-268 `_build_card`
- L271-274 `_title`
- L279-283 `_body`
- L286-290 `_icon_tag`
- L295-306 `_is_debuff`
- L311-319 `_int_of`
- L322-354 `_link_regex`
- L358-391 `_linkify_walk`
- L394-410 `_link_plain_run`
- L414-430 `_bbcode_tag_name`
- L433-437 `_has_unspaced_script`
- L440-446 `_is_unspaced_codepoint`
- L449-450 `_is_longer_key`
- L453-457 `_escape_regex`

Uses: EffectBlock, SkillData, SkillEffect, TooltipIconCatalog, TooltipIconEntry, TranslationLoader, Unit
Used by: GDTest/KeywordGlossaryTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/KeywordTooltipStack.gd, Scenes/HUD/SkillTooltipPopup.gd, Skills/SkillPreviewFormatter.gd
Loads: —

