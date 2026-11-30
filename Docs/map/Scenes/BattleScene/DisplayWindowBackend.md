<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayWindowBackend.gd` — `class_name DisplayWindowBackend` extends `RefCounted`

`174` lines · [back to the map](../../../CODEBASE_MAP.md)

> Every window call one display change makes, in the one order that survives a monitor move. The order is the reason this is a class and not four lines inside the…

Sections: Constants · Public Methods

Constants:
- L16 `HEADLESS_DRIVER: String = "headless"`

Public API:
- L23-24 `is_headless() -> bool` — Whether the engine is running without a display. A headless runner pins a 1280x720 window and a fixed frame delta, and a record that resized it would make two r…
- L28-29 `screen_count() -> int` — How many monitors the display reports, never less than one.
- L34-38 `usable_rects() -> Array[Rect2i]` — The usable area of every monitor - the screen minus the taskbar and any panels - so a plan can keep the window inside it instead of under it.
- L44-47 `usable_rect(screen: int) -> Rect2i` — The usable area of one monitor. The debug tools and a resync after a monitor hop need one monitor's rect rather than the whole list, so this is the primitive `u…
- L51-54 `screen_size(screen: int) -> Vector2i` — The size of one monitor, in pixels.
- L60-63 `screen_scale(screen: int) -> float` — The OS scale factor of one monitor: 1.0 at 100%, 1.5 at 150%. A window dragged from a 150% monitor onto a 100% one is resized under it, which is why the canvas…
- L67-70 `window_size() -> Vector2i` — The window's current size, in pixels.
- L74-77 `window_position() -> Vector2i` — The window's top-left corner on the desktop.
- L81-82 `current_screen() -> int` — The monitor the window is on right now.
- L86-90 `is_fullscreen() -> bool` — Whether the window is currently covering its monitor.
- L96-97 `effective_screen(index: int) -> int` — The monitor a saved index really means. A record written on a two-monitor desktop can name a monitor this machine does not have - the second screen was unplugge…
- L101-102 `apply_for(record: GraphicsSettings) -> void` — Reads the display, works out the plan and applies it in one step.
- L106-117 `apply(plan: DisplayModePlan) -> void` — Applies one plan, in the order a multi-monitor machine needs.
- L121-125 `set_mode(fullscreen: bool) -> void` — Turns fullscreen on or off for the window.
- L129-130 `set_screen(screen: int) -> void` — Sends the window to a monitor. Only honoured while the window is windowed.
- L134-135 `set_size(size: Vector2i) -> void` — Sets the windowed size, in pixels.
- L139-140 `set_position(position: Vector2i) -> void` — Puts the window's top-left corner at a point on the desktop.
- L144-145 `set_resizable(resizable: bool) -> void` — Lets the border resize the window, or takes that away.
- L153-156 `set_content_aspect(window: Window, aspect: String) -> void` — How the canvas letterboxes inside the window: `keep` letterboxes the design frame, `expand` fills whatever shape the window has. This is a property of the Windo…
- L161-164 `set_ui_scale(window: Window, factor: float) -> void` — How much the UI scale multiplies the canvas. Applied here rather than at the call site so every window write this game makes is one of the calls on this class.
- L169-172 `set_oversampling(window: Window, factor: float) -> void` — Forces the font oversampling factor. Zero restores the automatic one, which is the canvas scale the engine has measured - the value a tester wants to compare ag…

Uses: DisplayModePlan, GraphicsSettings
Used by: GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

