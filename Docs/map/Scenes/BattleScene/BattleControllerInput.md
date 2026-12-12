<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleControllerInput.gd` — `class_name BattleControllerInput` extends `RefCounted`

`525` lines · [back to the map](../../../CODEBASE_MAP.md)

> Turns a gamepad press into a battle decision, and keeps the pad's own board cursor. The mirror image of Scenes/BattleScene/BattleHotkeyController.gd: every deci…

Sections: Enums · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L24 `enum Area` = HAND, ALLY

State:
- L28 `_scene: BattleScene`
- L29 `_settings: ControllerSettings`
- L30 `_area: Area = Area.HAND`
- L31 `_hand_index: int = 0`
- L32 `_ally_index: int = 0`
- L33 `_selected_card: Card`
- L34 `_glowing: Unit`
- L35 `_pending_ultimate_slot: int = -1`
- L36 `_stick_latch: String = ""`

Public API:
- L42-44 `setup(scene: BattleScene, settings: ControllerSettings) -> void` — Binds the controller to the scene that owns it and to the live bindings.
- L49-50 `bind_settings(settings: ControllerSettings) -> void` — Re-points the controller at a settings record, so a rebind lands in one place.
- L54-55 `is_selection_active() -> bool` — True when the pad is holding a card.
- L59-60 `selected_card() -> Card` — The card the pad is holding, or null.
- L64-65 `focused_card() -> Card` — The card the cursor is on in the hand, or null when the hand is empty.
- L69-70 `focused_ally() -> Unit` — The ally the cursor is on, or null when no ally is alive.
- L74-75 `glowing_ally() -> Unit` — The ally whose outline the pad is lighting right now, or null when the cue is off.
- L79-80 `area() -> Area` — The half of the board the cursor is in, for a test or a status line.
- L86-95 `clear_selection() -> void` — Forgets the pad's card selection, its cursor highlight and any Ultimate preview, so a mouse gesture, a finished action or a closed prompt never leaves a card li…
- L100-107 `cancel_pending() -> bool` — Drops a pending card selection or Ultimate preview. Returns true when there was one to drop, so the scene can spend the button on the board.
- L112-121 `handle_event(event: InputEvent) -> bool` — Routes one pad event. Returns true when the pad consumed it, so the scene can stop the event from reaching anything else.
- L126-137 `handle_button(button: JoyButton) -> bool` — Routes one pad button. Split out from `handle_event()` so a test can press a code directly, and so the motion path shares exactly one dispatch.

Private:
- L141-144 `_menu_open`
- L148-157 `_handle_menu_button`
- L160-167 `_settings_button`
- L170-181 `_handle_motion`
- L184-202 `_dispatch`
- L205-217 `_confirm`
- L220-231 `_select_card`
- L234-237 `_cancel`
- L240-251 `_play_on_focused_ally`
- L254-267 `_merge`
- L270-284 `_ultimate`
- L287-304 `_navigate`
- L307-313 `_answer_prompt`
- L316-324 `_answer_card_prompt`
- L327-340 `_answer_target_prompt`
- L343-347 `_nav_delta`
- L350-356 `_step_hand`
- L359-369 `_step_ally`
- L372-376 `_highlight_hand`
- L379-381 `_lit_card`
- L384-391 `_lit_ally`
- L394-400 `_clear_glow`
- L403-411 `_unit_ui`
- L414-420 `_show_ultimate_callout`
- L423-426 `_hide_ultimate_callout`
- L429-431 `_submit`
- L434-443 `_input_available`
- L446-451 `_prompt_active`
- L454-456 `_text_field_focused`
- L459-462 `_pick_candidates`
- L465-469 `_hand`
- L472-476 `_allies`
- L479-483 `_hand_at`
- L486-490 `_ally_at`
- L493-497 `_clamp_hand`
- L500-509 `_clamp_ally`
- L512-515 `_wrap`
- L518-523 `_state`

Uses: BattleScene, Card, ControllerSettings, GameState, RunSaveBinding, Unit, UnitUI
Used by: GDTest/BattleControllerPlaytestTest.gd, Scenes/BattleScene/ControllerOptionBinding.gd
Loads: —

