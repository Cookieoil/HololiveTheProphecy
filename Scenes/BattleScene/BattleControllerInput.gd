class_name BattleControllerInput
extends RefCounted
## Turns a gamepad press into a battle decision, and keeps the pad's own board
## cursor.
##
## The mirror image of Scenes/BattleScene/BattleHotkeyController.gd: every decision
## goes out through the signals BattleScene already exposes - `action_decided` for a
## play / merge / convert / end_turn / ultimate, and the pending prompt's own signals
## (`hand_bar.card_clicked`, `unit_selected_for_target`) while a skill asks the player
## to pick. That is what keeps the turn machine the single authority, exactly like
## the mouse and keyboard paths.
##
## The cursor lives in one of two places. In the hand it lights one card with the
## same highlight the keyboard uses; on the allies it lights one living ally through
## the outline glow. Up and Down move between the two, Left and Right move inside
## one, and the left stick does the same thing with an edge latch so holding it does
## not race the cursor across the board.
##
## BattleScene owns one and drives it from `_unhandled_input`, so the controller is
## only reached while the board - not a modal - is taking input.

#region Enums
## Where the pad's cursor is pointing.
enum Area { HAND, ALLY }
#endregion

#region Private Variables
var _scene: BattleScene
var _settings: ControllerSettings
var _area: Area = Area.HAND
var _hand_index: int = 0
var _ally_index: int = 0
var _selected_card: Card
var _glowing: Unit
# The ally slot whose Ultimate callout is on screen, waiting for a second press.
var _pending_ultimate_slot: int = -1
# The stick direction already spent, so a held stick moves the cursor once.
var _stick_latch: String = ""
#endregion


#region Lifecycle Methods
## Binds the controller to the scene that owns it and to the live bindings.
func setup(scene: BattleScene, settings: ControllerSettings) -> void:
	_scene = scene
	_settings = settings
#endregion

#region Public Methods
## Re-points the controller at a settings record, so a rebind lands in one place.
func bind_settings(settings: ControllerSettings) -> void:
	_settings = settings


## True when the pad is holding a card.
func is_selection_active() -> bool:
	return _selected_card != null


## The card the pad is holding, or null.
func selected_card() -> Card:
	return _selected_card


## The card the cursor is on in the hand, or null when the hand is empty.
func focused_card() -> Card:
	return _hand_at(_hand_index)


## The ally the cursor is on, or null when no ally is alive.
func focused_ally() -> Unit:
	return _ally_at(_ally_index)


## The ally whose outline the pad is lighting right now, or null when the cue is off.
func glowing_ally() -> Unit:
	return _glowing


## The half of the board the cursor is in, for a test or a status line.
func area() -> Area:
	return _area


## Forgets the pad's card selection, its cursor highlight and any Ultimate preview,
## so a mouse gesture, a finished action or a closed prompt never leaves a card lit
## or a callout on screen.
func clear_selection() -> void:
	_hide_ultimate_callout()
	_pending_ultimate_slot = -1
	_stick_latch = ""
	_selected_card = null
	_area = Area.HAND
	_hand_index = _clamp_hand(_hand_index)
	_clear_glow()
	if _scene != null and _scene.hand_bar != null:
		_scene.hand_bar.set_keyboard_selection(null)


## Drops a pending card selection or Ultimate preview. Returns true when there was
## one to drop, so the scene can spend the button on the board.
func cancel_pending() -> bool:
	var had_card: bool = _selected_card != null
	var had_callout: bool = _pending_ultimate_slot >= 0
	if not had_card and not had_callout:
		return false
	clear_selection()
	_scene.show_message("Selection cleared.")
	return true


## Routes one pad event. Returns true when the pad consumed it, so the scene can
## stop the event from reaching anything else.
func handle_event(event: InputEvent) -> bool:
	if _scene == null or _settings == null:
		return false
	var button_event: InputEventJoypadButton = event as InputEventJoypadButton
	if button_event != null:
		return button_event.pressed and handle_button(button_event.button_index)
	var motion_event: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion_event == null:
		return false
	return _handle_motion(motion_event)


