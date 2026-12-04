<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/AllyKitHitTest.gd` — `class_name AllyKitHitTest` extends `RefCounted`

`28` lines · [back to the map](../../../CODEBASE_MAP.md)

> Which ally a click landed on, and whether that click is really the player's aim at it. Kept out of `BattleOverlayController`, which draws the kit rather than fi…

Public API:
- L11-18 `static ally_under(units: Dictionary[Unit, UnitUI], point: Vector2) -> UnitUI` — The live ally whose rect holds `point`, or null. A unit that has left the board is not evidence of who is on it.
- L24-27 `static is_aimed_at(uui: UnitUI, hovered: Control) -> bool` — Whether the engine's own hit test puts `hovered` on this unit or inside it. A popup over the unit, or a card in front of it, is what the player is aiming at: a…

Uses: Unit, UnitUI
Used by: GDTest/AllyKitHitTestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

