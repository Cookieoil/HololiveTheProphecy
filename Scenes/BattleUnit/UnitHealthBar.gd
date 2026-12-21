class_name UnitHealthBar
extends RefCounted
## Owns the HP / shield bar of one `UnitUI`: the display lag behind the model, the
## damage chip, the shield flash, the dynamic bar scale, the death shatter and every
## pixel of the bar.
##
## Extracted from `Scenes/BattleUnit/UnitUI.gd` so the unit widget keeps the scene, the
## drop targets, the sprite and the status strip while every bar transition lives in one
## self-contained helper. It never touches the sprite, the HUD or the intent label:
## `step()` returns what the owner has to apply, so the bar cannot reach back into the
## widget that owns it.

#region Enums
## What the frame around the rail says about a unit, in the League grammar: the bezel hue
## carries the state, so a boss or a guarded unit is legible without a hover. `DEFENSIVE` and
## `EXECUTE` are wired for the skills that will set them, and the bar already draws both.
enum FrameState {
	NORMAL,
	BOSS,
	DEFENSIVE,
	EXECUTE,
}
## The shield family a segment wears, so a physical and a magic shield never read as one.
enum ShieldType {
	NORMAL,
	PHYSICAL,
	MAGIC,
}
#endregion


#region Constants
const HIT_FLASH_TIME: float = 0.4
## How long the lost chunk lingers before it starts draining.
const CHIP_HOLD_TIME: float = 0.2
## A fixed drain clock rather than an exponential chase, so the trail eases from rest to rest.
const CHIP_DRAIN_TIME: float = 0.35
const HEAL_FILL_SPEED: float = 10.0
const SHIELD_GAIN_SPEED: float = 14.0
## Expiry shrink, not a hit: a round-end decay must never flash the shield red.
const SHIELD_DECAY_SPEED: float = 9.0
const SHIELD_FLASH_TIME: float = 0.28
const CAP_EXPAND_SPEED: float = 18.0
const CAP_SHRINK_SPEED: float = 6.0

## League rail grammar: an ink keyline under a metallic bezel around a near-black trough, with
## top-lit fills and a hanging-tick scale that runs over the HP *and* the shield stacked on it.
## The numeric reading lives above the rail (UnitHpReadout), so nothing is printed over a fill
## or its ticks. The bezel carries the frame state; the hue, the ticks and the shade carry depth.
## SYNC: UnitHpReadout.SHIELD_COLOR and FloatingCombatText.SHIELD_GAIN_COLOR carry SHIELD_FILL.
const FRAME_INK: Color = Color(0.03, 0.04, 0.06, 1.0)
const FRAME_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)
## Two 1px ink rings around a 1px bezel: what the fills are inset by. Filled rings, never a
## stroked rect - a 1px stroke lands a half pixel over the bezel and reads as one thick side.
const FRAME_WIDTH: float = 3.0
const FRAME_KEYLINE_WIDTH: float = 1.0
const BEZEL_WIDTH: float = 1.0
const INNER_KEYLINE_WIDTH: float = 1.0
const TROUGH_COLOR: Color = Color(0.06, 0.07, 0.10, 1.0)
const TROUGH_CONTRAST: Color = Color(0.0, 0.0, 0.0, 1.0)
const ALLY_FILL: Color = Color(0.26, 0.78, 0.22, 1.0)
## The self bar a colour-blind player reads: League's own gold-yellow, never a second green.
const ALLY_COLORBLIND_FILL: Color = Color(0.92, 0.72, 0.12, 1.0)
const ENEMY_FILL: Color = Color(0.82, 0.18, 0.16, 1.0)
const SHIELD_FILL: Color = Color(0.84, 0.89, 0.95, 1.0)
const SHIELD_PHYSICAL_FILL: Color = Color(0.94, 0.62, 0.18, 1.0)
const SHIELD_MAGIC_FILL: Color = Color(0.64, 0.44, 0.94, 1.0)
const GROWTH_COLOR: Color = Color(0.46, 1.0, 0.52, 0.92)
const SHIELD_GROWTH_COLOR: Color = Color(0.88, 0.96, 1.0, 0.85)
## The HP it lost: a slight red, brighter than ENEMY_FILL so it separates on an enemy rail too.
const CHIP_FILL: Color = Color(0.94, 0.33, 0.27, 1.0)
const CHIP_FLASH_COLOR: Color = Color(1.0, 0.87, 0.85, 1.0)
const TOP_LIT: float = 0.20
const BOTTOM_ANCHOR: float = 0.30
const TOP_LIT_BAND: float = 0.24
const BOTTOM_ANCHOR_BAND: float = 0.30
const SPECULAR_LIFT: float = 0.26
const TICK_MINOR_HEIGHT: float = 0.58
## Tick widths in device pixels, never logical: a hairline minor and a major exactly twice it,
## re-derived from the viewport scale so a 1.5x stretch cannot inflate a divider into a chasm.
const TICK_MINOR_DEVICE_PX: float = 0.75
const TICK_MAJOR_DEVICE_RATIO: int = 2
const TICK_MINOR_COLOR: Color = Color(0.02, 0.03, 0.04, 0.92)
const TICK_MAJOR_COLOR: Color = FRAME_INK
const TICK_CONTRAST_COLOR: Color = Color(0.0, 0.0, 0.0, 1.0)
const EXECUTE_NOTCH_COLOR: Color = Color(1.0, 0.28, 0.24, 1.0)
const EXECUTE_NOTCH_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)
## The bezel each frame state wears: `base` body, `light` top line, `shade` bottom line and the
## `accent` the fins take. The state comes from the unit unless one is pinned on the bar. Under
## high-contrast text each palette is lightened, never replaced, so a state stays legible and apart.
const FRAME_STYLES: Dictionary = {
	FrameState.NORMAL: {
		"base": Color(0.29, 0.32, 0.37, 1.0),
		"light": Color(0.46, 0.50, 0.57, 1.0),
		"shade": Color(0.14, 0.16, 0.20, 1.0),
		"accent": Color(0.62, 0.67, 0.76, 1.0),
	},
	FrameState.BOSS: {
		"base": Color(0.62, 0.48, 0.20, 1.0),
		"light": Color(0.92, 0.78, 0.38, 1.0),
		"shade": Color(0.34, 0.25, 0.09, 1.0),
		"accent": Color(1.0, 0.90, 0.55, 1.0),
	},
	FrameState.DEFENSIVE: {
		"base": Color(0.72, 0.70, 0.52, 1.0),
		"light": Color(1.0, 0.95, 0.66, 1.0),
		"shade": Color(0.42, 0.40, 0.24, 1.0),
		"accent": Color(1.0, 0.98, 0.80, 1.0),
	},
	FrameState.EXECUTE: {
		"base": Color(0.64, 0.16, 0.16, 1.0),
		"light": Color(1.0, 0.40, 0.36, 1.0),
		"shade": Color(0.36, 0.06, 0.08, 1.0),
		"accent": Color(1.0, 0.60, 0.55, 1.0),
	},
}

