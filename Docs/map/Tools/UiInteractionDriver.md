<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/UiInteractionDriver.gd` — `class_name UiInteractionDriver` extends `RefCounted`

`275` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L88-90 `hover_at(position: Vector2) -> Control` — Moves the pointer to `position` and returns the control that received it.
- L95-98 `hover_control(control: Control) -> Control` — Moves the pointer onto `control` and returns what received it, so a tooltip can be checked for stealing its own hover.
- L104-125 `interactable(control: Control) -> Dictionary` — Can a player actually reach `control` with the pointer? Returns `{ok, reason, hit}`: `ok` is false and `reason` names the blocker when a backdrop, a collapsed l…
- L130-135 `click_control(control: Control) -> Dictionary` — Reaches `control` with a real click when nothing blocks it. Returns the same report `interactable()` would, so a failed click explains itself.
- L140-146 `drag_between(from_position: Vector2, to_position: Vector2) -> void` — Drags the pointer from one position to another with the left button held, so Godot runs its own `_get_drag_data` / `_can_drop_data` / `_drop_data` lifecycle.
- L151-156 `drag_control_to(source: Control, target: Control) -> Dictionary` — Drags `source` onto `target`. The returned report describes the *source*, because a drag that never starts is otherwise invisible: the caller then asserts on th…
- L161-162 `is_dragging() -> bool` — True while Godot is mid-drag. A drag left open is how a card ends up stuck to the cursor after the player lets go.
- L168-178 `audit_interactables(root: Node) -> Array[Dictionary]` — Every interactive control under `root`, each with whether a pointer can reach it. This is the "what can I click here" map, and it turns a silent occlusion into…

Private:
- L182-185 `_hovered`
- L188-195 `_motion`
- L198-207 `_button`
- L210-215 `_key`
- L218-232 `_push`
- L235-236 `_report`
- L239-246 `_describe`
- L249-252 `_path_of`
- L255-267 `_interactive_controls`
- L270-273 `_is_interactive`

Uses: CardUI, MoxieOrbUI, UnitUI
Used by: GDTest/UiInteractionTest.gd, Tools/PlaytestRunner.gd
Loads: —

