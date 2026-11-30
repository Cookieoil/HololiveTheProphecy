<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayOptionBindingTest.gd` — `class_name DisplayOptionBindingTest` extends `GdUnitTestSuite`

`438` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the display binding: both records are saved together, the whole change is bounded by one staged feature flag, and the window calls a monitor move makes ar…
- L12 `class RecordingWindowBackend extends DisplayWindowBackend` (members are not indexed)

Constants:
- L89 `TEMP_DIR: String = "user://display_binding_test"`

Public API:
- L92-93 `before() -> void`
- L96-97 `after() -> void`
- L126-127 `test_the_whole_change_is_bounded_by_one_feature_flag() -> void`
- L130-144 `test_save_writes_both_records_together() -> void`
- L168-178 `test_a_fullscreen_monitor_move_drops_to_windowed_first() -> void` — Fullscreen on one monitor to fullscreen on another: the engine only honours a screen change for a windowed window, so the window has to come down before it goes…
- L183-191 `test_a_windowed_move_reopens_the_window_inside_the_new_monitor() -> void` — A windowed monitor move reopens the window inside the new monitor at a size that monitor can show - the record asked for 1920x1080, which the second screen does…
- L195-203 `test_a_monitor_that_is_not_plugged_in_clamps_to_the_one_that_is() -> void` — A record that names a monitor this machine does not have must open on the one it does.
- L209-222 `test_a_revert_reopens_the_previous_window_on_the_previous_monitor() -> void` — What the countdown's Revert really does to the window: fullscreen on the second monitor goes back to the windowed mode the player had on the first, centred ther…
- L226-233 `test_an_edit_that_does_not_touch_the_monitor_leaves_the_window_alone() -> void` — A rendering edit cannot move the window, and must not: the player put it where it is.
- L238-244 `test_a_headless_runner_is_never_resized() -> void` — A headless runner's window is pinned by the tooling, and a record that resized it would make two runs of the same seed render differently.
- L249-256 `test_a_fixed_ratio_letterboxes_the_canvas() -> void` — The canvas contract lands on the Window, not on the DisplayServer: a fixed ratio letterboxes the design frame inside whatever shape the window has.
- L260-266 `test_unconstrained_fills_the_window() -> void` — "Unconstrained" is the player asking for the canvas to fill the window instead.
- L272-279 `test_a_window_dragged_onto_a_narrower_monitor_is_pulled_inside_it() -> void` — The complaint this covers: the window is dragged onto a monitor that is narrower than it is, the OS resizes nothing, and the game keeps a scale factor worked ou…
- L284-290 `test_a_window_that_still_fits_is_left_where_the_player_put_it() -> void` — A window that still fits where the player left it is not tidied up after: a resync is not a reason to move somebody's window.
- L295-301 `test_a_fullscreen_window_is_never_resized_by_a_resync() -> void` — A fullscreen window's size belongs to the monitor, not to the record: a resync while it covers the screen must not cut it down to the usable rect and fight the…
- L304-315 `test_the_next_monitor_tool_cycles_and_wraps() -> void`
- L320-326 `test_the_portrait_tool_opens_a_screen_shaped_window() -> void` — The portrait test is the reproduction a single-monitor machine needs: a screen-shaped window gives the canvas the sub-1.0 scale a vertical monitor produces.
- L329-335 `test_the_oversampling_tool_forces_a_factor_and_clears_it_again() -> void`
- L340-348 `test_the_readout_describes_the_monitor_the_window_is_on() -> void` — The readout is what a tester judges a monitor hop by, so it has to describe the display the binding is really attached to.
- L353-358 `test_the_readout_names_a_portrait_monitor() -> void` — A portrait panel is reported as one - the shape the readout exists to name, because that is the monitor whose scale is below 1.0.
- L364-371 `test_a_window_the_engine_will_not_move_is_never_moved() -> void` — The engine refuses every window call inside the editor's embedded game window. Writing them anyway filled the log with `Embedded window can't be resized.` while…
- L374-379 `test_the_readout_says_when_the_window_is_locked_by_the_editor() -> void`
- L382-388 `test_a_resync_is_skipped_while_the_window_cannot_move() -> void`
- L391-397 `test_the_display_tools_do_nothing_while_the_window_cannot_move() -> void`
- L403-413 `test_the_echo_of_the_records_own_change_is_not_re_applied() -> void` — Changing the record writes the window, and that write raises a size notification a frame later. The resync that notification causes is the echo of our own call,…
- L418-436 `test_the_graphics_page_explains_the_lock_the_editor_puts_on_the_window() -> void` — The page the player is looking at has to say why its window options are locked, instead of rendering four controls that appear to do nothing.

Private:
- L100-106 `_remove_dir`
- L109-114 `_binding`
- L119-123 `_window`
- L147-151 `_two_monitors`
- L154-157 `_laptop`
- L160-163 `_bound_to`

Uses: AccessibilitySettings, DebugMenuPopup, DisplayModePlan, DisplayOptionBinding, DisplayWindowBackend, GraphicsSettings, GraphicsTabView
Used by: —
Loads: —

