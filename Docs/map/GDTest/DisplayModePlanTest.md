<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayModePlanTest.gd` — `class_name DisplayModePlanTest` extends `GdUnitTestSuite`

`106` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the translation from a display record to a window on a machine that may not have the monitor the record names: a monitor that exists, a size that fits the…

Constants:
- L8 `RECORD_PATH: String = "user://display_mode_plan_test.json"`
- L9 `LAPTOP: Rect2i = Rect2i(0, 0, 1366, 768)`
- L10 `LEFT_OF_PRIMARY: Rect2i = Rect2i(-1600, 0, 1600, 900)`

Public API:
- L27-31 `test_a_monitor_this_machine_does_not_have_falls_back_to_the_one_it_has() -> void` — A record written on a two-monitor desktop must open on this laptop, not nowhere.
- L35-39 `test_a_window_larger_than_the_monitor_is_cut_down_to_fit() -> void` — A 1920x1080 window on a 1366x768 panel puts its own title bar off the screen.
- L44-50 `test_a_fullscreen_move_between_monitors_has_to_come_down_first() -> void` — The engine only honours a screen change for a windowed window, so a fullscreen move has to come down, change screen and go back up.
- L53-57 `test_fullscreen_on_the_same_monitor_never_hops() -> void`
- L62-67 `test_leaving_fullscreen_lands_the_window_centred() -> void` — Coming out of fullscreen leaves the window at the fullscreen size in the fullscreen place, so the one thing that must happen is putting it back inside the scree…
- L72-76 `test_a_window_that_keeps_its_monitor_is_left_where_it_is() -> void` — A window that keeps its monitor and its mode is where the player put it; moving it would be the game tidying up after somebody who did not ask.
- L81-86 `test_a_monitor_left_of_the_primary_one_centres_at_its_own_origin() -> void` — A monitor to the left of the primary one has a negative origin, which is exactly where a window that is centred with unsigned arithmetic ends up off the screen.
- L91-98 `test_an_unreadable_display_is_not_clamped() -> void` — A headless runner cannot describe its display, and a plan that invented a size for it would be guessing at the window the tooling pins.
- L101-105 `test_the_resizing_choice_rides_along() -> void`

Private:
- L13-18 `_record`
- L21-23 `_one_monitor`

Uses: DisplayModePlan, GraphicsSettings
Used by: —
Loads: —

