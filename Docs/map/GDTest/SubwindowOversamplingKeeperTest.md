<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SubwindowOversamplingKeeperTest.gd` — `class_name SubwindowOversamplingKeeperTest` extends `GdUnitTestSuite`

`114` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the density the engine's own subwindows are held at. A hover tooltip is a `PopupPanel` and a dropdown is a `PopupMenu` - Windows of their own, laid out on…

Constants:
- L18 `DENSITY: float = 3.0`

State:
- L20 `_host: Window`
- L21 `_canvas: Control`
- L22 `_keeper: SubwindowOversamplingKeeper`
- L25 `_host_density: float = 0.0`
- L26 `_engine_density: float = 0.0`

Public API:
- L29-40 `before_test() -> void`
- L63-65 `test_a_popup_created_after_the_density_is_held() -> void` — A tooltip is created when the player first hovers something, long after the display record was applied, so the keeper has to notice it rather than be handed a l…
- L69-72 `test_a_popup_already_open_when_a_new_density_arrives_is_held() -> void` — Changing the UI scale while a tooltip is open has to reach the tooltip that is already there.
- L77-80 `test_the_engine_writing_the_canvas_scale_again_is_undone() -> void` — The engine fills the subwindow's density in itself - with the canvas scale, on every layout - so the held value has to be re-asserted after that write rather th…
- L85-88 `test_a_resize_does_not_lose_the_held_density() -> void` — The layout path is the one that matters in a run: resizing the popup makes the engine lay it out and write its own density, and the held one has to win.
- L93-95 `test_the_host_window_keeps_its_own_density() -> void` — The window's own density is the display binding's job; holding it here as well would make two writers fight over one property.
- L99-103 `test_a_popup_outside_the_host_is_left_alone() -> void` — A popup on another surface is not resampled by this window's canvas, so it is left alone.
- L108-113 `test_zero_stops_holding_the_subwindows() -> void` — Zero is the engine's own value. Holding it would trade places with the canvas scale the engine writes on every layout, so nothing is written instead.

Private:
- L45-51 `_engine_density_of_a_popup`
- L54-58 `_make_tooltip`

Uses: SubwindowOversamplingKeeper
Used by: —
Loads: —

