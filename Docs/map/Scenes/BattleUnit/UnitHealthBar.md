<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitHealthBar.gd` — `class_name UnitHealthBar` extends `RefCounted`

`851` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the HP / shield bar of one `UnitUI`: the display lag behind the model, the damage chip, the shield flash, the dynamic bar scale, the death shatter and ever…

Sections: Enums · Constants · Private Variables · Public Methods · Private Methods
- L17-22 `enum FrameState` = NORMAL, BOSS, DEFENSIVE, EXECUTE
- L24-28 `enum ShieldType` = NORMAL, PHYSICAL, MAGIC

Constants:
- L33 `HIT_FLASH_TIME: float = 0.4`
- L35 `CHIP_HOLD_TIME: float = 0.2` — How long the lost chunk lingers before it starts draining.
- L37 `CHIP_DRAIN_TIME: float = 0.35` — A fixed drain clock rather than an exponential chase, so the trail eases from rest to rest.
- L38 `HEAL_FILL_SPEED: float = 10.0`
- L39 `SHIELD_GAIN_SPEED: float = 14.0`
- L41 `SHIELD_DECAY_SPEED: float = 9.0` — Expiry shrink, not a hit: a round-end decay must never flash the shield red.
- L42 `SHIELD_FLASH_TIME: float = 0.28`
- L43 `CAP_EXPAND_SPEED: float = 18.0`
- L44 `CAP_SHRINK_SPEED: float = 6.0`
- L51 `FRAME_INK: Color = Color(0.03, 0.04, 0.06, 1.0)` — League rail grammar: an ink keyline under a metallic bezel around a near-black trough, with top-lit fills and a hanging-tick scale that runs over the HP *and* t…
- L52 `FRAME_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L55 `FRAME_WIDTH: float = 3.0` — Two 1px ink rings around a 1px bezel: what the fills are inset by. Filled rings, never a stroked rect - a 1px stroke lands a half pixel over the bezel and reads…
- L56 `FRAME_KEYLINE_WIDTH: float = 1.0`
- L57 `BEZEL_WIDTH: float = 1.0`
- L58 `INNER_KEYLINE_WIDTH: float = 1.0`
- L59 `TROUGH_COLOR: Color = Color(0.06, 0.07, 0.10, 1.0)`
- L60 `TROUGH_CONTRAST: Color = Color(0.0, 0.0, 0.0, 1.0)`
- L61 `ALLY_FILL: Color = Color(0.26, 0.78, 0.22, 1.0)`
- L63 `ALLY_COLORBLIND_FILL: Color = Color(0.92, 0.72, 0.12, 1.0)` — The self bar a colour-blind player reads: League's own gold-yellow, never a second green.
- L64 `ENEMY_FILL: Color = Color(0.82, 0.18, 0.16, 1.0)`
- L65 `SHIELD_FILL: Color = Color(0.84, 0.89, 0.95, 1.0)`
- L66 `SHIELD_PHYSICAL_FILL: Color = Color(0.94, 0.62, 0.18, 1.0)`
- L67 `SHIELD_MAGIC_FILL: Color = Color(0.64, 0.44, 0.94, 1.0)`
- L68 `GROWTH_COLOR: Color = Color(0.46, 1.0, 0.52, 0.92)`
- L69 `SHIELD_GROWTH_COLOR: Color = Color(0.88, 0.96, 1.0, 0.85)`
- L71 `CHIP_FILL: Color = Color(0.94, 0.33, 0.27, 1.0)` — The HP it lost: a slight red, brighter than ENEMY_FILL so it separates on an enemy rail too.
- L72 `CHIP_FLASH_COLOR: Color = Color(1.0, 0.87, 0.85, 1.0)`
- L73 `TOP_LIT: float = 0.28`
- L74 `BOTTOM_ANCHOR: float = 0.30`
- L75 `TOP_LIT_BAND: float = 0.30`
- L76 `BOTTOM_ANCHOR_BAND: float = 0.30`
- L77 `SPECULAR_LIFT: float = 0.40`
- L78 `TICK_MINOR_HEIGHT: float = 0.58`
- L79 `TICK_MINOR_WIDTH: float = 1.0`
- L80 `TICK_MAJOR_WIDTH: float = 2.0`
- L81 `TICK_MINOR_COLOR: Color = Color(0.02, 0.03, 0.04, 0.80)`
- L82 `TICK_MAJOR_COLOR: Color = Color(0.01, 0.02, 0.03, 0.92)`
- L83 `TICK_CONTRAST_COLOR: Color = Color(0.0, 0.0, 0.0, 1.0)`
- L84 `EXECUTE_NOTCH_COLOR: Color = Color(1.0, 0.28, 0.24, 1.0)`
- L85 `EXECUTE_NOTCH_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L89 `FRAME_STYLES: Dictionary = {` — The bezel each frame state wears: `base` body, `light` top line, `shade` bottom line and the `accent` the fins take. The state comes from the unit unless one is…
- L116 `SHATTER_DURATION: float = 0.28`
- L117 `SHATTER_WAVE_TIME: float = 0.14`
- L118 `SHATTER_SHARD_LIFE: float = 0.16`
- L123 `SHATTER_SEED: int = 0x53484154` — The shatter is view state only, but it must not draw from the global RNG: a bare `randf()` would make the whole battle non-reproducible from its run seed (see G…
- L125 `SHATTER_COLS: int = 12` — The shard grid the bar is cut into: columns, rows and the pieces per cell.
- L126 `SHATTER_ROWS: int = 2`
- L127 `SHATTER_SUBDIV: int = 2`

State:
- L131 `_display_hp: float = 0.0`
- L132 `_display_shield: float = 0.0`
- L133 `_target_hp: float = 0.0`
- L134 `_target_shield: float = 0.0`
- L135 `_prev_target_shield: float = 0.0`
- L137 `_chip_hp: float = 0.0`
- L138 `_chip_drain_from: float = 0.0`
- L139 `_chip_drain_progress: float = 1.0`
- L140 `_chip_hold_timer: float = 0.0`
- L141 `_display_max_cap: float = 1.0`
- L143 `_hit_flash_timer: float = 0.0`
- L144 `_shield_flash_timer: float = 0.0`
- L146 `_pending_hits: Array[Dictionary] = []`
- L147 `_withheld_hp: float = 0.0`
- L148 `_withheld_shield: float = 0.0`
- L149 `_last_landed_hp: int = 0`
- L150 `_last_landed_shield: int = 0`
- L152 `_was_dead: bool = false`
- L153 `_pending_death_timer: float = -1.0`
- L154 `_shatter_timer: float = 0.0`
- L155 `_shatter_shards: Array[Dictionary] = []`
- L156 `_dirty: bool = true`
- L158 `_frame_state_pinned: bool = false`
- L159 `_pinned_frame_state: FrameState = FrameState.NORMAL`
- L160 `_shield_type: ShieldType = ShieldType.NORMAL`
- L161 `_execute_threshold: float = 0.0`

Public API:
- L172-200 `step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary` — One frame of the bar. `delays` carries the sprite's two reaction delays (`hit_flash`, `death`); `canvas_size` is the canvas it draws on. Returns the side effect…
- L220-234 `draw(canvas: Control, unit: Unit) -> void` — Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`. A dead unit draws only the shatter: there is no bar left to show.
- L239-260 `reset(unit: Unit) -> void` — Starts a fresh binding for `unit`: the bar is filled from the model, and nothing of a previous life (shards, a pending death, hits still in flight) survives.
- L265-266 `mark_dirty() -> void` — Forces the next `step()` to ask for a redraw, for a change the bar cannot see on its own (the accessibility profile repainting the bezel, a theme swap).
- L271-276 `set_frame_state(state: FrameState) -> void` — Pins the frame the bar wears, whatever the unit looks like (a warded boss, an executing debuff). `clear_frame_state_pin()` hands the bar back to `resolve_frame_…
- L280-284 `clear_frame_state_pin() -> void` — Releases the pin, so the frame follows the unit again.
- L289-294 `resolve_frame_state(unit: Unit) -> FrameState` — The frame this bar wears for `unit`: the pinned state when one was set, else the boss bezel for a boss template, else the neutral steel rail.
- L298-302 `set_shield_type(kind: ShieldType) -> void` — The shield family the segment wears; a family change repaints on the next step.
- L307-312 `set_execute_threshold(hp: float) -> void` — The HP a skill would execute below, marked on the rail with a notch; 0 draws none. The threshold is in the unit's own HP, so a rescale moves the notch with the…
- L318-329 `record_damage(hp_lost: int, shield_lost: int, delay: float) -> bool` — The model already changed: hold the bar at its pre-hit values until the hit animation connects, then drop everything in one go. Returns false when there is noth…
- L334-337 `clear_pending_hits() -> void` — Drops every hit that has not landed yet, so a death or a reset cannot leave the bar showing a value the unit no longer has.
- L343-361 `trigger_death_shatter(canvas_size: Vector2) -> void` — Fills the bar with shards of itself, thrown outwards from the split, and starts the shatter clock. The scatter comes from a generator re-seeded here, so the sam…

Private:
- L203-215 `_step_result`
- L366-379 `_step_death_timer`
- L382-397 `_step_revival`
- L400-424 `_land_matured_hits`
- L428-438 `_arm_damage_chip`
- L441-460 `_step_shatter`
- L463-480 `_step_hp_and_shield`
- L483-487 `_approach`
- L490-512 `_step_chip_and_cap`
- L516-550 `_make_shard`
- L553-566 `_draw_death_shatter`
- L569-583 `_draw_shatter_beam`
- L586-608 `_draw_shatter_split`
- L611-636 `_draw_shatter_shards`
- L639-659 `_draw_frame`
- L662-691 `_draw_bar_segments`
- L694-709 `_draw_shaded_fill`
- L712-719 `_shield_body`
- L722-724 `_draw_damage_chip`
- L727-741 `_draw_shield_segment`
- L744-748 `_seam_rect`
- L751-760 `_draw_bar_ticks`
- L763-773 `_tick_rect`
- L776-787 `_tick_positions`
- L790-806 `_draw_execute_notch`
- L809-832 `_draw_frame_accents`
- L835-838 `_bar_rect`
- L841-849 `_get_tick_step`

Uses: AccessibilityProfile, Unit
Used by: GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

