class_name ControllerSettings
extends RefCounted
## The player's gamepad bindings, plus the switch that turns gamepad play on.
##
## Pure logic, exactly like Core/Input/HotkeySettings.gd: nothing here touches a
## node, an InputMap or the scene tree, so button lookup, conflict resolution, the
## stick deadzone and the persistence are all unit-testable headlessly.
## Scenes/BattleScene/BattleControllerInput.gd is the only thing that turns a
## binding into a battle decision.
##
## The record lives in a tiny JSON file under user:// (never res://), so a rebind
## survives a restart. `storage_path` is injectable, so a test, the UI snapshot
## runner or the playtest runner can point one instance at a throwaway file without
## touching the developer's real answer.

#region Constants
const SCHEMA_VERSION: int = 1
const DEFAULT_PATH: String = "user://controller_settings.json"

const ACTION_CONFIRM: String = "confirm"
const ACTION_CANCEL: String = "cancel"
const ACTION_MERGE: String = "merge"
const ACTION_ULTIMATE: String = "ultimate"
const ACTION_CONVERT: String = "convert"
const ACTION_END_TURN: String = "end_turn"
const ACTION_NAV_LEFT: String = "nav_left"
const ACTION_NAV_RIGHT: String = "nav_right"
const ACTION_NAV_UP: String = "nav_up"
const ACTION_NAV_DOWN: String = "nav_down"
const ACTION_SETTINGS: String = "settings"

## Moving the board cursor. Bound to the d-pad and re-used for the left stick, so a
## player who never touches the d-pad still gets a working cursor.
const NAVIGATION_ACTIONS: PackedStringArray = [
	ACTION_NAV_LEFT, ACTION_NAV_RIGHT, ACTION_NAV_UP, ACTION_NAV_DOWN,
]
## Every rebindable action, in the order the options page lists them.
const ACTIONS: PackedStringArray = [
	ACTION_CONFIRM, ACTION_MERGE, ACTION_ULTIMATE, ACTION_CANCEL,
	ACTION_CONVERT, ACTION_END_TURN,
	ACTION_NAV_LEFT, ACTION_NAV_RIGHT, ACTION_NAV_UP, ACTION_NAV_DOWN,
	ACTION_SETTINGS,
]

## Where each button starts: the face-button diamond a genre player already knows
## (A confirms, B backs out, X merges, Y is the Ultimate), shoulders for the two
## turn actions, the d-pad for the cursor and Start for the menu.
const DEFAULT_BINDINGS: Dictionary = {
	ACTION_CONFIRM: int(JOY_BUTTON_A),
	ACTION_CANCEL: int(JOY_BUTTON_B),
	ACTION_MERGE: int(JOY_BUTTON_X),
	ACTION_ULTIMATE: int(JOY_BUTTON_Y),
	ACTION_CONVERT: int(JOY_BUTTON_LEFT_SHOULDER),
	ACTION_END_TURN: int(JOY_BUTTON_RIGHT_SHOULDER),
	ACTION_NAV_LEFT: int(JOY_BUTTON_DPAD_LEFT),
	ACTION_NAV_RIGHT: int(JOY_BUTTON_DPAD_RIGHT),
	ACTION_NAV_UP: int(JOY_BUTTON_DPAD_UP),
	ACTION_NAV_DOWN: int(JOY_BUTTON_DPAD_DOWN),
	ACTION_SETTINGS: int(JOY_BUTTON_START),
}
## Gamepad play starts on: a pad that is plugged in is a pad the player means to use.
const DEFAULT_ENABLED: bool = true
## How far the stick has to travel before it counts as a direction. High enough that
## a resting stick never drifts the cursor, low enough that a deliberate push always
## registers.
const DEFAULT_DEADZONE: float = 0.55
const MIN_DEADZONE: float = 0.25
const MAX_DEADZONE: float = 0.9
## Buttons a rebind may never take: `JOY_BUTTON_INVALID` is not a button at all, and
## Guide is the Steam overlay's own key - a bind there fires the overlay instead.
const UNBINDABLE_BUTTONS: Array[int] = [int(JOY_BUTTON_INVALID), int(JOY_BUTTON_GUIDE)]
## What a chip shows when its action has no button.
const UNBOUND_LABEL: String = "—"
const UNBOUND_TITLE: String = "Unbound"

