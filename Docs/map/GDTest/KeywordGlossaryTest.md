<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KeywordGlossaryTest.gd` — `class_name KeywordGlossaryTest` extends `GdUnitTestSuite`

`152` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the chained keyword extraction down: the cards a skill callout offers, the order they are read in, and the depth and count caps that keep a chain from cov…

Sections: Helpers · Prose & structure · Caps · Shared copy

Public API:
- L59-67 `test_a_term_the_description_names_opens_the_chain() -> void` — A term the sentence names is the first card, so the player reads what they already see.
- L71-75 `test_an_effect_explains_a_term_the_prose_never_names() -> void` — An effect explains its own term even when the sentence beside it never says the word.
- L79-83 `test_a_definition_chains_the_terms_it_mentions() -> void` — A definition that mentions another term chains into it, one depth down.
- L86-94 `test_a_term_is_only_ever_listed_once() -> void`
- L97-101 `test_an_unknown_status_id_is_never_a_card() -> void`
- L106-115 `test_the_chain_never_follows_deeper_than_its_cap() -> void`
- L118-127 `test_the_stack_never_grows_past_its_cap() -> void`
- L134-144 `test_a_status_card_prints_the_number_the_rules_use() -> void` — A status id the game already defines carries its own number, so the card cannot explain a value the rules no longer use.
- L147-150 `test_names_status_matches_the_prose_forms() -> void`

Private:
- L10-15 `_block`
- L18-27 `_skill`
- L30-34 `_ids`
- L37-45 `_int_of`
- L48-53 `_bool_of`

Uses: EffectBlock, KeywordGlossary, SkillData, SkillEffect, Unit
Used by: —
Loads: —

