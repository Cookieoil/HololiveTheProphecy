<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`350` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the fake-3D card draw: - every CardUI owns its own warp material, so tilting one card can never tilt the rest of the hand - a dealt card leaves the dec…

Constants:
- L15 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L17 `FLIGHT_SETTLE_MILLIS: int = 900` — Comfortably longer than CardUI.DRAW_FLIGHT_TIME plus the largest deal stagger.
- L22 `DRAW_POSE_SAMPLES: Array = [` — The deal's canonical sample points, pinned as literals so a change to the pose math shows up here instead of in a screenshot. Per row: `t`, the position the car…

Public API:
- L77-87 `test_every_card_owns_its_fake_3d_material() -> void`
- L90-106 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L109-133 `test_card_back_wears_the_emblem_image() -> void`
- L136-145 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L148-164 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L167-181 `test_set_hand_only_deals_the_new_cards() -> void`
- L184-198 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L201-216 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L219-233 `test_removed_card_leaves_the_row_at_once() -> void`
- L236-253 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L256-279 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L282-289 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L292-313 `test_hover_scales_the_card_without_warping_it() -> void`
- L319-348 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card leaves the deck past the flip point, oversized and transparent, travels the arc w…

Private:
- L32-38 `_make_card_ui`
- L43-55 `_make_hand_bar`
- L58-64 `_row`
- L68-74 `_tilt`

Uses: Card, CardUI, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

