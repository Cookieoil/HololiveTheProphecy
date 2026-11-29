<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardMergeAnimationTest.gd` — `class_name CardMergeAnimationTest` extends `GdUnitTestSuite`

`683` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the merge: the card the player was carrying is picked up from the exact point they released it, the two cards drift into each other and fold closed int…
- L592 `class StubSceneRoot extends Node` (members are not indexed)

Constants:
- L27 `MERGE_SETTLE_MILLIS: int = 900` — Comfortably longer than CardUI's converge + reveal.
- L30 `FOLDED_MILLIS: int = 360` — Just past the point the two cards have folded away and the merged card has taken over from the edge they left: CardUI.MERGE_CONVERGE_TIME plus a margin.
- L32 `HALF_WAY_MILLIS: int = 150` — Part way through CardUI.MERGE_CONVERGE_TIME, for looking at cards mid-drift.
- L34 `LAYOUT_SETTLE_MILLIS: int = 60` — Long enough for the hand layout to settle, so slot positions are real.
- L37 `CARD_SCENE: PackedScene` — The real card scene, for the one check that needs a card built by hand instead of by the bar it would belong to.
- L41 `CONVERGE_POSE_SAMPLES: Array = [` — The converge's canonical sample points, pinned as literals. Per row: `u`, the fraction of the way from the release point to the merged card's slot, the travelli…
- L49 `REVEAL_POSE_SAMPLES: Array = [` — The reveal's canonical sample points, pinned as literals. Per row: `u`, the merged card's scale, its alpha, the warp yaw and the warp pitch.

Public API:
- L140-183 `test_the_two_cards_are_mounted_where_they_were_and_the_layout_never_moves() -> void`
- L188-230 `test_the_merge_starts_from_where_the_card_was_released() -> void` — The point of the whole animation: the card the player was carrying is picked up where they let go of it, not where it was dragged out of.
- L235-248 `test_a_merge_with_no_release_starts_from_the_cards_own_slot() -> void` — A merge driven on the model rather than by a drag has no release point to pick up from, so the carried card starts from its own slot instead.
- L255-309 `test_the_cards_fold_over_and_the_merged_card_unfolds_out_of_the_same_pose() -> void` — The two cards fold over as they arrive, and the merged card takes over from that exact pose - the same angle and the same faintness - and unfolds out of it. The…
- L317-327 `test_a_card_at_the_fold_angle_is_not_drawn_at_all() -> void` — A card at the fold angle must not be drawn at all. This curve is the whole reason the fold can run all the way to edge on without ending in a thin bright line,…
- L330-353 `test_the_merged_card_settles_flat_and_the_merge_is_cleaned_up() -> void`
- L356-370 `test_the_merged_card_takes_the_slot_the_merge_produced() -> void`
- L374-391 `test_the_hand_refresh_reuses_the_merging_card() -> void`
- L394-418 `test_the_hand_refresh_never_slides_the_merging_card() -> void`
- L421-439 `test_grabbing_a_merging_card_snaps_it_flat() -> void`
- L442-465 `test_the_survivors_glide_into_the_gap_the_merge_left() -> void`
- L469-494 `test_a_double_merge_merges_a_free_play_card() -> void`
- L500-515 `test_every_card_wears_the_same_frame() -> void` — Every card wears the same frame, whatever it has been through. Merging used to repaint the frame, which made a merged card look like a different object rather t…
- L522-560 `test_the_two_cards_are_never_hidden_before_the_merged_card() -> void` — The user-visible contract: the two cards must never be taken off screen before the merged card is on it. They are children of the very node that used to be dimm…
- L565-574 `test_the_merged_card_is_drawn_in_front_of_the_two_cards_that_made_it() -> void` — The card that comes out of the merge has to be the thing the player watches, so both cards that made it are parked behind it in the draw order.
- L580-586 `test_the_two_cards_are_drawn_detached_from_the_hand_layout() -> void` — The two cards are drawn in viewport space, detached from the hand's layout, so the merge can glide between the point of release and the slot it lands in without…
- L601-612 `test_the_hand_takes_its_state_from_the_scene_pushing_it_down() -> void` — The hand is told its state, it does not go looking for one: a GameState one node up is invisible, and only the push from the scene's show_game_state() makes mer…
- L618-627 `test_a_card_claims_only_the_bar_it_was_handed_to() -> void` — A card belongs to the bar that handed it one and to no other: a card sitting under a real HandBar it was never handed to claims nothing, because the link is the…
- L633-681 `test_merge_pose_math_matches_pinned_samples() -> void` — Locks the exact converge and reveal pose math at the canonical sample points: the two cards travel flat, bank and fold to edge on, and the card they become take…

Private:
- L59-74 `_make_hand_bar`
- L77-83 `_row`
- L86-89 `_card_ui`
- L94-104 `_plates`
- L108-114 `_tilt`
- L118-125 `_ready_hand`
- L130-136 `_merge_on_state`

Uses: Card, CardUI, ForgePlate, GameState, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

