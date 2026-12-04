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

#region Constants
const HIT_FLASH_TIME: float = 0.4
const CHIP_HOLD_TIME: float = 0.35     ## How long the lost chunk lingers before draining
const CHIP_DRAIN_SPEED: float = 9.0
const HEAL_FILL_SPEED: float = 10.0
const SHIELD_GAIN_SPEED: float = 14.0
const SHIELD_DECAY_SPEED: float = 9.0  ## Expiry shrink (not a hit)
const SHIELD_FLASH_TIME: float = 0.28
const CAP_EXPAND_SPEED: float = 18.0
const CAP_SHRINK_SPEED: float = 6.0

## The projected-loss overlay a hover paints over the live segments.
const PREVIEW_PULSE_SPEED: float = 3.2
const PREVIEW_HATCH_STEP: float = 6.0
const PREVIEW_DAMAGE_INK: Color = Color(1.0, 0.36, 0.24)
const PREVIEW_LETHAL_INK: Color = Color(1.0, 0.22, 0.26)
const PREVIEW_TRUE_INK: Color = Color(0.86, 0.32, 0.96)
const PREVIEW_SHIELD_INK: Color = Color(0.18, 0.28, 0.42)
const PREVIEW_HATCH_INK: Color = Color(0.05, 0.03, 0.04, 0.45)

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

var _chip_total: float = 0.0
var _chip_hold_timer: float = 0.0
var _display_max_cap: float = 1.0

var _hit_flash_timer: float = 0.0
var _shield_flash_timer: float = 0.0

var _pending_hits: Array[Dictionary] = []
# Sum of pending losses. Added back so the bar keeps showing pre-hit values.
var _withheld_hp: float = 0.0
var _withheld_shield: float = 0.0

var _was_dead: bool = false
var _pending_death_timer: float = -1.0
var _shatter_timer: float = 0.0
var _shatter_shards: Array[Dictionary] = []

var _preview: Dictionary = {}
var _preview_pulse: float = 0.0
#endregion

#region Public Methods
## One frame of the bar. `delays` carries the two reaction delays the owner reads off
## the sprite (`hit_flash` for a hit, `death` for the death visual) and `canvas_size` is
## the canvas the bar draws on, needed when the death shatter is cut from it.
##
## Returns the side effects the owner has to apply, so the bar never reaches back into
## the unit widget:
##   `died_now`       the death visual started on this frame (drop the intro, the skill
##                    HUD and the intent, and refresh the outline glow)
##   `hit_flash`      0..1 flash strength to push into the sprite's hit shader
##   `is_dead_visual` the bar is showing the death visual, so the owner tints the sprite
##   `needs_redraw`   the bar's pixels changed this frame
func step(delta: float, unit: Unit, delays: Dictionary, canvas_size: Vector2) -> Dictionary:
	var max_hp: float = maxf(1.0, float(unit.max_hp))
	var real_hp: float = clampf(float(unit.current_hp), 0.0, max_hp)
	var real_shield: float = maxf(0.0, float(unit.shield))

	var died_now: bool = _step_death_timer(delta, unit, delays, canvas_size)
	_step_revival(unit)

	var landed: bool = _land_matured_hits(delta)
	_target_hp = clampf(real_hp + _withheld_hp, 0.0, max_hp)
	_target_shield = maxf(0.0, real_shield + _withheld_shield)
	if landed and not _was_dead:
		_arm_damage_chip()

	var hit_flash: float = clampf(_hit_flash_timer / HIT_FLASH_TIME, 0.0, 1.0)
	if _was_dead:
		var shattering: bool = _step_shatter(delta)
		return {
			"died_now": died_now,
			"hit_flash": hit_flash,
			"is_dead_visual": true,
			"needs_redraw": shattering,
		}

	_step_hp_and_shield(delta)
	_step_preview(delta)
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_shield_flash_timer = maxf(0.0, _shield_flash_timer - delta)
	_step_chip_and_cap(delta, max_hp)
	return {
		"died_now": died_now,
		"hit_flash": hit_flash,
		"is_dead_visual": false,
		"needs_redraw": true,
	}