const KEY_BINDINGS: String = "bindings"
const KEY_ENABLED: String = "controller_enabled"
const KEY_DEADZONE: String = "stick_deadzone"

## The label a chip shows for one button. A gamepad has no glyphs in the default
## font, so these names are the whole vocabulary of the page.
const BUTTON_LABELS: Dictionary = {
	int(JOY_BUTTON_A): "A",
	int(JOY_BUTTON_B): "B",
	int(JOY_BUTTON_X): "X",
	int(JOY_BUTTON_Y): "Y",
	int(JOY_BUTTON_BACK): "Back",
	int(JOY_BUTTON_GUIDE): "Guide",
	int(JOY_BUTTON_START): "Start",
	int(JOY_BUTTON_LEFT_STICK): "LStick",
	int(JOY_BUTTON_RIGHT_STICK): "RStick",
	int(JOY_BUTTON_LEFT_SHOULDER): "LB",
	int(JOY_BUTTON_RIGHT_SHOULDER): "RB",
	int(JOY_BUTTON_DPAD_UP): "D-Up",
	int(JOY_BUTTON_DPAD_DOWN): "D-Dn",
	int(JOY_BUTTON_DPAD_LEFT): "D-Lt",
	int(JOY_BUTTON_DPAD_RIGHT): "D-Rt",
}

## Options-window title per action.
const ACTION_TITLES: Dictionary = {
	ACTION_CONFIRM: "Confirm / Play",
	ACTION_CANCEL: "Cancel / Back",
	ACTION_MERGE: "Merge Cards",
	ACTION_ULTIMATE: "Cast Ultimate",
	ACTION_CONVERT: "Convert Action",
	ACTION_END_TURN: "End Turn",
	ACTION_NAV_LEFT: "Cursor Left",
	ACTION_NAV_RIGHT: "Cursor Right",
	ACTION_NAV_UP: "Cursor Up (Allies)",
	ACTION_NAV_DOWN: "Cursor Down (Hand)",
	ACTION_SETTINGS: "Settings Menu",
}
## The caption drawn under one chip, so a row of letters is still readable.
const ACTION_SHORT_LABELS: Dictionary = {
	ACTION_CONFIRM: "Confirm",
	ACTION_CANCEL: "Cancel",
	ACTION_MERGE: "Merge",
	ACTION_ULTIMATE: "Ult",
	ACTION_CONVERT: "Convert",
	ACTION_END_TURN: "End Turn",
	ACTION_NAV_LEFT: "Left",
	ACTION_NAV_RIGHT: "Right",
	ACTION_NAV_UP: "Up",
	ACTION_NAV_DOWN: "Down",
	ACTION_SETTINGS: "Menu",
}
## The second line of a chip's tooltip: what the button actually does.
const ACTION_HINTS: Dictionary = {
	ACTION_CONFIRM: "Plays the selected card on the focused ally, or confirms what the board is asking for.",
	ACTION_CANCEL: "Puts the card down and returns the cursor to the hand.",
	ACTION_MERGE: "Merges the selected card with the one the cursor is on.",
	ACTION_ULTIMATE: "Previews a ready ally Ultimate; press again to cast it.",
	ACTION_CONVERT: "Spends one action to gain one merge.",
	ACTION_END_TURN: "Ends your turn and starts the enemy turn.",
	ACTION_NAV_LEFT: "Moves the cursor left, across the hand or the allies.",
	ACTION_NAV_RIGHT: "Moves the cursor right, across the hand or the allies.",
	ACTION_NAV_UP: "Moves the cursor from the hand up to the allies.",
	ACTION_NAV_DOWN: "Moves the cursor from the allies down to the hand.",
	ACTION_SETTINGS: "Opens or closes the options window.",
}
#endregion

