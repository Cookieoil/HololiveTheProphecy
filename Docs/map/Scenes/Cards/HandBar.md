<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/HandBar.gd` — `class_name HandBar` extends `PanelContainer`

`380` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L47 `cards_row: HBoxContainer`

State:
- L32 `game_state: GameState`
- L34 `_pick_active: bool = false`
- L35 `_pick_candidates: Array[Card] = []`
- L36 `_keyboard_card: Card`
- L38 `_release_card: Card`
- L39 `_release_centre: Vector2 = Vector2.ZERO`
- L40 `_has_merge_release: bool = false`
- L42 `_deal_slot: int = 0`
- L43 `_deal_slot_queued: bool = false`
- L45 `_row_laid_out: bool = false`

Public API:
- L64-70 `set_pick_candidates(candidates: Array[Card], active: bool) -> void`
- L76-78 `set_keyboard_selection(card: Card) -> void` — Lights one card as the keyboard's current selection and clears the previous highlight; null clears it. A separate affordance from the pick prompt, so the two ne…
- L83-86 `pick_candidates() -> Array[Card]` — The cards the current hand-pick prompt is offering, empty when no prompt is open. The keyboard controller reads this to answer a prompt with a slot press.
- L94-117 `flash_auto_selected(cards: Array[Card], hostile: bool = false) -> void` — Briefly highlights cards the game picked on its own (auto_top_n / auto_highest) so the player can see which cards were affected even though no prompt was shown.…
- L144-164 `set_hand(cards: Array[Card]) -> void` — Rebuilds the row from the model, reusing every CardUI that is still valid. A deal that is still in flight, a hover, or a pick highlight therefore all survive th…
- L170-176 `add_card(card: Card) -> void` — Appends one newly drawn card to the right end of the row, matching the model (which also appends), and deals it in from the deck. Safe to call twice for the sam…
- L183-186 `note_merge_release(card: Card, global_centre: Vector2) -> void` — Records where a card was let go of, so the merge it triggers can start that card from that exact point on screen instead of from the slot it was dragged out of.…
- L194-240 `play_merge(card_a: Card, card_b: Card, merged_card: Card, new_hand: Array[Card]) -> void` — Merges two cards where the player left them: the dragged card drifts into the one it was dropped on, they fold to a single edge, and the merged card opens back…
- L245-248 `remove_card(card: Card) -> void` — A card left the hand: it drops out of the row at once and the cards around it glide into the gap it left.
- L342-348 `can_merge(card_a: Card, card_b: Card) -> bool`

Private:
- L52-58 `_ready`
- L120-125 `_apply_pick_candidates`
- L128-134 `_apply_keyboard_selection`
- L251-259 `_consume_card`
- L262-266 `_snapshot_slots`
- L269-274 `_glide_to_new_slots`
- L277-288 `_apply_glide`
- L291-310 `_spawn_card`
- L313-319 `_next_deal_slot`
- L322-324 `_reset_deal_slots`
- L327-330 `_deck_offset`
- L333-339 `_live_card_uis`
- L351-354 `_get_game_state`
- L357-362 `_find_card_ui`
- L368-369 `_on_event_card_played`
- L372-373 `_on_event_card_drawn`
- L376-377 `_on_event_card_discarded`

Uses: AccessibilityProfile, BattleSpeedProfile, Card, CardUI, ForgePlate, GameState, Unit
Used by: GDTest/CardDrawAnimationTest.gd, GDTest/CardMergeAnimationTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/Cards/CardDrag.gd, Scenes/Cards/CardUI.gd
Loads: res://Scenes/Cards/CardUI.tscn