## Draws the bar into `canvas`, which is the whole of `HealthShieldContainer/BarCanvas`.
## A dead unit draws only the shatter: there is no bar left to show.
func draw(canvas: Control, unit: Unit) -> void:
	if canvas == null or unit == null:
		return
	if _was_dead:
		_draw_death_shatter(canvas, unit)
		return
	var inner: Rect2 = Rect2(Vector2.ZERO, canvas.size).grow(-2.0)
	var px: float = inner.size.x / maxf(1.0, _display_max_cap)
	_draw_bar_segments(canvas, unit, inner, px)
	_draw_bar_ticks(canvas, inner, px)
	_draw_damage_preview(canvas, unit, inner, px)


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
	_chip_total = _display_hp + _display_shield
	_chip_hold_timer = 0.0
	_display_max_cap = maxf(float(unit.max_hp), _chip_total)
	_hit_flash_timer = 0.0
	_shield_flash_timer = 0.0
	clear_pending_hits()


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


## The two bands one projected row covers, in model HP, ready for `_bar_rect()`.
##
## `CombatDamagePreview` hands back the *projected* value - `hp` is what the target is
## left with and `hp_damage` is what it took - so the drained band runs from the
## projected HP up to the live HP the bar is still showing. Taking `hp_damage` off
## `hp` again would draw the drain past the hit instead of over it, and a lethal row
## would come out empty. Returns `{}` when the row takes nothing.
## @param row - one row from CombatDamagePreview.preview()
## @return `{hp_from, hp_to, shield_from, shield_to}`
static func preview_bands(row: Dictionary) -> Dictionary[String, float]:
	var hp_after: float = maxf(0.0, _number_of(row, "hp"))
	var shield_after: float = maxf(0.0, _number_of(row, "shield"))
	var hp_lost: float = maxf(0.0, _number_of(row, "hp_damage"))
	var shield_lost: float = maxf(0.0, _number_of(row, "shield_damage"))
	if hp_lost <= 0.0 and shield_lost <= 0.0:
		return {}
	var hp_before: float = hp_after + hp_lost
	return {
		"hp_from": hp_after,
		"hp_to": hp_before,
		"shield_from": shield_after,
		"shield_to": shield_after + shield_lost,
	}


## Lays the loss a hover is projecting over the live segments, and keeps it there until the
## skill resolves or the pointer leaves. `preview` is one row from CombatDamagePreview.
## @param preview - `{hp, shield, hp_damage, shield_damage, is_lethal, is_true_damage,
##                   is_uncertain}` read against this bar's own values
func set_damage_preview(preview: Dictionary) -> void:
	_preview = preview.duplicate()


## Drops the projection, so the bar reads as the board actually is again.
func clear_damage_preview() -> void:
	_preview = {}
	_preview_pulse = 0.0


## True while a projected loss is drawn on this bar.
func has_damage_preview() -> bool:
	return not _preview.is_empty()
#endregion


#region Private Methods
func _step_preview(delta: float) -> void:
	if _preview.is_empty():
		_preview_pulse = 0.0
		return
	_preview_pulse = fmod(_preview_pulse + delta * PREVIEW_PULSE_SPEED, TAU)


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


# A revived unit refills from empty, so the refill reads as a heal rather than as a bar
# that was never drained.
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
	_chip_total = 0.0
	_chip_hold_timer = 0.0


# Lands every pending hit whose delay has elapsed, oldest first. The withheld sums are
# dropped to exactly zero once the queue empties, so float drift cannot leave the bar a
# fraction of a point off. Returns whether anything landed this frame.
func _land_matured_hits(delta: float) -> bool:
	var landed: bool = false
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
		landed = true
	if _pending_hits.is_empty():
		_withheld_hp = 0.0
		_withheld_shield = 0.0
	return landed


