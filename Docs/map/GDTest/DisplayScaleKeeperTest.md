<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayScaleKeeperTest.gd` — `class_name DisplayScaleKeeperTest` extends `GdUnitTestSuite`

`93` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the node that notices the player moving the window between monitors. The keeper's whole job is *when*: the record says what should be on screen, and this…

State:
- L10 `_resyncs: int = 0`
- L11 `_screen: int = 0`

Public API:
- L14-16 `before_test() -> void`
- L21-31 `test_a_burst_of_window_notifications_asks_for_one_resync() -> void` — The complaint itself: a window dragged onto another monitor reports several changes at once, and the record is applied once.
- L34-39 `test_a_dpi_change_alone_asks_for_a_resync() -> void`
- L44-50 `test_an_unrelated_notification_is_ignored() -> void` — The keeper is mounted for the whole run, so it must not spend a request on anything that is not a window change - a focus or theme notification is not a reason…
- L57-64 `test_a_move_between_monitors_of_the_same_scale_asks_for_a_resync() -> void` — The case the size and DPI notifications cannot see: two monitors at the same OS scale, one landscape and one portrait. Dragging a 1280x720 window onto the talle…
- L69-75 `test_moving_within_one_monitor_asks_for_nothing() -> void` — Moving the window around the monitor it is already on is not a monitor change: a resync there would be a resync per mouse motion.

Private:
- L78-84 `_keeper`
- L87-88 `_probe_screen`
- L91-92 `_count_resync`

Uses: DisplayScaleKeeper
Used by: —
Loads: —