const SHATTER_DURATION: float = 0.28
const SHATTER_WAVE_TIME: float = 0.14
const SHATTER_SHARD_LIFE: float = 0.16
## The shatter is view state only, but it must not draw from the global RNG: a bare
## `randf()` would make the whole battle non-reproducible from its run seed (see
## GDTest/DeterminismTest.gd). A local generator, re-seeded on every shatter, keeps the
## scatter varied and identical for the same frame.
const SHATTER_SEED: int = 0x53484154
## The shard grid the bar is cut into: columns, rows and the pieces per cell.
const SHATTER_COLS: int = 12
const SHATTER_ROWS: int = 2
const SHATTER_SUBDIV: int = 2
#endregion

#region Private Variables
var _display_hp: float = 0.0
var _display_shield: float = 0.0
var _target_hp: float = 0.0
var _target_shield: float = 0.0
var _prev_target_shield: float = 0.0

var _chip_hp: float = 0.0
var _chip_drain_from: float = 0.0
var _chip_drain_progress: float = 1.0
var _chip_hold_timer: float = 0.0
var _display_max_cap: float = 1.0

var _hit_flash_timer: float = 0.0
var _shield_flash_timer: float = 0.0

var _pending_hits: Array[Dictionary] = []
var _withheld_hp: float = 0.0
var _withheld_shield: float = 0.0
var _last_landed_hp: int = 0
var _last_landed_shield: int = 0

var _was_dead: bool = false
var _pending_death_timer: float = -1.0
var _shatter_timer: float = 0.0
var _shatter_shards: Array[Dictionary] = []
var _dirty: bool = true
var _last_snap: Transform2D = Transform2D.IDENTITY

var _frame_state_pinned: bool = false
var _pinned_frame_state: FrameState = FrameState.NORMAL
var _shield_type: ShieldType = ShieldType.NORMAL
var _execute_threshold: float = 0.0
#endregion

#region Public Methods
## One frame of the bar. `delays` carries the sprite's two reaction delays (`hit_flash`,
## `death`); `canvas_size` is the canvas it draws on. Returns the side effects the owner must
## apply, so the bar never reaches into the unit widget: `died_now` (death visual started this
## frame - drop intro/skill HUD/intent, refresh glow), `hit_flash` (0..1 sprite flash),
## `is_dead_visual` (tint the sprite), `needs_redraw` (pixels changed this frame), and the
## impact values `visual_hp` / `visual_shield` plus `landed_hp_loss` / `landed_shield_loss`
## (the hits that matured this frame), so readout, popup and bar all move on one beat.
func step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary:
	var max_hp: float = maxf(1.0, float(unit.max_hp))
	var real_hp: float = clampf(float(unit.current_hp), 0.0, max_hp)
	var real_shield: float = maxf(0.0, float(unit.shield))

	var landed: bool = _land_matured_hits(delta)
	var died_now: bool = _step_death_timer(delta, unit, delays, canvas_size)
	_step_revival(unit)

	_target_hp = clampf(real_hp + _withheld_hp, 0.0, max_hp)
	_target_shield = maxf(0.0, real_shield + _withheld_shield)
	if landed and not _was_dead:
		_arm_damage_chip()

	var hit_flash: float = clampf(_hit_flash_timer / HIT_FLASH_TIME, 0.0, 1.0)
	if _was_dead:
		var shattering: bool = _step_shatter(delta)
		return _step_result(died_now, hit_flash, true, shattering)

	_step_hp_and_shield(delta)
	var was_flashing: bool = _hit_flash_timer > 0.0 or _shield_flash_timer > 0.0
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_shield_flash_timer = maxf(0.0, _shield_flash_timer - delta)
	_step_chip_and_cap(delta, max_hp)
	if was_flashing or _hit_flash_timer > 0.0 or _shield_flash_timer > 0.0:
		_dirty = true
	var redraw: bool = _dirty
	_dirty = false
	return _step_result(died_now, hit_flash, false, redraw)