# A landed hit turns everything just lost (shield + HP) into one chip and snaps the bar
# down to the post-hit values, so the loss reads as one event.
func _arm_damage_chip() -> void:
	_chip_total = maxf(_chip_total, _display_hp + _display_shield)
	_chip_hold_timer = CHIP_HOLD_TIME
	if not AccessibilityProfile.reduce_flashes:
		_hit_flash_timer = HIT_FLASH_TIME
	_display_hp = minf(_display_hp, _target_hp)
	_display_shield = minf(_display_shield, _target_shield)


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


# HP fills upward and snaps down; shield grows with a flash and shrinks on expiry,
# which is not a hit and so never becomes a chip.
func _step_hp_and_shield(delta: float) -> void:
	if _display_hp < _target_hp:
		_display_hp = _approach(_display_hp, _target_hp, HEAL_FILL_SPEED, delta)
	elif _display_hp > _target_hp:
		_chip_total = maxf(_chip_total, _display_hp + _display_shield)
		_chip_hold_timer = maxf(_chip_hold_timer, CHIP_HOLD_TIME * 0.5)
		_display_hp = _target_hp

	if _target_shield > _prev_target_shield + 0.01 and not AccessibilityProfile.reduce_flashes:
		_shield_flash_timer = SHIELD_FLASH_TIME
	_prev_target_shield = _target_shield

	if _display_shield < _target_shield:
		_display_shield = _approach(_display_shield, _target_shield, SHIELD_GAIN_SPEED, delta)
	elif _display_shield > _target_shield:
		_display_shield = _approach(_display_shield, _target_shield, SHIELD_DECAY_SPEED, delta)


# One exponential approach step: `display` eases toward `target` at `speed` and snaps
# onto it once the gap is under a twentieth of a point, so a bar never crawls forever
# after a value it can no longer be distinguished from.
func _approach(display: float, target: float, speed: float, delta: float) -> float:
	var next: float = lerpf(target, display, exp(-speed * delta))
	if absf(target - next) < 0.05:
		return target
	return next


func _step_chip_and_cap(delta: float, max_hp: float) -> void:
	var total_now: float = _display_hp + _display_shield
	if _chip_hold_timer > 0.0:
		_chip_hold_timer = maxf(0.0, _chip_hold_timer - delta)
	elif _chip_total > total_now:
		_chip_total = lerpf(total_now, _chip_total, exp(-CHIP_DRAIN_SPEED * delta))
		if _chip_total - total_now < 0.05:
			_chip_total = total_now
	_chip_total = maxf(_chip_total, total_now)

	var hp_edge: float = maxf(_display_hp, _target_hp)
	var target_cap: float = maxf(max_hp, maxf(hp_edge + maxf(_display_shield, _target_shield), _chip_total))
	var cap_speed: float = CAP_EXPAND_SPEED if target_cap > _display_max_cap else CAP_SHRINK_SPEED
	_display_max_cap = lerpf(target_cap, _display_max_cap, exp(-cap_speed * delta))


# One shard of the shattered bar: a small irregular polygon at a jittered cell centre,
# thrown away from the middle and falling as it fades. `rng` is the shatter's own
# generator, so the scatter is reproducible.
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
			canvas.draw_rect(
				Rect2(left_w - 3.0, -1.0, 3.5, sz.y + 2.0), Color(1.0, 0.85, 0.85, 0.9), true
			)

	var right_x: float = center.x + gap_half_w
	var right_w: float = sz.x - right_x
	if right_w > 1.0:
		var r_rect := Rect2(right_x, 0.0, right_w, sz.y)
		canvas.draw_rect(r_rect, Color(0.06, 0.05, 0.07, 0.95), true)
		canvas.draw_rect(r_rect, Color(0.45, 0.35, 0.38, 0.9), false, 1.0)
		if bright:
			canvas.draw_rect(
				Rect2(right_x - 0.5, -1.0, 3.5, sz.y + 2.0), Color(1.0, 0.85, 0.85, 0.9), true
			)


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


