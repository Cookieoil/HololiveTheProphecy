<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayOptionBindingTest.gd` — `class_name DisplayOptionBindingTest` extends `GdUnitTestSuite`

`356` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the display binding: both records are saved together, the whole change is bounded by one staged feature flag, and the window calls a monitor move makes ar…
- L12 `class RecordingWindowBackend extends DisplayWindowBackend` (members are not indexed)

Constants:
- L85 `TEMP_DIR: String = "user://display_binding_test"`

Public API:
- L88-89 `before() -> void`
- L92-93 `after() -> void`
- L122-123 `test_the_whole_change_is_bounded_by_one_feature_flag() -> void`
- L126-140 `test_save_writes_both_records_together() -> void`
- L164-174 `test_a_fullscreen_monitor_move_drops_to_windowed_first() -> void` — Fullscreen on one monitor to fullscreen on another: the engine only honours a screen change for a windowed window, so the window has to come down before it goes…
- L179-187 `test_a_windowed_move_reopens_the_window_inside_the_new_monitor() -> void` — A windowed monitor move reopens the window inside the new monitor at a size that monitor can show - the record asked for 1920x1080, which the second screen does…
- L191-199 `test_a_monitor_that_is_not_plugged_in_clamps_to_the_one_that_is() -> void` — A record that names a monitor this machine does not have must open on the one it does.
- L205-218 `test_a_revert_reopens_the_previous_window_on_the_previous_monitor() -> void` — What the countdown's Revert really does to the window: fullscreen on the second monitor goes back to the windowed mode the player had on the first, centred ther…
- L222-229 `test_an_edit_that_does_not_touch_the_monitor_leaves_the_window_alone() -> void` — A rendering edit cannot move the window, and must not: the player put it where it is.
- L234-240 `test_a_headless_runner_is_never_resized() -> void` — A headless runner's window is pinned by the tooling, and a record that resized it would make two runs of the same seed render differently.
- L245-252 `test_a_fixed_ratio_letterboxes_the_canvas() -> void` — The canvas contract lands on the Window, not on the DisplayServer: a fixed ratio letterboxes the design frame inside whatever shape the window has.
- L256-262 `test_unconstrained_fills_the_window() -> void` — "Unconstrained" is the player asking for the canvas to fill the window instead.
- L268-275 `test_a_window_dragged_onto_a_narrower_monitor_is_pulled_inside_it() -> void` — The complaint this covers: the window is dragged onto a monitor that is narrower than it is, the OS resizes nothing, and the game keeps a scale factor worked ou…
- L280-286 `test_a_window_that_still_fits_is_left_where_the_player_put_it() -> void` — A window that still fits where the player left it is not tidied up after: a resync is not a reason to move somebody's window.
- L291-297 `test_a_fullscreen_window_is_never_resized_by_a_resync() -> void` — A fullscreen window's size belongs to the monitor, not to the record: a resync while it covers the screen must not cut it down to the usable rect and fight the…
- L300-311 `test_the_next_monitor_tool_cycles_and_wraps() -> void`
- L316-322 `test_the_portrait_tool_opens_a_screen_shaped_window() -> void` — The portrait test is the reproduction a single-monitor machine needs: a screen-shaped window gives the canvas the sub-1.0 scale a vertical monitor produces.
- L325-331 `test_the_oversampling_tool_forces_a_factor_and_clears_it_again() -> void`
- L336-344 `test_the_readout_describes_the_monitor_the_window_is_on() -> void` — The readout is what a tester judges a monitor hop by, so it has to describe the display the binding is really attached to.
- L349-354 `test_the_readout_names_a_portrait_monitor() -> void` — A portrait panel is reported as one - the shape the readout exists to name, because that is the monitor whose scale is below 1.0.

Private:
- L96-102 `_remove_dir`
- L105-110 `_binding`
- L115-119 `_window`
- L143-147 `_two_monitors`
- L150-153 `_laptop`
- L156-159 `_bound_to`

Uses: AccessibilitySettings, DebugMenuPopup, DisplayModePlan, DisplayOptionBinding, DisplayWindowBackend, GraphicsSettings
Used by: —
Loads: —

