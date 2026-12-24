<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`528` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the fake-3D card draw: - every CardUI owns its own warp material, so tilting one card can never tilt the rest of the hand - a dealt card leaves the dec…

Sections: Private Variables

Constants:
- L15 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L18 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The window the game ships at. Pinned for the tests that read the canvas density, because a headless runner opens a zero-sized window and would answer a differen…
- L21 `FLIGHT_SETTLE_MILLIS: int = 1100` — Comfortably longer than CardUI.DRAW_REVEAL_FLIGHT_TIME plus the largest deal stagger.
- L26 `DRAW_POSE_SAMPLES: Array = [` — The deal's canonical sample points, pinned as literals so a change to the pose math shows up here instead of in a screenshot. Per row: `t`, the position the car…

State:
- L39 `_window_size: Vector2i = Vector2i.ZERO`

Public API:
- L76-78 `before_test() -> void`
- L81-85 `after_test() -> void`
- L119-127 `test_every_card_owns_its_fake_3d_material() -> void`
- L130-144 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L147-164 `test_card_back_wears_the_emblem_image() -> void`
- L167-175 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L178-192 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L195-208 `test_set_hand_only_deals_the_new_cards() -> void`
- L211-223 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L226-238 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L247-267 `test_the_card_face_follows_the_density_the_canvas_is_drawn_at() -> void` — The complaint this covers: a card face is composited into an offscreen surface and then stretched over its slot by the canvas transform, so a surface built at t…
- L273-279 `test_a_merge_plate_is_rendered_at_the_canvas_density() -> void` — A merge plate is the same card face on the same warp, so it has to be sized by the same rule: a plate rendered at the design density would magnify the text the…
- L282-294 `test_removed_card_leaves_the_row_at_once() -> void`
- L297-312 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L315-334 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L337-342 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L351-368 `test_the_card_face_lands_inside_the_surface_it_is_composited_into() -> void` — The complaint this covers: an idle hand was invisible while the cards being dealt, merged or dragged still showed. A control that grows in both directions re-ce…
- L371-388 `test_hover_scales_the_card_without_warping_it() -> void`
- L395-426 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card leaves the deck showing its back, whips to the apex above its slot, turns over th…
- L431-449 `test_a_lone_draw_gets_more_drama_than_a_card_of_a_batch() -> void` — A lone draw is the turn's reward, so it flies slower and hangs higher than a card that is only one of a batch cascading into the hand.
- L454-473 `test_the_card_hangs_above_its_slot_and_catches_the_light() -> void` — The card is readable at the apex instead of creeping straight into place, and the sheen swells while the face turns toward the viewer.
- L478-487 `test_the_card_squashes_and_counter_rolls_as_it_seats() -> void` — Seating is an impact, not a fade: the card squashes on its long axis and rolls the other way from the bank it flew in on.
- L492-501 `test_a_landed_card_announces_it() -> void` — HandBar times the neighbouring nudge off this signal, so a deal that finishes has to say so exactly once.
- L506-526 `test_a_landing_nudges_the_neighbouring_cards() -> void` — The hand answers a card landing in it: the neighbour takes a short shove and roll, then settles back onto its slot.

Private:
- L43-49 `_make_card_ui`
- L52-64 `_make_hand_bar`
- L67-73 `_row`
- L88-90 `_frames`
- L93-99 `_tilt`
- L102-103 `_glint`
- L106-116 `_assert_face_fits_the_surface`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CardAnimator, CardSurfaceRig, CardUI, ForgePlate, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