func _step_result(
	died_now: bool, hit_flash: float, is_dead_visual: bool, needs_redraw: bool
) -> Dictionary:
	return {
		"died_now": died_now,
		"hit_flash": hit_flash,
		"is_dead_visual": is_dead_visual,
		"needs_redraw": needs_redraw,
		"visual_hp": roundi(_target_hp),
		"visual_shield": roundi(_target_shield),
		"landed_hp_loss": _last_landed_hp,
		"landed_shield_loss": _last_landed_shield,
	}


## Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`.
## A dead unit draws only the shatter: there is no bar left to show. Every rail is snapped to
## whole device pixels, since the camera pose scales this overlay by a fractional zoom.
func draw(canvas: Control, unit: Unit) -> void:
	if canvas == null or unit == null:
		return
	if _was_dead:
		_draw_death_shatter(canvas, unit)
		return
	var outer: Rect2 = Rect2(Vector2.ZERO, canvas.size)
	var state: FrameState = resolve_frame_state(unit)
	_draw_frame(canvas, outer, state)
	var rail: Rect2 = outer.grow(-FRAME_WIDTH)
	_draw_bar_segments(canvas, unit, rail)
	var filled_end: float = maxf(_display_hp, _target_hp) + maxf(_display_shield, _target_shield)
	_draw_bar_ticks(canvas, rail, filled_end)
	_draw_execute_notch(canvas, rail)
	_draw_frame_accents(canvas, rail, state)


## True the first frame a resize or a camera zoom moves the device transform under this bar, so
## an idle bar repaints: Godot keeps the draw commands it queued at the old scale until asked.
func snap_changed(canvas: Control) -> bool:
	var snap: Transform2D = _screen_snap(canvas)
	if snap.is_equal_approx(_last_snap):
		return false
	_last_snap = snap
	return true


## Starts a fresh binding for `unit`: the bar is filled from the model, and nothing of a
## previous life (shards, a pending death, hits still in flight) survives.
func reset(unit: Unit) -> void:
	_was_dead = unit.is_dead
	_shatter_shards.clear()
	_pending_death_timer = -1.0
	_display_hp = clampf(float(unit.current_hp), 0.0, float(unit.max_hp))
	_display_shield = maxf(0.0, float(unit.shield))
	_target_hp = _display_hp
	_target_shield = _display_shield
	_prev_target_shield = _display_shield
	_chip_hp = _display_hp
	_chip_drain_from = _display_hp
	_chip_drain_progress = 1.0
	_chip_hold_timer = 0.0
	_display_max_cap = maxf(float(unit.max_hp), _chip_hp)
	_hit_flash_timer = 0.0
	_shield_flash_timer = 0.0
	clear_pending_hits()
	_frame_state_pinned = false
	_pinned_frame_state = FrameState.NORMAL
	_shield_type = ShieldType.NORMAL
	_execute_threshold = 0.0
	_dirty = true


## Forces the next `step()` to ask for a redraw, for a change the bar cannot see on its own
## (the accessibility profile repainting the bezel, a theme swap).
func mark_dirty() -> void:
	_dirty = true


## Pins the frame the bar wears, whatever the unit looks like (a warded boss, an executing
## debuff). `clear_frame_state_pin()` hands the bar back to `resolve_frame_state()`.
func set_frame_state(state: FrameState) -> void:
	if _frame_state_pinned and _pinned_frame_state == state:
		return
	_frame_state_pinned = true
	_pinned_frame_state = state
	_dirty = true


## Releases the pin, so the frame follows the unit again.
func clear_frame_state_pin() -> void:
	if not _frame_state_pinned:
		return
	_frame_state_pinned = false
	_dirty = true


## The frame this bar wears for `unit`: the pinned state when one was set, else the boss bezel
## for a boss template, else the neutral steel rail.
func resolve_frame_state(unit: Unit) -> FrameState:
	if _frame_state_pinned:
		return _pinned_frame_state
	if unit != null and unit.data != null and unit.data.is_boss:
		return FrameState.BOSS
	return FrameState.NORMAL


## The shield family the segment wears; a family change repaints on the next step.
func set_shield_type(kind: ShieldType) -> void:
	if _shield_type == kind:
		return
	_shield_type = kind
	_dirty = true


## The HP a skill would execute below, marked on the rail with a notch; 0 draws none. The
## threshold is in the unit's own HP, so a rescale moves the notch with the fill.
func set_execute_threshold(hp: float) -> void:
	var next: float = maxf(0.0, hp)
	if is_equal_approx(_execute_threshold, next):
		return
	_execute_threshold = next
	_dirty = true


