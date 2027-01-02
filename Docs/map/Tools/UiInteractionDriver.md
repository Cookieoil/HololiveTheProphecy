<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/UiInteractionDriver.gd` — `class_name UiInteractionDriver` extends `RefCounted`

`544` lines · [back to the map](../../CODEBASE_MAP.md)

> Drives a live UI with real pointer and keyboard events and reports what actually received them. Synthetic input is the only way to catch what a method-call test…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L25 `DRAG_STEPS: int = 8` — Steps a drag is broken into. Godot only starts a drag once the pointer has moved past the engine's own drag threshold, so a single jump never starts one.
- L28 `MIN_TARGET_SIZE: float = 2.0` — Smallest hit box a pointer can reliably land on, in pixels. Anything smaller is a collapsed container rather than a target.

State:
- L33 `viewport: Viewport` — The viewport every event is delivered to: the one the UI is actually mounted on.
- L37 `_button_mask: int = 0`
- L38 `_last_position: Vector2 = Vector2.ZERO`
- L39 `_trace: Array[Dictionary] = []`

Public API:
- L44-47 `static for_scene(node: Node) -> UiInteractionDriver` — A driver bound to the viewport `node` is mounted on.
- L51-52 `static report_ok(report: Dictionary) -> bool` — True when `interactable()` found nothing between the pointer and the control.
- L56-60 `static report_reason(report: Dictionary) -> String` — Why a control could not be reached, in one line, or an empty string when it could.
- L65-66 `entries() -> Array[Dictionary]` — Every event pushed, in order, with the control it landed on: the trace a bug report needs to see which node actually swallowed a click.
- L72-94 `static shifted_keycode(physical: Key) -> Key` — The code a US keyboard reports for `physical` while Shift is held: `Shift+1` arrives as `KEY_EXCLAM`. Letters report the same `keycode` shifted or not, so every…
- L98-99 `move_to(position: Vector2) -> void` — Moves the pointer to `position`.
- L103-106 `click_at(position: Vector2) -> void` — Clicks the left mouse button at `position`.
- L110-112 `press_key(keycode: Key) -> void` — Presses and releases `keycode`, the way a hotkey is tested.
- L120-122 `press_physical_key(physical: Key, shift_held: bool = false) -> void` — Presses and releases a chord exactly as a physical keyboard sends it: the `keycode` is the character the layout produces while `physical_keycode` stays the key…
- L128-130 `press_joy_button(button: JoyButton, device: int = 0) -> void` — Presses and releases a controller button, the way a pad reports it. The event is pushed through the same viewport as a click, so a pad binding is proven by the…
- L136-137 `move_joy_axis(axis: JoyAxis, value: float, device: int = 0) -> void` — Pushes one axis motion, so a stick push or its return to centre is driven with a real event. A stick that never reports its rest position leaves a held directio…
- L142-144 `press_button_at(button: MouseButton, position: Vector2) -> void` — Presses `button` at `position`, for a gesture the left-button helpers do not cover: a right-click that must do nothing, or a drag held with another button.
- L148-149 `release_button_at(button: MouseButton, position: Vector2) -> void` — Releases a button pressed with `press_button_at()`.
- L155-157 `press_touch(position: Vector2, index: int = 0) -> void` — Puts a finger down at `position`, the way a touchscreen reports it. No hover precedes a touch, so the gestures that have to survive one - a long press that pins…
- L161-162 `release_touch(position: Vector2, index: int = 0) -> void` — Lifts the finger put down with `press_touch()`.
- L166-168 `hover_at(position: Vector2) -> Control` — Moves the pointer to `position` and returns the control that received it.
- L173-176 `hover_control(control: Control) -> Control` — Moves the pointer onto `control` and returns what received it, so a tooltip can be checked for stealing its own hover.
- L187-210 `interactable(control: Control) -> Dictionary` — Can a player actually reach `control` with the pointer? Returns `{ok, reason, hit}`: `ok` is false and `reason` names the blocker when a backdrop, a collapsed l…
- L215-220 `click_control(control: Control) -> Dictionary` — Reaches `control` with a real click when nothing blocks it. Returns the same report `interactable()` would, so a failed click explains itself.
- L226-231 `double_click_at(position: Vector2) -> void` — Double-clicks the left button at `position`. The second press carries the engine's `double_click` flag, which `push_input` never sets on its own: the flag is wh…
- L235-240 `double_click_control(control: Control) -> Dictionary` — Double-clicks `control` when nothing blocks it. Returns the same report as `interactable()`.
- L246-253 `reach_options(bar_button: Control, menu_row: Control, menu_open: bool) -> Dictionary` — Reaches the options window from wherever the board is: the pause menu may already be up from the previous step, in which case its own row is the next press a pl…
- L258-260 `drag_between(from_position: Vector2, to_position: Vector2) -> void` — Drags the pointer from one position to another with the left button held, so Godot runs its own `_get_drag_data` / `_can_drop_data` / `_drop_data` lifecycle.
- L265-270 `drag_control_to(source: Control, target: Control) -> Dictionary` — Drags `source` onto `target`. The returned report describes the *source*, because a drag that never starts is otherwise invisible: the caller then asserts on th…
- L277-284 `drag_control_by(handle: Control, delta: Vector2, grab_ratio: float = 0.25) -> Dictionary` — Drags a floating panel by its own drag handle - a header bar - the way a player pushes a window clear of what they are looking at. `grab_ratio` picks the point…
- L290-300 `drag_slider_to(slider: Range, ratio: float) -> Dictionary` — Drags a slider's grabber to `ratio` (0.0 to 1.0) along its track, the way a player scrubs a volume. The value has to come from the drag, so a slider that ignore…
- L306-322 `click_tab(tabs: TabContainer, title: String) -> Dictionary` — Clicks a tab header on `tabs`, the way a player switches pages. `show_tab()` is the scripted seam `Tools/SnapshotRunner.gd` uses; this is the click a player act…
- L330-337 `begin_drag(source: Control, target: Control, via: Array[Vector2] = []) -> Dictionary` — Presses on `source`, drags onto `target` and leaves the button held, so a caller can look at what a mid-drag hover produced - a preview tooltip, a lit drop targ…
- L341-342 `end_drag(position: Vector2) -> void` — Releases a drag started with `begin_drag()`, at the point the player let go.
- L347-348 `is_dragging() -> bool` — True while Godot is mid-drag. A drag left open is how a card ends up stuck to the cursor after the player lets go.
- L354-364 `audit_interactables(root: Node) -> Array[Dictionary]` — Every interactive control under `root`, each with whether a pointer can reach it. This is the "what can I click here" map, and it turns a silent occlusion into…

Private:
- L369-372 `_hovered`
- L375-384 `_press_and_move`
- L387-390 `_drag_leg`
- L393-397 `_point_across`
- L400-404 `_range_ratio`
- L407-411 `_tab_index`
- L414-421 `_motion`
- L424-433 `_button`
- L436-441 `_touch`
- L445-446 `_move_pointer`
- L449-454 `_key`
- L457-463 `_physical_key`
- L466-472 `_joy_button`
- L475-480 `_joy_axis`
- L483-491 `_push`
- L494-495 `_report`
- L498-503 `_describe`
- L506-509 `_path_of`
- L512-524 `_interactive_controls`
- L527-534 `_is_disabled`
- L537-542 `_is_interactive`

Uses: CardUI, MoxieOrbUI, UnitUI
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleSceneSoakTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/ConvertButtonTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/MoxieOrbHoverTest.gd, GDTest/PauseMenuPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SettingsChromePlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TopBarHoverPopTest.gd, GDTest/UiInteractionTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

