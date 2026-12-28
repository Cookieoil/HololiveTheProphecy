<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KeywordGlossaryTest.gd` — `class_name KeywordGlossaryTest` extends `GdUnitTestSuite`

`423` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the chained keyword extraction down: the cards a skill callout offers, the order they are read in, and the depth and count caps that keep a chain from cov…

Sections: Helpers · Prose & structure · Caps · Shared copy · Effect coverage · Merged halves · Shipped data · Links · (+1 more)

Constants:
- L10 `GLOOM_INK: Color = Color(0.75, 0.52, 0.98)`
- L11 `TRUE_DAMAGE_INK: Color = Color(0.86, 0.32, 0.96)`

Public API:
- L89-97 `test_a_term_the_description_names_opens_the_chain() -> void` — A term the sentence names is the first card, so the player reads what they already see.
- L101-105 `test_an_effect_explains_a_term_the_prose_never_names() -> void` — An effect explains its own term even when the sentence beside it never says the word.
- L109-113 `test_a_definition_chains_the_terms_it_mentions() -> void` — A definition that mentions another term chains into it, one depth down.
- L116-124 `test_a_term_is_only_ever_listed_once() -> void`
- L127-131 `test_an_unknown_status_id_is_never_a_card() -> void`
- L136-145 `test_the_chain_never_follows_deeper_than_its_cap() -> void`
- L148-157 `test_the_stack_never_grows_past_its_cap() -> void`
- L164-174 `test_a_status_card_prints_the_number_the_rules_use() -> void` — A status id the game already defines carries its own number, so the card cannot explain a value the rules no longer use.
- L179-195 `test_every_value_spec_resolves_against_the_shipped_statuses() -> void` — Every `{status, field}` a card prints has to exist in the shipped statuses, or the card would print the fallback 0 for a rule the game no longer declares.
- L198-201 `test_names_status_matches_the_prose_forms() -> void`
- L207-211 `test_a_strip_effect_explains_shield() -> void` — A strip explains Shield even when the sentence next to it never says the word.
- L215-221 `test_a_caster_shield_value_source_explains_shield() -> void` — A shield-slam reads the caster's own guard, so the value source alone is the mention.
- L225-229 `test_a_modifier_effect_explains_the_value_modifier() -> void` — A modifier effect explains how value modifiers add up, without the word in the prose.
- L233-243 `test_a_regeneration_status_prints_its_own_round_heal() -> void` — Regeneration prints the number the rules use, so a heal retune cannot leave it stale.
- L248-252 `test_a_skill_with_no_keyword_chains_nothing() -> void` — A skill that names no term and does nothing glossary-shaped chains into nothing, so the stack stays shut instead of opening an empty slab.
- L255-257 `test_a_missing_skill_collects_nothing() -> void`
- L263-268 `test_the_merged_description_seeds_the_chain_only_when_merged() -> void` — Only the half that fires seeds the chain: an unmerged play never explains the merged prose.
- L272-281 `test_merged_effects_add_their_terms_to_the_chain() -> void` — Merged effects add their own terms on top of the base ones, in resolution order.
- L286-297 `test_the_chain_reads_a_merged_combo_in_resolution_order() -> void` — The chain is read in the order the effects resolve, so a merged combo explains the strip before the hit it unlocks.
- L305-317 `test_every_shipped_skill_chains_drawable_cards() -> void` — Every skill the game ships chains into cards the interface can draw: no unknown term, no raw `%d` left behind, no duplicate, and never more than the caps allow.…
- L339-348 `test_linkify_wraps_the_terms_the_prose_names() -> void` — The prose the formatter draws carries a link on every term it names, so the callout can open one card on demand instead of listing them all.
- L353-357 `test_linkify_styles_a_term_instead_of_underlining_a_link() -> void` — A linked term is set as a keyword - bold, in its own ink - instead of a bare web hyperlink, so the prose still reads as a sentence that names game terms.
- L362-365 `test_linkify_never_lets_a_two_word_term_wrap() -> void` — A two-word term is glued with a no-break space, so a wrap can never cut `True Damage` in half and leave the player reading half a keyword.
- L368-371 `test_linkify_never_links_a_word_that_only_contains_a_term() -> void`
- L376-378 `test_linkify_wraps_a_coloured_term_without_breaking_it() -> void` — A term the catalog already coloured keeps the ink it was given: the link goes around the colour, and only the bold is added, so a status never wears two accents…
- L381-386 `test_linkify_never_rewrites_an_image_payload() -> void`
- L389-391 `test_linkify_leaves_an_existing_link_alone() -> void`
- L394-396 `test_linkify_leaves_a_body_with_no_term_untouched() -> void`
- L403-410 `test_card_for_answers_the_term_and_nothing_else() -> void` — The card for a term is the same card the chain would have drawn, so a hover and a chain can never disagree about what a term means.
- L415-421 `test_a_meta_round_trips_its_term() -> void` — A term id is normalised on the way in and on the way out of a meta, so a link written in any case resolves to the same card.

Private:
- L15-18 `_term`
- L21-26 `_block`
- L29-50 `_skill`
- L53-57 `_card`
- L60-64 `_ids`
- L67-75 `_int_of`
- L78-83 `_bool_of`
- L320-332 `_assert_drawable`

Uses: DataLoader, EffectBlock, GameDatabase, KeywordGlossary, SkillData, SkillEffect, StatusRegistry
Used by: —
Loads: res://Gloom.svg

