<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayScaleKeeper.gd` — `class_name DisplayScaleKeeper` extends `Node`

`99` lines · [back to the map](../../../CODEBASE_MAP.md)

> Notices the player moving the game window to another monitor and asks for the display record to be re-applied. A display change made in the options window is on…

Sections: Signals · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L23 `resync_requested` — The window moved, was resized, or landed on a monitor with a different DPI scale.

State:
- L30 `screen_probe: Callable = Callable()` — How the keeper asks which monitor the window is on. A seam, like the binding's window backend: a test has no second monitor to drag a window onto, so it answers…
- L35 `_pending: bool = false`
- L38 `_last_screen: int = -1`

Public API:
- L50-51 `is_pending() -> bool` — Whether a re-apply is already queued. A test reads this to prove a burst of notifications produced one call rather than one per notification.
- L55-61 `current_screen() -> int` — The monitor the window is on, as the keeper sees it.

Private:
- L42-43 `_ready`
- L66-71 `_notification`
- L77-82 `_queue_on_monitor_change`
- L87-92 `_queue`
- L95-97 `_resync`

Uses: —
Used by: GDTest/DisplayScaleKeeperTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

