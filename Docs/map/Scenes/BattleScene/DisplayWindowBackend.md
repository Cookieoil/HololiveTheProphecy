<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayWindowBackend.gd` — `class_name DisplayWindowBackend` extends `RefCounted`

`238` lines · [back to the map](../../../CODEBASE_MAP.md)

> Every window call one display change makes, in the one order that survives a monitor move. The order is the reason this is a class and not four lines inside the…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `HEADLESS_DRIVER: String = "headless"`

Public API:
- L23-24 `is_headless() -> bool` — Whether the engine is running without a display. A headless runner pins a 1280x720 window and a fixed frame delta, and a record that resized it would make two r…
- L34-35 `is_embedded() -> bool` — Whether the game is running inside the editor's embedded game window. The engine refuses every window call there - the log fills with `Embedded window can't be…
- L41-42 `can_move_window() -> bool` — Whether the window can be moved, resized or sent to another monitor at all. A headless runner pins its own window and the embedded game window refuses the calls…
- L46-47 `screen_count() -> int` — How many monitors the display reports, never less than one.
- L53-56 `primary_screen() -> int` — The monitor the OS calls primary. A record that names "the primary monitor" is resolved against this, so the game opens where the player's own desktop starts in…
- L61-65 `usable_rects() -> Array[Rect2i]` — The usable area of every monitor - the screen minus the taskbar and any panels - so a plan can keep the window inside it instead of under it.
- L71-74 `usable_rect(screen: int) -> Rect2i` — The usable area of one monitor. The debug tools and a resync after a monitor hop need one monitor's rect rather than the whole list, so this is the primitive `u…
- L78-81 `screen_size(screen: int) -> Vector2i` — The size of one monitor, in pixels.
- L87-90 `screen_scale(screen: int) -> float` — The OS scale factor of one monitor: 1.0 at 100%, 1.5 at 150%. A window dragged from a 150% monitor onto a 100% one is resized under it, which is why the canvas…
- L94-97 `window_size() -> Vector2i` — The window's current size, in pixels.
- L101-104 `window_position() -> Vector2i` — The window's top-left corner on the desktop.
- L109-110 `current_screen() -> int` — The monitor the window is on right now. A headless runner reports -1 (there is no window), which reads as the first monitor rather than as an index nothing can…
- L114-118 `is_fullscreen() -> bool` — Whether the window is currently covering its monitor.
- L124-125 `effective_screen(index: int) -> int` — The monitor a saved index really means. A record written on a two-monitor desktop can name a monitor this machine does not have - the second screen was unplugge…
- L129-132 `apply_for(record: GraphicsSettings) -> void` — Reads the display, works out the plan and applies it in one step.
- L141-154 `apply(plan: DisplayModePlan) -> void` — Applies one plan in the order a multi-monitor machine needs: a plan that leaves fullscreen or changes monitor comes down first, is sized and placed inside its t…
- L160-168 `set_mode(fullscreen: bool) -> void` — Turns fullscreen on or off for the window. A mode the window already has is not written again: it would be the only change a redundant plan made, and one displa…
- L172-175 `set_screen(screen: int) -> void` — Sends the window to a monitor. Only honoured while the window is windowed.
- L179-182 `set_size(size: Vector2i) -> void` — Sets the windowed size, in pixels.
- L186-189 `set_position(position: Vector2i) -> void` — Puts the window's top-left corner at a point on the desktop.
- L193-196 `set_resizable(resizable: bool) -> void` — Lets the border resize the window, or takes that away.
- L204-207 `set_content_aspect(window: Window, aspect: String) -> void` — How the canvas letterboxes inside the window: `keep` letterboxes the design frame, `expand` fills whatever shape the window has. This is a property of the Windo…
- L212-215 `set_ui_scale(window: Window, factor: float) -> void` — How much the UI scale multiplies the canvas. Applied here rather than at the call site so every window write this game makes is one of the calls on this class.
- L220-223 `set_oversampling(window: Window, factor: float) -> void` — Forces the font oversampling factor. Zero restores the automatic one, which is the canvas scale the engine has measured - the value a tester wants to compare ag…

Private:
- L230-236 `_pull_inside`

Uses: DisplayModePlan, GraphicsSettings
Used by: GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

