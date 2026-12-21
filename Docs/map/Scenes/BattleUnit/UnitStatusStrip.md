<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitStatusStrip.gd` — `class_name UnitStatusStrip` extends `RefCounted`

`231` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the status badge strip of one `UnitUI`: which statuses are shown, the signature that says when the strip has to rebuild, the reaction delay before a change…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `SHOW_STATUS_ICONS: bool = true` — Status badge strip above the portrait (buff/debuff icons + counter).
- L17 `BADGE_SIZE: float = 24.0` — Square size of one status badge. The grid has 4 columns, so four badges fit inside the 114px strip without resizing the UnitUI.
- L19 `ICON_INSET: float = 3.0` — Inset that keeps the icon art away from the badge frame.
- L21 `COUNT_FONT_SIZE: int = 11` — Counter label styling (bottom-right corner, outlined white).
- L22 `COUNT_OUTLINE_SIZE: int = 4`
- L24 `COUNT_OVERHANG: float = 3.0` — How far the counter overhangs the badge corner (matches the reference art).
- L26 `COUNT_DISPLAY_MAX: int = 99` — Counts above this are shown as "99+".
- L28 `BUFF_TILE_COLOR: Color = Color(0.10, 0.26, 0.42, 0.95)` — Badge tile tint: buffs are royal blue, debuffs crimson (LoR/R1999 style).
- L29 `BUFF_FRAME_COLOR: Color = Color(0.36, 0.78, 1.0, 0.95)`
- L30 `DEBUFF_TILE_COLOR: Color = Color(0.34, 0.09, 0.12, 0.95)`
- L31 `DEBUFF_FRAME_COLOR: Color = Color(1.0, 0.34, 0.32, 0.95)`

State:
- L35 `_grid: GridContainer`
- L36 `_placeholder: Texture2D`
- L37 `_catalog: StatusIconCatalog`
- L38 `_last_signature: String = ""`
- L39 `_manual_statuses: Array[Dictionary] = []`
- L40 `_dirty: bool = true`
- L41 `_pending_timer: float = -1.0`

Public API:
- L47-50 `bind(grid: GridContainer, placeholder: Texture2D, catalog: StatusIconCatalog) -> void` — Hands the strip the grid it fills, the icon to fall back on and the catalog it asks for a unit's statuses. Called from `UnitUI.setup()`, once the catalogs are r…
- L55-59 `reset() -> void` — Forgets the previous unit's statuses, so the strip rebuilds from the newly bound one and no badge from the old unit survives.
- L64-69 `set_manual(statuses: Array[Dictionary], unit: Unit) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.
- L74-80 `step(delta: float, unit: Unit) -> void` — One frame of the strip: a pending delay counts down, and the badges rebuild once it has elapsed.
- L86-91 `note_status_change(delay: float, unit: Unit) -> void` — The unit applied / stacked / ticked a status. The strip rebuilds after the reaction delay so the badge appears together with the hit animation; a change that ca…
- L96-121 `refresh(unit: Unit) -> void` — Rebuilds the badges if anything changed, and is a no-op otherwise. `unit` is the unit whose statuses are shown.
- L127-140 `static tooltip_for(status_id: String, count: int = 0) -> String` — The `HudTooltip` payload one badge carries: the glossary title, the live count when one is passed, and the definition on the second line, or the humanised id al…
- L145-150 `static count_text(status_id: String, count: int) -> String` — The count suffix one tooltip title carries: stacks read as a multiplier and rounds as the remaining duration, so a badge capped at "99+" still reveals its real…
- L155-162 `static count_mode_of(status_id: String) -> String` — The count mode `Unit.STATUS_DEFS` declares for `status_id`, defaulting to stacks for an id the table does not know yet.

Private:
- L166-174 `_signature`
- L177-229 `_create_badge`

Uses: KeywordGlossary, StatusIconCatalog, TranslationLoader, Unit
Used by: GDTest/UnitHealthBarTest.gd, GDTest/UnitHudReadabilityTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

