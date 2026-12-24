class_name HandBar
extends PanelContainer
## Bottom-edge hand of cards. View-only: it animates, GameManager validates.

signal merge_requested(card_a: Card, card_b: Card)
signal drag_started(card: Card)
signal drag_ended(card: Card)
signal card_clicked(card: Card)

const CARD_SCENE: PackedScene = preload("res://Scenes/Cards/CardUI.tscn")
const ENTER_TWEEN_TIME: float = 0.22
## How long a card takes to glide to its new slot when the hand changes.
const SLIDE_TIME: float = 0.22
const CARD_WIDTH: float = 100.0
const CARD_HEIGHT: float = 145.0
## How long auto-selected cards stay lit before the flash fades out.
const AUTO_FLASH_HOLD: float = 0.55

#region Deal choreography
## Seconds between two cards of the same deal, so a full opening hand fans out in
## well under a second instead of arriving as one block.
const DEAL_STAGGER: float = 0.068
## Deck origin as an offset from the card's own slot: beyond the right edge of
## the hand, so every drawn card is dealt in from off-screen straight to its
## place instead of drifting in through the middle of the screen.
const DECK_DROP: float = 42.0
## Alternating deck position, so a multi-card deal looks like it comes off a
## small pile rather than a single point.
const DECK_STACK_STEP: Vector2 = Vector2(16.0, 8.0)
#endregion

var game_state: GameState

var _pick_active: bool = false
var _pick_candidates: Array[Card] = []
var _keyboard_card: Card

var _release_card: Card
var _release_centre: Vector2 = Vector2.ZERO
var _has_merge_release: bool = false
var _merge_input_enabled: bool = true
var _pending_merge: Dictionary = {}

var _deal_slot: int = 0
var _deal_slot_queued: bool = false

var _row_laid_out: bool = false

@onready var cards_row: HBoxContainer = $MarginContainer/VBox/CardsRow


#region Lifecycle

func _ready() -> void:
	if EventBus.has_signal("card_played"):
		EventBus.card_played.connect(_on_event_card_played)
	if EventBus.has_signal("card_drawn"):
		EventBus.card_drawn.connect(_on_event_card_drawn)
	if EventBus.has_signal("card_discarded"):
		EventBus.card_discarded.connect(_on_event_card_discarded)

#endregion

#region Public API (called by GraphicalGameUI)

func set_pick_candidates(candidates: Array[Card], active: bool) -> void:
	_pick_active = active
	if active:
		_pick_candidates = candidates.duplicate()
	else:
		_pick_candidates.clear()
	_apply_pick_candidates()


## Lights one card as the keyboard's current selection and clears the previous
## highlight; null clears it. A separate affordance from the pick prompt, so the
## two never switch each other off.
func set_keyboard_selection(card: Card) -> void:
	_keyboard_card = card
	_apply_keyboard_selection()


## The cards the current hand-pick prompt is offering, empty when no prompt is
## open. The keyboard controller reads this to answer a prompt with a slot press.
func pick_candidates() -> Array[Card]:
	if not _pick_active:
		return []
	return _pick_candidates.duplicate()


## Briefly highlights cards the game picked on its own (auto_top_n /
## auto_highest) so the player can see which cards were affected even though no
## prompt was shown. Awaited by the caller, so the cards stay lit before the
## hand is rebuilt or the cards are discarded.
## `hostile` is set when an enemy caused the change; those cards flash red.
func flash_auto_selected(cards: Array[Card], hostile: bool = false) -> void:
	if cards.is_empty() or not is_inside_tree():
		return
	if AccessibilityProfile.reduce_flashes:
		return

	var flashed: Array[CardUI] = []
	for card: Card in cards:
		var ui: CardUI = _find_card_ui(card)
		if ui != null:
			flashed.append(ui)
	if flashed.is_empty():
		return

	for ui: CardUI in flashed:
		ui.set_flash_active(true, hostile)

	var tween: Tween = create_tween()
	tween.tween_interval(BattleSpeedProfile.scale_delay(AUTO_FLASH_HOLD))
	await tween.finished

	for ui: CardUI in flashed:
		if is_instance_valid(ui) and not ui.is_consumed():
			ui.set_flash_active(false)


func _apply_pick_candidates() -> void:
	for child: Node in cards_row.get_children():
		var ui := child as CardUI
		if ui == null or ui.is_consumed():
			continue
		ui.set_pick_selectable(_pick_active and _pick_candidates.has(ui.card))


func _apply_keyboard_selection() -> void:
	var live: bool = _keyboard_card != null and is_instance_valid(_keyboard_card)
	for child: Node in cards_row.get_children():
		var ui := child as CardUI
		if ui == null or ui.is_consumed():
			continue
		ui.set_keyboard_selected(live and ui.card == _keyboard_card)


