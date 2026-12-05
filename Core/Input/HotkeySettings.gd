class_name HotkeySettings
extends RefCounted
## The player's keyboard bindings, plus the quick-cast rules that decide what a
## key press means.
##
## Pure logic on purpose, exactly like Core/Audio/AudioSettings.gd: nothing here
## touches a node, an InputMap or the scene tree, so key lookup, conflict
## resolution, the quick-cast flags and the persistence are all unit-testable
## headlessly. Scenes/BattleScene/BattleHotkeyController.gd is the only thing that
## turns a binding into a battle decision.
##
## The record lives in a tiny JSON file under user:// (never res://), so a rebind
## survives a restart. `storage_path` is injectable, so a test, the UI snapshot
## runner or the playtest runner can point one instance at a throwaway file
## without touching the developer's real answer.

#region Constants
const SCHEMA_VERSION: int = 1
const DEFAULT_PATH: String = "user://hotkey_settings.json"

## Ally slot keys target A1..A3 on the board; card slot keys pick the Nth card in
## hand. The prefixes are what the controller dispatches on, so a new slot is one
## entry in ACTIONS plus one in the matching group list.
const PREFIX_ALLY: String = "ally_"
const PREFIX_CARD: String = "card_"

const ACTION_ALLY_1: String = "ally_1"
const ACTION_ALLY_2: String = "ally_2"
const ACTION_ALLY_3: String = "ally_3"
const ACTION_CONVERT: String = "convert"
const ACTION_END_TURN: String = "end_turn"
const ACTION_SETTINGS: String = "settings"
## The shared inventory's own key. It sits with the turn actions rather than with the card slots,
## because it opens a window rather than picking anything: pressing it twice closes it again.
const ACTION_BAG: String = "bag"
const ACTION_CARD_1: String = "card_1"
const ACTION_CARD_2: String = "card_2"
const ACTION_CARD_3: String = "card_3"
const ACTION_CARD_4: String = "card_4"
const ACTION_CARD_5: String = "card_5"
const ACTION_CARD_6: String = "card_6"
const ACTION_CARD_7: String = "card_7"

## The three ally slots, in board order.
const ALLY_ACTIONS: PackedStringArray = [ACTION_ALLY_1, ACTION_ALLY_2, ACTION_ALLY_3]
## The hand slots, left to right.
const CARD_ACTIONS: PackedStringArray = [
	ACTION_CARD_1, ACTION_CARD_2, ACTION_CARD_3, ACTION_CARD_4,
	ACTION_CARD_5, ACTION_CARD_6, ACTION_CARD_7,
]
## Everything the turn-actions group holds.
const TURN_ACTIONS: PackedStringArray = [ACTION_CONVERT, ACTION_END_TURN, ACTION_BAG, ACTION_SETTINGS]
## Every rebindable action, in the order the options window lists them.
const ACTIONS: PackedStringArray = [
	ACTION_ALLY_1, ACTION_ALLY_2, ACTION_ALLY_3,
	ACTION_CONVERT, ACTION_END_TURN, ACTION_BAG, ACTION_SETTINGS,
	ACTION_CARD_1, ACTION_CARD_2, ACTION_CARD_3, ACTION_CARD_4,
	ACTION_CARD_5, ACTION_CARD_6, ACTION_CARD_7,
]
## The actions a quick-cast toggle applies to: every slot the options window lists, so the
## Hotkeys page draws one bolt under every keycap. On a turn action the flag is a stored
## preference only - Convert, End Turn, the inventory key and the settings key have no target to
## pick and already fire on a single press.
const CAST_ACTIONS: PackedStringArray = [
	ACTION_ALLY_1, ACTION_ALLY_2, ACTION_ALLY_3,
	ACTION_CONVERT, ACTION_END_TURN, ACTION_BAG, ACTION_SETTINGS,
	ACTION_CARD_1, ACTION_CARD_2, ACTION_CARD_3, ACTION_CARD_4,
	ACTION_CARD_5, ACTION_CARD_6, ACTION_CARD_7,
]

