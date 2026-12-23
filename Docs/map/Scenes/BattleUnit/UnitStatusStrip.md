<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitStatusStrip.gd` — `class_name UnitStatusStrip` extends `RefCounted`

`260` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the status badge strip of one `UnitUI`: which statuses are shown, the signature that says when the strip has to rebuild, the reaction delay before a change…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `SHOW_STATUS_ICONS: bool = true` — Status badge strip above the portrait (buff/debuff icons + counter).
- L16 `ZONE_ENEMY_HEIGHT: float = 30.0` — Reserved height above the roll description for one 24px badge row.
- L19 `BADGE_SIZE: float = 24.0` — Square size of one status badge. The grid has 4 columns, so four badges fit inside the 114px strip without resizing the UnitUI.
- L21 `ICON_INSET: float = 3.0` — Inset that keeps the icon art away from the badge frame.
- L23 `COUNT_FONT_SIZE: int = 11` — Counter label styling (bottom-right corner, outlined white).
- L24 `COUNT_OUTLINE_SIZE: int = 4`
- L26 `COUNT_OVERHANG: float = 3.0` — How far the counter overhangs the badge corner (matches the reference art).
- L28 `COUNT_DISPLAY_MAX: int = 99` — Counts above this are shown as "99+".
- L30 `BUFF_TILE_COLOR: Color = Color(0.10, 0.26, 0.42, 0.95)` — Badge tile tint: buffs are royal blue, debuffs crimson (LoR/R1999 style).
- L31 `BUFF_FRAME_COLOR: Color = Color(0.36, 0.78, 1.0, 0.95)`
- L32 `DEBUFF_TILE_COLOR: Color = Color(0.34, 0.09, 0.12, 0.95)`
- L33 `DEBUFF_FRAME_COLOR: Color = Color(1.0, 0.34, 0.32, 0.95)`

State:
- L37 `_grid: GridContainer`
- L38 `_placeholder: Texture2D`
- L39 `_catalog: StatusIconCatalog`
- L40 `_last_signature: String = ""`
- L41 `_manual_statuses: Array[Dictionary] = []`
- L42 `_dirty: bool = true`
- L43 `_pending_timer: float = -1.0`

Public API:
- L49-52 `bind(grid: GridContainer, placeholder: Texture2D, catalog: StatusIconCatalog) -> void` — Hands the strip the grid it fills, the icon to fall back on and the catalog it asks for a unit's statuses. Called from `UnitUI.setup()`, once the catalogs are r…
- L58-68 `static apply_slot(intent: Label, section: Control, is_ally: bool, gap: float) -> void` — Places the status slot above the roll description: enemies keep the intent slot visible between the badges and the health bar, allies hide it and grow the badge…
- L73-77 `reset() -> void` — Forgets the previous unit's statuses, so the strip rebuilds from the newly bound one and no badge from the old unit survives.
- L82-87 `set_manual(statuses: Array[Dictionary], unit: Unit) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.
- L92-98 `step(delta: float, unit: Unit) -> void` — One frame of the strip: a pending delay counts down, and the badges rebuild once it has elapsed.
- L104-109 `note_status_change(delay: float, unit: Unit) -> void` — The unit applied / stacked / ticked a status. The strip rebuilds after the reaction delay so the badge appears together with the hit animation; a change that ca…
- L114-139 `refresh(unit: Unit) -> void` — Rebuilds the badges if anything changed, and is a no-op otherwise. `unit` is the unit whose statuses are shown.
- L145-158 `static tooltip_for(status_id: String, count: int = 0) -> String` — The `HudTooltip` payload one badge carries: the glossary title, the live count when one is passed, and the definition on the second line, or the humanised id al…
- L163-168 `static count_text(status_id: String, count: int) -> String` — The count suffix one tooltip title carries: stacks read as a multiplier and rounds as the remaining duration, so a badge capped at "99+" still reveals its real…
- L174-179 `static chip_count_text(status_id: String, count: int) -> String` — The count a chip prints beside the status name: the round count with no parenthetical, so `Regeneration · 3` stays a badge instead of a sentence. The full phras…
- L184-191 `static count_mode_of(status_id: String) -> String` — The count mode `Unit.STATUS_DEFS` declares for `status_id`, defaulting to stacks for an id the table does not know yet.

Private:
- L195-203 `_signature`
- L206-258 `_create_badge`

Uses: KeywordGlossary, StatusIconCatalog, TranslationLoader, Unit
Used by: GDTest/UnitHealthBarTest.gd, GDTest/UnitHudReadabilityTest.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: —

