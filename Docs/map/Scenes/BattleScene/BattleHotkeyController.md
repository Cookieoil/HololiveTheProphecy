<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleHotkeyController.gd` — `class_name BattleHotkeyController` extends `RefCounted`

`341` lines · [back to the map](../../../CODEBASE_MAP.md)

> Turns a key press into a battle decision, and keeps the keyboard's own card selection. Every decision goes out through the signals BattleScene already exposes:…

Sections: Private Variables · Lifecycle Methods · Public Methods · Private Methods

State:
- L17 `_scene: BattleScene`
- L18 `_settings: HotkeySettings`
- L19 `_selected_card: Card`
- L20 `_pending_ultimate_slot: int = -1`

Public API:
- L26-28 `setup(scene: BattleScene, settings: HotkeySettings) -> void` — Binds the controller to the scene that owns it and to the live bindings.
- L33-34 `bind_settings(settings: HotkeySettings) -> void` — Re-points the controller at a settings record, so a rebind lands in one place.
- L38-39 `is_selection_active() -> bool` — True when the keyboard is holding a card.
- L43-44 `selected_card() -> Card` — The card the keyboard is holding, or null.
- L50-57 `clear_selection() -> void` — Forgets the keyboard's card selection and drops its highlight and any Ultimate preview, so a mouse gesture, a finished action or a closed prompt never leaves a…
- L63-68 `cancel_pending() -> bool` — Drops a pending card selection or Ultimate preview. Returns true when there was one to drop, so the scene can spend the key on the board rather than opening a m…
- L77-92 `handle_key(event: InputEventKey) -> bool` — Routes one key press. Returns true when the keyboard consumed it, so the scene can stop the event from reaching anything else. Escape is the board's own cancel…

Private:
- L96-103 `_settings_key`
- L106-116 `_bag_key`
- L119-122 `_inventory`
- L125-137 `_dispatch`
- L140-161 `_card_key`
- L164-171 `_select_card`
- L174-183 `_ally_key`
- L186-200 `_ally_ultimate`
- L203-210 `_show_ultimate_callout`
- L213-216 `_hide_ultimate_callout`
- L219-225 `_play_on_hovered_ally`
- L228-233 `_try_merge`
- L236-238 `_submit`
- L241-247 `_answer_prompt`
- L250-255 `_answer_card_prompt`
- L258-266 `_answer_target_prompt`
- L269-274 `_prompt_active`
- L277-288 `_input_available`
- L291-293 `_bag_is_open`
- L296-300 `_hand_card`
- L303-307 `_ally_at`
- L310-320 `_hovered_ally`
- L323-328 `_ally_key_hint`
- L331-333 `_text_field_focused`
- L336-339 `_state`

Uses: BattleScene, Card, GameState, HotkeySettings, InventoryBinding, RunSaveBinding, Unit, UnitUI
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