## Where each key starts. Q/W/E for the allies and 1..7 for the hand mirror the
## genre convention the options screen is modelled on; D and F are its two turn
## actions, and I opens the inventory because that is where the genre puts it.
const DEFAULT_BINDINGS: Dictionary = {
	ACTION_ALLY_1: KEY_Q,
	ACTION_ALLY_2: KEY_W,
	ACTION_ALLY_3: KEY_E,
	ACTION_CONVERT: KEY_D,
	ACTION_END_TURN: KEY_F,
	ACTION_BAG: KEY_I,
	ACTION_SETTINGS: KEY_ESCAPE,
	ACTION_CARD_1: KEY_1,
	ACTION_CARD_2: KEY_2,
	ACTION_CARD_3: KEY_3,
	ACTION_CARD_4: KEY_4,
	ACTION_CARD_5: KEY_5,
	ACTION_CARD_6: KEY_6,
	ACTION_CARD_7: KEY_7,
}
## Quick cast starts off for every slot, so a first-time player always gets the
## two-step confirm: pick the card, then pick the ally.
const DEFAULT_QUICK_CAST: bool = false
## Keys a rebind may never take. F1 opens the tester palette, and letting a bind
## swallow it would strand the tool behind a key the player can no longer press.
const RESERVED_KEYS: Array[int] = [KEY_F1]
## Keys that are modifiers only: pressing one while capturing a rebind is not a
## binding, it is the start of a chord.
const MODIFIER_CODES: Array[int] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK]
## What a keycap shows when its action has no key.
const UNBOUND_LABEL: String = "—"
const UNBOUND_TITLE: String = "Unbound"

const KEY_BINDINGS: String = "bindings"
const KEY_QUICK_CAST: String = "quick_cast"
const KEY_INDICATOR: String = "show_cast_indicator"
const KEY_SWITCH_ON_PRESS: String = "switch_card_on_press"

## Options-window title per action.
const ACTION_TITLES: Dictionary = {
	ACTION_ALLY_1: "Ally 1 (A1)",
	ACTION_ALLY_2: "Ally 2 (A2)",
	ACTION_ALLY_3: "Ally 3 (A3)",
	ACTION_CONVERT: "Convert Action",
	ACTION_END_TURN: "End Turn",
	ACTION_BAG: "Inventory",
	ACTION_SETTINGS: "Settings Menu",
	ACTION_CARD_1: "Hand Slot 1",
	ACTION_CARD_2: "Hand Slot 2",
	ACTION_CARD_3: "Hand Slot 3",
	ACTION_CARD_4: "Hand Slot 4",
	ACTION_CARD_5: "Hand Slot 5",
	ACTION_CARD_6: "Hand Slot 6",
	ACTION_CARD_7: "Hand Slot 7",
}
## The caption drawn under one keycap, so a row of letters is still readable.
const ACTION_SHORT_LABELS: Dictionary = {
	ACTION_ALLY_1: "A1",
	ACTION_ALLY_2: "A2",
	ACTION_ALLY_3: "A3",
	ACTION_CONVERT: "Convert",
	ACTION_END_TURN: "End Turn",
	ACTION_BAG: "Inventory",
	ACTION_SETTINGS: "Menu",
	ACTION_CARD_1: "Slot 1",
	ACTION_CARD_2: "Slot 2",
	ACTION_CARD_3: "Slot 3",
	ACTION_CARD_4: "Slot 4",
	ACTION_CARD_5: "Slot 5",
	ACTION_CARD_6: "Slot 6",
	ACTION_CARD_7: "Slot 7",
}
## The second line of a keycap's tooltip: what the key actually does.
const ACTION_HINTS: Dictionary = {
	ACTION_ALLY_1: "Selects Ally 1, or plays the selected card on it.",
	ACTION_ALLY_2: "Selects Ally 2, or plays the selected card on it.",
	ACTION_ALLY_3: "Selects Ally 3, or plays the selected card on it.",
	ACTION_CONVERT: "Spends one action to gain one merge.",
	ACTION_END_TURN: "Ends your turn and starts the enemy turn.",
	ACTION_BAG: "Opens or closes the squad's shared inventory.",
	ACTION_SETTINGS: "Opens or closes the options window.",
	ACTION_CARD_1: "Selects the first card in hand, or plays it on the hovered ally.",
	ACTION_CARD_2: "Selects the second card in hand, or plays it on the hovered ally.",
	ACTION_CARD_3: "Selects the third card in hand, or plays it on the hovered ally.",
	ACTION_CARD_4: "Selects the fourth card in hand, or plays it on the hovered ally.",
	ACTION_CARD_5: "Selects the fifth card in hand, or plays it on the hovered ally.",
	ACTION_CARD_6: "Selects the sixth card in hand, or plays it on the hovered ally.",
	ACTION_CARD_7: "Selects the seventh card in hand, or plays it on the hovered ally.",
}
#endregion