func _draw_bar_segments(canvas: Control, unit: Unit, inner: Rect2, px: float) -> void:
	var rect := Rect2(Vector2.ZERO, canvas.size)
	canvas.draw_rect(rect, Color(0.05, 0.06, 0.08, 0.98), true)
	canvas.draw_rect(rect, Color(0.28, 0.31, 0.36, 1.0), false, 1.0)
	canvas.draw_rect(inner, Color(0.11, 0.13, 0.16, 0.95), true)

	var hp_end: float = maxf(_display_hp, _target_hp)
	var sh_disp_end: float = hp_end + _display_shield
	var sh_end: float = hp_end + maxf(_display_shield, _target_shield)

	var hp_rect := _bar_rect(inner, px, 0.0, _display_hp)
	if hp_rect.size.x > 0.0:
		var base_col := Color(0.20, 0.80, 0.26, 1.0) if unit.is_ally else Color(0.86, 0.21, 0.21, 1.0)
		var top_bevel := Color(0.50, 0.96, 0.52, 0.45) if unit.is_ally else Color(1.0, 0.52, 0.50, 0.40)
		canvas.draw_rect(hp_rect, base_col, true)
		canvas.draw_rect(
			Rect2(hp_rect.position, Vector2(hp_rect.size.x, hp_rect.size.y * 0.38)),
			top_bevel, true
		)

	# Heal lead: the part of the bar that is filling toward the real HP.
	if _target_hp > _display_hp + 0.01:
		canvas.draw_rect(
			_bar_rect(inner, px, _display_hp, _target_hp), Color(0.55, 1.0, 0.48, 0.92), true
		)

	if _display_shield > 0.001:
		_draw_shield_segment(canvas, inner, px, hp_end, sh_disp_end)

	# Shield gain lead: the shield still growing toward its real value.
	if _target_shield > _display_shield + 0.01:
		canvas.draw_rect(
			_bar_rect(inner, px, sh_disp_end, sh_end), Color(0.65, 0.95, 1.0, 0.85), true
		)

	# Damage chip: everything just lost (shield + HP), which drains after a hold.
	if _chip_total > sh_end + 0.01:
		var flash_t := clampf(_hit_flash_timer / HIT_FLASH_TIME, 0.0, 1.0)
		var chip_col := Color(0.92, 0.25, 0.18, 0.95).lerp(Color(1.0, 0.92, 0.75, 1.0), flash_t)
		canvas.draw_rect(_bar_rect(inner, px, sh_end, _chip_total), chip_col, true)

	# The divider where HP ends and shield begins.
	if _display_shield > 0.001 and hp_end > 0.0:
		var dx: float = inner.position.x + hp_end * px
		canvas.draw_line(
			Vector2(dx, inner.position.y), Vector2(dx, inner.end.y),
			Color(0.05, 0.06, 0.08, 0.9), 1.0, true
		)


func _draw_shield_segment(
	canvas: Control,
	inner: Rect2,
	px: float,
	from_hp: float,
	to_hp: float
) -> void:
	var sh_flash := clampf(_shield_flash_timer / SHIELD_FLASH_TIME, 0.0, 1.0)
	var sh_rect := _bar_rect(inner, px, from_hp, to_hp, sin(sh_flash * PI) * 1.4)
	var sh_col := Color(0.88, 0.91, 0.96, 1.0).lerp(Color(0.78, 0.98, 1.0, 1.0), sh_flash)
	canvas.draw_rect(sh_rect, sh_col, true)
	canvas.draw_rect(
		Rect2(sh_rect.position, Vector2(sh_rect.size.x, sh_rect.size.y * 0.4)),
		Color(1, 1, 1, 0.75), true
	)
	if sh_flash > 0.01:
		canvas.draw_rect(sh_rect.grow(1.0), Color(0.65, 0.95, 1.0, sh_flash * 0.85), false, 1.2)


func _draw_bar_ticks(canvas: Control, inner: Rect2, px: float) -> void:
	var cap: float = maxf(1.0, _display_max_cap)
	var minor_step: float = _get_tick_step(cap)
	var tick_index: int = 1
	var tick_hp: float = minor_step
	while tick_hp < cap - 0.05:
		var x: float = inner.position.x + tick_hp * px
		var is_major: bool = tick_index % 5 == 0
		var tick_h: float = inner.size.y if is_major else inner.size.y * 0.58
		var tick_w: float = 1.6 if is_major else 1.0
		var tick_col := Color(0.03, 0.04, 0.05, 0.92) if is_major else Color(0.04, 0.05, 0.07, 0.75)
		canvas.draw_line(
			Vector2(x, inner.position.y), Vector2(x, inner.position.y + tick_h), tick_col, tick_w, true
		)
		tick_index += 1
		tick_hp += minor_step