#region Public Variables
## Where this record reads and writes. Every method defaults to it, so a caller can
## point one instance at a throwaway file without passing the path around.
var storage_path: String = DEFAULT_PATH
## Gamepad play is on. Off means a pad is ignored entirely, which is the switch a
## player with a pad they never mean to touch wants.
var controller_enabled: bool = DEFAULT_ENABLED
## How far the left stick travels before it counts as a direction.
var stick_deadzone: float = DEFAULT_DEADZONE
#endregion

#region Private Variables
var _bindings: Dictionary = {}
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
	load_from_path(storage_path)
#endregion

#region Public Methods
## The button bound to `action_id`, or JOY_BUTTON_INVALID when it is unbound.
func get_button(action_id: String) -> JoyButton:
	return _to_button(_bindings.get(action_id, _default_button(action_id)))


## True when `action_id` has a button.
func is_bound(action_id: String) -> bool:
	return get_button(action_id) != JOY_BUTTON_INVALID


## Binds `button` to `action_id` and returns the id of the action it displaced
## (`""` when nothing moved). A button already in use is taken over rather than
## refused, so a conflict can never leave an action silently dead;
## JOY_BUTTON_INVALID unbinds instead. An unbindable button changes nothing.
func bind_button(action_id: String, button: JoyButton) -> String:
	if not ACTIONS.has(action_id):
		return ""
	if button != JOY_BUTTON_INVALID and not is_bindable(button):
		return ""
	var displaced: String = ""
	if button != JOY_BUTTON_INVALID:
		for other: String in ACTIONS:
			if other != action_id and get_button(other) == button:
				# An explicit JOY_BUTTON_INVALID, not an erase: a missing entry
				# means "use the shipped default", so erasing would hand the
				# displaced action its old button straight back.
				_bindings[other] = int(JOY_BUTTON_INVALID)
				displaced = other
	_bindings[action_id] = int(button)
	return displaced


## Unbinds `action_id`, so its button does nothing until it is bound again.
func unbind(action_id: String) -> void:
	if ACTIONS.has(action_id):
		_bindings[action_id] = int(JOY_BUTTON_INVALID)


## The action a pressed pad button is bound to, or `""` when none is. Released
## buttons and echo are ignored, so holding a button fires once.
func action_for_event(event: InputEventJoypadButton) -> String:
	if event == null or not event.pressed:
		return ""
	return _action_for_button(event.button_index)


## The action a button is bound to, for a caller holding the code rather than an
## event (a replay, a test, or the pad controller's own dispatch).
func action_for_button(button: JoyButton) -> String:
	return _action_for_button(button)


## The navigation action a stick motion asks for, or `""` while the stick rests
## inside `deadzone`. Y is inverted because Godot reports up as negative.
func nav_action_for_axis(event: InputEventJoypadMotion, deadzone: float = -1.0) -> String:
	if event == null:
		return ""
	var limit: float = clamp_deadzone(deadzone) if deadzone >= 0.0 else stick_deadzone
	var value: float = event.axis_value
	if event.axis == JOY_AXIS_LEFT_X:
		if value <= -limit:
			return ACTION_NAV_LEFT
		if value >= limit:
			return ACTION_NAV_RIGHT
		return ""
	if event.axis == JOY_AXIS_LEFT_Y:
		if value <= -limit:
			return ACTION_NAV_UP
		if value >= limit:
			return ACTION_NAV_DOWN
	return ""


## Puts every binding, the on/off switch and the deadzone back where they shipped.
func restore_defaults() -> void:
	_bindings = {}
	for action_id: String in ACTIONS:
		_bindings[action_id] = int(_default_button(action_id))
	controller_enabled = DEFAULT_ENABLED
	stick_deadzone = DEFAULT_DEADZONE