#region Public Variables
## Where this record reads and writes. Every method defaults to it, so a caller
## can point one instance at a throwaway file without passing the path around.
var storage_path: String = DEFAULT_PATH
## Show the target / card highlight before a quick cast commits it.
var show_cast_indicator: bool = true
## Pressing another card slot moves the selection to it instead of merging.
var switch_card_on_press: bool = true
#endregion

#region Private Variables
var _bindings: Dictionary = {}
var _quick_cast: Dictionary = {}
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
	load_from_path(storage_path)
#endregion

#region Public Methods
## The key bound to `action_id`, or KEY_NONE when the action is unbound.
func get_key(action_id: String) -> Key:
	return _to_keycode(_bindings.get(action_id, _default_key(action_id)))


## True when `action_id` has a key.
func is_bound(action_id: String) -> bool:
	return get_key(action_id) != KEY_NONE


## Binds `keycode` to `action_id` and returns the id of the action it displaced
## (`""` when nothing moved). A key already in use is taken over rather than
## refused, so a conflict can never leave a slot silently dead; KEY_NONE unbinds
## instead. A reserved key (F1) is refused and nothing changes.
func bind_key(action_id: String, keycode: Key) -> String:
	if not ACTIONS.has(action_id):
		return ""
	if keycode != KEY_NONE and not is_bindable(keycode):
		return ""
	var displaced: String = ""
	if keycode != KEY_NONE:
		for other: String in ACTIONS:
			if other != action_id and get_key(other) == keycode:
				# An explicit KEY_NONE, not an erase: a missing entry means
				# "use the shipped default", so erasing would hand the displaced
				# action its old key straight back.
				_bindings[other] = int(KEY_NONE)
				displaced = other
	_bindings[action_id] = int(keycode)
	return displaced


## Unbinds `action_id`, so its key does nothing until it is bound again.
func unbind(action_id: String) -> void:
	if ACTIONS.has(action_id):
		_bindings[action_id] = int(KEY_NONE)


## The action a pressed key event is bound to, or `""` when none is. Released keys
## and auto-repeat are ignored, so holding a key fires once.
##
## `physical_keycode` is consulted when `keycode` matches nothing, because that is
## what a shifted key really is: `Shift+1` arrives with `keycode = KEY_EXCLAM` and
## `physical_keycode = KEY_1`, so a slot merge would otherwise never fire on a real
## keyboard even though a synthetic event (which sets both to the digit) does.
func action_for_event(event: InputEventKey) -> String:
	if event == null or not event.pressed or event.echo:
		return ""
	var action_id: String = _action_for_code(event.keycode)
	if not action_id.is_empty():
		return action_id
	if event.physical_keycode == event.keycode:
		return ""
	return _action_for_code(event.physical_keycode)


## True when the quick-cast toggle is lit for `action_id`.
func is_quick_cast(action_id: String) -> bool:
	if not has_quick_cast(action_id):
		return false
	return _to_bool(_quick_cast.get(action_id, DEFAULT_QUICK_CAST), DEFAULT_QUICK_CAST)


## Sets one slot's quick-cast toggle. An id outside `CAST_ACTIONS` is ignored rather than
## inventing a slot the options window does not draw.
func set_quick_cast(action_id: String, enabled: bool) -> void:
	if has_quick_cast(action_id):
		_quick_cast[action_id] = enabled


## Sets every slot's quick-cast toggle at once: Quick Cast All / Normal Cast All.
func set_all_quick_cast(enabled: bool) -> void:
	for action_id: String in CAST_ACTIONS:
		_quick_cast[action_id] = enabled


