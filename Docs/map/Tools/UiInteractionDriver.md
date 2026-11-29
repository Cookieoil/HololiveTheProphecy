<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/UiInteractionDriver.gd` — `class_name UiInteractionDriver` extends `RefCounted`

`432` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L127-129 `press_button_at(button: MouseButton, position: Vector2) -> void` — Presses `button` at `position`, for a gesture the left-button helpers do not cover: a right-click that must do nothing, or a drag held with another button.
- L133-134 `release_button_at(button: MouseButton, position: Vector2) -> void` — Releases a button pressed with `press_button_at()`.
- L138-140 `hover_at(position: Vector2) -> Control` — Moves the pointer to `position` and returns the control that received it.
- L145-148 `hover_control(control: Control) -> Control` — Moves the pointer onto `control` and returns what received it, so a tooltip can be checked for stealing its own hover.
- L154-175 `interactable(control: Control) -> Dictionary` — Can a player actually reach `control` with the pointer? Returns `{ok, reason, hit}`: `ok` is false and `reason` names the blocker when a backdrop, a collapsed l…
- L180-185 `click_control(control: Control) -> Dictionary` — Reaches `control` with a real click when nothing blocks it. Returns the same report `interactable()` would, so a failed click explains itself.
- L190-192 `drag_between(from_position: Vector2, to_position: Vector2) -> void` — Drags the pointer from one position to another with the left button held, so Godot runs its own `_get_drag_data` / `_can_drop_data` / `_drop_data` lifecycle.
- L197-202 `drag_control_to(source: Control, target: Control) -> Dictionary` — Drags `source` onto `target`. The returned report describes the *source*, because a drag that never starts is otherwise invisible: the caller then asserts on th…
- L209-216 `drag_control_by(handle: Control, delta: Vector2, grab_ratio: float = 0.25) -> Dictionary` — Drags a floating panel by its own drag handle - a header bar - the way a player pushes a window clear of what they are looking at. `grab_ratio` picks the point…
- L222-232 `drag_slider_to(slider: Range, ratio: float) -> Dictionary` — Drags a slider's grabber to `ratio` (0.0 to 1.0) along its track, the way a player scrubs a volume. The value has to come from the drag, so a slider that ignore…
- L238-254 `click_tab(tabs: TabContainer, title: String) -> Dictionary` — Clicks a tab header on `tabs`, the way a player switches pages. `show_tab()` is the scripted seam `Tools/SnapshotRunner.gd` uses; this is the click a player act…
- L260-267 `begin_drag(source: Control, target: Control) -> Dictionary` — Presses on `source`, drags onto `target` and leaves the button held, so a caller can look at what a mid-drag hover produced - a preview tooltip, a lit drop targ…
- L271-272 `end_drag(position: Vector2) -> void` — Releases a drag started with `begin_drag()`, at the point the player let go.
- L277-278 `is_dragging() -> bool` — True while Godot is mid-drag. A drag left open is how a card ends up stuck to the cursor after the player lets go.
- L284-294 `audit_interactables(root: Node) -> Array[Dictionary]` — Every interactive control under `root`, each with whether a pointer can reach it. This is the "what can I click here" map, and it turns a silent occlusion into…

Private:
- L298-301 `_hovered`
- L304-309 `_press_and_move`
- L312-316 `_point_across`
- L319-323 `_range_ratio`
- L326-330 `_tab_index`
- L333-340 `_motion`
- L343-352 `_button`
- L355-360 `_key`
- L363-369 `_physical_key`
- L372-389 `_push`
- L392-393 `_report`
- L396-403 `_describe`
- L406-409 `_path_of`
- L412-424 `_interactive_controls`
- L427-430 `_is_interactive`

Uses: CardUI, MoxieOrbUI, UnitUI
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/UiInteractionTest.gd, Tools/PlaytestRunner.gd
Loads: —

