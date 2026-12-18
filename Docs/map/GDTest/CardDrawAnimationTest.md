<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`370` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L92-100 `test_every_card_owns_its_fake_3d_material() -> void`
- L103-117 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L120-137 `test_card_back_wears_the_emblem_image() -> void`
- L140-148 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L151-165 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L168-181 `test_set_hand_only_deals_the_new_cards() -> void`
- L184-196 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L199-211 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L220-240 `test_the_card_face_follows_the_density_the_canvas_is_drawn_at() -> void` — The complaint this covers: a card face is composited into an offscreen surface and then stretched over its slot by the canvas transform, so a surface built at t…
- L246-252 `test_a_merge_plate_is_rendered_at_the_canvas_density() -> void` — A merge plate is the same card face on the same warp, so it has to be sized by the same rule: a plate rendered at the design density would magnify the text the…
- L255-267 `test_removed_card_leaves_the_row_at_once() -> void`
- L270-285 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L288-307 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L310-315 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L318-335 `test_hover_scales_the_card_without_warping_it() -> void`
- L341-368 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card leaves the deck past the flip point, oversized and transparent, travels the arc w…

Private:
- L35-41 `_make_card_ui`
- L44-56 `_make_hand_bar`
- L59-65 `_row`
- L78-80 `_frames`
- L83-89 `_tilt`

Uses: Card, CardUI, ForgePlate, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

