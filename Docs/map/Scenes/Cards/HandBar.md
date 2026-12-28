<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/HandBar.gd` — `class_name HandBar` extends `PanelContainer`

`421` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L22 `DEAL_STAGGER: float = 0.075` — Seconds between two cards of the same deal: wide enough that each card's arc and turn are read on their own, so a hand arrives as a riffle instead of one block.
- L26 `DECK_DROP: float = 42.0` — Deck origin as an offset from the card's own slot: beyond the right edge of the hand, so every drawn card is dealt in from off-screen straight to its place inst…
- L29 `DECK_STACK_STEP: Vector2 = Vector2(16.0, 8.0)` — Alternating deck position, so a multi-card deal looks like it comes off a small pile rather than a single point.

Onready:
- L51 `cards_row: HBoxContainer`

State:
- L32 `game_state: GameState`
- L34 `_pick_active: bool = false`
- L35 `_pick_candidates: Array[Card] = []`
- L36 `_keyboard_card: Card`
- L38 `_release_card: Card`
- L39 `_release_centre: Vector2 = Vector2.ZERO`
- L40 `_has_merge_release: bool = false`
- L41 `_merge_input_enabled: bool = true`
- L43 `_deal_slot: int = 0`
- L44 `_deal_slot_queued: bool = false`
- L46 `_deal_batch: Array[CardUI] = []`
- L47 `_deal_batch_queued: bool = false`
- L49 `_row_laid_out: bool = false`

Public API:
- L68-74 `set_pick_candidates(candidates: Array[Card], active: bool) -> void`
- L80-82 `set_keyboard_selection(card: Card) -> void` — Lights one card as the keyboard's current selection and clears the previous highlight; null clears it. A separate affordance from the pick prompt, so the two ne…
- L87-90 `pick_candidates() -> Array[Card]` — The cards the current hand-pick prompt is offering, empty when no prompt is open. The keyboard controller reads this to answer a prompt with a slot press.
- L98-121 `flash_auto_selected(cards: Array[Card], hostile: bool = false) -> void` — Briefly highlights cards the game picked on its own (auto_top_n / auto_highest) so the player can see which cards were affected even though no prompt was shown.…
- L148-168 `set_hand(cards: Array[Card]) -> void` — Rebuilds the row from the model, reusing every CardUI that is still valid. A deal that is still in flight, a hover, or a pick highlight therefore all survive th…
- L174-180 `add_card(card: Card) -> void` — Appends one newly drawn card to the right end of the row, matching the model (which also appends), and deals it in from the deck. Safe to call twice for the sam…
- L187-190 `note_merge_release(card: Card, global_centre: Vector2) -> void` — Records where a card was let go of, so the merge it triggers can start that card from that exact point on screen instead of from the slot it was dragged out of.…
- L197-198 `set_merge_input_enabled(enabled: bool) -> void` — Whether a merge drop is accepted right now: during the player's own decision, and while an ally's skill is playing, where the merge runs the moment it is droppe…
- L203-206 `clear_merge_release() -> void` — Forgets the point a card was released at, so a merge the loop never ran cannot start a later one from the wrong place.
- L214-260 `play_merge(card_a: Card, card_b: Card, merged_card: Card, new_hand: Array[Card]) -> void` — Merges two cards where the player left them: the dragged card drifts into the one it was dropped on, they fold to a single edge, and the merged card opens back…
- L265-268 `remove_card(card: Card) -> void` — A card left the hand: it drops out of the row at once and the cards around it glide into the gap it left.
- L381-389 `can_merge(card_a: Card, card_b: Card) -> bool`

Private:
- L56-62 `_ready`
- L124-129 `_apply_pick_candidates`
- L132-138 `_apply_keyboard_selection`
- L271-279 `_consume_card`
- L282-286 `_snapshot_slots`
- L289-294 `_glide_to_new_slots`
- L297-309 `_apply_glide`
- L312-332 `_spawn_card`
- L336-340 `_track_deal`
- L343-349 `_flush_deal_batch`
- L352-358 `_next_deal_slot`
- L361-363 `_reset_deal_slots`
- L366-369 `_deck_offset`
- L372-378 `_live_card_uis`
- L392-395 `_get_game_state`
- L398-403 `_find_card_ui`
- L409-410 `_on_event_card_played`
- L413-414 `_on_event_card_drawn`
- L417-418 `_on_event_card_discarded`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CardUI, ForgePlate, GameState, Unit
Used by: GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/Cards/CardDrag.gd, Scenes/Cards/CardUI.gd
Loads: res://Scenes/Cards/CardUI.tscn

