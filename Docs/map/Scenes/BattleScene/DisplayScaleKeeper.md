<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayScaleKeeper.gd` — `class_name DisplayScaleKeeper` extends `Node`

`59` lines · [back to the map](../../../CODEBASE_MAP.md)

> Notices the player moving the game window to another monitor and asks for the display record to be re-applied. A display change made in the options window is on…

Sections: Signals · Private Variables · Public Methods · Private Methods

Signals:
- L23 `resync_requested` — The window moved, was resized, or landed on a monitor with a different DPI scale.

State:
- L28 `_pending: bool = false`

Public API:
- L34-35 `is_pending() -> bool` — Whether a re-apply is already queued. A test reads this to prove a burst of notifications produced one call rather than one per notification.

Private:
- L40-43 `_notification`
- L48-52 `_queue`
- L55-57 `_resync`

Uses: —
Used by: GDTest/DisplayScaleKeeperTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd
Loads: —