## Rebuilds the row from the model, reusing every CardUI that is still valid.
## A deal that is still in flight, a hover, or a pick highlight therefore all
## survive the refreshes BattleScene fires after every action.
## Cards that are new to the row are dealt in from the right; merged cards are
## forged in hand, so they simply fade into the gap that opens for them.
## Cards that left the hand slide the rest of the row into place instead of
## letting the layout snap them there.
func set_hand(cards: Array[Card]) -> void:
	var before: Dictionary[CardUI, Vector2] = _snapshot_slots()

	for ui: CardUI in _live_card_uis():
		if not cards.has(ui.card):
			if ui.card == _keyboard_card:
				_keyboard_card = null
			_consume_card(ui.card)

	for card: Card in cards:
		if _find_card_ui(card) == null:
			_spawn_card(card, true)

	for index: int in cards.size():
		var ui: CardUI = _find_card_ui(cards[index])
		if ui != null and ui.get_index() != index:
			cards_row.move_child(ui, index)

	_glide_to_new_slots(before)
	_apply_pick_candidates()
	_apply_keyboard_selection()


## Appends one newly drawn card to the right end of the row, matching the model
## (which also appends), and deals it in from the deck. Safe to call twice for
## the same card: a refresh that already added it is a no-op.
func add_card(card: Card) -> void:
	if _find_card_ui(card) != null:
		return
	var before: Dictionary[CardUI, Vector2] = _snapshot_slots()
	_spawn_card(card, true)
	_glide_to_new_slots(before)
	_apply_pick_candidates()


## Records where a card was let go of, so the merge it triggers can start that card
## from that exact point on screen instead of from the slot it was dragged out of.
## Called by the card the drop landed on, immediately before the merge is
## requested; consumed by `play_merge`.
func note_merge_release(card: Card, global_centre: Vector2) -> void:
	_release_card = card
	_release_centre = global_centre
	_has_merge_release = true


## Whether a merge drop is accepted right now: during the player's own decision, and while an
## ally's skill is playing, where the merge waits for the hand the skill hands back. Closing it
## drops the queue but keeps the release point, because the merge it already emitted folds from
## that point once the turn loop runs it.
func set_merge_input_enabled(enabled: bool) -> void:
	if _merge_input_enabled == enabled:
		return
	_merge_input_enabled = enabled
	if not enabled:
		_pending_merge = {}


## Queues a merge the player dropped while an ally's skill was playing, so the turn loop runs
## it as soon as the skill hands the board back. False when a merge is already queued or the
## pair cannot merge, and a refused drop forgets where the card was released.
func buffer_merge(card_a: Card, card_b: Card) -> bool:
	if not _pending_merge.is_empty():
		return false
	if not can_merge(card_a, card_b):
		clear_merge_release()
		return false
	_pending_merge = {"type": "merge", "card_a": card_a, "card_b": card_b}
	return true


## The queued merge, when the hand still holds both cards and a merge is left. Its drop point is
## dropped with it: the card has been back in its slot for the whole cast, so the fold starts
## from the hand instead of snapping out to where it was let go of. Empty when nothing was
## queued, or when the cast took one of the cards.
func take_pending_merge(state: GameState) -> Dictionary:
	if _pending_merge.is_empty():
		return {}
	var queued: Dictionary = _pending_merge
	_pending_merge = {}
	clear_merge_release()
	var card_a: Card = queued.get("card_a")
	var card_b: Card = queued.get("card_b")
	if state == null or state.merges_left <= 0 or not state.can_merge_pair(card_a, card_b):
		return {}
	return queued


## Whether a merge the player dropped during a skill is still waiting for the hand back.
func has_pending_merge() -> bool:
	return not _pending_merge.is_empty()


## Forgets the point a card was released at, so a merge the loop never ran cannot start a
## later one from the wrong place.
func clear_merge_release() -> void:
	_release_card = null
	_release_centre = Vector2.ZERO
	_has_merge_release = false


## Merges two cards where the player left them: the dragged card drifts into the one it was
## dropped on, they fold to a single edge, and the merged card opens back out. `card_a` was
## dragged, `card_b` dropped on; the result takes the target's slot (as GameState.try_merge).
## Reconciling here keeps both cards mounted on the frame the row changes, so the hand refresh
## that follows reuses the merged card instead of tearing the merge down.
func play_merge(
	card_a: Card,
	card_b: Card,
	merged_card: Card,
	new_hand: Array[Card]
) -> void:
	var released_here: bool = _has_merge_release and _release_card == card_a
	var release_centre: Vector2 = _release_centre
	_release_card = null
	_has_merge_release = false

	if merged_card == null or not is_inside_tree():
		set_hand(new_hand)
		return

	var ui_a: CardUI = _find_card_ui(card_a)
	var ui_b: CardUI = _find_card_ui(card_b)
	if ui_a == null or ui_b == null:
		set_hand(new_hand)
		return

	var start_centre_a: Vector2 = release_centre if released_here else ui_a.centre()
	var start_scale_a: float = CardUI.DRAG_PREVIEW_SCALE if released_here else 1.0
	var start_centre_b: Vector2 = ui_b.centre()

	var before: Dictionary[CardUI, Vector2] = _snapshot_slots()
	var plate_a: ForgePlate = ui_a.make_merge_plate()
	var plate_b: ForgePlate = ui_b.make_merge_plate()

	_consume_card(card_a)
	_consume_card(card_b)

	var merged_ui: CardUI = _find_card_ui(merged_card)
	if merged_ui == null:
		merged_ui = _spawn_card(merged_card, false)

	for index: int in new_hand.size():
		var ui: CardUI = _find_card_ui(new_hand[index])
		if ui != null and ui.get_index() != index:
			cards_row.move_child(ui, index)

	_glide_to_new_slots(before)
	_apply_pick_candidates()

	merged_ui.play_merge_animation(
		plate_a, plate_b, start_centre_a, start_centre_b, start_scale_a
	)


