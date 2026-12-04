<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleHotkeyController.gd` — `class_name BattleHotkeyController` extends `RefCounted`

`312` lines · [back to the map](../../../CODEBASE_MAP.md)

> Turns a key press into a battle decision, and keeps the keyboard's own card selection. Every decision goes out through the signals BattleScene already exposes:…

Sections: Private Variables · Lifecycle Methods · Public Methods · Private Methods

State:
- L17 `_scene: BattleScene`
- L18 `_settings: HotkeySettings`
- L19 `_selected_card: Card`
- L21 `_pending_ultimate_slot: int = -1`

Public API:
- L27-29 `setup(scene: BattleScene, settings: HotkeySettings) -> void` — Binds the controller to the scene that owns it and to the live bindings.
- L34-35 `bind_settings(settings: HotkeySettings) -> void` — Re-points the controller at a settings record, so a rebind lands in one place.
- L39-40 `is_selection_active() -> bool` — True when the keyboard is holding a card.
- L44-45 `selected_card() -> Card` — The card the keyboard is holding, or null.
- L51-58 `clear_selection() -> void` — Forgets the keyboard's card selection and drops its highlight and any Ultimate preview, so a mouse gesture, a finished action or a closed prompt never leaves a…
- L64-69 `cancel_pending() -> bool` — Drops a pending card selection or Ultimate preview. Returns true when there was one to drop, so the scene can spend the key on the board rather than opening a m…
- L78-91 `handle_key(event: InputEventKey) -> bool` — Routes one key press. Returns true when the keyboard consumed it, so the scene can stop the event from reaching anything else. Escape is the board's own cancel…

Private:
- L95-102 `_settings_key`
- L105-117 `_dispatch`
- L120-141 `_card_key`
- L144-151 `_select_card`
- L154-163 `_ally_key`
- L166-180 `_ally_ultimate`
- L183-190 `_show_ultimate_callout`
- L193-196 `_hide_ultimate_callout`
- L199-205 `_play_on_hovered_ally`
- L208-213 `_try_merge`
- L216-218 `_submit`
- L221-227 `_answer_prompt`
- L230-235 `_answer_card_prompt`
- L238-246 `_answer_target_prompt`
- L249-254 `_prompt_active`
- L257-264 `_input_available`
- L267-271 `_hand_card`
- L274-278 `_ally_at`
- L281-291 `_hovered_ally`
- L294-299 `_ally_key_hint`
- L302-304 `_text_field_focused`
- L307-310 `_state`

Uses: BattleScene, Card, GameState, HotkeySettings, Unit, UnitUI
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

