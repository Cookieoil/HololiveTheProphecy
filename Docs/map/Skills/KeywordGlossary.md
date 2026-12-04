<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/KeywordGlossary.gd` — `class_name KeywordGlossary` extends `RefCounted`

`273` lines · [back to the map](../../CODEBASE_MAP.md)

> The keyword cards a skill callout chains into. One table names every term the interface can explain in prose, and one walk turns a skill into the ordered cards…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L20 `MAX_DEPTH: int = 2` — How many definition hops a chain follows ("Gloom" -> "True Damage" -> "Shield").
- L22 `MAX_CARDS: int = 4` — The most cards one stack holds, so a long chain cannot cover the board.
- L26 `KEYWORDS: Dictionary = {` — The registry: term id -> `{title, body, values, icon_id, accent, aliases}`. `values` fills the body's `%d` placeholders in order; `aliases` are the prose forms…

State:
- L81 `_alias_patterns: Dictionary[String, RegEx] = {}`

Public API:
- L91-115 `static collect(skill: SkillData, is_merged: bool, catalog: TooltipIconCatalog = null) -> Array[Dictionary]` — The cards `skill` chains into, in the order they should be read.
- L120-121 `static names_status(text: String, status_id: String) -> bool` — True when `text` names `status_id` in prose, so a test can hold the aliases to the copy the game draws.

Private:
- L128-137 `_seed_queue`
- L142-151 `_effect_ids`
- L156-171 `_block_ids`
- L174-185 `_mentioned_ids`
- L188-190 `_mentions`
- L196-203 `_alias_regex`
- L206-220 `_build_card`
- L223-226 `_title`
- L231-235 `_body`
- L238-242 `_icon_tag`
- L247-258 `_is_debuff`
- L263-271 `_int_of`

Uses: EffectBlock, SkillData, SkillEffect, TooltipIconCatalog, TooltipIconEntry, TranslationLoader, Unit
Used by: GDTest/KeywordGlossaryTest.gd, Skills/SkillPreviewFormatter.gd
Loads: —