## The model already changed: hold the bar at its pre-hit values until the hit animation
## connects, then drop everything in one go. Returns false when there is nothing to react
## to, so the owner can skip the flinch as well.
func record_damage(hp_lost: int, shield_lost: int, delay: float) -> bool:
	if _was_dead or (hp_lost <= 0 and shield_lost <= 0):
		return false
	_pending_hits.append({
		"delay": delay,
		"hp": float(hp_lost),
		"shield": float(shield_lost),
	})
	_withheld_hp += float(hp_lost)
	_withheld_shield += float(shield_lost)
	_dirty = true
	return true


## Drops every hit that has not landed yet, so a death or a reset cannot leave the bar
## showing a value the unit no longer has.
func clear_pending_hits() -> void:
	_pending_hits.clear()
	_withheld_hp = 0.0
	_withheld_shield = 0.0


## Fills the bar with shards of itself, thrown outwards from the split, and starts the
## shatter clock. The scatter comes from a generator re-seeded here, so the same death
## always scatters the same way and a run stays reproducible from its seed.
func trigger_death_shatter(canvas_size: Vector2) -> void:
	_shatter_shards.clear()
	_shatter_timer = SHATTER_DURATION
	if canvas_size.x <= 0.0 or canvas_size.y <= 0.0:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = SHATTER_SEED
	var cell := Vector2(
		canvas_size.x / float(SHATTER_COLS),
		canvas_size.y / float(SHATTER_ROWS)
	)
	var center: Vector2 = canvas_size * 0.5
	var half_w: float = maxf(1.0, canvas_size.x * 0.5)

	for row: int in range(SHATTER_ROWS):
		for col: int in range(SHATTER_COLS):
			for _sub: int in range(SHATTER_SUBDIV):
				_shatter_shards.append(_make_shard(rng, row, col, cell, center, half_w))
#endregion


