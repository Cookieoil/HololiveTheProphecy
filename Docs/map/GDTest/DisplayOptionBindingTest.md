<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayOptionBindingTest.gd` — `class_name DisplayOptionBindingTest` extends `GdUnitTestSuite`

`198` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the display binding: both records are saved together, the whole change is bounded by one staged feature flag, and the window calls a monitor move makes ar…
- L12 `class RecordingWindowBackend extends DisplayWindowBackend` (members are not indexed)

Constants:
- L50 `TEMP_DIR: String = "user://display_binding_test"`

Public API:
- L53-54 `before() -> void`
- L57-58 `after() -> void`
- L78-79 `test_the_whole_change_is_bounded_by_one_feature_flag() -> void`
- L82-96 `test_save_writes_both_records_together() -> void`
- L120-130 `test_a_fullscreen_monitor_move_drops_to_windowed_first() -> void` — Fullscreen on one monitor to fullscreen on another: the engine only honours a screen change for a windowed window, so the window has to come down before it goes…
- L135-143 `test_a_windowed_move_reopens_the_window_inside_the_new_monitor() -> void` — A windowed monitor move reopens the window inside the new monitor at a size that monitor can show - the record asked for 1920x1080, which the second screen does…
- L147-155 `test_a_monitor_that_is_not_plugged_in_clamps_to_the_one_that_is() -> void` — A record that names a monitor this machine does not have must open on the one it does.
- L161-174 `test_a_revert_reopens_the_previous_window_on_the_previous_monitor() -> void` — What the countdown's Revert really does to the window: fullscreen on the second monitor goes back to the windowed mode the player had on the first, centred ther…
- L178-185 `test_an_edit_that_does_not_touch_the_monitor_leaves_the_window_alone() -> void` — A rendering edit cannot move the window, and must not: the player put it where it is.
- L190-196 `test_a_headless_runner_is_never_resized() -> void` — A headless runner's window is pinned by the tooling, and a record that resized it would make two runs of the same seed render differently.

Private:
- L61-67 `_remove_dir`
- L70-75 `_binding`
- L99-103 `_two_monitors`
- L106-109 `_laptop`
- L112-115 `_bound_to`

Uses: AccessibilitySettings, DisplayOptionBinding, DisplayWindowBackend, GraphicsSettings
Used by: —
Loads: —