## True when at least one slot is on quick cast, so the bulk buttons can show a state.
func any_quick_cast() -> bool:
	for action_id: String in CAST_ACTIONS:
		if is_quick_cast(action_id):
			return true
	return false


## Puts every binding, every toggle and both options back where they shipped.
func restore_defaults() -> void:
	_bindings = {}
	_quick_cast = {}
	for action_id: String in ACTIONS:
		_bindings[action_id] = int(_default_key(action_id))
		if has_quick_cast(action_id):
			_quick_cast[action_id] = DEFAULT_QUICK_CAST
	show_cast_indicator = true
	switch_card_on_press = true


## A plain snapshot of every value, so the scene can hold it while the player
## experiments and put it back on Cancel.
func to_dict() -> Dictionary:
	var bindings: Dictionary = {}
	var quick_cast: Dictionary = {}
	for action_id: String in ACTIONS:
		bindings[action_id] = int(get_key(action_id))
		if has_quick_cast(action_id):
			quick_cast[action_id] = is_quick_cast(action_id)
	return {
		KEY_BINDINGS: bindings,
		KEY_QUICK_CAST: quick_cast,
		KEY_INDICATOR: show_cast_indicator,
		KEY_SWITCH_ON_PRESS: switch_card_on_press,
	}


## Restores a snapshot taken by `to_dict()`. Missing keys keep the current value,
## so a file written by an older build still loads everything it does carry.
func apply_dict(data: Dictionary) -> void:
	_apply_bindings(data)
	_apply_options(data)