#region Private Methods
func _step_death_timer(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> bool:
	if unit.is_dead and not _was_dead and _pending_death_timer < 0.0:
		var death_delay: float = delays["death"]
		_pending_death_timer = death_delay
	if _pending_death_timer < 0.0:
		return false
	_pending_death_timer -= delta
	if _pending_death_timer > 0.0:
		return false
	_pending_death_timer = -1.0
	_was_dead = true
	clear_pending_hits()
	trigger_death_shatter(canvas_size)
	return true


func _step_revival(unit: Unit) -> void:
	if unit.is_dead:
		return
	_pending_death_timer = -1.0
	if not _was_dead:
		return
	_was_dead = false
	_shatter_shards.clear()
	_display_hp = 0.0
	_display_shield = 0.0
	_prev_target_shield = 0.0
	_chip_hp = 0.0
	_chip_drain_from = 0.0
	_chip_drain_progress = 1.0
	_chip_hold_timer = 0.0
	_dirty = true


func _land_matured_hits(delta: float) -> bool:
	var landed: bool = false
	_last_landed_hp = 0
	_last_landed_shield = 0
	for hit: Dictionary in _pending_hits:
		var hit_delay: float = hit["delay"]
		hit["delay"] = hit_delay - delta
	while not _pending_hits.is_empty():
		var first: Dictionary = _pending_hits[0]
		var first_delay: float = first["delay"]
		if first_delay > 0.0:
			break
		var landed_hit: Dictionary = _pending_hits.pop_front()
		var hit_hp: float = landed_hit["hp"]
		var hit_shield: float = landed_hit["shield"]
		_withheld_hp -= hit_hp
		_withheld_shield -= hit_shield
		_last_landed_hp += roundi(hit_hp)
		_last_landed_shield += roundi(hit_shield)
		landed = true
		_dirty = true
	if _pending_hits.is_empty():
		_withheld_hp = 0.0
		_withheld_shield = 0.0
	return landed


# CHIP: only HP the unit actually lost arms a trail; a shield that ate the hit drains instead.
func _arm_damage_chip() -> void:
	var shown_hp: float = _display_hp
	_display_hp = minf(_display_hp, _target_hp)
	if _last_landed_hp <= 0:
		return
	_chip_drain_from = maxf(_chip_hp, shown_hp)
	_chip_hp = _chip_drain_from
	_chip_drain_progress = 0.0
	_chip_hold_timer = CHIP_HOLD_TIME
	if not AccessibilityProfile.reduce_flashes:
		_hit_flash_timer = HIT_FLASH_TIME


func _step_shatter(delta: float) -> bool:
	if _shatter_timer <= 0.0:
		return false
	_shatter_timer = maxf(0.0, _shatter_timer - delta)
	var elapsed: float = SHATTER_DURATION - _shatter_timer
	var drag: float = exp(-10.5 * delta)
	for shard: Dictionary in _shatter_shards:
		var shard_delay: float = shard["delay"]
		if elapsed < shard_delay:
			continue
		var vel: Vector2 = shard["vel"]
		vel *= drag
		vel.y += 380.0 * delta
		shard["vel"] = vel
		var pos: Vector2 = shard["pos"]
		shard["pos"] = pos + vel * delta
		var rot: float = shard["rot"]
		var ang_vel: float = shard["ang_vel"]
		shard["rot"] = rot + ang_vel * delta
	return true


func _step_hp_and_shield(delta: float) -> void:
	var was_hp: float = _display_hp
	if _display_hp < _target_hp:
		_display_hp = _approach(_display_hp, _target_hp, HEAL_FILL_SPEED, delta)
	elif _display_hp > _target_hp:
		_display_hp = _target_hp

	if _target_shield > _prev_target_shield + 0.01 and not AccessibilityProfile.reduce_flashes:
		_shield_flash_timer = SHIELD_FLASH_TIME
	_prev_target_shield = _target_shield

	var was_shield: float = _display_shield
	if _display_shield < _target_shield:
		_display_shield = _approach(_display_shield, _target_shield, SHIELD_GAIN_SPEED, delta)
	elif _display_shield > _target_shield:
		_display_shield = _approach(_display_shield, _target_shield, SHIELD_DECAY_SPEED, delta)
	if _display_hp != was_hp or _display_shield != was_shield:
		_dirty = true


func _approach(display: float, target: float, speed: float, delta: float) -> float:
	var next: float = lerpf(target, display, exp(-speed * delta))
	if absf(target - next) < 0.05:
		return target
	return next


func _step_chip_and_cap(delta: float, max_hp: float) -> void:
	var was_chip: float = _chip_hp
	if _chip_hp > _display_hp + 0.01:
		if _chip_hold_timer > 0.0:
			_chip_hold_timer = maxf(0.0, _chip_hold_timer - delta)
		else:
			_chip_drain_progress = minf(1.0, _chip_drain_progress + delta / CHIP_DRAIN_TIME)
			var eased: float = smoothstep(0.0, 1.0, _chip_drain_progress)
			_chip_hp = lerpf(_chip_drain_from, _display_hp, eased)
	else:
		_chip_hp = _display_hp
		_chip_drain_progress = 1.0
	# FLOOR: a heal lifts the trail's start, so a chip that drained never runs back up.
	_chip_drain_from = maxf(_chip_drain_from, _chip_hp)

	var was_cap: float = _display_max_cap
	var hp_edge: float = maxf(_display_hp, _target_hp)
	var target_cap: float = maxf(max_hp, maxf(hp_edge + maxf(_display_shield, _target_shield), _chip_hp))
	var cap_speed: float = CAP_EXPAND_SPEED if target_cap > _display_max_cap else CAP_SHRINK_SPEED
	_display_max_cap = _approach(_display_max_cap, target_cap, cap_speed, delta)
	# SCOPE: the scale settles slower than the shield drains, so it owes the frames it still moves.
	if _chip_hp != was_chip or _display_max_cap != was_cap:
		_dirty = true


# SHARD: jittered polygon, thrown outward, falls+fades; rng makes it reproducible.
func _make_shard(
	rng: RandomNumberGenerator,
	row: int,
	col: int,
	cell: Vector2,
	center: Vector2,
	half_w: float
) -> Dictionary:
	var origin := Vector2(
		(col + rng.randf_range(0.15, 0.85)) * cell.x,
		(row + rng.randf_range(0.15, 0.85)) * cell.y
	)
	var offset: Vector2 = origin - center
	var dist_norm: float = clampf(absf(offset.x) / half_w, 0.0, 1.0)

	var rx: float = rng.randf_range(2.6, 5.2)
	var ry: float = rng.randf_range(2.2, 4.2)
	var poly := PackedVector2Array([
		Vector2(-rx, -ry * 0.6), Vector2(0.0, -ry), Vector2(rx, -ry * 0.4),
		Vector2(rx * 0.75, ry), Vector2(-rx * 0.8, ry * 0.85)
	])

	var dir_x: float = -1.0 if offset.x < 0.0 else 1.0
	var dir_y: float = -1.0 if (row == 0 and rng.randf() < 0.72) or (row == 1 and rng.randf() < 0.28) else 1.0
	var vel := Vector2(
		dir_x * rng.randf_range(26.0, 72.0) + rng.randf_range(-12.0, 12.0),
		dir_y * rng.randf_range(38.0, 92.0) - rng.randf_range(8.0, 28.0)
	)

	return {
		"poly": poly, "pos": origin, "vel": vel, "rot": rng.randf_range(0.0, TAU),
		"ang_vel": rng.randf_range(-11.0, 11.0),
		"delay": clampf(dist_norm * SHATTER_WAVE_TIME + rng.randf_range(-0.012, 0.012), 0.0, SHATTER_WAVE_TIME),
		"life": SHATTER_SHARD_LIFE * rng.randf_range(0.85, 1.15),
	}


func _draw_death_shatter(canvas: Control, unit: Unit) -> void:
	var elapsed: float = SHATTER_DURATION - _shatter_timer
	if elapsed >= SHATTER_DURATION:
		return
	var sz: Vector2 = canvas.size
	var center: Vector2 = sz * 0.5
	var wave_p: float = clampf(elapsed / SHATTER_WAVE_TIME, 0.0, 1.0)
	var accent: Color = Color(0.95, 0.24, 0.28) if not unit.is_ally else Color(0.28, 0.90, 0.42)
	var bright: bool = not AccessibilityProfile.reduce_flashes
	if bright:
		_draw_shatter_beam(canvas, sz, center, elapsed, accent)
	if wave_p < 1.0:
		_draw_shatter_split(canvas, sz, center, sz.x * 0.5 * wave_p, bright)
	_draw_shatter_shards(canvas, elapsed, accent)


func _draw_shatter_beam(
	canvas: Control,
	sz: Vector2,
	center: Vector2,
	elapsed: float,
	accent: Color
) -> void:
	if elapsed >= 0.18:
		return
	var beam_t: float = 1.0 - (elapsed / 0.18)
	var beam_w: float = lerpf(4.0, 14.0, beam_t)
	canvas.draw_rect(
		Rect2(center.x - beam_w * 0.5, -6.0, beam_w, sz.y + 12.0),
		Color(accent.r, accent.g, accent.b, beam_t * 0.65), true
	)


func _draw_shatter_split(
	canvas: Control, sz: Vector2, center: Vector2, gap_half_w: float, bright: bool
) -> void:
	var left_w: float = center.x - gap_half_w
	if left_w > 1.0:
		var l_rect := Rect2(0.0, 0.0, left_w, sz.y)
		canvas.draw_rect(l_rect, Color(0.06, 0.05, 0.07, 0.95), true)
		canvas.draw_rect(l_rect, Color(0.45, 0.35, 0.38, 0.9), false, 1.0)
		if bright:
			canvas.draw_rect(Rect2(left_w - 3.0, -1.0, 3.5, sz.y + 2.0), Color(1.0, 0.85, 0.85, 0.9), true)

	var right_x: float = center.x + gap_half_w
	var right_w: float = sz.x - right_x
	if right_w > 1.0:
		var r_rect := Rect2(right_x, 0.0, right_w, sz.y)
		canvas.draw_rect(r_rect, Color(0.06, 0.05, 0.07, 0.95), true)
		canvas.draw_rect(r_rect, Color(0.45, 0.35, 0.38, 0.9), false, 1.0)
		if bright:
			canvas.draw_rect(Rect2(right_x - 0.5, -1.0, 3.5, sz.y + 2.0), Color(1.0, 0.85, 0.85, 0.9), true)


func _draw_shatter_shards(canvas: Control, elapsed: float, accent: Color) -> void:
	for shard: Dictionary in _shatter_shards:
		var s_delay: float = shard["delay"]
		var local_age: float = elapsed - s_delay
		var life: float = shard["life"]
		if local_age < 0.0 or local_age >= life:
			continue

		var t: float = local_age / life
		var scale_f: float = lerpf(0.75, 1.15, t / 0.25) if t < 0.25 else lerpf(1.15, 0.15, (t - 0.25) / 0.75)
		var alpha: float = 1.0 if t < 0.35 else (1.0 - ease((t - 0.35) / 0.65, 1.8))

		var s_pos: Vector2 = shard["pos"]
		var s_rot: float = shard["rot"]
		canvas.draw_set_transform(s_pos, s_rot, Vector2(scale_f, scale_f))

		var poly: PackedVector2Array = shard["poly"]
		var core_col := Color(1.0, 0.98, 0.96, alpha).lerp(
			accent.lerp(Color(0.85, 0.70, 0.75, alpha), 0.5), clampf(t * 1.4, 0.0, 1.0)
		)
		core_col.a = alpha

		canvas.draw_colored_polygon(poly, core_col)
		canvas.draw_polyline(poly, Color(0.05, 0.03, 0.06, alpha * 0.95), 1.4, true)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_frame(canvas: Control, outer: Rect2, state: FrameState) -> void:
	var high_contrast: bool = AccessibilityProfile.high_contrast_text
	var style: Dictionary = FRAME_STYLES.get(state, {})
	var ink: Color = FRAME_CONTRAST if high_contrast else FRAME_INK
	var base: Color = style.get("base", FRAME_INK)
	var light: Color = style.get("light", FRAME_INK)
	var shade: Color = style.get("shade", FRAME_INK)
	if high_contrast:
		base = base.lightened(0.45)
		light = light.lightened(0.3)
		shade = shade.lightened(0.3)
	canvas.draw_rect(outer, ink, true)
	var bezel: Rect2 = outer.grow(-FRAME_KEYLINE_WIDTH)
	if bezel.size.x <= BEZEL_WIDTH * 2.0 or bezel.size.y <= BEZEL_WIDTH * 2.0:
		return
	canvas.draw_rect(bezel, base, true)
	canvas.draw_rect(Rect2(bezel.position, Vector2(bezel.size.x, 1.0)), light, true)
	canvas.draw_rect(Rect2(bezel.position.x, bezel.end.y - 1.0, bezel.size.x, 1.0), shade, true)
	var inner: Rect2 = bezel.grow(-BEZEL_WIDTH)
	if inner.size.x > INNER_KEYLINE_WIDTH * 2.0 and inner.size.y > INNER_KEYLINE_WIDTH * 2.0:
		canvas.draw_rect(inner, ink, true)


func _draw_bar_segments(canvas: Control, unit: Unit, rail: Rect2) -> void:
	var high_contrast: bool = AccessibilityProfile.high_contrast_text
	canvas.draw_rect(rail, TROUGH_CONTRAST if high_contrast else TROUGH_COLOR, true)
	var px: float = rail.size.x / maxf(1.0, _display_max_cap)

	var hp_end: float = maxf(_display_hp, _target_hp)
	var sh_disp_end: float = hp_end + _display_shield
	var sh_end: float = hp_end + maxf(_display_shield, _target_shield)

	var hp_rect := _bar_rect(rail, px, 0.0, _display_hp)
	if hp_rect.size.x > 0.0:
		var hp_fill: Color = ENEMY_FILL
		if unit.is_ally:
			hp_fill = ALLY_COLORBLIND_FILL if high_contrast else ALLY_FILL
		_draw_shaded_fill(canvas, hp_rect, hp_fill)

	if _target_hp > _display_hp + 0.01:
		_draw_shaded_fill(canvas, _bar_rect(rail, px, _display_hp, _target_hp), GROWTH_COLOR)

	# ZORDER: the trail sits under the shield, so an absorbed hit never reads as lost health.
	if _chip_hp > hp_end + 0.01:
		_draw_damage_chip(canvas, _bar_rect(rail, px, hp_end, _chip_hp))

	if _display_shield > 0.001:
		_draw_shield_segment(canvas, rail, px, hp_end, sh_disp_end)

	if _target_shield > _display_shield + 0.01:
		_draw_shaded_fill(
			canvas, _bar_rect(rail, px, sh_disp_end, sh_end), SHIELD_GROWTH_COLOR
		)


func _draw_shaded_fill(canvas: Control, rect: Rect2, body: Color) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var top: Color = body.lightened(TOP_LIT)
	var bottom: Color = body.darkened(BOTTOM_ANCHOR)
	var y_top: float = minf(rect.end.y, rect.position.y + rect.size.y * TOP_LIT_BAND)
	var y_bottom: float = maxf(y_top, rect.end.y - rect.size.y * BOTTOM_ANCHOR_BAND)
	# RENDER: one quad per stop; an 8-vertex draw_polygon ear-clips a diagonal across them.
	canvas.draw_polygon(
		PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
			Vector2(rect.end.x, y_top), Vector2(rect.position.x, y_top)]),
		PackedColorArray([top, top, body, body])
	)
	canvas.draw_rect(Rect2(rect.position.x, y_top, rect.size.x, y_bottom - y_top), body, true)
	canvas.draw_polygon(
		PackedVector2Array([Vector2(rect.position.x, y_bottom), Vector2(rect.end.x, y_bottom),
			rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([body, body, bottom, bottom])
	)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1.0)), body.lightened(SPECULAR_LIFT), true)


