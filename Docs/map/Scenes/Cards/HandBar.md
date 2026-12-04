<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/HandBar.gd` — `class_name HandBar` extends `PanelContainer`

`441` lines · [back to the map](../../../CODEBASE_MAP.md)

> Bottom-edge hand of cards. View-only: it animates, GameManager validates.

Sections: Deal choreography · Lifecycle · Public API (called by GraphicalGameUI) · EventBus handlers

Signals:
- L5 `merge_requested(card_a: Card, card_b: Card)`
- L6 `drag_started(card: Card)`
- L7 `drag_ended(card: Card)`
- L8 `card_clicked(card: Card)`

Constants:
- L10 `CARD_SCENE: PackedScene`
- L11 `ENTER_TWEEN_TIME: float = 0.22`
- L13 `SLIDE_TIME: float = 0.22` — How long a card takes to glide to its new slot when the hand changes.
- L14 `CARD_WIDTH: float = 100.0`
- L15 `CARD_HEIGHT: float = 145.0`
- L17 `AUTO_FLASH_HOLD: float = 0.55` — How long auto-selected cards stay lit before the flash fades out.
- L22 `DEAL_STAGGER: float = 0.068` — Seconds between two cards of the same deal, so a full opening hand fans out in well under a second instead of arriving as one block.
- L26 `DECK_DROP: float = 42.0` — Deck origin as an offset from the card's own slot: beyond the right edge of the hand, so every drawn card is dealt in from off-screen straight to its place inst…
- L29 `DECK_STACK_STEP: Vector2 = Vector2(16.0, 8.0)` — Alternating deck position, so a multi-card deal looks like it comes off a small pile rather than a single point.

Onready:
- L57 `cards_row: HBoxContainer`

State:
- L32 `game_state: GameState`
- L36 `_pick_active: bool = false`
- L37 `_pick_candidates: Array[Card] = []`
- L38 `_keyboard_card: Card`
- L44 `_release_card: Card`
- L45 `_release_centre: Vector2 = Vector2.ZERO`
- L46 `_has_merge_release: bool = false`
- L50 `_deal_slot: int = 0`
- L51 `_deal_slot_queued: bool = false`
- L55 `_row_laid_out: bool = false`

Public API:
- L76-82 `set_pick_candidates(candidates: Array[Card], active: bool) -> void`
- L88-90 `set_keyboard_selection(card: Card) -> void` — Lights one card as the keyboard's current selection and clears the previous highlight; null clears it. A separate affordance from the pick prompt, so the two ne…
- L95-98 `pick_candidates() -> Array[Card]` — The cards the current hand-pick prompt is offering, empty when no prompt is open. The keyboard controller reads this to answer a prompt with a slot press.
- L106-129 `flash_auto_selected(cards: Array[Card], hostile: bool = false) -> void` — Briefly highlights cards the game picked on its own (auto_top_n / auto_highest) so the player can see which cards were affected even though no prompt was shown.…
- L160-182 `set_hand(cards: Array[Card]) -> void` — Rebuilds the row from the model, reusing every CardUI that is still valid. A deal that is still in flight, a hover, or a pick highlight therefore all survive th…
- L188-195 `add_card(card: Card) -> void` — Appends one newly drawn card to the right end of the row, matching the model (which also appends), and deals it in from the deck. Safe to call twice for the sam…
- L202-205 `note_merge_release(card: Card, global_centre: Vector2) -> void` — Records where a card was let go of, so the merge it triggers can start that card from that exact point on screen instead of from the slot it was dragged out of.…
- L218-275 `play_merge(card_a: Card, card_b: Card, merged_card: Card, new_hand: Array[Card]) -> void` — Merges two cards in hand where the player left them: the card they were carrying drifts out of the point they released it at into the card they dropped it on, t…
- L280-283 `remove_card(card: Card) -> void` — A card left the hand: it drops out of the row at once and the cards around it glide into the gap it left.
- L394-400 `can_merge(card_a: Card, card_b: Card) -> bool`

Private:
- L62-70 `_ready`
- L136-141 `_apply_pick_candidates`
- L144-150 `_apply_keyboard_selection`
- L288-298 `_consume_card`
- L302-306 `_snapshot_slots`
- L312-317 `_glide_to_new_slots`
- L320-333 `_apply_glide`
- L336-357 `_spawn_card`
- L362-368 `_next_deal_slot`
- L371-373 `_reset_deal_slots`
- L379-382 `_deck_offset`
- L385-391 `_live_card_uis`
- L406-409 `_get_game_state`
- L412-417 `_find_card_ui`
- L425-426 `_on_event_card_played`
- L431-432 `_on_event_card_drawn`
- L437-438 `_on_event_card_discarded`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CardUI, ForgePlate, GameState, Unit
Used by: GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/Cards/CardDrag.gd, Scenes/Cards/CardUI.gd
Loads: res://Scenes/Cards/CardUI.tscn