func _bar_rect(inner: Rect2, px: float, from_hp: float, to_hp: float, grow_y: float = 0.0) -> Rect2:
	var x1 := clampf(inner.position.x + from_hp * px, inner.position.x, inner.end.x)
	var x2 := clampf(inner.position.x + to_hp * px, inner.position.x, inner.end.x)
	return Rect2(x1, inner.position.y - grow_y * 0.5, maxf(0.0, x2 - x1), inner.size.y + grow_y)


func _get_tick_step(effective_max: float) -> float:
	if effective_max <= 30.0:
		return 5.0
	elif effective_max <= 150.0:
		return 10.0
	elif effective_max <= 400.0:
		return 25.0
	else:
		return 100.0


func _draw_damage_preview(canvas: Control, unit: Unit, inner: Rect2, px: float) -> void:
	if _preview.is_empty() or _was_dead:
		return
	var bands: Dictionary[String, float] = preview_bands(_preview)
	if bands.is_empty():
		return
	var lethal: bool = _preview_flag("is_lethal")
	var pulse: float = 0.85 if AccessibilityProfile.reduce_flashes \
		else 0.55 + 0.2 * (0.5 + 0.5 * sin(_preview_pulse))

	var ink: Color = PREVIEW_LETHAL_INK if lethal else (
		PREVIEW_TRUE_INK if _preview_flag("is_true_damage") else PREVIEW_DAMAGE_INK
	)
	var hp_to: float = bands["hp_to"]
	var hp_rect: Rect2 = _bar_rect(inner, px, bands["hp_from"], hp_to)
	if hp_rect.size.x > 0.0:
		canvas.draw_rect(hp_rect, Color(ink.r, ink.g, ink.b, pulse * 0.55), true)
		_draw_preview_hatch(canvas, hp_rect)
	if lethal:
		canvas.draw_rect(inner, Color(ink.r, ink.g, ink.b, pulse * 0.85), false, 1.5)

	var shield_from: float = bands["shield_from"]
	var shield_to: float = bands["shield_to"]
	if shield_to > shield_from + 0.01:
		var sh_rect: Rect2 = _bar_rect(inner, px, hp_to + shield_from, hp_to + shield_to)
		canvas.draw_rect(
			sh_rect,
			Color(PREVIEW_SHIELD_INK.r, PREVIEW_SHIELD_INK.g, PREVIEW_SHIELD_INK.b, 0.72),
			true
		)
		_draw_preview_hatch(canvas, sh_rect)

	LethalPreviewBadge.draw(canvas, inner, _preview)


func _draw_preview_hatch(canvas: Control, rect: Rect2) -> void:
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return
	var x: float = rect.position.x + PREVIEW_HATCH_STEP
	while x < rect.end.x:
		canvas.draw_line(
			Vector2(x, rect.position.y + 1.0), Vector2(x + 2.0, rect.end.y - 1.0),
			PREVIEW_HATCH_INK, 1.0
		)
		x += PREVIEW_HATCH_STEP


func _preview_flag(key: String) -> bool:
	var raw: Variant = _preview.get(key, false)
	if raw is bool:
		var flag: bool = raw
		return flag
	return false


func _preview_float(key: String, fallback: float) -> float:
	var raw: Variant = _preview.get(key)
	if raw is int:
		var int_value: int = raw
		return float(int_value)
	if raw is float:
		var float_value: float = raw
		return float_value
	return fallback


static func _number_of(row: Dictionary, key: String) -> float:
	var raw: Variant = row.get(key, 0)
	if raw is int:
		var int_value: int = raw
		return float(int_value)
	if raw is float:
		var float_value: float = raw
		return float_value
	return 0.0
#endregion
