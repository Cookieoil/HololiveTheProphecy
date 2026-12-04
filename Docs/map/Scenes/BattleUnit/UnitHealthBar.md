<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitHealthBar.gd` — `class_name UnitHealthBar` extends `RefCounted`

`560` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the HP / shield bar of one `UnitUI`: the display lag behind the model, the damage chip, the shield flash, the dynamic bar scale, the death shatter and ever…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `HIT_FLASH_TIME: float = 0.4`
- L15 `CHIP_HOLD_TIME: float`
- L16 `CHIP_DRAIN_SPEED: float = 9.0`
- L17 `HEAL_FILL_SPEED: float = 10.0`
- L18 `SHIELD_GAIN_SPEED: float = 14.0`
- L19 `SHIELD_DECAY_SPEED: float = 9.0  ## Expiry shrink (not a hit)`
- L20 `SHIELD_FLASH_TIME: float = 0.28`
- L21 `CAP_EXPAND_SPEED: float = 18.0`
- L22 `CAP_SHRINK_SPEED: float = 6.0`
- L24 `SHATTER_DURATION: float = 0.28`
- L25 `SHATTER_WAVE_TIME: float = 0.14`
- L26 `SHATTER_SHARD_LIFE: float = 0.16`
- L31 `SHATTER_SEED: int = 0x53484154` — The shatter is view state only, but it must not draw from the global RNG: a bare `randf()` would make the whole battle non-reproducible from its run seed (see G…
- L33 `SHATTER_COLS: int = 12` — The shard grid the bar is cut into: columns, rows and the pieces per cell.
- L34 `SHATTER_ROWS: int = 2`
- L35 `SHATTER_SUBDIV: int = 2`

State:
- L39 `_display_hp: float = 0.0`
- L40 `_display_shield: float = 0.0`
- L41 `_target_hp: float = 0.0`
- L42 `_target_shield: float = 0.0`
- L43 `_prev_target_shield: float = 0.0`
- L45 `_chip_total: float = 0.0`
- L46 `_chip_hold_timer: float = 0.0`
- L47 `_display_max_cap: float = 1.0`
- L49 `_hit_flash_timer: float = 0.0`
- L50 `_shield_flash_timer: float = 0.0`
- L52 `_pending_hits: Array[Dictionary] = []`
- L54 `_withheld_hp: float = 0.0`
- L55 `_withheld_shield: float = 0.0`
- L57 `_was_dead: bool = false`
- L58 `_pending_death_timer: float = -1.0`
- L59 `_shatter_timer: float = 0.0`
- L60 `_shatter_shards: Array[Dictionary] = []`

Public API:
- L75-108 `step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary` — One frame of the bar. `delays` carries the two reaction delays the owner reads off the sprite (`hit_flash` for a hit, `death` for the death visual) and `canvas_…
- L113-122 `draw(canvas: Control, unit: Unit) -> void` — Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`. A dead unit draws only the shatter: there is no bar left to show.
- L127-141 `reset(unit: Unit) -> void` — Starts a fresh binding for `unit`: the bar is filled from the model, and nothing of a previous life (shards, a pending death, hits still in flight) survives.
- L147-157 `record_damage(hp_lost: int, shield_lost: int, delay: float) -> bool` — The model already changed: hold the bar at its pre-hit values until the hit animation connects, then drop everything in one go. Returns false when there is noth…
- L162-165 `clear_pending_hits() -> void` — Drops every hit that has not landed yet, so a death or a reset cannot leave the bar showing a value the unit no longer has.
- L171-189 `trigger_death_shatter(canvas_size: Vector2) -> void` — Fills the bar with shards of itself, thrown outwards from the split, and starts the shatter clock. The scatter comes from a generator re-seeded here, so the sam…

Private:
- L194-207 `_step_death_timer`
- L212-224 `_step_revival`
- L230-249 `_land_matured_hits`
- L254-260 `_arm_damage_chip`
- L263-282 `_step_shatter`
- L287-302 `_step_hp_and_shield`
- L308-312 `_approach`
- L315-328 `_step_chip_and_cap`
- L334-368 `_make_shard`
- L371-384 `_draw_death_shatter`
- L387-401 `_draw_shatter_beam`
- L404-426 `_draw_shatter_split`
- L429-454 `_draw_shatter_shards`
- L457-504 `_draw_bar_segments`
- L507-523 `_draw_shield_segment`
- L526-541 `_draw_bar_ticks`
- L544-547 `_bar_rect`
- L550-558 `_get_tick_step`

Uses: AccessibilityProfile, Unit
Used by: GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