## A card left the hand: it drops out of the row at once and the cards around it
## glide into the gap it left.
func remove_card(card: Card) -> void:
	var before: Dictionary[CardUI, Vector2] = _snapshot_slots()
	if _consume_card(card):
		_glide_to_new_slots(before)


func _consume_card(card: Card) -> bool:
	var ui: CardUI = _find_card_ui(card)
	if ui == null:
		return false

	ui.mark_consumed()
	cards_row.remove_child(ui)
	ui.queue_free()
	return true


func _snapshot_slots() -> Dictionary[CardUI, Vector2]:
	var snapshot: Dictionary[CardUI, Vector2] = {}
	for ui: CardUI in _live_card_uis():
		snapshot[ui] = ui.position
	return snapshot


func _glide_to_new_slots(before: Dictionary[CardUI, Vector2]) -> void:
	var glide: bool = _row_laid_out and not before.is_empty()
	_row_laid_out = true
	cards_row.queue_sort()
	if glide:
		_apply_glide.call_deferred(before)


func _apply_glide(before: Dictionary[CardUI, Vector2]) -> void:
	for ui: CardUI in before:
		if not is_instance_valid(ui) or ui.is_consumed():
			continue
		if ui.is_merging():
			continue
		var target: Vector2 = ui.position
		var from: Vector2 = before[ui]
		if from.is_equal_approx(target):
			continue
		ui.position = from
		ui.slide_to(target, SLIDE_TIME)


func _spawn_card(card: Card, animate: bool) -> CardUI:
	var ui: CardUI = CARD_SCENE.instantiate()
	cards_row.add_child(ui)
	ui.setup(card, self)

	ui.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)

	if not animate:
		ui.modulate.a = 1.0
		return ui

	if card.is_merged:
		ui.modulate.a = 0.0
		var fade: Tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		fade.tween_property(ui, "modulate:a", 1.0, AccessibilityProfile.motion_duration(ENTER_TWEEN_TIME))
		return ui

	var slot: int = _next_deal_slot()
	ui.play_draw_animation(_deck_offset(slot), DEAL_STAGGER * float(slot), slot)
	return ui


func _next_deal_slot() -> int:
	var slot: int = _deal_slot
	_deal_slot += 1
	if not _deal_slot_queued:
		_deal_slot_queued = true
		_reset_deal_slots.call_deferred()
	return slot


func _reset_deal_slots() -> void:
	_deal_slot_queued = false
	_deal_slot = 0


func _deck_offset(slot: int) -> Vector2:
	var bar_width: float = maxf(get_global_rect().size.x, CARD_WIDTH * 6.0)
	var origin := Vector2(bar_width * 0.5 + CARD_WIDTH, DECK_DROP)
	return origin + DECK_STACK_STEP * float(slot % 2)


func _live_card_uis() -> Array[CardUI]:
	var result: Array[CardUI] = []
	for child: Node in cards_row.get_children():
		var ui: CardUI = child as CardUI
		if ui != null and not ui.is_queued_for_deletion() and not ui.is_consumed():
			result.append(ui)
	return result


func can_merge(card_a: Card, card_b: Card) -> bool:
	if not _merge_input_enabled or not _pending_merge.is_empty():
		return false
	if card_a == null or card_b == null or card_a == card_b:
		return false
	var st := _get_game_state()
	if st != null:
		return st.merges_left > 0 and st.can_merge_pair(card_a, card_b)
	return not card_a.is_double_merged and not card_b.is_double_merged


func _get_game_state() -> GameState:
	if game_state != null and is_instance_valid(game_state):
		return game_state
	return null


func _find_card_ui(card: Card) -> CardUI:
	for child: Node in cards_row.get_children():
		var ui: CardUI = child as CardUI
		if ui != null and not ui.is_queued_for_deletion() and not ui.is_consumed() and ui.card == card:
			return ui
	return null

#endregion

#region EventBus handlers

func _on_event_card_played(card: Card, _ally: Unit) -> void:
	remove_card(card)


func _on_event_card_drawn(card: Card) -> void:
	add_card(card)


func _on_event_card_discarded(card: Card) -> void:
	remove_card(card)

#endregion
