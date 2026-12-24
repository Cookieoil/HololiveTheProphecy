<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CardMergeAnimationTest.gd` — `class_name CardMergeAnimationTest` extends `GdUnitTestSuite`

`675` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks in the merge: the card the player was carrying is picked up from the exact point they released it, the two cards drift into each other and fold closed int…

Sections: Private Variables
- L586 `class StubSceneRoot extends Node` (members are not indexed)

Constants:
- L24 `MERGE_SETTLE_MILLIS: int = 900` — Comfortably longer than CardUI's converge + reveal.
- L27 `WINDOW_SIZE: Vector2i = Vector2i(1280, 720)` — The window the game ships at: the resting surface is asserted 1:1 with the slot at this size, and a headless runner would otherwise open a zero-sized window and…
- L30 `FOLDED_MILLIS: int = 360` — Just past the point the two cards have folded away and the merged card has taken over from the edge they left: CardUI.MERGE_CONVERGE_TIME plus a margin.
- L32 `HALF_WAY_MILLIS: int = 150` — Part way through CardUI.MERGE_CONVERGE_TIME, for looking at cards mid-drift.
- L34 `LAYOUT_SETTLE_MILLIS: int = 60` — Long enough for the hand layout to settle, so slot positions are real.
- L37 `CARD_SCENE: PackedScene` — The real card scene, for the one check that needs a card built by hand instead of by the bar it would belong to.
- L41 `CONVERGE_POSE_SAMPLES: Array = [` — The converge's canonical sample points, pinned as literals. Per row: `u`, the fraction of the way from the release point to the merged card's slot, the travelli…
- L49 `REVEAL_POSE_SAMPLES: Array = [` — The reveal's canonical sample points, pinned as literals. Per row: `u`, the merged card's scale, its alpha, the warp yaw and the warp pitch.

State:
- L56 `_window_size: Vector2i = Vector2i.ZERO`

Public API:
- L60-62 `before_test() -> void`
- L65-66 `after_test() -> void`
- L144-176 `test_the_two_cards_are_mounted_where_they_were_and_the_layout_never_moves() -> void`
- L181-215 `test_the_merge_starts_from_where_the_card_was_released() -> void` — The point of the whole animation: the card the player was carrying is picked up where they let go of it, not where it was dragged out of.
- L221-239 `test_closing_the_window_keeps_the_point_the_emitted_merge_folds_from() -> void` — Closing the merge window as the decision returns must not wipe the point the merge it just emitted folds from: BattleScene does that before the turn loop runs `…
- L245-268 `test_a_queued_merge_folds_from_the_hand_instead_of_the_stale_drop_point() -> void` — A merge queued while an ally's skill played folds from the hand, not from the point it was dropped at: the card has been back in its slot for the whole cast, so…
- L273-286 `test_a_merge_with_no_release_starts_from_the_cards_own_slot() -> void` — A merge driven on the model rather than by a drag has no release point to pick up from, so the carried card starts from its own slot instead.
- L293-337 `test_the_cards_fold_over_and_the_merged_card_unfolds_out_of_the_same_pose() -> void` — The two cards fold over as they arrive, and the merged card takes over from that exact pose - the same angle and the same faintness - and unfolds out of it. The…
- L345-353 `test_a_card_at_the_fold_angle_is_not_drawn_at_all() -> void` — A card at the fold angle must not be drawn at all. This curve is the whole reason the fold can run all the way to edge on without ending in a thin bright line,…
- L356-375 `test_the_merged_card_settles_flat_and_the_merge_is_cleaned_up() -> void`
- L378-390 `test_the_merged_card_takes_the_slot_the_merge_produced() -> void`
- L394-410 `test_the_hand_refresh_reuses_the_merging_card() -> void`
- L413-432 `test_the_hand_refresh_never_slides_the_merging_card() -> void`
- L435-450 `test_grabbing_a_merging_card_snaps_it_flat() -> void`
- L453-472 `test_the_survivors_glide_into_the_gap_the_merge_left() -> void`
- L476-498 `test_a_double_merge_merges_a_free_play_card() -> void`
- L504-519 `test_every_card_wears_the_same_frame() -> void` — Every card wears the same frame, whatever it has been through. Merging used to repaint the frame, which made a merged card look like a different object rather t…
- L526-554 `test_the_two_cards_are_never_hidden_before_the_merged_card() -> void` — The user-visible contract: the two cards must never be taken off screen before the merged card is on it. They are children of the very node that used to be dimm…
- L559-568 `test_the_merged_card_is_drawn_in_front_of_the_two_cards_that_made_it() -> void` — The card that comes out of the merge has to be the thing the player watches, so both cards that made it are parked behind it in the draw order.
- L574-580 `test_the_two_cards_are_drawn_detached_from_the_hand_layout() -> void` — The two cards are drawn in viewport space, detached from the hand's layout, so the merge can glide between the point of release and the slot it lands in without…
- L595-606 `test_the_hand_takes_its_state_from_the_scene_pushing_it_down() -> void` — The hand is told its state, it does not go looking for one: a GameState one node up is invisible, and only the push from the scene's show_game_state() makes mer…
- L612-621 `test_a_card_claims_only_the_bar_it_was_handed_to() -> void` — A card belongs to the bar that handed it one and to no other: a card sitting under a real HandBar it was never handed to claims nothing, because the link is the…
- L627-673 `test_merge_pose_math_matches_pinned_samples() -> void` — Locks the exact converge and reveal pose math at the canonical sample points: the two cards travel flat, bank and fold to edge on, and the card they become take…

Private:
- L69-84 `_make_hand_bar`
- L87-93 `_row`
- L96-99 `_card_ui`
- L102-112 `_plates`
- L115-121 `_tilt`
- L124-131 `_ready_hand`
- L134-140 `_merge_on_state`

Uses: Card, CardUI, ForgePlate, GameState, HandBar
Used by: —
Loads: res://Scenes/Cards/CardUI.tscn

