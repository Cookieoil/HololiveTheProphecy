<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Graphics/DisplayModePlan.gd` — `class_name DisplayModePlan` extends `RefCounted`

`178` lines · [back to the map](../../../CODEBASE_MAP.md)

> The window one display record asks for, worked out against the monitors this machine actually has: which monitor, whether it is covered, how big the window is,…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L31 `ASPECT_KEEP: String = "keep"` — The canvas modes a record can ask for. A fixed ratio letterboxes the design frame; only "Unconstrained" asks the canvas to fill whatever shape the window happen…
- L32 `ASPECT_EXPAND: String = "expand"`
- L34 `PORTRAIT_RATIO: float = 9.0 / 16.0` — Width over height of the screen-shaped panel the debug tools reproduce: a phone held up.

State:
- L39 `screen: int = 0` — The monitor the window belongs on, clamped to one that exists.
- L41 `fullscreen: bool = false` — Whether the window covers it.
- L43 `size: Vector2i = Vector2i.ZERO` — The windowed size, clamped to fit the monitor it opens on.
- L45 `position: Vector2i = Vector2i.ZERO` — Where the window is centred. Only meaningful when `has_position` is true.
- L49 `has_position: bool = false` — Whether this plan has an opinion about where the window sits. It does when the display could describe the monitor and the window is changing monitor or leaving…
- L51 `resizable: bool = true` — Whether the border may resize the window.
- L56 `needs_windowed_hop: bool = false` — True when the window has to be windowed, and already inside the target monitor, before the final mode lands. A screen change is only honoured for a windowed win…
- L59 `content_aspect: String = ASPECT_KEEP` — How the canvas letterboxes inside the window: ASPECT_KEEP for a fixed ratio, ASPECT_EXPAND for "Unconstrained".

Public API:
- L72-95 `static of(record: GraphicsSettings, usable_rects: Array[Rect2i], current_fullscreen: bool, current_screen: int, primary_screen: int = 0) -> DisplayModePlan` — The window one record asks for. `usable_rects` is one entry per attached monitor, in the order the display reports them, so the monitor, the size and the positi…
- L100-103 `static aspect_for(aspect_ratio: String) -> String` — The canvas mode a record's aspect ratio asks for. Every fixed ratio letterboxes, because the frame is authored at one shape and stretching it is what makes the…
- L109-112 `static window_aspect(mode: String) -> Window.ContentScaleAspect` — The engine's canvas-aspect value for a mode from `aspect_for()`. Kept next to the string mapping so the two cannot drift, and unit-tested on its own: a Window c…
- L119-128 `static fit_in_monitor(wanted: Vector2i, usable: Rect2i) -> Vector2i` — A window of `wanted` cut down to fit `usable`, scaled on both axes by the same factor so the window keeps the shape of the frame it shows. Clamping each axis on…
- L133-134 `static centre(size: Vector2i, usable: Rect2i) -> Vector2i` — A window of `size` centred inside `usable`. A monitor left of the primary one has a negative origin, which is exactly where unsigned arithmetic puts the window…
- L140-149 `static clamp_origin(origin: Vector2i, size: Vector2i, usable: Rect2i) -> Vector2i` — The nearest origin inside `usable` for a window of `size`. A window dragged onto a narrower monitor keeps its size and place until the player lets go, and by th…
- L154-162 `static portrait_window(usable: Rect2i) -> Vector2i` — A screen-shaped window that fits `usable` - what the debug tools open to reproduce a vertical monitor on a landscape one, where a real one to drag onto is not a…
- L167-168 `static is_portrait(rect: Rect2i) -> bool` — Whether a monitor is taller than it is wide - the shape every scaling complaint in this file comes from, because the design frame only fits across such a panel…

Private:
- L173-176 `_rect_at`

Uses: GraphicsSettings
Used by: GDTest/DisplayModePlanTest.gd, GDTest/DisplayOptionBindingTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/DisplayWindowBackend.gd
Loads: —