## A plain snapshot of every value, so the scene can hold it while the player
## experiments and put it back on Cancel.
func to_dict() -> Dictionary:
	var bindings: Dictionary = {}
	for action_id: String in ACTIONS:
		bindings[action_id] = int(get_button(action_id))
	return {
		KEY_BINDINGS: bindings,
		KEY_ENABLED: controller_enabled,
		KEY_DEADZONE: stick_deadzone,
	}


## Restores a snapshot taken by `to_dict()`. Missing keys keep the current value, so
## a file written by an older build still loads everything it does carry.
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
## The label a chip shows for `button`: A/B/X/Y, LB/RB, D-Up and friends, or the
## dash for an action with no button.
static func format_button(button: JoyButton) -> String:
	var raw: Variant = BUTTON_LABELS.get(int(button))
	if raw is String:
		var label: String = raw
		return label
	if button == JOY_BUTTON_INVALID:
		return UNBOUND_LABEL
	return "Btn %d" % int(button)


## True when `button` may be bound: a real button that is not the Steam overlay's.
static func is_bindable(button: JoyButton) -> bool:
	return not UNBINDABLE_BUTTONS.has(int(button))


## True when the action moves the board cursor rather than submitting something.
static func is_navigation(action_id: String) -> bool:
	return NAVIGATION_ACTIONS.has(action_id)


## A deadzone clamped into the range the page offers, so a hand-edited file can
## never make the cursor drift (0.0) or refuse to move at all (1.0).
static func clamp_deadzone(value: float) -> float:
	return clampf(value, MIN_DEADZONE, MAX_DEADZONE)


## The options-window title of one action.
static func action_title(action_id: String) -> String:
	return _text_of(ACTION_TITLES, action_id, action_id)


## The short caption drawn under one action's chip.
static func action_short_label(action_id: String) -> String:
	return _text_of(ACTION_SHORT_LABELS, action_id, "")


## The second line of one action's chip tooltip.
static func action_hint(action_id: String) -> String:
	return _text_of(ACTION_HINTS, action_id, "")


## The chip's full hover text: title, what it does, and the button it currently has.
static func action_tooltip(action_id: String, button: JoyButton) -> String:
	var state: String = UNBOUND_TITLE if button == JOY_BUTTON_INVALID else format_button(button)
	return "%s [%s]\n%s" % [action_title(action_id), state, action_hint(action_id)]
#endregion

#region Private Methods
func _apply_bindings(data: Dictionary) -> void:
	var raw: Variant = data.get(KEY_BINDINGS)
	if not raw is Dictionary:
		return
	var map: Dictionary = raw
	for action_id: String in ACTIONS:
		if map.has(action_id):
			_bindings[action_id] = int(_to_button(map.get(action_id)))


func _apply_options(data: Dictionary) -> void:
	if data.has(KEY_ENABLED):
		controller_enabled = _to_bool(data.get(KEY_ENABLED), controller_enabled)
	if data.has(KEY_DEADZONE):
		stick_deadzone = clamp_deadzone(_to_float(data.get(KEY_DEADZONE), stick_deadzone))


static func _text_of(source: Dictionary, key: String, fallback: String) -> String:
	var raw: Variant = source.get(key)
	if raw is String:
		var text: String = raw
		return text
	return fallback


func _action_for_button(button: JoyButton) -> String:
	if button == JOY_BUTTON_INVALID:
		return ""
	for action_id: String in ACTIONS:
		if get_button(action_id) == button:
			return action_id
	return ""


static func _default_button(action_id: String) -> JoyButton:
	return _to_button(DEFAULT_BINDINGS.get(action_id, int(JOY_BUTTON_INVALID)))


static func _to_button(raw: Variant) -> JoyButton:
	if raw is int:
		var code: int = raw
		return code as JoyButton
	if raw is float:
		var number: float = raw
		return int(number) as JoyButton
	return JOY_BUTTON_INVALID


static func _to_float(raw: Variant, fallback: float) -> float:
	if raw is float:
		var float_value: float = raw
		return float_value
	if raw is int:
		var int_value: int = raw
		return float(int_value)
	return fallback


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
#endregion
#endregion
