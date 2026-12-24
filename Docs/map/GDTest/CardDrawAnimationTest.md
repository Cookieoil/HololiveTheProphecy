<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`564` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the fake-3D card draw: - every CardUI owns its own warp material, so tilting one card can never tilt the rest of the hand - a dealt card slices in on o…

Sections: Private Variables

Constants:
- L15 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L18 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The window the game ships at. Pinned for the tests that read the canvas density, because a headless runner opens a zero-sized window and would answer a differen…
- L21 `FLIGHT_SETTLE_MILLIS: int = 800` — Comfortably longer than CardUI.DRAW_REVEAL_FLIGHT_TIME plus the largest deal stagger.
- L27 `DRAW_POSE_SAMPLES: Array = [` — The deal's canonical sample points, pinned as literals so a change to the pose math shows up here instead of in a screenshot. Per row: `t`, the position the car…

State:
- L40 `_window_size: Vector2i = Vector2i.ZERO`

Public API:
- L77-79 `before_test() -> void`
- L82-86 `after_test() -> void`
- L125-133 `test_every_card_owns_its_fake_3d_material() -> void`
- L136-150 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L153-170 `test_card_back_wears_the_emblem_image() -> void`
- L173-181 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L184-198 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L201-214 `test_set_hand_only_deals_the_new_cards() -> void`
- L217-229 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L232-244 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L253-273 `test_the_card_face_follows_the_density_the_canvas_is_drawn_at() -> void` — The complaint this covers: a card face is composited into an offscreen surface and then stretched over its slot by the canvas transform, so a surface built at t…
- L279-285 `test_a_merge_plate_is_rendered_at_the_canvas_density() -> void` — A merge plate is the same card face on the same warp, so it has to be sized by the same rule: a plate rendered at the design density would magnify the text the…
- L288-300 `test_removed_card_leaves_the_row_at_once() -> void`
- L303-318 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L321-340 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L343-348 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L357-374 `test_the_card_face_lands_inside_the_surface_it_is_composited_into() -> void` — The complaint this covers: an idle hand was invisible while the cards being dealt, merged or dragged still showed. A control that grows in both directions re-ce…
- L377-394 `test_hover_scales_the_card_without_warping_it() -> void`
- L401-438 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card slices in on one arc showing its back, turns face up while it seats, catches the…
- L443-464 `test_a_lone_draw_gets_more_drama_than_a_card_of_a_batch() -> void` — A lone draw is the turn's reward, so it flies longer, cuts a deeper arc and sits a hair larger at the crest than a card that is only one of a batch.
- L469-497 `test_the_card_catches_a_flare_edge_on_and_a_blade_of_light_when_face_up() -> void` — The light lands on the printed side: the bevel flare only exists while the card is passing edge on, and the blade sweeps the face once it is turned.
- L502-522 `test_the_card_keeps_its_shape_and_locks_with_a_detent() -> void` — The card is rigid cardstock: it never stretches along its travel and never squashes on impact, and the seat is a single detent that leans past flat before it ho…
- L527-536 `test_a_landed_card_announces_it() -> void` — HandBar times the neighbouring nudge off this signal, so a deal that finishes has to say so exactly once.
- L541-562 `test_a_landing_shoves_the_neighbouring_cards_along_the_row() -> void` — The hand answers a card landing in it: the neighbour takes a short shove along the row, then settles back onto its slot without ever tilting.

Private:
- L44-50 `_make_card_ui`
- L53-65 `_make_hand_bar`
- L68-74 `_row`
- L89-91 `_frames`
- L94-100 `_tilt`
- L103-104 `_glint`
- L108-109 `_light`
- L112-122 `_assert_face_fits_the_surface`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CardAnimator, CardSurfaceRig, CardUI, ForgePlate, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

