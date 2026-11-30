<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayModePlanTest.gd` — `class_name DisplayModePlanTest` extends `GdUnitTestSuite`

`268` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the translation from a display record to a window on a machine that may not have the monitor the record names: a monitor that exists, a size that fits the…

Constants:
- L8 `RECORD_PATH: String = "user://display_mode_plan_test.json"`
- L9 `LAPTOP: Rect2i = Rect2i(0, 0, 1366, 768)`
- L10 `LEFT_OF_PRIMARY: Rect2i = Rect2i(-1600, 0, 1600, 900)`
- L11 `PORTRAIT_PANEL: Rect2i = Rect2i(0, 0, 1080, 1920)`

Public API:
- L28-32 `test_a_monitor_this_machine_does_not_have_falls_back_to_the_one_it_has() -> void` — A record written on a two-monitor desktop must open on this laptop, not nowhere.
- L38-42 `test_a_window_larger_than_the_monitor_is_cut_down_to_fit() -> void` — A 1920x1080 window on a 1366x768 panel puts its own title bar off the screen, and it is cut down on both axes by the same factor: one pixel narrower than the pa…
- L48-55 `test_a_wide_window_on_a_portrait_panel_keeps_the_frames_shape() -> void` — A portrait panel is the case every scaling complaint comes from: a 1600x900 window used to be handed a 1080x900 slot - clamped on each axis, so no longer 16:9 a…
- L58-65 `test_a_fixed_ratio_letterboxes_the_canvas() -> void`
- L70-74 `test_unconstrained_fills_the_window() -> void` — "Unconstrained" is the one choice that asks the canvas to fill the window it is given, which is why it is the one choice that is not letterboxed.
- L79-85 `test_the_canvas_mode_maps_onto_the_engines_own_value() -> void` — The mode a record asks for is one call away from the value the window is given, and the two mappings sit next to each other so a "Unconstrained" window can neve…
- L90-95 `test_the_portrait_test_window_is_screen_shaped_and_fits() -> void` — The debug tools open a screen-shaped window to reproduce a vertical monitor on a landscape one, so the shape they produce is the thing that has to hold.
- L98-100 `test_a_portrait_panel_is_reported_as_one() -> void`
- L105-111 `test_an_origin_outside_the_monitor_is_pulled_inside() -> void` — A window dragged onto a narrower monitor can keep a corner outside it; the nearest origin inside the screen is what the resync moves it to.
- L116-122 `test_a_fullscreen_move_between_monitors_has_to_come_down_first() -> void` — The engine only honours a screen change for a windowed window, so a fullscreen move has to come down, change screen and go back up.
- L125-129 `test_fullscreen_on_the_same_monitor_never_hops() -> void`
- L134-139 `test_leaving_fullscreen_lands_the_window_centred() -> void` — Coming out of fullscreen leaves the window at the fullscreen size in the fullscreen place, so the one thing that must happen is putting it back inside the scree…
- L144-148 `test_a_window_that_keeps_its_monitor_is_left_where_it_is() -> void` — A window that keeps its monitor and its mode is where the player put it; moving it would be the game tidying up after somebody who did not ask.
- L153-158 `test_a_monitor_left_of_the_primary_one_centres_at_its_own_origin() -> void` — A monitor to the left of the primary one has a negative origin, which is exactly where a window that is centred with unsigned arithmetic ends up off the screen.
- L163-170 `test_an_unreadable_display_is_not_clamped() -> void` — A headless runner cannot describe its display, and a plan that invented a size for it would be guessing at the window the tooling pins.
- L173-177 `test_the_resizing_choice_rides_along() -> void`
- L182-187 `test_the_default_record_opens_on_the_monitor_the_os_calls_primary() -> void` — The shipped record names the monitor the OS calls primary, so a two-monitor desktop that enumerates the vertical panel first no longer shrinks the game's 1280x7…
- L191-197 `test_a_named_monitor_ignores_which_one_is_primary() -> void` — A monitor the player named is the monitor they meant, whichever one the OS calls primary.
- L204-213 `test_leaving_fullscreen_on_another_monitor_comes_down_first() -> void` — Leaving fullscreen is the hop without the way back up: the engine drops a screen change while the window covers one, and the rectangle it restores is the one th…
- L218-223 `test_leaving_fullscreen_on_the_same_monitor_comes_down_first_too() -> void` — The same hop on one monitor: the restored windowed rectangle is not the record's size, so it still has to be written while the window is windowed.
- L229-237 `test_going_fullscreen_on_another_monitor_places_the_window_first() -> void` — A windowed window asked to go fullscreen on another monitor is placed inside that monitor while it is still windowed: a window wider than the panel it is moving…
- L242-247 `test_going_fullscreen_where_the_window_already_is_moves_nothing() -> void` — Going fullscreen on the monitor the window is already on moves nothing: there is no monitor to place it inside, and the record has no say in where the window si…
- L252-257 `test_the_plan_carries_the_monitor_it_resolved_against() -> void` — The plan carries the monitor it resolved against, so a window that starts outside that monitor can be pulled back inside without reading the display a second ti…
- L262-267 `test_an_unreadable_display_carries_no_usable_rect() -> void` — A display that cannot be read carries no rect, which is the one case where a caller must not clamp a window against it: the rect would read as an origin at zero…

Private:
- L14-19 `_record`
- L22-24 `_one_monitor`

Uses: DisplayModePlan, GraphicsSettings
Used by: —
Loads: —

