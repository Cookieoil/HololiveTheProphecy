<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/UiInteractionDriver.gd` — `class_name UiInteractionDriver` extends `RefCounted`

`385` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L70-71 `move_to(position: Vector2) -> void` — Moves the pointer to `position`.
- L75-78 `click_at(position: Vector2) -> void` — Clicks the left mouse button at `position`.
- L82-84 `press_key(keycode: Key) -> void` — Presses and releases `keycode`, the way a hotkey is tested.
- L89-91 `press_button_at(button: MouseButton, position: Vector2) -> void` — Presses `button` at `position`, for a gesture the left-button helpers do not cover: a right-click that must do nothing, or a drag held with another button.
- L95-96 `release_button_at(button: MouseButton, position: Vector2) -> void` — Releases a button pressed with `press_button_at()`.
- L100-102 `hover_at(position: Vector2) -> Control` — Moves the pointer to `position` and returns the control that received it.
- L107-110 `hover_control(control: Control) -> Control` — Moves the pointer onto `control` and returns what received it, so a tooltip can be checked for stealing its own hover.
- L116-137 `interactable(control: Control) -> Dictionary` — Can a player actually reach `control` with the pointer? Returns `{ok, reason, hit}`: `ok` is false and `reason` names the blocker when a backdrop, a collapsed l…
- L142-147 `click_control(control: Control) -> Dictionary` — Reaches `control` with a real click when nothing blocks it. Returns the same report `interactable()` would, so a failed click explains itself.
- L152-154 `drag_between(from_position: Vector2, to_position: Vector2) -> void` — Drags the pointer from one position to another with the left button held, so Godot runs its own `_get_drag_data` / `_can_drop_data` / `_drop_data` lifecycle.
- L159-164 `drag_control_to(source: Control, target: Control) -> Dictionary` — Drags `source` onto `target`. The returned report describes the *source*, because a drag that never starts is otherwise invisible: the caller then asserts on th…
- L171-178 `drag_control_by(handle: Control, delta: Vector2, grab_ratio: float = 0.25) -> Dictionary` — Drags a floating panel by its own drag handle - a header bar - the way a player pushes a window clear of what they are looking at. `grab_ratio` picks the point…
- L184-194 `drag_slider_to(slider: Range, ratio: float) -> Dictionary` — Drags a slider's grabber to `ratio` (0.0 to 1.0) along its track, the way a player scrubs a volume. The value has to come from the drag, so a slider that ignore…
- L200-216 `click_tab(tabs: TabContainer, title: String) -> Dictionary` — Clicks a tab header on `tabs`, the way a player switches pages. `show_tab()` is the scripted seam `Tools/SnapshotRunner.gd` uses; this is the click a player act…
- L222-229 `begin_drag(source: Control, target: Control) -> Dictionary` — Presses on `source`, drags onto `target` and leaves the button held, so a caller can look at what a mid-drag hover produced - a preview tooltip, a lit drop targ…
- L233-234 `end_drag(position: Vector2) -> void` — Releases a drag started with `begin_drag()`, at the point the player let go.
- L239-240 `is_dragging() -> bool` — True while Godot is mid-drag. A drag left open is how a card ends up stuck to the cursor after the player lets go.
- L246-256 `audit_interactables(root: Node) -> Array[Dictionary]` — Every interactive control under `root`, each with whether a pointer can reach it. This is the "what can I click here" map, and it turns a silent occlusion into…

Private:
- L260-263 `_hovered`
- L266-271 `_press_and_move`
- L274-278 `_point_across`
- L281-285 `_range_ratio`
- L288-292 `_tab_index`
- L295-302 `_motion`
- L305-314 `_button`
- L317-322 `_key`
- L325-342 `_push`
- L345-346 `_report`
- L349-356 `_describe`
- L359-362 `_path_of`
- L365-377 `_interactive_controls`
- L380-383 `_is_interactive`

Uses: CardUI, MoxieOrbUI, UnitUI
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/UiInteractionTest.gd, Tools/PlaytestRunner.gd
Loads: —

