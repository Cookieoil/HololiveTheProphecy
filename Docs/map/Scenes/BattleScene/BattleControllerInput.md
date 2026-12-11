<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleControllerInput.gd` — `class_name BattleControllerInput` extends `RefCounted`

`536` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L36 `_pending_ultimate_slot: int = -1`
- L38 `_stick_latch: String = ""`

Public API:
- L44-46 `setup(scene: BattleScene, settings: ControllerSettings) -> void` — Binds the controller to the scene that owns it and to the live bindings.
- L51-52 `bind_settings(settings: ControllerSettings) -> void` — Re-points the controller at a settings record, so a rebind lands in one place.
- L56-57 `is_selection_active() -> bool` — True when the pad is holding a card.
- L61-62 `selected_card() -> Card` — The card the pad is holding, or null.
- L66-67 `focused_card() -> Card` — The card the cursor is on in the hand, or null when the hand is empty.
- L71-72 `focused_ally() -> Unit` — The ally the cursor is on, or null when no ally is alive.
- L76-77 `glowing_ally() -> Unit` — The ally whose outline the pad is lighting right now, or null when the cue is off.
- L81-82 `area() -> Area` — The half of the board the cursor is in, for a test or a status line.
- L88-97 `clear_selection() -> void` — Forgets the pad's card selection, its cursor highlight and any Ultimate preview, so a mouse gesture, a finished action or a closed prompt never leaves a card li…
- L102-109 `cancel_pending() -> bool` — Drops a pending card selection or Ultimate preview. Returns true when there was one to drop, so the scene can spend the button on the board.
- L114-123 `handle_event(event: InputEvent) -> bool` — Routes one pad event. Returns true when the pad consumed it, so the scene can stop the event from reaching anything else.
- L128-139 `handle_button(button: JoyButton) -> bool` — Routes one pad button. Split out from `handle_event()` so a test can press a code directly, and so the motion path shares exactly one dispatch.

Private:
- L143-146 `_menu_open`
- L151-156 `_handle_menu_button`
- L159-166 `_settings_button`
- L169-181 `_handle_motion`
- L184-202 `_dispatch`
- L205-217 `_confirm`
- L220-231 `_select_card`
- L234-237 `_cancel`
- L240-251 `_play_on_focused_ally`
- L254-267 `_merge`
- L270-284 `_ultimate`
- L287-306 `_navigate`
- L309-315 `_answer_prompt`
- L321-329 `_answer_card_prompt`
- L332-345 `_answer_target_prompt`
- L348-352 `_nav_delta`
- L355-361 `_step_hand`
- L366-376 `_step_ally`
- L381-385 `_highlight_hand`
- L388-390 `_lit_card`
- L393-400 `_lit_ally`
- L403-409 `_clear_glow`
- L412-420 `_unit_ui`
- L423-429 `_show_ultimate_callout`
- L432-435 `_hide_ultimate_callout`
- L438-440 `_submit`
- L443-454 `_input_available`
- L457-462 `_prompt_active`
- L465-467 `_text_field_focused`
- L470-473 `_pick_candidates`
- L476-480 `_hand`
- L483-487 `_allies`
- L490-494 `_hand_at`
- L497-501 `_ally_at`
- L504-508 `_clamp_hand`
- L511-520 `_clamp_ally`
- L523-526 `_wrap`
- L529-534 `_state`

Uses: BattleScene, Card, ControllerSettings, GameState, RunSaveBinding, Unit, UnitUI
Used by: GDTest/BattleControllerPlaytestTest.gd, Scenes/BattleScene/ControllerOptionBinding.gd
Loads: —

