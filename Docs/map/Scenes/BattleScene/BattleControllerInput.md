<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleControllerInput.gd` — `class_name BattleControllerInput` extends `RefCounted`

`532` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L143-144 `_menu_open`
- L149-154 `_handle_menu_button`
- L157-164 `_settings_button`
- L167-179 `_handle_motion`
- L182-200 `_dispatch`
- L203-215 `_confirm`
- L218-229 `_select_card`
- L232-235 `_cancel`
- L238-249 `_play_on_focused_ally`
- L252-265 `_merge`
- L268-282 `_ultimate`
- L285-304 `_navigate`
- L307-313 `_answer_prompt`
- L319-327 `_answer_card_prompt`
- L330-343 `_answer_target_prompt`
- L346-350 `_nav_delta`
- L353-359 `_step_hand`
- L364-374 `_step_ally`
- L379-383 `_highlight_hand`
- L386-388 `_lit_card`
- L391-398 `_lit_ally`
- L401-407 `_clear_glow`
- L410-418 `_unit_ui`
- L421-427 `_show_ultimate_callout`
- L430-435 `_hide_ultimate_callout`
- L438-440 `_submit`
- L443-450 `_input_available`
- L453-458 `_prompt_active`
- L461-463 `_text_field_focused`
- L466-469 `_pick_candidates`
- L472-476 `_hand`
- L479-483 `_allies`
- L486-490 `_hand_at`
- L493-497 `_ally_at`
- L500-504 `_clamp_hand`
- L507-516 `_clamp_ally`
- L519-522 `_wrap`
- L525-530 `_state`

Uses: BattleScene, Card, ControllerSettings, GameState, SkillTooltipPopup, Unit, UnitUI
Used by: GDTest/BattleControllerPlaytestTest.gd, Scenes/BattleScene/ControllerOptionBinding.gd
Loads: —

