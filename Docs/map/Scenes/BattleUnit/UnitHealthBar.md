<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitHealthBar.gd` — `class_name UnitHealthBar` extends `RefCounted`

`832` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the HP / shield bar of one `UnitUI`: the display lag behind the model, the damage chip, the shield flash, the dynamic bar scale, the death shatter and ever…

Sections: Enums · Constants · Private Variables · Public Methods · Private Methods
- L17-22 `enum FrameState` = NORMAL, BOSS, DEFENSIVE, EXECUTE
- L24-28 `enum ShieldType` = NORMAL, PHYSICAL, MAGIC

Constants:
- L33 `HIT_FLASH_TIME: float = 0.4`
- L35 `CHIP_HOLD_TIME: float = 0.35` — How long the lost chunk lingers before it starts draining.
- L36 `CHIP_DRAIN_SPEED: float = 9.0`
- L37 `HEAL_FILL_SPEED: float = 10.0`
- L38 `SHIELD_GAIN_SPEED: float = 14.0`
- L40 `SHIELD_DECAY_SPEED: float = 9.0` — Expiry shrink, not a hit: a round-end decay must never flash the shield red.
- L41 `SHIELD_FLASH_TIME: float = 0.28`
- L42 `CAP_EXPAND_SPEED: float = 18.0`
- L43 `CAP_SHRINK_SPEED: float = 6.0`
- L50 `SHIELD_INK: Color = Color(0.96, 0.98, 1.0, 1.0)` — League rail grammar: an ink keyline under a metallic bezel around a near-black trough, with top-lit fills and a hanging-tick scale that runs over the HP *and* t…
- L51 `FRAME_INK: Color = Color(0.03, 0.04, 0.06, 1.0)`
- L52 `FRAME_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L54 `FRAME_WIDTH: float = 2.0` — One ink keyline plus one bezel band on every side: what the fills are inset by.
- L55 `BEZEL_INSET: float = 1.0`
- L56 `TROUGH_COLOR: Color = Color(0.06, 0.07, 0.10, 1.0)`
- L57 `TROUGH_CONTRAST: Color = Color(0.0, 0.0, 0.0, 1.0)`
- L58 `RAIL_KEYLINE_COLOR: Color = Color(0.01, 0.02, 0.03, 0.85)`
- L59 `ALLY_FILL: Color = Color(0.26, 0.78, 0.22, 1.0)`
- L61 `ALLY_COLORBLIND_FILL: Color = Color(0.92, 0.72, 0.12, 1.0)` — The self bar a colour-blind player reads: League's own gold-yellow, never a second green.
- L62 `ENEMY_FILL: Color = Color(0.82, 0.18, 0.16, 1.0)`
- L63 `SHIELD_FILL: Color = Color(0.84, 0.89, 0.95, 1.0)`
- L64 `SHIELD_PHYSICAL_FILL: Color = Color(0.94, 0.62, 0.18, 1.0)`
- L65 `SHIELD_MAGIC_FILL: Color = Color(0.64, 0.44, 0.94, 1.0)`
- L66 `GROWTH_COLOR: Color = Color(0.46, 1.0, 0.52, 0.92)`
- L67 `SHIELD_GROWTH_COLOR: Color = Color(0.88, 0.96, 1.0, 0.85)`
- L68 `CHIP_FILL: Color = Color(0.97, 0.47, 0.15, 1.0)`
- L69 `CHIP_WALL_COLOR: Color = Color(1.0, 0.90, 0.70, 0.95)`
- L70 `CHIP_FLASH_COLOR: Color = Color(1.0, 0.97, 0.88, 1.0)`
- L71 `TOP_LIT: float = 0.28`
- L72 `BOTTOM_ANCHOR: float = 0.30`
- L73 `TOP_LIT_BAND: float = 0.30`
- L74 `BOTTOM_ANCHOR_BAND: float = 0.30`
- L75 `SPECULAR_LIFT: float = 0.62`
- L76 `TICK_MINOR_HEIGHT: float = 0.58`
- L77 `TICK_MINOR_WIDTH: float = 1.0`
- L78 `TICK_MAJOR_WIDTH: float = 1.8`
- L79 `TICK_MINOR_COLOR: Color = Color(0.02, 0.03, 0.04, 0.80)`
- L80 `TICK_MAJOR_COLOR: Color = Color(0.01, 0.02, 0.03, 0.92)`
- L81 `TICK_CONTRAST_COLOR: Color = Color(0.0, 0.0, 0.0, 1.0)`
- L82 `EXECUTE_NOTCH_COLOR: Color = Color(1.0, 0.28, 0.24, 1.0)`
- L83 `EXECUTE_NOTCH_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L84 `BOSS_UNIT_ID: String = "boss_enemy"`
- L87 `FRAME_STYLES: Dictionary = {` — The bezel each frame state wears: `base` body, `light` top line, `shade` bottom line and the `accent` the fins take. The state comes from the unit unless one is…
- L114 `SHATTER_DURATION: float = 0.28`
- L115 `SHATTER_WAVE_TIME: float = 0.14`
- L116 `SHATTER_SHARD_LIFE: float = 0.16`
- L121 `SHATTER_SEED: int = 0x53484154` — The shatter is view state only, but it must not draw from the global RNG: a bare `randf()` would make the whole battle non-reproducible from its run seed (see G…
- L123 `SHATTER_COLS: int = 12` — The shard grid the bar is cut into: columns, rows and the pieces per cell.
- L124 `SHATTER_ROWS: int = 2`
- L125 `SHATTER_SUBDIV: int = 2`

State:
- L129 `_display_hp: float = 0.0`
- L130 `_display_shield: float = 0.0`
- L131 `_target_hp: float = 0.0`
- L132 `_target_shield: float = 0.0`
- L133 `_prev_target_shield: float = 0.0`
- L135 `_chip_total: float = 0.0`
- L136 `_chip_hold_timer: float = 0.0`
- L137 `_display_max_cap: float = 1.0`
- L139 `_hit_flash_timer: float = 0.0`
- L140 `_shield_flash_timer: float = 0.0`
- L142 `_pending_hits: Array[Dictionary] = []`
- L143 `_withheld_hp: float = 0.0`
- L144 `_withheld_shield: float = 0.0`
- L145 `_last_landed_hp: int = 0`
- L146 `_last_landed_shield: int = 0`
- L148 `_was_dead: bool = false`
- L149 `_pending_death_timer: float = -1.0`
- L150 `_shatter_timer: float = 0.0`
- L151 `_shatter_shards: Array[Dictionary] = []`
- L152 `_dirty: bool = true`
- L154 `_frame_state_pinned: bool = false`
- L155 `_pinned_frame_state: FrameState = FrameState.NORMAL`
- L156 `_shield_type: ShieldType = ShieldType.NORMAL`
- L157 `_execute_threshold: float = 0.0`

Public API:
- L168-196 `step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary` — One frame of the bar. `delays` carries the sprite's two reaction delays (`hit_flash`, `death`); `canvas_size` is the canvas it draws on. Returns the side effect…
- L216-231 `draw(canvas: Control, unit: Unit) -> void` — Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`. A dead unit draws only the shatter: there is no bar left to show.
- L236-251 `reset(unit: Unit) -> void` — Starts a fresh binding for `unit`: the bar is filled from the model, and nothing of a previous life (shards, a pending death, hits still in flight) survives.
- L256-257 `mark_dirty() -> void` — Forces the next `step()` to ask for a redraw, for a change the bar cannot see on its own (the accessibility profile repainting the bezel, a theme swap).
- L262-267 `set_frame_state(state: FrameState) -> void` — Pins the frame the bar wears, whatever the unit looks like (a warded boss, an executing debuff). `clear_frame_state_pin()` hands the bar back to `resolve_frame_…
- L271-275 `clear_frame_state_pin() -> void` — Releases the pin, so the frame follows the unit again.
- L280-285 `resolve_frame_state(unit: Unit) -> FrameState` — The frame this bar wears for `unit`: the pinned state when one was set, else the boss bezel for a boss template, else the neutral steel rail.
- L289-293 `set_shield_type(kind: ShieldType) -> void` — The shield family the segment wears; a family change repaints on the next step.
- L298-303 `set_execute_threshold(hp: float) -> void` — The HP a skill would execute below, marked on the rail with a notch; 0 draws none. The threshold is in the unit's own HP, so a rescale moves the notch with the…
- L309-320 `record_damage(hp_lost: int, shield_lost: int, delay: float) -> bool` — The model already changed: hold the bar at its pre-hit values until the hit animation connects, then drop everything in one go. Returns false when there is noth…
- L325-328 `clear_pending_hits() -> void` — Drops every hit that has not landed yet, so a death or a reset cannot leave the bar showing a value the unit no longer has.
- L334-352 `trigger_death_shatter(canvas_size: Vector2) -> void` — Fills the bar with shards of itself, thrown outwards from the split, and starts the shatter clock. The scatter comes from a generator re-seeded here, so the sam…

Private:
- L199-211 `_step_result`
- L357-370 `_step_death_timer`
- L373-386 `_step_revival`
- L389-413 `_land_matured_hits`
- L416-422 `_arm_damage_chip`
- L425-444 `_step_shatter`
- L447-466 `_step_hp_and_shield`
- L469-473 `_approach`
- L476-494 `_step_chip_and_cap`
- L498-532 `_make_shard`
- L535-548 `_draw_death_shatter`
- L551-565 `_draw_shatter_beam`
- L568-590 `_draw_shatter_split`
- L593-618 `_draw_shatter_shards`
- L622-637 `_draw_frame`
- L640-668 `_draw_bar_segments`
- L671-686 `_draw_shaded_fill`
- L689-696 `_shield_body`
- L700-711 `_draw_damage_chip`
- L714-732 `_draw_shield_segment`
- L735-749 `_draw_bar_ticks`
- L752-763 `_tick_positions`
- L766-768 `_draw_rail_keyline`
- L771-787 `_draw_execute_notch`
- L790-813 `_draw_frame_accents`
- L816-819 `_bar_rect`
- L822-830 `_get_tick_step`

Uses: AccessibilityProfile, Unit
Used by: GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

