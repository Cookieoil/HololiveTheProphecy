<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleHotkeyController.gd` — `class_name BattleHotkeyController` extends `RefCounted`

`273` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L50-56 `clear_selection() -> void` — Forgets the keyboard's card selection and drops its highlight, so a mouse gesture, a finished action or a closed prompt never leaves a card lit.
- L61-68 `handle_key(event: InputEventKey) -> bool` — Routes one key press. Returns true when the keyboard consumed it, so the scene can stop the event from reaching anything else.

Private:
- L72-88 `_dispatch`
- L91-106 `_card_key`
- L109-116 `_select_card`
- L119-128 `_ally_key`
- L131-145 `_ally_ultimate`
- L148-155 `_show_ultimate_callout`
- L158-164 `_play_on_hovered_ally`
- L167-172 `_try_merge`
- L175-177 `_submit`
- L180-186 `_answer_prompt`
- L189-194 `_answer_card_prompt`
- L197-205 `_answer_target_prompt`
- L208-213 `_prompt_active`
- L216-223 `_input_available`
- L226-230 `_hand_card`
- L233-237 `_ally_at`
- L240-250 `_hovered_ally`
- L253-258 `_ally_key_hint`
- L261-263 `_text_field_focused`
- L266-269 `_state`

Uses: BattleScene, Card, GameState, HotkeySettings, Unit, UnitUI
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

