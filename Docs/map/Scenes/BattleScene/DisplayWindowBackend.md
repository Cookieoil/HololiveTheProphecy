<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayWindowBackend.gd` — `class_name DisplayWindowBackend` extends `RefCounted`

`116` lines · [back to the map](../../../CODEBASE_MAP.md)

> Every window call one display change makes, in the one order that survives a monitor move. The order is the reason this is a class and not four lines inside the…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `HEADLESS_DRIVER: String = "headless"`

Public API:
- L23-24 `is_headless() -> bool` — Whether the engine is running without a display. A headless runner pins a 1280x720 window and a fixed frame delta, and a record that resized it would make two r…
- L28-29 `screen_count() -> int` — How many monitors the display reports, never less than one.
- L34-38 `usable_rects() -> Array[Rect2i]` — The usable area of every monitor - the screen minus the taskbar and any panels - so a plan can keep the window inside it instead of under it.
- L42-43 `current_screen() -> int` — The monitor the window is on right now.
- L47-51 `is_fullscreen() -> bool` — Whether the window is currently covering its monitor.
- L57-58 `effective_screen(index: int) -> int` — The monitor a saved index really means. A record written on a two-monitor desktop can name a monitor this machine does not have - the second screen was unplugge…
- L62-63 `apply_for(record: GraphicsSettings) -> void` — Reads the display, works out the plan and applies it in one step.
- L67-78 `apply(plan: DisplayModePlan) -> void` — Applies one plan, in the order a multi-monitor machine needs.
- L82-86 `set_mode(fullscreen: bool) -> void` — Turns fullscreen on or off for the window.
- L90-91 `set_screen(screen: int) -> void` — Sends the window to a monitor. Only honoured while the window is windowed.
- L95-96 `set_size(size: Vector2i) -> void` — Sets the windowed size, in pixels.
- L100-101 `set_position(position: Vector2i) -> void` — Puts the window's top-left corner at a point on the desktop.
- L105-106 `set_resizable(resizable: bool) -> void` — Lets the border resize the window, or takes that away.

Private:
- L111-114 `_usable_rect`

Uses: DisplayModePlan, GraphicsSettings
Used by: GDTest/DisplayOptionBindingTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