## Routes one pad button. Split out from `handle_event()` so a test can press a code
## directly, and so the motion path shares exactly one dispatch.
func handle_button(button: JoyButton) -> bool:
	var action_id: String = _settings.action_for_button(button)
	if action_id.is_empty():
		return false
	if _menu_open():
		return _handle_menu_button(action_id)
	if action_id == ControllerSettings.ACTION_SETTINGS:
		return _settings_button()
	if not _input_available():
		return false
	_dispatch(action_id)
	return true
#endregion

#region Private Methods
func _menu_open() -> bool:
	if _scene.pause_menu != null and _scene.pause_menu.is_open():
		return true
	return _scene.settings_popup != null and _scene.settings_popup.is_open()


# While the options window or the pause menu is up the pad only closes it: the page's own
# controls are the pointer's job, and a stray press must not reach the board behind it.
func _handle_menu_button(action_id: String) -> bool:
	if action_id != ControllerSettings.ACTION_SETTINGS \
			and action_id != ControllerSettings.ACTION_CANCEL:
		return false
	# Cancel steps back like Escape, so "Are you sure?" returns to the stack rather than closing it.
	if action_id == ControllerSettings.ACTION_CANCEL \
			and _scene.pause_menu != null and _scene.pause_menu.is_open():
		_scene.pause_menu.back()
		return true
	_scene.toggle_settings()
	return true


func _settings_button() -> bool:
	if _menu_open():
		_scene.toggle_settings()
		return true
	if not _input_available() or _prompt_active():
		return false
	_scene.toggle_settings()
	return true


func _handle_motion(event: InputEventJoypadMotion) -> bool:
	var action_id: String = _settings.nav_action_for_axis(event)
	if action_id.is_empty():
		# The stick came back to rest, so the next push is a fresh move.
		_stick_latch = ""
		return false
	if action_id == _stick_latch:
		return false
	_stick_latch = action_id
	if _menu_open() or not _input_available():
		return false
	_dispatch(action_id)
	return true


func _dispatch(action_id: String) -> void:
	if _answer_prompt(action_id):
		return
	if not _scene.is_awaiting_player_action():
		return
	if action_id == ControllerSettings.ACTION_CONVERT:
		_submit({"type": "convert"})
	elif action_id == ControllerSettings.ACTION_END_TURN:
		_submit({"type": "end_turn"})
	elif action_id == ControllerSettings.ACTION_CONFIRM:
		_confirm()
	elif action_id == ControllerSettings.ACTION_CANCEL:
		_cancel()
	elif action_id == ControllerSettings.ACTION_MERGE:
		_merge()
	elif action_id == ControllerSettings.ACTION_ULTIMATE:
		_ultimate()
	elif ControllerSettings.is_navigation(action_id):
		_navigate(action_id)


func _confirm() -> void:
	if _area == Area.ALLY:
		_play_on_focused_ally()
		return
	var card: Card = _hand_at(_hand_index)
	if card == null:
		_scene.show_message("No card in hand slot %d." % (_hand_index + 1))
		return
	if _selected_card == card:
		clear_selection()
		_scene.show_message("Card selection cleared.")
		return
	_select_card(card)


func _select_card(card: Card) -> void:
	_selected_card = card
	_area = Area.ALLY
	_ally_index = _clamp_ally(_ally_index)
	_highlight_hand()
	var ally: Unit = _ally_at(_ally_index)
	_lit_ally(ally)
	var target: String = "an ally" if ally == null else ally.data.display_name
	_scene.show_message(
		"Slot picked (value %d) — Confirm plays it on %s, Merge fuses it, Cancel puts it back."
		% [card.get_effective_value(), target]
	)


func _cancel() -> void:
	if cancel_pending():
		return
	_scene.show_message("Nothing to cancel.")


func _play_on_focused_ally() -> void:
	var ally: Unit = _ally_at(_ally_index)
	if _selected_card == null:
		if ally != null:
			_scene.show_message("%s focused — pick a card, or press Ultimate." % ally.data.display_name)
		return
	if ally == null:
		_scene.show_message("No living ally to play that card on.")
		return
	var card: Card = _selected_card
	clear_selection()
	_submit({"type": "play", "card": card, "target_ally": ally})


