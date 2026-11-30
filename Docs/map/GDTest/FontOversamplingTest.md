<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/FontOversamplingTest.gd` — `class_name FontOversamplingTest` extends `GdUnitTestSuite`

`51` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the atlas density policy on the scales this game really draws at. The numbers come from Tools/font_probe.tscn, which renders 11-20 px text at each window…

Public API:
- L11-15 `test_a_canvas_drawn_below_one_is_supersampled_at_two() -> void`
- L18-21 `test_a_canvas_drawn_at_one_is_still_supersampled() -> void`
- L24-26 `test_a_large_canvas_is_supersampled_by_two_up_to_the_ceiling() -> void`
- L29-32 `test_the_density_is_capped_and_never_reduced() -> void`
- L35-40 `test_the_factor_is_never_below_the_scale_the_engine_would_pick() -> void`
- L43-45 `test_a_nonsense_scale_still_answers_a_number() -> void`
- L48-50 `test_a_tester_choice_replaces_the_policy_and_zero_returns_to_it() -> void`

Uses: FontOversampling
Used by: —
Loads: —

