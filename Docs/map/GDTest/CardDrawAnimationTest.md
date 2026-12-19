<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`396` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the fake-3D card draw: - every CardUI owns its own warp material, so tilting one card can never tilt the rest of the hand - a dealt card leaves the dec…

Sections: Private Variables

Constants:
- L12 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L15 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The window the game ships at. Pinned for the tests that read the canvas density, because a headless runner opens a zero-sized window and would answer a differen…
- L17 `FLIGHT_SETTLE_MILLIS: int = 900` — Comfortably longer than CardUI.DRAW_FLIGHT_TIME plus the largest deal stagger.
- L22 `DRAW_POSE_SAMPLES: Array = [` — The deal's canonical sample points, pinned as literals so a change to the pose math shows up here instead of in a screenshot. Per row: `t`, the position the car…

State:
- L31 `_window_size: Vector2i = Vector2i.ZERO`

Public API:
- L68-70 `before_test() -> void`
- L73-75 `after_test() -> void`
- L99-107 `test_every_card_owns_its_fake_3d_material() -> void`
- L110-124 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L127-144 `test_card_back_wears_the_emblem_image() -> void`
- L147-155 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L158-172 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L175-188 `test_set_hand_only_deals_the_new_cards() -> void`
- L191-203 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L206-218 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L227-247 `test_the_card_face_follows_the_density_the_canvas_is_drawn_at() -> void` — The complaint this covers: a card face is composited into an offscreen surface and then stretched over its slot by the canvas transform, so a surface built at t…
- L253-259 `test_a_merge_plate_is_rendered_at_the_canvas_density() -> void` — A merge plate is the same card face on the same warp, so it has to be sized by the same rule: a plate rendered at the design density would magnify the text the…
- L262-274 `test_removed_card_leaves_the_row_at_once() -> void`
- L277-292 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L295-314 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L317-322 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L331-341 `test_the_card_face_lands_inside_the_surface_it_is_composited_into() -> void` — The complaint this covers: an idle hand was invisible while the cards being dealt, merged or dragged still showed. A control that grows in both directions re-ce…
- L344-361 `test_hover_scales_the_card_without_warping_it() -> void`
- L367-394 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card leaves the deck past the flip point, oversized and transparent, travels the arc w…

Private:
- L35-41 `_make_card_ui`
- L44-56 `_make_hand_bar`
- L59-65 `_row`
- L78-80 `_frames`
- L83-89 `_tilt`
- L92-96 `_assert_face_fits_the_surface`

Uses: Card, CardSurfaceRig, CardUI, ForgePlate, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