func _merge() -> void:
	if _selected_card == null:
		_scene.show_message("Pick a card first, then point at the second one.")
		return
	var other: Card = _hand_at(_hand_index)
	if other == null or other == _selected_card:
		_scene.show_message("Move the cursor onto a second card to merge with it.")
		return
	if not _scene.hand_bar.can_merge(_selected_card, other):
		_scene.show_message("Those two cards cannot merge.")
		return
	var first: Card = _selected_card
	clear_selection()
	_submit({"type": "merge", "card_a": first, "card_b": other})


func _ultimate() -> void:
	var ally: Unit = _ally_at(_ally_index)
	if ally == null:
		_scene.show_message("Point the cursor at an ally first.")
		return
	if not ally.can_cast_ultimate:
		_scene.show_message(
			"Ultimate not ready (%d/%d Moxie)." % [ally.moxie, ally.max_moxie]
		)
		return
	if _pending_ultimate_slot != _ally_index:
		_pending_ultimate_slot = _ally_index
		_show_ultimate_callout(_ally_index)
		return
	_submit({"type": "ultimate", "caster": ally})


func _navigate(action_id: String) -> void:
	if action_id == ControllerSettings.ACTION_NAV_UP:
		_area = Area.ALLY
		_ally_index = _clamp_ally(_ally_index)
		_highlight_hand()
		_lit_ally(_ally_at(_ally_index))
		return
	if action_id == ControllerSettings.ACTION_NAV_DOWN:
		_area = Area.HAND
		_hand_index = _clamp_hand(_hand_index)
		# The ally outline is the "cursor is up here" cue, so it goes out with the
		# cursor instead of staying lit over a row the pad is no longer aiming at.
		_clear_glow()
		_highlight_hand()
		return
	var delta: int = 1 if action_id == ControllerSettings.ACTION_NAV_RIGHT else -1
	if _area == Area.ALLY:
		_step_ally(delta)
		return
	_step_hand(delta)


func _answer_prompt(action_id: String) -> bool:
	var cards: Array[Card] = _pick_candidates()
	if not cards.is_empty():
		return _answer_card_prompt(action_id, cards)
	if not _scene.target_candidates.is_empty():
		return _answer_target_prompt(action_id)
	return false


# A card prompt is answered with the cursor, so Left/Right walk the offered cards
# and Confirm takes the lit one. Everything else is swallowed: the skill is
# mid-resolution, so End Turn and Convert cannot be honoured here.
func _answer_card_prompt(action_id: String, cards: Array[Card]) -> bool:
	if ControllerSettings.is_navigation(action_id):
		_hand_index = _wrap(_hand_index, cards.size())
		_hand_index = _wrap(_hand_index + _nav_delta(action_id), cards.size())
		_lit_card(cards[_hand_index])
		return true
	if action_id == ControllerSettings.ACTION_CONFIRM:
		_scene.hand_bar.card_clicked.emit(cards[_wrap(_hand_index, cards.size())])
	return true


func _answer_target_prompt(action_id: String) -> bool:
	var units: Array[Unit] = _scene.target_candidates
	if ControllerSettings.is_navigation(action_id):
		_ally_index = _wrap(_ally_index, units.size())
		_ally_index = _wrap(_ally_index + _nav_delta(action_id), units.size())
		_lit_ally(units[_ally_index])
		return true
	if action_id != ControllerSettings.ACTION_CONFIRM:
		return true
	var target: Unit = units[_wrap(_ally_index, units.size())]
	if target == null or target.is_dead:
		return false
	_scene.unit_selected_for_target.emit(target)
	return true


static func _nav_delta(action_id: String) -> int:
	if action_id == ControllerSettings.ACTION_NAV_RIGHT \
			or action_id == ControllerSettings.ACTION_NAV_DOWN:
		return 1
	return -1


func _step_hand(delta: int) -> void:
	var hand: Array[Card] = _hand()
	if hand.is_empty():
		_scene.show_message("The hand is empty.")
		return
	_hand_index = _wrap(_hand_index + delta, hand.size())
	_highlight_hand()


# Allies skip a dead slot rather than stopping on it, so a lost ally never traps the
# cursor on a portrait that cannot take a card.
func _step_ally(delta: int) -> void:
	var allies: Array[Unit] = _allies()
	if allies.is_empty():
		return
	var index: int = _ally_index
	for step: int in range(allies.size()):
		index = _wrap(index + delta, allies.size())
		if not allies[index].is_dead:
			break
	_ally_index = index
	_lit_ally(allies[_ally_index])


