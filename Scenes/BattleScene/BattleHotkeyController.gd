class_name BattleHotkeyController
extends RefCounted
## Turns a key press into a battle decision, and keeps the keyboard's own card
## selection.
##
## Every decision goes out through the signals BattleScene already exposes:
## `action_decided` for a play / merge / convert / end_turn / ultimate, and the
## pending prompt's own signals (`hand_bar.card_clicked`,
## `unit_selected_for_target`) while a skill is asking the player to pick. That is
## what keeps the turn machine the single authority - no keyboard path can mutate
## GameState behind GameManager's back, exactly like no mouse path can.
##
## BattleScene owns one and drives it from `_unhandled_key_input`, so the
## controller is only reached while the board - not a modal - is taking input.

#region Private Variables
var _scene: BattleScene
var _settings: HotkeySettings
var _selected_card: Card
# The ally slot whose Ultimate callout is on screen, waiting for a second press.
var _pending_ultimate_slot: int = -1
#endregion


#region Lifecycle Methods
## Binds the controller to the scene that owns it and to the live bindings.
func setup(scene: BattleScene, settings: HotkeySettings) -> void:
	_scene = scene
	_settings = settings
#endregion

#region Public Methods
## Re-points the controller at a settings record, so a rebind lands in one place.
func bind_settings(settings: HotkeySettings) -> void:
	_settings = settings


## True when the keyboard is holding a card.
func is_selection_active() -> bool:
	return _selected_card != null


## The card the keyboard is holding, or null.
func selected_card() -> Card:
	return _selected_card


## Forgets the keyboard's card selection and drops its highlight and any Ultimate
## preview, so a mouse gesture, a finished action or a closed prompt never leaves a
## card lit or a callout on screen.
func clear_selection() -> void:
	_hide_ultimate_callout()
	_pending_ultimate_slot = -1
	if _selected_card == null:
		return
	_selected_card = null
	if _scene != null and _scene.hand_bar != null:
		_scene.hand_bar.set_keyboard_selection(null)


## Drops a pending card selection or Ultimate preview. Returns true when there was
## one to drop, so the scene can spend the key on the board rather than opening a
## menu the player did not ask for.
func cancel_pending() -> bool:
	if _selected_card == null and _pending_ultimate_slot < 0:
		return false
	clear_selection()
	_scene.show_message("Selection cleared.")
	return true


## Routes one key press. Returns true when the keyboard consumed it, so the scene
## can stop the event from reaching anything else.
##
## Escape is the board's own cancel before it is a menu key: a card the keyboard is
## holding (or an Ultimate preview) is given back first, and only an Escape with
## nothing pending falls through to the bound settings key.
func handle_key(event: InputEventKey) -> bool:
	if _scene == null or _settings == null:
		return false
	if event.keycode == KEY_ESCAPE and cancel_pending():
		return true
	var action_id: String = _settings.action_for_event(event)
	if action_id.is_empty():
		return false
	if action_id == HotkeySettings.ACTION_SETTINGS:
		return _settings_key()
	if action_id == HotkeySettings.ACTION_BAG:
		return _bag_key()
	if not _input_available():
		return false
	_dispatch(action_id, event)
	return true
#endregion

#region Private Methods
func _settings_key() -> bool:
	if _scene.settings_popup != null and _scene.settings_popup.is_open():
		_scene.toggle_settings()
		return true
	if not _input_available() or _prompt_active():
		return false
	_scene.toggle_settings()
	return true


# The bag is a window, so its key opens and closes it whatever the turn is doing: a player with no
# actions left still needs to read what they packed. It keeps the settings key's rule that exactly
# one modal is up at a time, so it can never open underneath the options window.
func _bag_key() -> bool:
	var panel: InventoryBinding = _inventory()
	if panel == null:
		return false
	if panel.is_open():
		panel.close_if_open()
		return true
	if not _input_available() or _prompt_active():
		return false
	panel.toggle()
	return true


func _inventory() -> InventoryBinding:
	if _scene == null or _scene.battle_overlay == null:
		return null
	return _scene.battle_overlay.inventory_panel


func _dispatch(action_id: String, event: InputEventKey) -> void:
	if _answer_prompt(action_id):
		return
	if not _scene.is_awaiting_player_action():
		return
	if action_id == HotkeySettings.ACTION_CONVERT:
		_submit({"type": "convert"})
	elif action_id == HotkeySettings.ACTION_END_TURN:
		_submit({"type": "end_turn"})
	elif action_id.begins_with(HotkeySettings.PREFIX_CARD):
		_card_key(HotkeySettings.slot_of(action_id), event.shift_pressed)
	elif action_id.begins_with(HotkeySettings.PREFIX_ALLY):
		_ally_key(HotkeySettings.slot_of(action_id), event.shift_pressed)


func _card_key(slot: int, merge_modifier: bool) -> void:
	var card: Card = _hand_card(slot)
	if card == null:
		_scene.show_message("No card in hand slot %d." % (slot + 1))
		return
	if merge_modifier and _selected_card != null and _selected_card != card:
		_try_merge(_selected_card, card)
		return
	if _settings.is_quick_cast(HotkeySettings.slot_action(slot, false)):
		if _play_on_hovered_ally(card):
			return
		if not _settings.show_cast_indicator:
			_scene.show_message("Nothing under the cursor — point at an ally to quick cast.")
			return
	if _selected_card == card:
		clear_selection()
		_scene.show_message("Card selection cleared.")
		return
	if _selected_card != null and not _settings.switch_card_on_press:
		_try_merge(_selected_card, card)
		return
	_select_card(card, slot)


