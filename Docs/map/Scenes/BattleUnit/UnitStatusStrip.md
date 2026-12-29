<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitStatusStrip.gd` — `class_name UnitStatusStrip` extends `RefCounted`

`254` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the status badge strip of one `UnitUI`: which statuses are shown, the signature that says when the strip has to rebuild, the reaction delay before a change…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `SHOW_STATUS_ICONS: bool = true` — Status badge strip above the portrait (buff/debuff icons + counter).
- L16 `ZONE_ENEMY_HEIGHT: float = 30.0` — Reserved height above the roll description for one 24px badge row.
- L19 `BADGE_SIZE: float = 24.0` — Square size of one status badge. The grid has 4 columns, so four badges fit inside the 114px strip without resizing the UnitUI.
- L21 `BADGE_RADIUS: int = 0` — Square, like every other HUD surface: the badge strip was the last rounded edge on the board.
- L23 `ICON_INSET: float = 3.0` — Inset that keeps the icon art away from the badge frame.
- L25 `COUNT_FONT_SIZE: int = 11` — Counter label styling (bottom-right corner, outlined white).
- L26 `COUNT_OUTLINE_SIZE: int = 4`
- L28 `COUNT_OVERHANG: float = 3.0` — How far the counter overhangs the badge corner (matches the reference art).
- L30 `COUNT_DISPLAY_MAX: int = 99` — Counts above this are shown as "99+".
- L32 `BUFF_TILE_COLOR: Color = Color(0.10, 0.26, 0.42, 0.95)` — Badge tile tint: buffs are royal blue, debuffs crimson (LoR/R1999 style).
- L33 `BUFF_FRAME_COLOR: Color = Color(0.36, 0.78, 1.0, 0.95)`
- L34 `DEBUFF_TILE_COLOR: Color = Color(0.34, 0.09, 0.12, 0.95)`
- L35 `DEBUFF_FRAME_COLOR: Color = Color(1.0, 0.34, 0.32, 0.95)`

State:
- L39 `_grid: GridContainer`
- L40 `_placeholder: Texture2D`
- L41 `_catalog: StatusIconCatalog`
- L42 `_last_signature: String = ""`
- L43 `_manual_statuses: Array[Dictionary] = []`
- L44 `_dirty: bool = true`
- L45 `_pending_timer: float = -1.0`

Public API:
- L51-54 `bind(grid: GridContainer, placeholder: Texture2D, catalog: StatusIconCatalog) -> void` — Hands the strip the grid it fills, the icon to fall back on and the catalog it asks for a unit's statuses. Called from `UnitUI.setup()`, once the catalogs are r…
- L60-70 `static apply_slot(intent: Label, section: Control, is_ally: bool, gap: float) -> void` — Places the status slot above the roll description: enemies keep the intent slot visible between the badges and the health bar, allies hide it and grow the badge…
- L75-79 `reset() -> void` — Forgets the previous unit's statuses, so the strip rebuilds from the newly bound one and no badge from the old unit survives.
- L84-89 `set_manual(statuses: Array[Dictionary], unit: Unit) -> void` — Overrides the unit's own statuses, for tests and tooling. An empty array hands the strip back to the unit.
- L94-100 `step(delta: float, unit: Unit) -> void` — One frame of the strip: a pending delay counts down, and the badges rebuild once it has elapsed.
- L106-111 `note_status_change(delay: float, unit: Unit) -> void` — The unit applied / stacked / ticked a status. The strip rebuilds after the reaction delay so the badge appears together with the hit animation; a change that ca…
- L116-141 `refresh(unit: Unit) -> void` — Rebuilds the badges if anything changed, and is a no-op otherwise. `unit` is the unit whose statuses are shown.
- L147-160 `static tooltip_for(status_id: String, count: int = 0) -> String` — The `HudTooltip` payload one badge carries: the glossary title, the live count when one is passed, and the definition on the second line, or the humanised id al…
- L165-170 `static count_text(status_id: String, count: int) -> String` — The count suffix one tooltip title carries: stacks read as a multiplier and rounds as the remaining duration, so a badge capped at "99+" still reveals its real…
- L176-181 `static chip_count_text(status_id: String, count: int) -> String` — The count a chip prints beside the status name: the round count with no parenthetical, so `Regeneration · 3` stays a badge instead of a sentence. The full phras…
- L186-187 `static count_mode_of(status_id: String) -> String` — The count mode `statuses.json` declares for `status_id`, defaulting to stacks for an id the file does not know yet.

Private:
- L191-199 `_signature`
- L202-252 `_create_badge`

Uses: HudTooltipOverlay, KeywordGlossary, StatusIconCatalog, StatusRegistry, TranslationLoader, Unit
Used by: GDTest/UnitHealthBarTest.gd, GDTest/UnitHudReadabilityTest.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: —