## Re-reads the record from disk. A missing or corrupt file leaves the current
## bindings alone, so a bad write can never leave the board unplayable.
func load_from_path(path: String = "") -> void:
	var target: String = path if not path.is_empty() else storage_path
	if not FileAccess.file_exists(target):
		return
	var file: FileAccess = FileAccess.open(target, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	apply_dict(data)


## Writes the record to disk. Returns true when the file could be written.
func save_to_path(path: String = "") -> bool:
	var target: String = path if not path.is_empty() else storage_path
	var data: Dictionary = to_dict()
	data["schema_version"] = SCHEMA_VERSION
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true
#endregion

#region Static Methods
## The label a keycap shows for `keycode`: the digit, the letter, or a short name
## for the keys that carry no glyph of their own (Space, Escape, Backspace...).
static func format_keycode(keycode: Key) -> String:
	var code: int = int(keycode)
	if code == 0:
		return UNBOUND_LABEL
	if code >= int(KEY_0) and code <= int(KEY_9):
		return str(code - int(KEY_0))
	if code >= int(KEY_A) and code <= int(KEY_Z):
		return char(code)
	var special: String = _special_key_label(code)
	if not special.is_empty():
		return special
	var label: String = OS.get_keycode_string(keycode)
	if label.is_empty():
		return UNBOUND_LABEL
	return label.to_upper()


## True when `keycode` may be bound: a real key that is not reserved for the
## tester palette.
static func is_bindable(keycode: Key) -> bool:
	if keycode == KEY_NONE:
		return false
	return not RESERVED_KEYS.has(int(keycode))


## True when `keycode` is a modifier, which is never a binding on its own.
static func is_modifier(keycode: Key) -> bool:
	return MODIFIER_CODES.has(int(keycode))


## True when the action carries a quick-cast toggle.
static func has_quick_cast(action_id: String) -> bool:
	return CAST_ACTIONS.has(action_id)


## The options-window title of one action.
static func action_title(action_id: String) -> String:
	return _text_of(ACTION_TITLES, action_id, action_id)


## The short caption drawn under one action's keycap.
static func action_short_label(action_id: String) -> String:
	return _text_of(ACTION_SHORT_LABELS, action_id, "")


## The second line of one action's keycap tooltip.
static func action_hint(action_id: String) -> String:
	return _text_of(ACTION_HINTS, action_id, "")


## The keycap's full hover text: title, what it does, and its current state.
## @param action_id - the action the keycap belongs to
## @param keycode - the key currently bound to it
## @param quick_cast - whether the slot's quick-cast toggle is lit
static func action_tooltip(action_id: String, keycode: Key, quick_cast: bool) -> String:
	var state: String = UNBOUND_TITLE if keycode == KEY_NONE else format_keycode(keycode)
	var cast: String = ""
	# Only a slot that picks a target has a cast mode to report: a turn action's toggle is a
	# stored preference, and saying "Quick Cast: on" under End Turn would promise a step the
	# key does not take.
	if has_quick_cast(action_id) and slot_of(action_id) >= 0:
		cast = "\nQuick Cast: %s" % ("on" if quick_cast else "off")
	return "%s [%s]\n%s%s" % [action_title(action_id), state, action_hint(action_id), cast]


## The `ally_N` / `card_N` action id for a 0-based slot, or `""` when out of range.
static func slot_action(slot: int, is_ally: bool) -> String:
	var ids: PackedStringArray = ALLY_ACTIONS if is_ally else CARD_ACTIONS
	if slot < 0 or slot >= ids.size():
		return ""
	return ids[slot]


## The 0-based slot an `ally_N` / `card_N` action id names, or -1 for anything
## else (Convert, End Turn, the settings key).
static func slot_of(action_id: String) -> int:
	var ally_slot: int = ALLY_ACTIONS.find(action_id)
	if ally_slot >= 0:
		return ally_slot
	return CARD_ACTIONS.find(action_id)
#endregion

#region Private Methods
func _apply_bindings(data: Dictionary) -> void:
	var raw: Variant = data.get(KEY_BINDINGS)
	if not raw is Dictionary:
		return
	var map: Dictionary = raw
	for action_id: String in ACTIONS:
		if map.has(action_id):
			_bindings[action_id] = int(_to_keycode(map.get(action_id)))


func _apply_options(data: Dictionary) -> void:
	var raw: Variant = data.get(KEY_QUICK_CAST)
	if raw is Dictionary:
		var toggles: Dictionary = raw
		for action_id: String in CAST_ACTIONS:
			if toggles.has(action_id):
				_quick_cast[action_id] = _to_bool(toggles.get(action_id), DEFAULT_QUICK_CAST)
	if data.has(KEY_INDICATOR):
		show_cast_indicator = _to_bool(data.get(KEY_INDICATOR), show_cast_indicator)
	if data.has(KEY_SWITCH_ON_PRESS):
		switch_card_on_press = _to_bool(data.get(KEY_SWITCH_ON_PRESS), switch_card_on_press)


static func _text_of(source: Dictionary, key: String, fallback: String) -> String:
	var raw: Variant = source.get(key)
	if raw is String:
		var text: String = raw
		return text
	return fallback


func _action_for_code(code: Key) -> String:
	if code == KEY_NONE:
		return ""
	for action_id: String in ACTIONS:
		if get_key(action_id) == code:
			return action_id
	return ""


static func _default_key(action_id: String) -> Key:
	return _to_keycode(DEFAULT_BINDINGS.get(action_id, KEY_NONE))


static func _to_keycode(raw: Variant) -> Key:
	if raw is int:
		var code: int = raw
		return code as Key
	if raw is float:
		var number: float = raw
		return int(number) as Key
	return KEY_NONE


static func _to_bool(raw: Variant, fallback: bool) -> bool:
	if raw is bool:
		var bool_value: bool = raw
		return bool_value
	if raw is int:
		var int_value: int = raw
		return int_value != 0
	if raw is float:
		var float_value: float = raw
		return not is_zero_approx(float_value)
	return fallback


static func _special_key_label(code: int) -> String:
	match code:
		int(KEY_SPACE):
			return "Spc"
		int(KEY_ESCAPE):
			return "Esc"
		int(KEY_ENTER), int(KEY_KP_ENTER):
			return "Ent"
		int(KEY_TAB):
			return "Tab"
		int(KEY_BACKSPACE):
			return "Bksp"
		int(KEY_DELETE):
			return "Del"
		int(KEY_SHIFT):
			return "Shft"
		int(KEY_CTRL):
			return "Ctrl"
		int(KEY_ALT):
			return "Alt"
		int(KEY_UP):
			return "Up"
		int(KEY_DOWN):
			return "Dn"
		int(KEY_LEFT):
			return "Lt"
		int(KEY_RIGHT):
			return "Rt"
	return ""
#endregion
