<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitHealthBar.gd` — `class_name UnitHealthBar` extends `RefCounted`

`702` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L25 `PREVIEW_PULSE_SPEED: float = 3.2` — The projected-loss overlay a hover paints over the live segments.
- L26 `PREVIEW_HATCH_STEP: float = 6.0`
- L27 `PREVIEW_DAMAGE_INK: Color = Color(1.0, 0.36, 0.24)`
- L28 `PREVIEW_LETHAL_INK: Color = Color(1.0, 0.22, 0.26)`
- L29 `PREVIEW_TRUE_INK: Color = Color(0.86, 0.32, 0.96)`
- L30 `PREVIEW_SHIELD_INK: Color = Color(0.18, 0.28, 0.42)`
- L31 `PREVIEW_HATCH_INK: Color = Color(0.05, 0.03, 0.04, 0.45)`
- L33 `SHATTER_DURATION: float = 0.28`
- L34 `SHATTER_WAVE_TIME: float = 0.14`
- L35 `SHATTER_SHARD_LIFE: float = 0.16`
- L40 `SHATTER_SEED: int = 0x53484154` — The shatter is view state only, but it must not draw from the global RNG: a bare `randf()` would make the whole battle non-reproducible from its run seed (see G…
- L42 `SHATTER_COLS: int = 12` — The shard grid the bar is cut into: columns, rows and the pieces per cell.
- L43 `SHATTER_ROWS: int = 2`
- L44 `SHATTER_SUBDIV: int = 2`

State:
- L48 `_display_hp: float = 0.0`
- L49 `_display_shield: float = 0.0`
- L50 `_target_hp: float = 0.0`
- L51 `_target_shield: float = 0.0`
- L52 `_prev_target_shield: float = 0.0`
- L54 `_chip_total: float = 0.0`
- L55 `_chip_hold_timer: float = 0.0`
- L56 `_display_max_cap: float = 1.0`
- L58 `_hit_flash_timer: float = 0.0`
- L59 `_shield_flash_timer: float = 0.0`
- L61 `_pending_hits: Array[Dictionary] = []`
- L63 `_withheld_hp: float = 0.0`
- L64 `_withheld_shield: float = 0.0`
- L66 `_was_dead: bool = false`
- L67 `_pending_death_timer: float = -1.0`
- L68 `_shatter_timer: float = 0.0`
- L69 `_shatter_shards: Array[Dictionary] = []`
- L71 `_preview: Dictionary = {}`
- L72 `_preview_pulse: float = 0.0`

Public API:
- L87-121 `step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary` — One frame of the bar. `delays` carries the two reaction delays the owner reads off the sprite (`hit_flash` for a hit, `death` for the death visual) and `canvas_…
- L126-136 `draw(canvas: Control, unit: Unit) -> void` — Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`. A dead unit draws only the shatter: there is no bar left to show.
- L141-155 `reset(unit: Unit) -> void` — Starts a fresh binding for `unit`: the bar is filled from the model, and nothing of a previous life (shards, a pending death, hits still in flight) survives.
- L161-171 `record_damage(hp_lost: int, shield_lost: int, delay: float) -> bool` — The model already changed: hold the bar at its pre-hit values until the hit animation connects, then drop everything in one go. Returns false when there is noth…
- L176-179 `clear_pending_hits() -> void` — Drops every hit that has not landed yet, so a death or a reset cannot leave the bar showing a value the unit no longer has.
- L185-203 `trigger_death_shatter(canvas_size: Vector2) -> void` — Fills the bar with shards of itself, thrown outwards from the split, and starts the shatter clock. The scatter comes from a generator re-seeded here, so the sam…
- L215-228 `static preview_bands(row: Dictionary) -> Dictionary[String, float]` — The two bands one projected row covers, in model HP, ready for `_bar_rect()`. `CombatDamagePreview` hands back the *projected* value - `hp` is what the target i…
- L235-236 `set_damage_preview(preview: Dictionary) -> void` — Lays the loss a hover is projecting over the live segments, and keeps it there until the skill resolves or the pointer leaves. `preview` is one row from CombatD…
- L240-242 `clear_damage_preview() -> void` — Drops the projection, so the bar reads as the board actually is again.
- L246-247 `has_damage_preview() -> bool` — True while a projected loss is drawn on this bar.

Private:
- L252-256 `_step_preview`
- L259-272 `_step_death_timer`
- L277-289 `_step_revival`
- L295-314 `_land_matured_hits`
- L319-325 `_arm_damage_chip`
- L328-347 `_step_shatter`
- L352-367 `_step_hp_and_shield`
- L373-377 `_approach`
- L380-393 `_step_chip_and_cap`
- L399-433 `_make_shard`
- L436-449 `_draw_death_shatter`
- L452-466 `_draw_shatter_beam`
- L469-491 `_draw_shatter_split`
- L494-519 `_draw_shatter_shards`
- L522-569 `_draw_bar_segments`
- L572-588 `_draw_shield_segment`
- L591-606 `_draw_bar_ticks`
- L609-612 `_bar_rect`
- L615-623 `_get_tick_step`
- L626-658 `_draw_damage_preview`
- L661-670 `_draw_preview_hatch`
- L673-678 `_preview_flag`
- L681-689 `_preview_float`
- L692-700 `_number_of`

Uses: AccessibilityProfile, LethalPreviewBadge, Unit
Used by: GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

