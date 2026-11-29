<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitStatusStrip.gd` — `class_name UnitStatusStrip` extends `RefCounted`

`207` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the status badge strip of one `UnitUI`: which statuses are shown, the signature that says when the strip has to rebuild, the reaction delay before a change…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L17 `SHOW_STATUS_ICONS: bool = true` — Status badge strip above the portrait (buff/debuff icons + counter).
- L20 `BADGE_SIZE: float = 24.0` — Square size of one status badge. The grid has 4 columns, so four badges fit inside the 114px strip without resizing the UnitUI.
- L22 `ICON_INSET: float = 3.0` — Inset that keeps the icon art away from the badge frame.
- L24 `COUNT_FONT_SIZE: int = 11` — Counter label styling (bottom-right corner, outlined white).
- L25 `COUNT_OUTLINE_SIZE: int = 4`
- L27 `COUNT_OVERHANG: float = 3.0` — How far the counter overhangs the badge corner (matches the reference art).
- L29 `COUNT_DISPLAY_MAX: int = 99` — Counts above this are shown as "99+".
- L31 `BUFF_TILE_COLOR: Color = Color(0.10, 0.26, 0.42, 0.95)` — Badge tile tint: buffs are royal blue, debuffs crimson (LoR/R1999 style).
- L32 `BUFF_FRAME_COLOR: Color = Color(0.36, 0.78, 1.0, 0.95)`
- L33 `DEBUFF_TILE_COLOR: Color = Color(0.34, 0.09, 0.12, 0.95)`
- L34 `DEBUFF_FRAME_COLOR: Color = Color(1.0, 0.34, 0.32, 0.95)`

State:
- L38 `_grid: GridContainer`
- L39 `_placeholder: Texture2D`
- L40 `_catalog: StatusIconCatalog`
- L42 `_last_signature: String = ""` — Signature of what is currently drawn, useful when debugging rebuilds.
- L44 `_manual_statuses: Array[Dictionary] = []` — Statuses pushed in by a test or a tool; when set they replace the unit's own.
- L46 `_dirty: bool = true` — Set whenever the unit's status list changes, so the strip only rebuilds then.
- L48 `_pending_timer: float = -1.0` — Counts down to the moment a pending status change becomes visible (-1 = none).

Public API:
- L54-57 `bind(grid: GridContainer, placeholder: Texture2D, catalog: StatusIconCatalog) -> void` — Hands the strip the grid it fills, the icon to fall back on and the catalog it asks for a unit's statuses. Called from `UnitUI.setup()`, once the catalogs are r…
- L62-66 `reset() -> void` — Forgets the previous unit's statuses, so the strip rebuilds from the newly bound one and no badge from the old unit survives.
- L71-76 `set_manual(statuses: Array[Dictionary], unit: Unit) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.
- L81-87 `step(delta: float, unit: Unit) -> void` — One frame of the strip: a pending delay counts down, and the badges rebuild once it has elapsed.
- L93-99 `note_status_change(delay: float, unit: Unit) -> void` — The unit applied / stacked / ticked a status. The strip rebuilds after the reaction delay so the badge appears together with the hit animation; a change that ca…
- L104-131 `refresh(unit: Unit) -> void` — Rebuilds the badges if anything changed, and is a no-op otherwise. `unit` is the unit whose statuses are shown.

Private:
- L136-144 `_signature`
- L149-205 `_create_badge`

Uses: StatusIconCatalog, Unit
Used by: GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