func _shield_body() -> Color:
	if _shield_type == ShieldType.PHYSICAL:
		return SHIELD_PHYSICAL_FILL
	return SHIELD_MAGIC_FILL if _shield_type == ShieldType.MAGIC else SHIELD_FILL


func _draw_damage_chip(canvas: Control, chip: Rect2) -> void:
	var flash_t := clampf(_hit_flash_timer / HIT_FLASH_TIME, 0.0, 1.0)
	_draw_shaded_fill(canvas, chip, CHIP_FILL.lerp(CHIP_FLASH_COLOR, flash_t * 0.55))


func _draw_shield_segment(
	canvas: Control,
	rail: Rect2,
	px: float,
	from_hp: float,
	to_hp: float
) -> void:
	var sh_flash := clampf(_shield_flash_timer / SHIELD_FLASH_TIME, 0.0, 1.0)
	var sh_rect := _bar_rect(rail, px, from_hp, to_hp, sin(sh_flash * PI) * 1.2)
	_draw_shaded_fill(canvas, sh_rect, _shield_body())
	if sh_flash > 0.01:
		canvas.draw_rect(sh_rect, Color(1.0, 1.0, 1.0, sh_flash * 0.35), true)
	canvas.draw_rect(_seam_rect(rail, sh_rect.position.x, _screen_snap(canvas)), FRAME_INK, true)
	if sh_flash > 0.01:
		canvas.draw_rect(sh_rect.grow(1.0), Color(1.0, 1.0, 1.0, sh_flash * 0.75), false, 1.2)


