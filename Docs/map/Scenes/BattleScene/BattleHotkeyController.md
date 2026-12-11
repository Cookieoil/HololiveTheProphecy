<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleHotkeyController.gd` — `class_name BattleHotkeyController` extends `RefCounted`

`340` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L78-93 `handle_key(event: InputEventKey) -> bool` — Routes one key press. Returns true when the keyboard consumed it, so the scene can stop the event from reaching anything else. Escape is the board's own cancel…

Private:
- L97-104 `_settings_key`
- L110-120 `_bag_key`
- L123-126 `_inventory`
- L129-141 `_dispatch`
- L144-165 `_card_key`
- L168-175 `_select_card`
- L178-187 `_ally_key`
- L190-204 `_ally_ultimate`
- L207-214 `_show_ultimate_callout`
- L217-220 `_hide_ultimate_callout`
- L223-229 `_play_on_hovered_ally`
- L232-237 `_try_merge`
- L240-242 `_submit`
- L245-251 `_answer_prompt`
- L254-259 `_answer_card_prompt`
- L262-270 `_answer_target_prompt`
- L273-278 `_prompt_active`
- L281-292 `_input_available`
- L295-299 `_hand_card`
- L302-306 `_ally_at`
- L309-319 `_hovered_ally`
- L322-327 `_ally_key_hint`
- L330-332 `_text_field_focused`
- L335-338 `_state`

Uses: BattleScene, Card, GameState, HotkeySettings, InventoryBinding, RunSaveBinding, Unit, UnitUI
Used by: Scenes/BattleScene/BattleScene.gd
Loads: —

