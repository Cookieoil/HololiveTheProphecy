<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/AllyKitHitTest.gd` — `class_name AllyKitHitTest` extends `RefCounted`

`70` lines · [back to the map](../../../CODEBASE_MAP.md)

> Which ally a click landed on, and whether that click is really the player's aim at it. Kept out of `BattleOverlayController`, which draws the kit rather than fi…

Public API:
- L11-18 `static ally_under(units: Dictionary[Unit, UnitUI], point: Vector2) -> UnitUI` — The live ally whose face holds `point`, or null. A unit that has left the board is not evidence of who is on it.
- L24-27 `static is_aimed_at(uui: UnitUI, hovered: Control) -> bool` — Whether the engine's own hit test puts `hovered` on this unit or inside it. A popup over the unit, or a card in front of it, is what the player is aiming at: a…
- L33-40 `static unit_under(units: Dictionary[Unit, UnitUI], point: Vector2) -> UnitUI` — The live unit on either row whose face holds `point`, or null. The same evidence rule as `ally_under`, widened to the enemy row so the inspector can open on eit…
- L48-56 `static hit_rect(uui: UnitUI) -> Rect2` — The rect a click has to land in to mean "this unit": the face itself. The widget's own rect spans the badge strip, the intent line, the HP readout and the empty…
- L63-69 `static body_rect(uui: UnitUI) -> Rect2` — The rect the player actually sees: the unit's oval body, or the whole widget before it is laid out. A frame docked beside a unit anchors to this, so a wide inte…

Uses: Unit, UnitUI
Used by: GDTest/AllyKitHitTestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/SnapshotRunner.gd
Loads: —

