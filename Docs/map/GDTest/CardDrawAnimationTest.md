<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`346` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the fake-3D card draw: - every CardUI owns its own warp material, so tilting one card can never tilt the rest of the hand - a dealt card leaves the dec…

Constants:
- L12 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L14 `FLIGHT_SETTLE_MILLIS: int = 900` — Comfortably longer than CardUI.DRAW_FLIGHT_TIME plus the largest deal stagger.
- L19 `DRAW_POSE_SAMPLES: Array = [` — The deal's canonical sample points, pinned as literals so a change to the pose math shows up here instead of in a screenshot. Per row: `t`, the position the car…

Public API:
- L73-83 `test_every_card_owns_its_fake_3d_material() -> void`
- L86-102 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L105-129 `test_card_back_wears_the_emblem_image() -> void`
- L132-141 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L144-160 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L163-177 `test_set_hand_only_deals_the_new_cards() -> void`
- L180-194 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L197-212 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L215-229 `test_removed_card_leaves_the_row_at_once() -> void`
- L232-249 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L252-275 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L278-285 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L288-309 `test_hover_scales_the_card_without_warping_it() -> void`
- L315-344 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card leaves the deck past the flip point, oversized and transparent, travels the arc w…

Private:
- L28-34 `_make_card_ui`
- L39-51 `_make_hand_bar`
- L54-60 `_row`
- L64-70 `_tilt`

Uses: Card, CardUI, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

