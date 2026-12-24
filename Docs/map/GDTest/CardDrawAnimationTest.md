<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardDrawAnimationTest.gd` — `class_name CardDrawAnimationTest` extends `GdUnitTestSuite`

`781` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the fake-3D card draw: - every CardUI owns its own warp material, so tilting one card can never tilt the rest of the hand - a dealt card slices in on o…

Sections: Private Variables

Constants:
- L18 `CARD_UI_SCENE_PATH: String = "res://Scenes/Cards/CardUI.tscn"`
- L21 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The window the game ships at. Pinned for the tests that read the canvas density, because a headless runner opens a zero-sized window and would answer a differen…
- L24 `FLIGHT_SETTLE_MILLIS: int = 1200` — Comfortably longer than a card's flight plus the largest deal stagger and the light tail: 0.56 * 1.07 + 0.075 * 8 + 0.34 is still under a second.
- L31 `DRAW_POSE_SAMPLES: Array = [` — The deal's canonical sample points, pinned as literals so a change to the pose math shows up here instead of in a screenshot. Per row: `t`, the position the car…

State:
- L44 `_window_size: Vector2i = Vector2i.ZERO`

Public API:
- L81-83 `before_test() -> void`
- L86-90 `after_test() -> void`
- L120-128 `test_every_card_owns_its_fake_3d_material() -> void`
- L131-145 `test_dealt_card_starts_face_down_and_lands_flat() -> void`
- L148-165 `test_card_back_wears_the_emblem_image() -> void`
- L168-176 `test_grabbing_a_card_mid_flight_snaps_it_flat() -> void`
- L179-193 `test_set_hand_reuses_the_cards_already_in_the_row() -> void`
- L196-209 `test_set_hand_only_deals_the_new_cards() -> void`
- L212-224 `test_merged_card_appears_in_place_instead_of_flying_in() -> void`
- L227-239 `test_a_resting_card_renders_on_the_pixel_grid_of_its_slot() -> void`
- L248-268 `test_the_card_face_follows_the_density_the_canvas_is_drawn_at() -> void` — The complaint this covers: a card face is composited into an offscreen surface and then stretched over its slot by the canvas transform, so a surface built at t…
- L274-280 `test_a_merge_plate_is_rendered_at_the_canvas_density() -> void` — A merge plate is the same card face on the same warp, so it has to be sized by the same rule: a plate rendered at the design density would magnify the text the…
- L283-295 `test_removed_card_leaves_the_row_at_once() -> void`
- L298-313 `test_merged_card_is_placed_at_its_model_slot() -> void`
- L316-336 `test_survivors_glide_instead_of_snapping_into_place() -> void`
- L339-344 `test_the_card_footprint_matches_its_layout_slot() -> void`
- L353-370 `test_the_card_face_lands_inside_the_surface_it_is_composited_into() -> void` — The complaint this covers: an idle hand was invisible while the cards being dealt, merged or dragged still showed. A control that grows in both directions re-ce…
- L373-390 `test_hover_scales_the_card_without_warping_it() -> void`
- L396-424 `test_draw_pose_math_matches_pinned_samples() -> void` — Locks the exact draw-flight pose math at the canonical sample points: the card slices in on one arc showing its back, holds the back while it travels, turns fac…
- L429-447 `test_a_lone_draw_gets_more_drama_than_a_card_of_a_batch() -> void` — A lone draw is the turn's reward, so it flies longer and cuts a deeper arc than a card that is only one of a batch, which tucks in tighter behind it.
- L452-469 `test_the_deal_pose_lights_nothing_of_its_own() -> void` — The light is the card's material, not its pose: the pose writes the warp and the transform only, so a card carries no band at all until the deal's own light twe…
- L476-505 `test_the_deal_rolls_one_band_across_the_hand() -> void` — The complaint this covers: the old gloss was a stripe on its own constant-speed clock, so the flash read as a scanner bar. The deal's light is a band in hand sp…
- L510-528 `test_the_band_keeps_rolling_after_the_card_has_seated() -> void` — The card is playable the moment its pose lands; the light is a second clock that keeps rolling across the seated row. Nothing about the band may hold the hand h…
- L533-542 `test_a_batch_shares_one_continuous_span_of_the_row() -> void` — A burst of draws is one deal: the row's slots abut inside the band's hand space, so the light runs continuously from one card to the next instead of lighting ea…
- L547-563 `test_a_burst_of_draws_learns_its_batch_size() -> void` — A hand bar deals a burst card by card, so each card learns how many the deal spans only once the frame's draws have all landed.
- L569-595 `test_the_pointer_reaches_the_card_the_moment_it_lands() -> void` — The band is a second clock, and this is the part a player feels: the pointer reaches the card the instant its pose lands, with the light still crossing the row.…
- L600-614 `test_reduce_flashes_deals_the_cards_without_the_band() -> void` — A player who asked for fewer flashes keeps the deal and loses the band: the pose is untouched, the hand is never painted with a light rolling over it.
- L621-635 `test_the_last_flight_frame_is_already_the_card_at_rest() -> void` — The complaint this covers: the cards visibly popped on the frame they landed. The pose at the end of the flight was not the resting pose - a hero scale the flat…
- L642-665 `test_the_frame_the_deal_lands_on_does_not_jump() -> void` — The same complaint measured where a player meets it: the pose can be smooth on the curve and still jump when the tween hands the card over, so this walks the re…
- L672-702 `test_the_turn_carries_past_face_up_and_settles_without_a_wall() -> void` — The other half of the same complaint: the old turn stopped on a wall at face-up and a separate detent pulled the yaw back, so the card twitched just before it l…
- L708-721 `test_the_card_never_deforms_or_settles_after_it_lands() -> void` — The card is rigid cardstock: it never stretches along its travel and never squashes on impact, and every part of the pose settles at the same time, so nothing i…
- L729-752 `test_a_card_that_has_seated_never_moves_again() -> void` — The complaint this covers: a landed card "still moved slightly despite being in place". Every finished deal used to shove the cards either side of it along the…
- L759-779 `test_a_dealt_card_takes_its_slot_instead_of_being_slid_into_it() -> void` — The other half of the same complaint: the row re-centres as cards arrive, and that new slot used to be tweened under a card that was still flying in, so the fli…

Private:
- L48-54 `_make_card_ui`
- L57-69 `_make_hand_bar`
- L72-78 `_row`
- L93-95 `_frames`
- L98-104 `_tilt`
- L107-117 `_assert_face_fits_the_surface`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CardAnimator, CardDrawMotion, CardSurfaceRig, CardUI, ForgePlate, HandBar, UiInteractionDriver
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