func _seam_rect(rail: Rect2, edge_x: float, snap: Transform2D = Transform2D.IDENTITY) -> Rect2:
	return _snap_span(rail, edge_x - rail.position.x, 1.0, rail.size.y, snap)


func _snap_span(
	rail: Rect2, at_x: float, width: float, height: float, snap: Transform2D
) -> Rect2:
	var scale_x: float = snap.get_scale().x
	var origin_x: float = snap.origin.x
	var phys_w: float = maxf(1.0, roundf(width * scale_x))
	var phys_lo: float = roundf(origin_x + rail.position.x * scale_x)
	var phys_hi: float = roundf(origin_x + rail.end.x * scale_x)
	var phys_left: float = clampf(
		roundf(origin_x + (rail.position.x + at_x) * scale_x - phys_w * 0.5),
		phys_lo,
		maxf(phys_lo, phys_hi - phys_w)
	)
	return Rect2((phys_left - origin_x) / scale_x, rail.position.y, phys_w / scale_x, height)


func _snap_height(rail: Rect2, height: float, snap: Transform2D) -> float:
	var scale_y: float = snap.get_scale().y
	if scale_y <= 0.0:
		return height
	var bottom: float = roundf(snap.origin.y + (rail.position.y + height) * scale_y)
	return clampf((bottom - snap.origin.y) / scale_y - rail.position.y, 1.0 / scale_y, rail.size.y)