# In the hand the highlight follows the cursor, so a merge target is visible; on the
# allies it stays on the card being carried, which is what the player is holding.
func _highlight_hand() -> void:
	var card: Card = _hand_at(_hand_index)
	if _area == Area.ALLY and _selected_card != null:
		card = _selected_card
	_lit_card(card)


func _lit_card(card: Card) -> void:
	if _scene.hand_bar != null:
		_scene.hand_bar.set_keyboard_selection(card)


func _lit_ally(unit: Unit) -> void:
	_clear_glow()
	if unit == null:
		return
	_glowing = unit
	var ui: UnitUI = _unit_ui(unit)
	if ui != null:
		ui.set_orb_linked_highlight(true)


func _clear_glow() -> void:
	if _glowing == null:
		return
	var ui: UnitUI = _unit_ui(_glowing)
	if ui != null:
		ui.set_orb_linked_highlight(false)
	_glowing = null


func _unit_ui(unit: Unit) -> UnitUI:
	if _scene == null or unit == null:
		return null
	for container: HBoxContainer in [_scene.allies_container, _scene.enemies_container]:
		for child: Node in container.get_children():
			var ui: UnitUI = child as UnitUI
			if ui != null and not ui.is_queued_for_deletion() and ui.unit == unit:
				return ui
	return null


func _show_ultimate_callout(slot: int) -> void:
	if _scene.battle_overlay == null:
		return
	if _scene.battle_overlay.show_ally_ultimate_callout(slot):
		_scene.show_message("Ultimate ready — press Ultimate again to unleash it.")
		return
	_submit({"type": "ultimate", "caster": _ally_at(slot)})


func _hide_ultimate_callout() -> void:
	if _scene == null or _scene.battle_overlay == null:
		return
	_scene.battle_overlay.dismiss_tooltip()


func _submit(action: Dictionary) -> void:
	_pending_ultimate_slot = -1
	_scene.action_decided.emit(action)


func _input_available() -> bool:
	if _menu_open():
		return false
	if _scene.consent_popup != null and _scene.consent_popup.is_open():
		return false
	if _scene.result_overlay != null and _scene.result_overlay.is_showing():
		return false
	# The launch-time resume offer is answered with two buttons and nothing else: the board it
	# covers has not started, so no button may open a window behind it.
	if RunSaveBinding.offer_is_open(_scene):
		return false
	return not _text_field_focused()


func _prompt_active() -> bool:
	if _scene == null or _scene.hand_bar == null:
		return false
	if not _scene.target_candidates.is_empty():
		return true
	return not _scene.hand_bar.pick_candidates().is_empty()


func _text_field_focused() -> bool:
	var focus: Control = _scene.get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


func _pick_candidates() -> Array[Card]:
	if _scene == null or _scene.hand_bar == null:
		return []
	return _scene.hand_bar.pick_candidates()


func _hand() -> Array[Card]:
	var state: GameState = _state()
	if state == null:
		return []
	return state.hand


func _allies() -> Array[Unit]:
	var state: GameState = _state()
	if state == null:
		return []
	return state.allies


func _hand_at(slot: int) -> Card:
	var hand: Array[Card] = _hand()
	if slot < 0 or slot >= hand.size():
		return null
	return hand[slot]


func _ally_at(slot: int) -> Unit:
	var allies: Array[Unit] = _allies()
	if slot < 0 or slot >= allies.size():
		return null
	return allies[slot]


func _clamp_hand(slot: int) -> int:
	var count: int = _hand().size()
	if count <= 0:
		return 0
	return clampi(slot, 0, count - 1)


func _clamp_ally(slot: int) -> int:
	var allies: Array[Unit] = _allies()
	if allies.is_empty():
		return 0
	var index: int = clampi(slot, 0, allies.size() - 1)
	for step: int in range(allies.size()):
		if not allies[index].is_dead:
			return index
		index = _wrap(index + 1, allies.size())
	return index


static func _wrap(index: int, count: int) -> int:
	if count <= 0:
		return 0
	return posmod(index, count)


func _state() -> GameState:
	if _scene == null or _scene.game_manager == null:
		return null
	if not is_instance_valid(_scene.game_manager):
		return null
	return _scene.game_manager.state
#endregion
