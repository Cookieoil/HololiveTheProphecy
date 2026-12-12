<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayScaleKeeper.gd` — `class_name DisplayScaleKeeper` extends `Node`

`93` lines · [back to the map](../../../CODEBASE_MAP.md)

> Notices the player moving the game window to another monitor and asks for the display record to be re-applied. A display change made in the options window is on…

Sections: Signals · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L23 `resync_requested` — The window moved, was resized, or landed on a monitor with a different DPI scale.

State:
- L30 `screen_probe: Callable = Callable()` — How the keeper asks which monitor the window is on. A seam, like the binding's window backend: a test has no second monitor to drag a window onto, so it answers…
- L34 `_pending: bool = false`
- L35 `_last_screen: int = -1`

Public API:
- L47-48 `is_pending() -> bool` — Whether a re-apply is already queued. A test reads this to prove a burst of notifications produced one call rather than one per notification.
- L52-58 `current_screen() -> int` — The monitor the window is on, as the keeper sees it.

Private:
- L39-40 `_ready`
- L63-68 `_notification`
- L71-76 `_queue_on_monitor_change`
- L81-86 `_queue`
- L89-91 `_resync`

Uses: —
Used by: GDTest/DisplayScaleKeeperTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

