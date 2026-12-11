<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleControllerInput.gd` — `class_name BattleControllerInput` extends `RefCounted`

`541` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L151-161 `_handle_menu_button`
- L164-171 `_settings_button`
- L174-186 `_handle_motion`
- L189-207 `_dispatch`
- L210-222 `_confirm`
- L225-236 `_select_card`
- L239-242 `_cancel`
- L245-256 `_play_on_focused_ally`
- L259-272 `_merge`
- L275-289 `_ultimate`
- L292-311 `_navigate`
- L314-320 `_answer_prompt`
- L326-334 `_answer_card_prompt`
- L337-350 `_answer_target_prompt`
- L353-357 `_nav_delta`
- L360-366 `_step_hand`
- L371-381 `_step_ally`
- L386-390 `_highlight_hand`
- L393-395 `_lit_card`
- L398-405 `_lit_ally`
- L408-414 `_clear_glow`
- L417-425 `_unit_ui`
- L428-434 `_show_ultimate_callout`
- L437-440 `_hide_ultimate_callout`
- L443-445 `_submit`
- L448-459 `_input_available`
- L462-467 `_prompt_active`
- L470-472 `_text_field_focused`
- L475-478 `_pick_candidates`
- L481-485 `_hand`
- L488-492 `_allies`
- L495-499 `_hand_at`
- L502-506 `_ally_at`
- L509-513 `_clamp_hand`
- L516-525 `_clamp_ally`
- L528-531 `_wrap`
- L534-539 `_state`

Uses: BattleScene, Card, ControllerSettings, GameState, RunSaveBinding, Unit, UnitUI
Used by: GDTest/BattleControllerPlaytestTest.gd, Scenes/BattleScene/ControllerOptionBinding.gd
Loads: —

