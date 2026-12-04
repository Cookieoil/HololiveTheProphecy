<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AccessibilityProfileCoverageTest.gd` — `class_name AccessibilityProfileCoverageTest` extends `GdUnitTestSuite`

`230` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the reach of Core/Accessibility/AccessibilityProfile.gd: every switch has to arrive at everything the player watches, not only at the two widgets that shi…

Constants:
- L11 `CARD_UI_SCENE: String = "res://Scenes/Cards/CardUI.tscn"`
- L12 `UNIT_UI_SCENE: String = "res://Scenes/BattleUnit/UnitUI.tscn"`
- L13 `CALLOUT_ANCHOR: Rect2`
- L17 `SMALL_STEP_SECONDS: float = 0.05` — A whole animation squeezed by reduced motion has to be over inside one small step, while the shipped one is still travelling. The step is short enough that only…

Public API:
- L20-22 `after_test() -> void`
- L72-96 `test_the_deal_flight_and_the_row_slide_are_near_instant_for_a_reduced_motion_player() -> void` — The deal flight and the row slide are the two animations the option was added for, so they are the two that must never wait out the shipped duration. A near-ins…
- L102-113 `test_the_skill_callout_slides_in_normally_and_snaps_for_a_reduced_motion_player() -> void` — The callout used to slide in from a few pixels away on every hover. That slide is the motion a reduced-motion player asked to skip, so the panel has to land whe…
- L119-131 `test_a_reduced_motion_orb_holds_a_still_ring_and_skips_its_cast_burst() -> void` — A cast ripple is a bright expanding ring, and the plasma inside an orb's ring never stops rotating. Both are turned off for a player who cannot have either, whi…
- L137-158 `test_high_contrast_lifts_the_skill_callout_off_its_own_slab() -> void` — High-contrast text reached only the battle log at first. The callout is read over the board art, so its four text surfaces move to the second palette together a…
- L163-180 `test_high_contrast_brightens_the_top_bar_tooltip() -> void` — The top bar's hover tooltip is built fresh for every hover, so it can read the profile at build time without any refresh path of its own.
- L186-196 `test_the_result_cutscene_runs_at_once_and_drops_the_ghost_imprint() -> void` — The result cutscene is the longest animation in the game and the one a player cannot skip, so reduced motion has to compress it without stranding the prompt: it…
- L201-229 `test_a_high_contrast_intent_badge_is_repainted_where_it_stands() -> void` — An enemy's intent badge is text over a portrait, so high-contrast text has to reach it too - and it has to reach the badge that is already on screen, not only t…

Private:
- L25-32 `_callout_data`
- L35-38 `_make_callout`
- L41-47 `_make_card_ui`
- L50-54 `_make_unit_ui`
- L57-66 `_make_orb`

Uses: AccessibilityProfile, BattleResultOverlay, BattleSpeedProfile, Card, CardUI, HudTooltip, MoxieOrbUI, SkillData, SkillTooltipPopup, Unit, UnitData, UnitUI
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn, res://Scenes/BattleUnit/UnitUI.tscn

