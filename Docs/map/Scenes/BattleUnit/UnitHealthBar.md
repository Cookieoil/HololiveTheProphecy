<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitHealthBar.gd` — `class_name UnitHealthBar` extends `RefCounted`

`583` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the HP / shield bar of one `UnitUI`: the display lag behind the model, the damage chip, the shield flash, the dynamic bar scale, the death shatter and ever…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L17 `HIT_FLASH_TIME: float = 0.4`
- L18 `CHIP_HOLD_TIME: float`
- L19 `CHIP_DRAIN_SPEED: float = 9.0`
- L20 `HEAL_FILL_SPEED: float = 10.0`
- L21 `SHIELD_GAIN_SPEED: float = 14.0`
- L22 `SHIELD_DECAY_SPEED: float = 9.0  ## Expiry shrink (not a hit)`
- L23 `SHIELD_FLASH_TIME: float = 0.28`
- L24 `CAP_EXPAND_SPEED: float = 18.0`
- L25 `CAP_SHRINK_SPEED: float = 6.0`
- L27 `SHATTER_DURATION: float = 0.28`
- L28 `SHATTER_WAVE_TIME: float = 0.14`
- L29 `SHATTER_SHARD_LIFE: float = 0.16`
- L34 `SHATTER_SEED: int = 0x53484154` — The shatter is view state only, but it must not draw from the global RNG: a bare `randf()` would make the whole battle non-reproducible from its run seed (see G…
- L36 `SHATTER_COLS: int = 12` — The shard grid the bar is cut into: columns, rows and the pieces per cell.
- L37 `SHATTER_ROWS: int = 2`
- L38 `SHATTER_SUBDIV: int = 2`

State:
- L43 `_display_hp: float = 0.0` — What the bar currently shows (lags behind the Unit on purpose).
- L44 `_display_shield: float = 0.0`
- L46 `_target_hp: float = 0.0` — Where the bar is heading: real values + damage that hasn't landed yet.
- L47 `_target_shield: float = 0.0`
- L48 `_prev_target_shield: float = 0.0`
- L51 `_chip_total: float = 0.0` — Right edge of the "recently lost" chip, in HP units (HP + shield).
- L52 `_chip_hold_timer: float = 0.0`
- L53 `_display_max_cap: float = 1.0`
- L55 `_hit_flash_timer: float = 0.0`
- L56 `_shield_flash_timer: float = 0.0`
- L59 `_pending_hits: Array[Dictionary] = []` — Hits that already happened in the model but haven't landed visually.
- L61 `_withheld_hp: float = 0.0` — Sum of pending losses. Added back so the bar keeps showing pre-hit values.
- L62 `_withheld_shield: float = 0.0`
- L64 `_was_dead: bool = false`
- L65 `_pending_death_timer: float = -1.0`
- L66 `_shatter_timer: float = 0.0`
- L67 `_shatter_shards: Array[Dictionary] = []`

Public API:
- L82-115 `step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary` — One frame of the bar. `delays` carries the two reaction delays the owner reads off the sprite (`hit_flash` for a hit, `death` for the death visual) and `canvas_…
- L120-129 `draw(canvas: Control, unit: Unit) -> void` — Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`. A dead unit draws only the shatter: there is no bar left to show.
- L134-148 `reset(unit: Unit) -> void` — Starts a fresh binding for `unit`: the bar is filled from the model, and nothing of a previous life (shards, a pending death, hits still in flight) survives.
- L154-164 `record_damage(hp_lost: int, shield_lost: int, delay: float) -> bool` — The model already changed: hold the bar at its pre-hit values until the hit animation connects, then drop everything in one go. Returns false when there is noth…
- L169-172 `clear_pending_hits() -> void` — Drops every hit that has not landed yet, so a death or a reset cannot leave the bar showing a value the unit no longer has.
- L178-196 `trigger_death_shatter(canvas_size: Vector2) -> void` — Fills the bar with shards of itself, thrown outwards from the split, and starts the shatter clock. The scatter comes from a generator re-seeded here, so the sam…

Private:
- L203-216 `_step_death_timer`
- L221-233 `_step_revival`
- L239-258 `_land_matured_hits`
- L263-268 `_arm_damage_chip`
- L273-292 `_step_shatter`
- L297-312 `_step_hp_and_shield`
- L318-322 `_approach`
- L327-340 `_step_chip_and_cap`
- L346-380 `_make_shard`
- L385-396 `_draw_death_shatter`
- L400-414 `_draw_shatter_beam`
- L419-437 `_draw_shatter_split`
- L442-467 `_draw_shatter_shards`
- L472-519 `_draw_bar_segments`
- L524-540 `_draw_shield_segment`
- L545-560 `_draw_bar_ticks`
- L565-568 `_bar_rect`
- L573-581 `_get_tick_step`

Uses: Unit
Used by: GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

