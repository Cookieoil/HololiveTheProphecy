<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`648` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the fake-3D card draw: - every CardUI owns its own warp material, so tilting one card can never tilt the rest of the hand - a dealt card slices in on o…

Sections: Private Variables

Constants:
- L15 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L18 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The window the game ships at. Pinned for the tests that read the canvas density, because a headless runner opens a zero-sized window and would answer a differen…
- L21 `FLIGHT_SETTLE_MILLIS: int = 1000` — Comfortably longer than CardUI.DRAW_REVEAL_FLIGHT_TIME plus the largest deal stagger.
- L26 `DRAW_POSE_SAMPLES: Array = [` — The deal's canonical sample points, pinned as literals so a change to the pose math shows up here instead of in a screenshot. Per row: `t`, the position the car…

State:
- L39 `_window_size: Vector2i = Vector2i.ZERO`

Public API:
- L76-78 `before_test() -> void`
- L81-85 `after_test() -> void`
- L115-123 `test_every_card_owns_its_fake_3d_material() -> void`
- L126-140 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L143-160 `test_card_back_wears_the_emblem_image() -> void`
- L163-171 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L174-188 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L191-204 `test_set_hand_only_deals_the_new_cards() -> void`
- L207-219 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L222-234 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L243-263 `test_the_card_face_follows_the_density_the_canvas_is_drawn_at() -> void` — The complaint this covers: a card face is composited into an offscreen surface and then stretched over its slot by the canvas transform, so a surface built at t…
- L269-275 `test_a_merge_plate_is_rendered_at_the_canvas_density() -> void` — A merge plate is the same card face on the same warp, so it has to be sized by the same rule: a plate rendered at the design density would magnify the text the…
- L278-290 `test_removed_card_leaves_the_row_at_once() -> void`
- L293-308 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L311-331 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L334-339 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L348-365 `test_the_card_face_lands_inside_the_surface_it_is_composited_into() -> void` — The complaint this covers: an idle hand was invisible while the cards being dealt, merged or dragged still showed. A control that grows in both directions re-ce…
- L368-385 `test_hover_scales_the_card_without_warping_it() -> void`
- L391-420 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card slices in on one arc showing its back, holds the back while it travels, turns fac…
- L425-446 `test_a_lone_draw_gets_more_drama_than_a_card_of_a_batch() -> void` — A lone draw is the turn's reward, so it flies longer, cuts a deeper arc and sits a hair larger at the crest than a card that is only one of a batch.
- L452-465 `test_the_deal_pose_lights_nothing_of_its_own() -> void` — The gloss is the card's material, not its pose: a material only carries the parameters something wrote to it, and the pose writes none of them - so a card shows…
- L471-492 `test_the_deal_wipes_one_gloss_across_the_face() -> void` — The complaint this covers: the sheen was a wide wash tied to the tilt, so it flashed the whole face for a few frames. The deal wipes one narrow stripe across th…
- L499-514 `test_the_last_flight_frame_is_already_the_card_at_rest() -> void` — The complaint this covers: the cards visibly popped on the frame they landed. The pose at the end of the flight was not the resting pose - a hero scale the flat…
- L521-544 `test_the_frame_the_deal_lands_on_does_not_jump() -> void` — The same complaint measured where a player meets it: the pose can be smooth on the curve and still jump when the tween hands the card over, so this walks the re…
- L551-565 `test_the_turn_never_reverses_and_arrives_slow() -> void` — The other half of the same complaint: the turn used to be clamped at 82% of the flight and a separate detent then pulled the yaw the other way, so the card twit…
- L571-588 `test_the_card_never_deforms_or_settles_after_it_lands() -> void` — The card is rigid cardstock: it never stretches along its travel and never squashes on impact, and every part of the pose settles at the same time, so nothing i…
- L596-619 `test_a_card_that_has_seated_never_moves_again() -> void` — The complaint this covers: a landed card "still moved slightly despite being in place". Every finished deal used to shove the cards either side of it along the…
- L626-646 `test_a_dealt_card_takes_its_slot_instead_of_being_slid_into_it() -> void` — The other half of the same complaint: the row re-centres as cards arrive, and that new slot used to be tweened under a card that was still flying in, so the fli…

Private:
- L43-49 `_make_card_ui`
- L52-64 `_make_hand_bar`
- L67-73 `_row`
- L88-90 `_frames`
- L93-99 `_tilt`
- L102-112 `_assert_face_fits_the_surface`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CardAnimator, CardSurfaceRig, CardUI, ForgePlate, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

