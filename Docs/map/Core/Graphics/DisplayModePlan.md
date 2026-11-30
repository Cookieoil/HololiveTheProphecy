<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Graphics/DisplayModePlan.gd` — `class_name DisplayModePlan` extends `RefCounted`

`81` lines · [back to the map](../../../CODEBASE_MAP.md)

> The window one display record asks for, worked out against the monitors this machine actually has: which monitor, whether it is covered, how big the window is a…

Sections: Public Variables · Public Methods · Private Methods

State:
- L20 `screen: int = 0` — The monitor the window belongs on, clamped to one that exists.
- L22 `fullscreen: bool = false` — Whether the window covers it.
- L24 `size: Vector2i = Vector2i.ZERO` — The windowed size, clamped to fit the monitor it opens on.
- L26 `position: Vector2i = Vector2i.ZERO` — Where the window is centred. Only meaningful when `has_position` is true.
- L30 `has_position: bool = false` — Whether this plan has an opinion about where the window sits. It does when the display could describe the monitor and the window is changing shape - a window th…
- L32 `resizable: bool = true` — Whether the border may resize the window.
- L34 `needs_windowed_hop: bool = false` — True when the window has to drop to windowed before it can change monitor.

Public API:
- L42-62 `static of(record: GraphicsSettings, usable_rects: Array[Rect2i], current_fullscreen: bool, current_screen: int) -> DisplayModePlan` — The window one record asks for. `usable_rects` is one entry per attached monitor, in the order the display reports them, so the monitor, the size and the positi…

Private:
- L67-70 `_rect_at`
- L75-79 `_fit_in`

Uses: GraphicsSettings
Used by: GDTest/DisplayModePlanTest.gd, Scenes/BattleScene/DisplayWindowBackend.gd
Loads: —

