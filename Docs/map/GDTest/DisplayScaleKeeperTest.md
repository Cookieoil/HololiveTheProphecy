<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayScaleKeeperTest.gd` — `class_name DisplayScaleKeeperTest` extends `GdUnitTestSuite`

`61` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the node that notices the player moving the window between monitors. The keeper's whole job is *when*: the record says what should be on screen, and this…

State:
- L10 `_resyncs: int = 0`

Public API:
- L13-14 `before_test() -> void`
- L19-29 `test_a_burst_of_window_notifications_asks_for_one_resync() -> void` — The complaint itself: a window dragged onto another monitor reports several changes at once, and the record is applied once.
- L32-37 `test_a_dpi_change_alone_asks_for_a_resync() -> void`
- L42-48 `test_an_unrelated_notification_is_ignored() -> void` — The keeper is mounted for the whole run, so it must not spend a request on anything that is not a window change - a focus or theme notification is not a reason…

Private:
- L51-56 `_keeper`
- L59-60 `_count_resync`

Uses: DisplayScaleKeeper
Used by: —
Loads: —

