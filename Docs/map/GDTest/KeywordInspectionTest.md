<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KeywordInspectionTest.gd` — `class_name KeywordInspectionTest` extends `GdUnitTestSuite`

`213` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the two surfaces a player points at, driven by real pointer input: the body of an open callout, and the body of the card it chained. The gesture here is a…

Sections: Private Variables · Helpers · The callout body · The card body · The ally kit

State:
- L18 `_clicks: Array[String] = []`
- L19 `_driver: UiInteractionDriver`

Public API:
- L23-25 `before_test() -> void`
- L28-29 `after_test() -> void`
- L83-90 `test_clicking_a_linked_term_in_the_callout_announces_it() -> void` — A linked term in the callout is reachable with the pointer, and it names itself.
- L95-101 `test_a_callout_that_is_not_interactive_never_announces_a_term() -> void` — A body the player has not asked to inspect must not take the pointer at all, or a drop aimed through the panel would land on nothing. This is the state a card d…
- L107-116 `test_only_the_words_count_as_being_on_a_term() -> void` — Which surface the pointer is on is what keeps a term's card honest: the words are the only place a link exists, so this has to answer "inside the prose" and "of…
- L123-133 `test_clicking_a_linked_term_in_a_card_announces_it() -> void` — A definition that names another term links it too, so the chain can be followed one hop further without leaving the panel.
- L138-146 `test_a_card_that_is_not_interactive_never_announces_a_term() -> void` — A stack that has not been opened for inspection is inert, which is the state it is left in while the callout is only being previewed by a drag.
- L154-165 `test_an_ally_kit_names_both_slots_and_leaves_the_value_unresolved() -> void` — An ally's kit is one panel naming both slots, and the `[Value]` a held card would decide keeps its own words instead of being printed as the number 0 - "Deal Va…
- L170-180 `test_an_ally_kit_links_the_terms_either_slot_names() -> void` — The words the kit prints are the ones that open a card, so the hole this closes - an ally's skills naming terms nothing could explain - is closed by the panel i…
- L184-188 `test_an_ally_kit_with_no_skills_is_empty() -> void` — A unit with nothing to explain opens nothing.

Private:
- L33-42 `_make_callout`
- L45-56 `_make_stack`
- L60-62 `_body_point`
- L65-69 `_body_of`
- L72-73 `_on_clicked`
- L76-77 `_on_stack_clicked`
- L191-194 `_kit_state`
- L197-207 `_ally`
- L210-211 `_string_of`

Uses: GameState, KeywordGlossary, KeywordTooltipStack, SkillData, SkillPreviewFormatter, SkillTooltipPopup, UiInteractionDriver, Unit, UnitData
Used by: —
Loads: —

