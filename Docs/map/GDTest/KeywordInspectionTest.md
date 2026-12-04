<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KeywordInspectionTest.gd` — `class_name KeywordInspectionTest` extends `GdUnitTestSuite`

`133` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the two surfaces a player points at, driven by real pointer input: the body of an open callout, and the body of the card it chained. The gesture here is a…

Sections: Private Variables · Helpers · The callout body · The card body

State:
- L18 `_clicks: Array[String] = []`
- L19 `_driver: UiInteractionDriver`

Public API:
- L23-25 `before_test() -> void`
- L28-29 `after_test() -> void`
- L83-90 `test_clicking_a_linked_term_in_the_callout_announces_it() -> void` — A linked term in the callout is reachable with the pointer, and it names itself.
- L95-101 `test_a_callout_that_is_not_interactive_never_announces_a_term() -> void` — A body the player has not asked to inspect must not take the pointer at all, or a drop aimed through the panel would land on nothing. This is the state a card d…
- L108-118 `test_clicking_a_linked_term_in_a_card_announces_it() -> void` — A definition that names another term links it too, so the chain can be followed one hop further without leaving the panel.
- L123-131 `test_a_card_that_is_not_interactive_never_announces_a_term() -> void` — A stack that has not been opened for inspection is inert, which is the state it is left in while the callout is only being previewed by a drag.

Private:
- L33-42 `_make_callout`
- L45-56 `_make_stack`
- L60-62 `_body_point`
- L65-69 `_body_of`
- L72-73 `_on_clicked`
- L76-77 `_on_stack_clicked`

Uses: KeywordGlossary, KeywordTooltipStack, SkillTooltipPopup, UiInteractionDriver
Used by: —
Loads: —

