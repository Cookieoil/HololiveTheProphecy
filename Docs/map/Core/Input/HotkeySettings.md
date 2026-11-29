<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Input/HotkeySettings.gd` — `class_name HotkeySettings` extends `RefCounted`

`505` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's keyboard bindings, plus the quick-cast rules that decide what a key press means. Pure logic on purpose, exactly like Core/Audio/AudioSettings.gd: n…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Static Methods · Private Methods

Constants:
- L18 `SCHEMA_VERSION: int = 1`
- L19 `DEFAULT_PATH: String = "user://hotkey_settings.json"`
- L24 `PREFIX_ALLY: String = "ally_"` — Ally slot keys target A1..A3 on the board; card slot keys pick the Nth card in hand. The prefixes are what the controller dispatches on, so a new slot is one en…
- L25 `PREFIX_CARD: String = "card_"`
- L27 `ACTION_ALLY_1: String = "ally_1"`
- L28 `ACTION_ALLY_2: String = "ally_2"`
- L29 `ACTION_ALLY_3: String = "ally_3"`
- L30 `ACTION_CONVERT: String = "convert"`
- L31 `ACTION_END_TURN: String = "end_turn"`
- L32 `ACTION_SETTINGS: String = "settings"`
- L33 `ACTION_CARD_1: String = "card_1"`
- L34 `ACTION_CARD_2: String = "card_2"`
- L35 `ACTION_CARD_3: String = "card_3"`
- L36 `ACTION_CARD_4: String = "card_4"`
- L37 `ACTION_CARD_5: String = "card_5"`
- L38 `ACTION_CARD_6: String = "card_6"`
- L39 `ACTION_CARD_7: String = "card_7"`
- L42 `ALLY_ACTIONS: PackedStringArray` — The three ally slots, in board order.
- L44 `CARD_ACTIONS: PackedStringArray = [` — The hand slots, left to right.
- L49 `TURN_ACTIONS: PackedStringArray` — Everything the turn-actions group holds.
- L51 `ACTIONS: PackedStringArray = [` — Every rebindable action, in the order the options window lists them.
- L59 `CAST_ACTIONS: PackedStringArray = [` — The actions a quick-cast toggle applies to: everything that selects a target or plays a card. Convert, End Turn and the settings key have nothing to quick-cast.
- L68 `DEFAULT_BINDINGS: Dictionary = {` — Where each key starts. Q/W/E for the allies and 1..7 for the hand mirror the genre convention the options screen is modelled on; D and F are its two turn action…
- L85 `DEFAULT_QUICK_CAST: bool = false` — Quick cast starts off for every slot, so a first-time player always gets the two-step confirm: pick the card, then pick the ally.
- L88 `RESERVED_KEYS: Array[int] = [KEY_F1]` — Keys a rebind may never take. F1 opens the tester palette, and letting a bind swallow it would strand the tool behind a key the player can no longer press.
- L91 `MODIFIER_CODES: Array[int]` — Keys that are modifiers only: pressing one while capturing a rebind is not a binding, it is the start of a chord.
- L93 `UNBOUND_LABEL: String = "—"` — What a keycap shows when its action has no key.
- L94 `UNBOUND_TITLE: String = "Unbound"`
- L96 `KEY_BINDINGS: String = "bindings"`
- L97 `KEY_QUICK_CAST: String = "quick_cast"`
- L98 `KEY_INDICATOR: String = "show_cast_indicator"`
- L99 `KEY_SWITCH_ON_PRESS: String = "switch_card_on_press"`
- L102 `ACTION_TITLES: Dictionary = {` — Options-window title per action.
- L118 `ACTION_SHORT_LABELS: Dictionary = {` — The caption drawn under one keycap, so a row of letters is still readable.
- L134 `ACTION_HINTS: Dictionary = {` — The second line of a keycap's tooltip: what the key actually does.

State:
- L154 `storage_path: String = DEFAULT_PATH` — Where this record reads and writes. Every method defaults to it, so a caller can point one instance at a throwaway file without passing the path around.
- L156 `show_cast_indicator: bool = true` — Show the target / card highlight before a quick cast commits it.
- L158 `switch_card_on_press: bool = true` — Pressing another card slot moves the selection to it instead of merging.
- L162 `_bindings: Dictionary = {}`
- L163 `_quick_cast: Dictionary = {}`

Public API:
- L175-176 `get_key(action_id: String) -> Key` — The key bound to `action_id`, or KEY_NONE when the action is unbound.
- L180-181 `is_bound(action_id: String) -> bool` — True when `action_id` has a key.
- L188-203 `bind_key(action_id: String, keycode: Key) -> String` — Binds `keycode` to `action_id` and returns the id of the action it displaced (`""` when nothing moved). A key already in use is taken over rather than refused,…
- L207-209 `unbind(action_id: String) -> void` — Unbinds `action_id`, so its key does nothing until it is bound again.
- L219-227 `action_for_event(event: InputEventKey) -> String` — The action a pressed key event is bound to, or `""` when none is. Released keys and auto-repeat are ignored, so holding a key fires once. `physical_keycode` is…
- L231-234 `is_quick_cast(action_id: String) -> bool` — True when the quick-cast toggle is lit for `action_id`.
- L239-241 `set_quick_cast(action_id: String, enabled: bool) -> void` — Sets one slot's quick-cast toggle. An action without a toggle (Convert, End Turn, the settings key) is ignored rather than inventing one.
- L245-247 `set_all_quick_cast(enabled: bool) -> void` — Sets every slot's quick-cast toggle at once: Quick Cast All / Normal Cast All.
- L251-255 `any_quick_cast() -> bool` — True when at least one slot is on quick cast, so the bulk buttons can show a state.
- L259-267 `restore_defaults() -> void` — Puts every binding, every toggle and both options back where they shipped.
- L272-284 `to_dict() -> Dictionary` — A plain snapshot of every value, so the scene can hold it while the player experiments and put it back on Cancel.
- L289-291 `apply_dict(data: Dictionary) -> void` — Restores a snapshot taken by `to_dict()`. Missing keys keep the current value, so a file written by an older build still loads everything it does carry.
- L296-309 `load_from_path(path: String = "") -> void` — Re-reads the record from disk. A missing or corrupt file leaves the current bindings alone, so a bad write can never leave the board unplayable.
- L313-322 `save_to_path(path: String = "") -> bool` — Writes the record to disk. Returns true when the file could be written.
- L328-342 `static format_keycode(keycode: Key) -> String` — The label a keycap shows for `keycode`: the digit, the letter, or a short name for the keys that carry no glyph of their own (Space, Escape, Backspace...).
- L347-350 `static is_bindable(keycode: Key) -> bool` — True when `keycode` may be bound: a real key that is not reserved for the tester palette.
- L354-355 `static is_modifier(keycode: Key) -> bool` — True when `keycode` is a modifier, which is never a binding on its own.
- L359-360 `static has_quick_cast(action_id: String) -> bool` — True when the action carries a quick-cast toggle.
- L364-365 `static action_title(action_id: String) -> String` — The options-window title of one action.
- L369-370 `static action_short_label(action_id: String) -> String` — The short caption drawn under one action's keycap.
- L374-375 `static action_hint(action_id: String) -> String` — The second line of one action's keycap tooltip.
- L382-387 `static action_tooltip(action_id: String, keycode: Key, quick_cast: bool) -> String` — The keycap's full hover text: title, what it does, and its current state.
- L391-395 `static slot_action(slot: int, is_ally: bool) -> String` — The `ally_N` / `card_N` action id for a 0-based slot, or `""` when out of range.
- L400-404 `static slot_of(action_id: String) -> int` — The 0-based slot an `ally_N` / `card_N` action id names, or -1 for anything else (Convert, End Turn, the settings key).

Private:
- L167-170 `_init`
- L408-415 `_apply_bindings`
- L418-428 `_apply_options`
- L431-436 `_text_of`
- L439-445 `_action_for_code`
- L448-449 `_default_key`
- L452-459 `_to_keycode`
- L462-472 `_to_bool`
- L475-503 `_special_key_label`

Uses: —
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/HotkeySettingsTest.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/HUD/HotkeysTabView.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

