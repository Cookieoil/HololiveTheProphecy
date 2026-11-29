<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/BattleControllerInput.gd` — `class_name BattleControllerInput` extends `RefCounted`

`524` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L76-77 `area() -> Area` — The half of the board the cursor is in, for a test or a status line.
- L83-92 `clear_selection() -> void` — Forgets the pad's card selection, its cursor highlight and any Ultimate preview, so a mouse gesture, a finished action or a closed prompt never leaves a card li…
- L97-104 `cancel_pending() -> bool` — Drops a pending card selection or Ultimate preview. Returns true when there was one to drop, so the scene can spend the button on the board.
- L109-118 `handle_event(event: InputEvent) -> bool` — Routes one pad event. Returns true when the pad consumed it, so the scene can stop the event from reaching anything else.
- L123-134 `handle_button(button: JoyButton) -> bool` — Routes one pad button. Split out from `handle_event()` so a test can press a code directly, and so the motion path shares exactly one dispatch.

Private:
- L138-139 `_menu_open`
- L144-149 `_handle_menu_button`
- L152-159 `_settings_button`
- L162-174 `_handle_motion`
- L177-195 `_dispatch`
- L198-210 `_confirm`
- L213-224 `_select_card`
- L227-230 `_cancel`
- L233-244 `_play_on_focused_ally`
- L247-260 `_merge`
- L263-277 `_ultimate`
- L280-296 `_navigate`
- L299-305 `_answer_prompt`
- L311-319 `_answer_card_prompt`
- L322-335 `_answer_target_prompt`
- L338-342 `_nav_delta`
- L345-351 `_step_hand`
- L356-366 `_step_ally`
- L371-375 `_highlight_hand`
- L378-380 `_lit_card`
- L383-390 `_lit_ally`
- L393-399 `_clear_glow`
- L402-410 `_unit_ui`
- L413-419 `_show_ultimate_callout`
- L422-427 `_hide_ultimate_callout`
- L430-432 `_submit`
- L435-442 `_input_available`
- L445-450 `_prompt_active`
- L453-455 `_text_field_focused`
- L458-461 `_pick_candidates`
- L464-468 `_hand`
- L471-475 `_allies`
- L478-482 `_hand_at`
- L485-489 `_ally_at`
- L492-496 `_clamp_hand`
- L499-508 `_clamp_ally`
- L511-514 `_wrap`
- L517-522 `_state`

Uses: BattleScene, Card, ControllerSettings, GameState, SkillTooltipPopup, Unit, UnitUI
Used by: GDTest/BattleControllerPlaytestTest.gd, Scenes/BattleScene/ControllerOptionBinding.gd
Loads: —

