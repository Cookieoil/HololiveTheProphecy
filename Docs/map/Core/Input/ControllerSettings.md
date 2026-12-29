<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Input/ControllerSettings.gd` — `class_name ControllerSettings` extends `RefCounted`

`394` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's gamepad bindings, plus the switch that turns gamepad play on. Pure logic, exactly like Core/Input/HotkeySettings.gd: nothing here touches a node, a…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Static Methods · Private Methods

Constants:
- L17 `SCHEMA_VERSION: int = 1`
- L18 `DEFAULT_PATH: String = "user://controller_settings.json"`
- L20 `ACTION_CONFIRM: String = "confirm"`
- L21 `ACTION_CANCEL: String = "cancel"`
- L22 `ACTION_MERGE: String = "merge"`
- L23 `ACTION_ULTIMATE: String = "ultimate"`
- L24 `ACTION_CONVERT: String = "convert"`
- L25 `ACTION_END_TURN: String = "end_turn"`
- L26 `ACTION_NAV_LEFT: String = "nav_left"`
- L27 `ACTION_NAV_RIGHT: String = "nav_right"`
- L28 `ACTION_NAV_UP: String = "nav_up"`
- L29 `ACTION_NAV_DOWN: String = "nav_down"`
- L30 `ACTION_SETTINGS: String = "settings"`
- L34 `NAVIGATION_ACTIONS: PackedStringArray = [` — Moving the board cursor. Bound to the d-pad and re-used for the left stick, so a player who never touches the d-pad still gets a working cursor.
- L38 `ACTIONS: PackedStringArray = [` — Every rebindable action, in the order the options page lists them.
- L48 `DEFAULT_BINDINGS: Dictionary = {` — Where each button starts: the face-button diamond a genre player already knows (A confirms, B backs out, X merges, Y is the Ultimate), shoulders for the two tur…
- L62 `DEFAULT_ENABLED: bool = true` — Gamepad play starts on: a pad that is plugged in is a pad the player means to use.
- L66 `DEFAULT_DEADZONE: float = 0.55` — How far the stick has to travel before it counts as a direction. High enough that a resting stick never drifts the cursor, low enough that a deliberate push alw…
- L67 `MIN_DEADZONE: float = 0.25`
- L68 `MAX_DEADZONE: float = 0.9`
- L71 `UNBINDABLE_BUTTONS: Array[int]` — Buttons a rebind may never take: `JOY_BUTTON_INVALID` is not a button at all, and Guide is the Steam overlay's own key - a bind there fires the overlay instead.
- L73 `UNBOUND_LABEL: String = "—"` — What a chip shows when its action has no button.
- L74 `UNBOUND_TITLE: String = "Unbound"`
- L76 `KEY_BINDINGS: String = "bindings"`
- L77 `KEY_ENABLED: String = "controller_enabled"`
- L78 `KEY_DEADZONE: String = "stick_deadzone"`
- L82 `BUTTON_LABELS: Dictionary = {` — The label a chip shows for one button. A gamepad has no glyphs in the default font, so these names are the whole vocabulary of the page.
- L101 `ACTION_TITLES: Dictionary = {` — Options-window title per action.
- L115 `ACTION_SHORT_LABELS: Dictionary = {` — The caption drawn under one chip, so a row of letters is still readable.
- L129 `ACTION_HINTS: Dictionary = {` — The second line of a chip's tooltip: what the button actually does.

State:
- L147 `storage_path: String = DEFAULT_PATH` — Where this record reads and writes. Every method defaults to it, so a caller can point one instance at a throwaway file without passing the path around.
- L150 `controller_enabled: bool = DEFAULT_ENABLED` — Gamepad play is on. Off means a pad is ignored entirely, which is the switch a player with a pad they never mean to touch wants.
- L152 `stick_deadzone: float = DEFAULT_DEADZONE` — How far the left stick travels before it counts as a direction.
- L156 `_bindings: Dictionary = {}`

Public API:
- L168-169 `get_button(action_id: String) -> JoyButton` — The button bound to `action_id`, or JOY_BUTTON_INVALID when it is unbound.
- L173-174 `is_bound(action_id: String) -> bool` — True when `action_id` has a button.
- L181-193 `bind_button(action_id: String, button: JoyButton) -> String` — Binds `button` to `action_id` and returns the id of the action it displaced (`""` when nothing moved). A button already in use is taken over rather than refused…
- L197-199 `unbind(action_id: String) -> void` — Unbinds `action_id`, so its button does nothing until it is bound again.
- L204-207 `action_for_event(event: InputEventJoypadButton) -> String` — The action a pressed pad button is bound to, or `""` when none is. Released buttons and echo are ignored, so holding a button fires once.
- L212-213 `action_for_button(button: JoyButton) -> String` — The action a button is bound to, for a caller holding the code rather than an event (a replay, a test, or the pad controller's own dispatch).
- L218-234 `nav_action_for_axis(event: InputEventJoypadMotion, deadzone: float = -1.0) -> String` — The navigation action a stick motion asks for, or `""` while the stick rests inside `deadzone`. Y is inverted because Godot reports up as negative.
- L238-243 `restore_defaults() -> void` — Puts every binding, the on/off switch and the deadzone back where they shipped.
- L248-256 `to_dict() -> Dictionary` — A plain snapshot of every value, so the scene can hold it while the player experiments and put it back on Cancel.
- L261-263 `apply_dict(data: Dictionary) -> void` — Restores a snapshot taken by `to_dict()`. Missing keys keep the current value, so a file written by an older build still loads everything it does carry.
- L268-273 `load_from_path(path: String = "") -> void` — Re-reads the record from disk. A missing or corrupt file leaves the current bindings alone, so a bad write can never leave the board unplayable.
- L277-279 `save_to_path(path: String = "") -> bool` — Writes the record to disk. Returns true when the file could be written.
- L285-292 `static format_button(button: JoyButton) -> String` — The label a chip shows for `button`: A/B/X/Y, LB/RB, D-Up and friends, or the dash for an action with no button.
- L296-297 `static is_bindable(button: JoyButton) -> bool` — True when `button` may be bound: a real button that is not the Steam overlay's.
- L301-302 `static is_navigation(action_id: String) -> bool` — True when the action moves the board cursor rather than submitting something.
- L307-308 `static clamp_deadzone(value: float) -> float` — A deadzone clamped into the range the page offers, so a hand-edited file can never make the cursor drift (0.0) or refuse to move at all (1.0).
- L312-313 `static action_title(action_id: String) -> String` — The options-window title of one action.
- L317-318 `static action_short_label(action_id: String) -> String` — The short caption drawn under one action's chip.
- L322-323 `static action_hint(action_id: String) -> String` — The second line of one action's chip tooltip.
- L327-329 `static action_tooltip(action_id: String, button: JoyButton) -> String` — The chip's full hover text: title, what it does, and the button it currently has.

Private:
- L160-163 `_init`
- L333-340 `_apply_bindings`
- L343-347 `_apply_options`
- L350-355 `_text_of`
- L358-364 `_action_for_button`
- L367-368 `_default_button`
- L371-378 `_to_button`
- L381-388 `_to_float`
- L391-392 `_to_bool`

Uses: JsonCoerce, SettingsStorage
Used by: GDTest/BattleControllerPlaytestTest.gd, GDTest/ControllerSettingsTest.gd, GDTest/HudTooltipTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/VendoredPluginsSmokeTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/HUD/ControllerTabView.gd, Scenes/HUD/SettingsPopup.gd
Loads: —

