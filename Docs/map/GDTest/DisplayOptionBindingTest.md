<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayOptionBindingTest.gd` — `class_name DisplayOptionBindingTest` extends `GdUnitTestSuite`

`674` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the display binding: both records are saved together, the whole change is bounded by one staged feature flag, and the window calls a monitor move makes ar…
- L12 `class RecordingWindowBackend extends DisplayWindowBackend` (members are not indexed)
- L98 `class FakeDeviceBinding extends DisplayOptionBinding` (members are not indexed)

Constants:
- L105 `TEMP_DIR: String = "user://display_binding_test"`

Public API:
- L108-109 `before() -> void`
- L112-113 `after() -> void`
- L145-146 `test_the_whole_change_is_bounded_by_one_feature_flag() -> void`
- L149-163 `test_save_writes_both_records_together() -> void`
- L195-206 `test_a_fullscreen_monitor_move_drops_to_windowed_first() -> void` — Fullscreen on one monitor to fullscreen on another: the engine only honours a screen change for a windowed window, so the window has to come down before it goes…
- L211-219 `test_a_windowed_move_reopens_the_window_inside_the_new_monitor() -> void` — A windowed monitor move reopens the window inside the new monitor at a size that monitor can show - the record asked for 1920x1080, which the second screen does…
- L223-231 `test_a_monitor_that_is_not_plugged_in_clamps_to_the_one_that_is() -> void` — A record that names a monitor this machine does not have must open on the one it does.
- L237-247 `test_the_default_record_opens_on_the_primary_monitor_at_its_own_size() -> void` — The desktop this was reported on: the 1200x1920 panel enumerates first and the 1920x1080 one is the primary monitor, so the shipped default used to open the gam…
- L252-260 `test_a_window_that_lands_on_the_primary_monitor_keeps_following_it() -> void` — A window that lands on the monitor the OS calls primary keeps following it, so a docked laptop that moves which panel is primary reopens the game where the desk…
- L267-280 `test_a_revert_reopens_the_previous_window_on_the_previous_monitor() -> void` — What the countdown's Revert really does to the window: fullscreen on the second monitor goes back to the windowed mode the player had on the first, centred ther…
- L285-295 `test_leaving_fullscreen_on_another_monitor_comes_down_before_the_move() -> void` — Fullscreen on the second monitor, the monitor changed while it stays fullscreen: the window comes down, is placed inside the new monitor, and only then covers i…
- L301-310 `test_going_fullscreen_on_another_monitor_places_the_window_first() -> void` — A windowed window asked to go fullscreen on another monitor is placed inside that monitor while it is still windowed: a window wider than the panel it is moving…
- L314-321 `test_an_edit_that_does_not_touch_the_monitor_leaves_the_window_alone() -> void` — A rendering edit cannot move the window, and must not: the player put it where it is.
- L326-332 `test_a_headless_runner_is_never_resized() -> void` — A headless runner's window is pinned by the tooling, and a record that resized it would make two runs of the same seed render differently.
- L337-344 `test_a_fixed_ratio_letterboxes_the_canvas() -> void` — The canvas contract lands on the Window, not on the DisplayServer: a fixed ratio letterboxes the design frame inside whatever shape the window has.
- L348-354 `test_unconstrained_fills_the_window() -> void` — "Unconstrained" is the player asking for the canvas to fill the window instead.
- L360-367 `test_a_window_dragged_onto_a_narrower_monitor_is_pulled_inside_it() -> void` — The complaint this covers: the window is dragged onto a monitor that is narrower than it is, the OS resizes nothing, and the game keeps a scale factor worked ou…
- L372-378 `test_a_window_that_still_fits_is_left_where_the_player_put_it() -> void` — A window that still fits where the player left it is not tidied up after: a resync is not a reason to move somebody's window.
- L386-393 `test_a_window_parked_outside_its_monitor_is_pulled_inside_on_startup() -> void` — The complaint this covers: the options window opened with part of itself - and with it Apply, Cancel and the X - off the screen. The record keeps its monitor an…
- L398-405 `test_a_window_that_already_fits_keeps_its_place_when_the_record_is_applied() -> void` — The same apply on a window that already sits inside its monitor writes no position at all, so a placement the player chose survives every launch.
- L410-417 `test_a_fullscreen_window_is_not_pulled_by_the_startup_apply() -> void` — A fullscreen window's rectangle belongs to the monitor, so the startup apply must not drag it inside the usable rect and fight the mode it is in.
- L422-428 `test_a_fullscreen_window_is_never_resized_by_a_resync() -> void` — A fullscreen window's size belongs to the monitor, not to the record: a resync while it covers the screen must not cut it down to the usable rect and fight the…
- L431-442 `test_the_next_monitor_tool_cycles_and_wraps() -> void`
- L447-453 `test_the_portrait_tool_opens_a_screen_shaped_window() -> void` — The portrait test is the reproduction a single-monitor machine needs: a screen-shaped window gives the canvas the sub-1.0 scale a vertical monitor produces.
- L456-464 `test_the_oversampling_tool_forces_a_factor_and_clears_it_again() -> void`
- L470-487 `test_the_atlas_density_follows_the_canvas_scale() -> void` — The density is derived from the surface, not remembered: the same binding asks for a denser atlas on a big canvas and a lighter one on a small canvas. This is t…
- L492-500 `test_the_readout_describes_the_monitor_the_window_is_on() -> void` — The readout is what a tester judges a monitor hop by, so it has to describe the display the binding is really attached to.
- L505-510 `test_the_readout_names_a_portrait_monitor() -> void` — A portrait panel is reported as one - the shape the readout exists to name, because that is the monitor whose scale is below 1.0.
- L516-523 `test_a_window_the_engine_will_not_move_is_never_moved() -> void` — The engine refuses every window call inside the editor's embedded game window. Writing them anyway filled the log with `Embedded window can't be resized.` while…
- L526-531 `test_the_readout_says_when_the_window_is_locked_by_the_editor() -> void`
- L534-540 `test_a_resync_is_skipped_while_the_window_cannot_move() -> void`
- L543-549 `test_the_display_tools_do_nothing_while_the_window_cannot_move() -> void`
- L555-565 `test_the_echo_of_the_records_own_change_is_not_re_applied() -> void` — Changing the record writes the window, and that write raises a size notification a frame later. The resync that notification causes is the echo of our own call,…
- L571-588 `test_the_echo_of_the_records_own_change_re_derives_the_canvas_contract() -> void` — The echo is also the first frame the new surface's scale can be read from, so it re-derives the canvas contract even though it leaves the placement alone. Witho…
- L594-618 `test_the_graphics_page_explains_the_lock_the_editor_puts_on_the_window() -> void` — The page the player is looking at has to say why its window options are locked, instead of rendering four controls that appear to do nothing. The driver is aske…
- L624-637 `test_a_renderer_that_cannot_antialias_says_so_instead_of_offering_it() -> void` — The other switch that did nothing when clicked: this project ships on the GL Compatibility renderer, which cannot anti-alias 2D - `2D MSAA is not yet supported…
- L645-653 `test_the_msaa_probe_reads_the_renderer_device() -> void` — The probe itself: a headless runner has no RenderingDevice, so MSAA reports unavailable; the method exists on the desktop engine under the same constant product…
- L659-672 `test_the_display_row_names_each_monitors_size_and_the_primary_one() -> void` — The row a player reads: "Monitor (1)" said nothing about which panel that was, so each row now names its own size and the one the OS calls primary says so. The…

Private:
- L116-122 `_remove_dir`
- L125-130 `_binding`
- L133-135 `_frames`
- L138-142 `_window`
- L166-170 `_two_monitors`
- L173-177 `_sizes`
- L180-183 `_laptop`
- L186-189 `_bound_to`

Uses: AccessibilitySettings, DebugMenuPopup, DisplayModePlan, DisplayOptionBinding, DisplayWindowBackend, FontOversampling, GraphicsSettings, GraphicsTabView, UiInteractionDriver
Used by: —
Loads: —

