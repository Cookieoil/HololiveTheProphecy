<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitHealthBar.gd` — `class_name UnitHealthBar` extends `RefCounted`

`600` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the HP / shield bar of one `UnitUI`: the display lag behind the model, the damage chip, the shield flash, the dynamic bar scale, the death shatter and ever…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `HIT_FLASH_TIME: float = 0.4`
- L16 `CHIP_HOLD_TIME: float = 0.35` — How long the lost chunk lingers before it starts draining.
- L17 `CHIP_DRAIN_SPEED: float = 9.0`
- L18 `HEAL_FILL_SPEED: float = 10.0`
- L19 `SHIELD_GAIN_SPEED: float = 14.0`
- L21 `SHIELD_DECAY_SPEED: float = 9.0` — Expiry shrink, not a hit: a round-end decay must never flash the shield red.
- L22 `SHIELD_FLASH_TIME: float = 0.28`
- L23 `CAP_EXPAND_SPEED: float = 18.0`
- L24 `CAP_SHRINK_SPEED: float = 6.0`
- L32 `SHIELD_INK: Color = Color(0.96, 0.98, 1.0, 1.0)` — Flat graphic grammar: one ink keyline, a light frame line and a matte slate trough - the card face and status tile treatment - so the rail reads as drawn UI ove…
- L33 `SHIELD_FILL: Color = Color(0.87, 0.92, 0.98, 1.0)`
- L34 `FRAME_INK: Color = Color(0.04, 0.05, 0.08, 1.0)`
- L35 `FRAME_LIGHT: Color = Color(0.62, 0.67, 0.77, 1.0)`
- L36 `FRAME_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L37 `TROUGH_COLOR: Color = Color(0.13, 0.15, 0.20, 1.0)`
- L38 `TROUGH_CONTRAST: Color = Color(0.0, 0.0, 0.0, 1.0)`
- L39 `FRAME_WIDTH: float = 2.0`
- L40 `ALLY_FILL: Color = Color(0.25, 0.78, 0.36, 1.0)`
- L41 `ENEMY_FILL: Color = Color(0.85, 0.26, 0.27, 1.0)`
- L42 `CHIP_FILL: Color = Color(0.42, 0.13, 0.15, 1.0)`
- L43 `GROWTH_COLOR: Color = Color(0.55, 1.0, 0.62, 0.92)`
- L44 `SHIELD_GROWTH_COLOR: Color = Color(0.88, 0.96, 1.0, 0.85)`
- L45 `CHIP_FLASH_COLOR: Color = Color(1.0, 0.93, 0.85, 1.0)`
- L47 `SHATTER_DURATION: float = 0.28`
- L48 `SHATTER_WAVE_TIME: float = 0.14`
- L49 `SHATTER_SHARD_LIFE: float = 0.16`
- L54 `SHATTER_SEED: int = 0x53484154` — The shatter is view state only, but it must not draw from the global RNG: a bare `randf()` would make the whole battle non-reproducible from its run seed (see G…
- L56 `SHATTER_COLS: int = 12` — The shard grid the bar is cut into: columns, rows and the pieces per cell.
- L57 `SHATTER_ROWS: int = 2`
- L58 `SHATTER_SUBDIV: int = 2`

State:
- L62 `_display_hp: float = 0.0`
- L63 `_display_shield: float = 0.0`
- L64 `_target_hp: float = 0.0`
- L65 `_target_shield: float = 0.0`
- L66 `_prev_target_shield: float = 0.0`
- L68 `_chip_total: float = 0.0`
- L69 `_chip_hold_timer: float = 0.0`
- L70 `_display_max_cap: float = 1.0`
- L72 `_hit_flash_timer: float = 0.0`
- L73 `_shield_flash_timer: float = 0.0`
- L75 `_pending_hits: Array[Dictionary] = []`
- L76 `_withheld_hp: float = 0.0`
- L77 `_withheld_shield: float = 0.0`
- L78 `_last_landed_hp: int = 0`
- L79 `_last_landed_shield: int = 0`
- L81 `_was_dead: bool = false`
- L82 `_pending_death_timer: float = -1.0`
- L83 `_shatter_timer: float = 0.0`
- L84 `_shatter_shards: Array[Dictionary] = []`
- L85 `_dirty: bool = true`

Public API:
- L96-124 `step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary` — One frame of the bar. `delays` carries the sprite's two reaction delays (`hit_flash`, `death`); `canvas_size` is the canvas it draws on. Returns the side effect…
- L144-154 `draw(canvas: Control, unit: Unit) -> void` — Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`. A dead unit draws only the shatter: there is no bar left to show.
- L159-174 `reset(unit: Unit) -> void` — Starts a fresh binding for `unit`: the bar is filled from the model, and nothing of a previous life (shards, a pending death, hits still in flight) survives.
- L179-180 `mark_dirty() -> void` — Forces the next `step()` to ask for a redraw, for a change the bar cannot see on its own (the accessibility profile repainting the bezel, a theme swap).
- L186-197 `record_damage(hp_lost: int, shield_lost: int, delay: float) -> bool` — The model already changed: hold the bar at its pre-hit values until the hit animation connects, then drop everything in one go. Returns false when there is noth…
- L202-205 `clear_pending_hits() -> void` — Drops every hit that has not landed yet, so a death or a reset cannot leave the bar showing a value the unit no longer has.
- L211-229 `trigger_death_shatter(canvas_size: Vector2) -> void` — Fills the bar with shards of itself, thrown outwards from the split, and starts the shatter clock. The scatter comes from a generator re-seeded here, so the sam…

Private:
- L127-139 `_step_result`
- L234-247 `_step_death_timer`
- L250-263 `_step_revival`
- L266-290 `_land_matured_hits`
- L293-299 `_arm_damage_chip`
- L302-321 `_step_shatter`
- L324-343 `_step_hp_and_shield`
- L346-350 `_approach`
- L353-371 `_step_chip_and_cap`
- L375-409 `_make_shard`
- L412-425 `_draw_death_shatter`
- L428-442 `_draw_shatter_beam`
- L445-467 `_draw_shatter_split`
- L470-495 `_draw_shatter_shards`
- L499-503 `_draw_frame`
- L506-529 `_draw_bar_segments`
- L533-541 `_draw_damage_chip`
- L544-562 `_draw_shield_segment`
- L565-581 `_draw_bar_ticks`
- L584-587 `_bar_rect`
- L590-598 `_get_tick_step`

Uses: AccessibilityProfile, Unit
Used by: GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

