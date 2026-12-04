<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KeywordGlossaryTest.gd` — `class_name KeywordGlossaryTest` extends `GdUnitTestSuite`

`380` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the chained keyword extraction down: the cards a skill callout offers, the order they are read in, and the depth and count caps that keep a chain from cov…

Sections: Helpers · Prose & structure · Caps · Shared copy · Effect coverage · Merged halves · Shipped data · Links · (+1 more)

Public API:
- L78-86 `test_a_term_the_description_names_opens_the_chain() -> void` — A term the sentence names is the first card, so the player reads what they already see.
- L90-94 `test_an_effect_explains_a_term_the_prose_never_names() -> void` — An effect explains its own term even when the sentence beside it never says the word.
- L98-102 `test_a_definition_chains_the_terms_it_mentions() -> void` — A definition that mentions another term chains into it, one depth down.
- L105-113 `test_a_term_is_only_ever_listed_once() -> void`
- L116-120 `test_an_unknown_status_id_is_never_a_card() -> void`
- L125-134 `test_the_chain_never_follows_deeper_than_its_cap() -> void`
- L137-146 `test_the_stack_never_grows_past_its_cap() -> void`
- L153-163 `test_a_status_card_prints_the_number_the_rules_use() -> void` — A status id the game already defines carries its own number, so the card cannot explain a value the rules no longer use.
- L166-169 `test_names_status_matches_the_prose_forms() -> void`
- L175-179 `test_a_strip_effect_explains_shield() -> void` — A strip explains Shield even when the sentence next to it never says the word.
- L183-189 `test_a_caster_shield_value_source_explains_shield() -> void` — A shield-slam reads the caster's own guard, so the value source alone is the mention.
- L193-197 `test_a_modifier_effect_explains_the_value_modifier() -> void` — A modifier effect explains how value modifiers add up, without the word in the prose.
- L201-211 `test_a_regeneration_status_prints_its_own_round_heal() -> void` — Regeneration prints the number the rules use, so a heal retune cannot leave it stale.
- L216-220 `test_a_skill_with_no_keyword_chains_nothing() -> void` — A skill that names no term and does nothing glossary-shaped chains into nothing, so the stack stays shut instead of opening an empty slab.
- L223-225 `test_a_missing_skill_collects_nothing() -> void`
- L231-236 `test_the_merged_description_seeds_the_chain_only_when_merged() -> void` — Only the half that fires seeds the chain: an unmerged play never explains the merged prose.
- L240-249 `test_merged_effects_add_their_terms_to_the_chain() -> void` — Merged effects add their own terms on top of the base ones, in resolution order.
- L254-265 `test_the_chain_reads_a_merged_combo_in_resolution_order() -> void` — The chain is read in the order the effects resolve, so a merged combo explains the strip before the hit it unlocks.
- L273-285 `test_every_shipped_skill_chains_drawable_cards() -> void` — Every skill the game ships chains into cards the interface can draw: no unknown term, no raw `%d` left behind, no duplicate, and never more than the caps allow.…
- L308-318 `test_linkify_wraps_the_terms_the_prose_names() -> void` — The prose the formatter draws carries a link on every term it names, so the callout can open one card on demand instead of listing them all.
- L322-325 `test_linkify_never_links_a_word_that_only_contains_a_term() -> void`
- L330-332 `test_linkify_wraps_a_coloured_term_without_breaking_it() -> void`
- L337-341 `test_linkify_never_rewrites_an_image_payload() -> void`
- L346-348 `test_linkify_leaves_an_existing_link_alone() -> void`
- L351-353 `test_linkify_leaves_a_body_with_no_term_untouched() -> void`
- L360-367 `test_card_for_answers_the_term_and_nothing_else() -> void` — The card for a term is the same card the chain would have drawn, so a hover and a chain can never disagree about what a term means.
- L372-378 `test_a_meta_round_trips_its_term() -> void` — A term id is normalised on the way in and on the way out of a meta, so a link written in any case resolves to the same card.

Private:
- L10-15 `_block`
- L18-39 `_skill`
- L42-46 `_card`
- L49-53 `_ids`
- L56-64 `_int_of`
- L67-72 `_bool_of`
- L288-301 `_assert_drawable`

Uses: DataLoader, EffectBlock, GameDatabase, KeywordGlossary, SkillData, SkillEffect, Unit
Used by: —
Loads: res://Gloom.svg