func _screen_snap(canvas: Control) -> Transform2D:
	if canvas == null or not canvas.is_inside_tree():
		return Transform2D.IDENTITY
	var xform: Transform2D = canvas.get_global_transform_with_canvas()
	var window: Window = canvas.get_window()
	if window != null:
		xform = window.get_final_transform() * xform
	if xform.get_scale().x <= 0.0:
		return Transform2D.IDENTITY
	return xform


func _draw_bar_ticks(canvas: Control, rail: Rect2, filled_end: float) -> void:
	var high_contrast: bool = AccessibilityProfile.high_contrast_text
	var snap: Transform2D = _screen_snap(canvas)
	for tick: Dictionary in _tick_positions(filled_end, rail.size.x):
		var is_major: bool = tick["major"]
		var tick_x: float = tick["x"]
		var tick_col: Color = TICK_CONTRAST_COLOR if high_contrast else TICK_MINOR_COLOR
		if is_major and not high_contrast:
			tick_col = TICK_MAJOR_COLOR
		canvas.draw_rect(_tick_rect(rail, tick_x, is_major, snap), tick_col, true)


func _tick_rect(
	rail: Rect2, tick_x: float, is_major: bool, snap: Transform2D = Transform2D.IDENTITY
) -> Rect2:
	var tick_w: float = _tick_width(is_major, snap.get_scale().x)
	var tick_h: float = rail.size.y
	if not is_major:
		tick_h = _snap_height(rail, roundf(rail.size.y * TICK_MINOR_HEIGHT), snap)
	return _snap_span(rail, tick_x, tick_w, tick_h, snap)


func _tick_width(is_major: bool, scale_x: float) -> float:
	var safe_scale: float = maxf(scale_x, 0.001)
	var minor_px: int = maxi(1, roundi(safe_scale * TICK_MINOR_DEVICE_PX))
	var px: int = minor_px * TICK_MAJOR_DEVICE_RATIO if is_major else minor_px
	return float(px) / safe_scale


func _tick_positions(filled_end: float, rail_width: float) -> Array[Dictionary]:
	var positions: Array[Dictionary] = []
	var cap: float = maxf(1.0, _display_max_cap)
	var minor_step: float = _get_tick_step(cap)
	var px: float = rail_width / cap
	var tick_index: int = 1
	var tick_hp: float = minor_step
	while tick_hp < cap - 0.05 and tick_hp < filled_end - 0.05:
		positions.append({"hp": tick_hp, "x": tick_hp * px, "major": tick_index % 5 == 0})
		tick_index += 1
		tick_hp += minor_step
	return positions


func _draw_execute_notch(canvas: Control, rail: Rect2) -> void:
	if _execute_threshold <= 0.0:
		return
	var cap: float = maxf(1.0, _display_max_cap)
	if _execute_threshold >= cap:
		return
	var px: float = rail.size.x / cap
	var x: float = rail.position.x + _execute_threshold * px
	if x > rail.end.x - 1.0:
		return
	var color: Color = EXECUTE_NOTCH_COLOR
	if AccessibilityProfile.high_contrast_text:
		color = EXECUTE_NOTCH_CONTRAST
	canvas.draw_rect(Rect2(x - 1.0, rail.position.y, 2.0, rail.size.y), color, true)
	canvas.draw_rect(Rect2(x - 0.5, rail.position.y, 1.0, rail.size.y), Color(1.0, 1.0, 1.0, 0.9), true)


func _draw_frame_accents(canvas: Control, rail: Rect2, state: FrameState) -> void:
	if state == FrameState.NORMAL:
		return
	var accent: Color
	if AccessibilityProfile.high_contrast_text:
		accent = FRAME_CONTRAST
	else:
		var style: Dictionary = FRAME_STYLES.get(state, {})
		accent = style.get("accent", FRAME_INK)
	if state == FrameState.DEFENSIVE:
		canvas.draw_rect(Rect2(rail.position, Vector2(rail.size.x, 1.0)), accent, true)
		return
	var mid_y: float = rail.get_center().y
	var fin_h: float = maxf(1.5, rail.size.y * 0.40)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(rail.position.x, mid_y - fin_h),
		Vector2(rail.position.x + 3.0, mid_y),
		Vector2(rail.position.x, mid_y + fin_h),
	]), accent)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(rail.end.x, mid_y - fin_h),
		Vector2(rail.end.x - 3.0, mid_y),
		Vector2(rail.end.x, mid_y + fin_h),
	]), accent)


func _bar_rect(inner: Rect2, px: float, from_hp: float, to_hp: float, grow_y: float = 0.0) -> Rect2:
	var x1 := clampf(inner.position.x + from_hp * px, inner.position.x, inner.end.x)
	var x2 := clampf(inner.position.x + to_hp * px, inner.position.x, inner.end.x)
	return Rect2(x1, inner.position.y - grow_y * 0.5, maxf(0.0, x2 - x1), inner.size.y + grow_y)


func _get_tick_step(effective_max: float) -> float:
	if effective_max <= 30.0:
		return 2.0
	elif effective_max <= 75.0:
		return 5.0
	elif effective_max <= 150.0:
		return 10.0
	elif effective_max <= 400.0:
		return 25.0
	else:
		return 100.0
#endregion