func _select_card(card: Card, slot: int) -> void:
	_selected_card = card
	if _scene.hand_bar != null:
		_scene.hand_bar.set_keyboard_selection(card)
	_scene.show_message(
		"Slot %d selected (value %d) — press %s to play it, Shift+slot to merge."
		% [slot + 1, card.get_effective_value(), _ally_key_hint()]
	)


func _ally_key(slot: int, ultimate_modifier: bool) -> void:
	var ally: Unit = _ally_at(slot)
	if ally == null:
		return
	if _selected_card != null:
		var card: Card = _selected_card
		clear_selection()
		_submit({"type": "play", "card": card, "target_ally": ally})
		return
	_ally_ultimate(ally, slot, ultimate_modifier)


func _ally_ultimate(ally: Unit, slot: int, ultimate_modifier: bool) -> void:
	if not ally.can_cast_ultimate:
		_scene.show_message(
			"No card selected — Ultimate not ready (%d/%d Moxie)." % [ally.moxie, ally.max_moxie]
		)
		return
	var action_id: String = HotkeySettings.slot_action(slot, true)
	if ultimate_modifier or _settings.is_quick_cast(action_id):
		_submit({"type": "ultimate", "caster": ally})
		return
	if _pending_ultimate_slot != slot:
		_pending_ultimate_slot = slot
		_show_ultimate_callout(slot)
		return
	_submit({"type": "ultimate", "caster": ally})


func _show_ultimate_callout(slot: int) -> void:
	if _scene.battle_overlay == null:
		return
	var shown: bool = _scene.battle_overlay.show_ally_ultimate_callout(slot)
	if shown:
		_scene.show_message(
			"Ally %d Ultimate ready — press its key again to unleash it." % (slot + 1)
		)


func _hide_ultimate_callout() -> void:
	if _scene == null or _scene.battle_overlay == null:
		return
	_scene.battle_overlay.dismiss_tooltip()


func _play_on_hovered_ally(card: Card) -> bool:
	var ally: Unit = _hovered_ally()
	if ally == null:
		return false
	clear_selection()
	_submit({"type": "play", "card": card, "target_ally": ally})
	return true


func _try_merge(first: Card, second: Card) -> void:
	if not _scene.hand_bar.can_merge(first, second):
		_scene.show_message("Those two cards cannot merge.")
		return
	clear_selection()
	_submit({"type": "merge", "card_a": first, "card_b": second})


func _submit(action: Dictionary) -> void:
	_pending_ultimate_slot = -1
	_scene.action_decided.emit(action)


func _answer_prompt(action_id: String) -> bool:
	var slot: int = HotkeySettings.slot_of(action_id)
	if slot < 0:
		return false
	if _answer_card_prompt(slot):
		return true
	return _answer_target_prompt(slot)


func _answer_card_prompt(slot: int) -> bool:
	var candidates: Array[Card] = _scene.hand_bar.pick_candidates()
	if slot < 0 or slot >= candidates.size():
		return false
	_scene.hand_bar.card_clicked.emit(candidates[slot])
	return true


func _answer_target_prompt(slot: int) -> bool:
	var candidates: Array[Unit] = _scene.target_candidates
	if slot < 0 or slot >= candidates.size():
		return false
	var target: Unit = candidates[slot]
	if target == null or target.is_dead:
		return false
	_scene.unit_selected_for_target.emit(target)
	return true


func _prompt_active() -> bool:
	if _scene == null or _scene.hand_bar == null:
		return false
	if not _scene.target_candidates.is_empty():
		return true
	return not _scene.hand_bar.pick_candidates().is_empty()


func _input_available() -> bool:
	if _scene.settings_popup != null and _scene.settings_popup.is_open():
		return false
	if _scene.consent_popup != null and _scene.consent_popup.is_open():
		return false
	if _scene.result_overlay != null and _scene.result_overlay.is_showing():
		return false
	# The launch-time resume offer is answered with two buttons and nothing else: the board it
	# covers has not started, so no key may open a window behind it.
	if RunSaveBinding.offer_is_open(_scene):
		return false
	return not _text_field_focused()


func _hand_card(slot: int) -> Card:
	var state: GameState = _state()
	if state == null or slot < 0 or slot >= state.hand.size():
		return null
	return state.hand[slot]


func _ally_at(slot: int) -> Unit:
	var state: GameState = _state()
	if state == null or slot < 0 or slot >= state.allies.size():
		return null
	return state.allies[slot]


func _hovered_ally() -> Unit:
	var hovered: Control = _scene.get_viewport().gui_get_hovered_control()
	if hovered == null:
		return null
	for child: Node in _scene.allies_container.get_children():
		var ui: UnitUI = child as UnitUI
		if ui == null or ui.unit == null or ui.unit.is_dead:
			continue
		if hovered == ui or ui.is_ancestor_of(hovered):
			return ui.unit
	return null


func _ally_key_hint() -> String:
	var labels: PackedStringArray = PackedStringArray()
	for slot: int in range(HotkeySettings.ALLY_ACTIONS.size()):
		var action_id: String = HotkeySettings.slot_action(slot, true)
		labels.append(HotkeySettings.format_keycode(_settings.get_key(action_id)))
	return "/".join(labels)


func _text_field_focused() -> bool:
	var focus: Control = _scene.get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


func _state() -> GameState:
	if _scene == null or _scene.game_manager == null or not is_instance_valid(_scene.game_manager):
		return null
	return _scene.game_manager.state
#endregion
