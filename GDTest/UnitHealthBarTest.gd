class_name UnitHealthBarTest
extends GdUnitTestSuite
## Locks the HP / shield bar down before and after it moved out of `UnitUI`:
##   - a hit is withheld until its reaction delay elapses, and lands oldest-first
##   - a heal fills the bar upward while a delayed hit is still waiting
##   - a shield gain flashes, and a shield expiry shrinks smoothly without arming a chip
##   - the bar rescales to max HP / HP + shield / the lingering chip, and back again
##   - the tick spacing steps with the bar's width, and a segment rect stays inside it
##   - every tick lands on a whole device pixel under a fractional zoom, seam on its fill edge
##   - the death shatter is deterministic (same seed, same shards) and a revival clears it
##   - a unit name normalises to the same key as its folder and file names
##
## `UnitHealthBar` is a plain `RefCounted`, so every one of these runs headless with no
## scene, no sprite and no board.

## One frame at 60 a second: the delta the bar is stepped with in these checks.
const FRAME: float = 1.0 / 60.0
## A canvas the size the health bar really is on the board.
const CANVAS: Vector2 = Vector2(120.0, 12.0)
## The shipped unit scene, so the reaction delays a player actually runs with can be read.
const UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"
## The sprite that owns the hit / death reaction delays inside that scene.
const SPRITE_PATH: String = "VBox/OvalBody/BodyVBox/CharacterSprite"


func _unit(max_hp: int = 100, is_ally: bool = true) -> Unit:
	var data: UnitData = UnitData.new()
	data.unit_id = "fixture"
	data.display_name = "Normal Enemy!"
	data.max_hp = max_hp
	data.is_enemy = not is_ally
	return Unit.new(data, 0)


func _delays(death: float = 0.0) -> Dictionary:
	return {"hit_flash": 0.0, "death": death}


func _run(bar: UnitHealthBar, unit: Unit, frames: int, delays: Dictionary = {}) -> void:
	var step_delays: Dictionary = delays if not delays.is_empty() else _delays()
	for _i: int in frames:
		bar.step(FRAME, unit, step_delays, CANVAS)


## A hit is held back until its reaction delay is up, so the bar keeps showing the value
## the player last saw while the flinch plays.
func test_a_hit_is_withheld_until_its_delay_elapses() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)
	assert_float(bar._display_hp).is_equal_approx(100.0, 0.001)

	unit.take_damage(30)
	assert_bool(bar.record_damage(30, 0, 0.2)).is_true()
	assert_float(bar._withheld_hp).is_equal_approx(30.0, 0.001)

	bar.step(0.1, unit, _delays(), CANVAS)
	assert_float(bar._target_hp).is_equal_approx(100.0, 0.001)
	assert_float(bar._display_hp).is_equal_approx(100.0, 0.001)

	bar.step(0.15, unit, _delays(), CANVAS)
	assert_float(bar._target_hp).is_equal_approx(70.0, 0.001)
	assert_float(bar._withheld_hp).is_equal_approx(0.0, 0.001)
	assert_float(bar._chip_hold_timer).is_greater(0.0)
	assert_float(bar._hit_flash_timer).is_greater(0.0)


## Several hits can be in flight at once; they land in the order they were taken, and the
## withheld sums go to exactly zero rather than drifting.
func test_hits_land_oldest_first_and_the_withheld_sums_zero_out() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)

	unit.take_damage(10)
	bar.record_damage(10, 0, 0.1)
	unit.take_damage(20)
	bar.record_damage(20, 0, 0.3)

	bar.step(0.15, unit, _delays(), CANVAS)
	assert_int(bar._pending_hits.size()).is_equal(1)
	assert_float(bar._withheld_hp).is_equal_approx(20.0, 0.001)

	bar.step(0.2, unit, _delays(), CANVAS)
	assert_int(bar._pending_hits.size()).is_equal(0)
	assert_float(bar._withheld_hp).is_equal_approx(0.0, 0.001)
	assert_float(bar._withheld_shield).is_equal_approx(0.0, 0.001)


## A heal is not withheld: it lands inside the value the bar is holding, so a hit and a
## heal in the same beat read as a fill rather than as a snap.
func test_a_heal_fills_up_while_a_hit_is_still_withheld() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	unit.take_damage(40)
	bar.reset(unit)
	assert_float(bar._display_hp).is_equal_approx(60.0, 0.001)

	unit.take_damage(10)
	bar.record_damage(10, 0, 0.5)
	unit.heal(20)

	bar.step(0.05, unit, _delays(), CANVAS)
	assert_float(bar._target_hp).is_equal_approx(80.0, 0.001)
	assert_float(bar._display_hp).is_greater(60.0)
	assert_float(bar._display_hp).is_less(80.0)


func test_a_shield_gain_flashes_and_an_expiry_never_arms_a_chip() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)

	unit.gain_shield(30)
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._shield_flash_timer).is_greater(0.0)
	assert_float(bar._display_shield).is_less(30.0)

	_run(bar, unit, 180)
	assert_float(bar._display_shield).is_equal_approx(30.0, 0.05)

	unit.reduce_shield(30)
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._display_shield).is_greater(0.0)
	assert_float(bar._display_shield).is_less(30.0)
	assert_float(bar._chip_hold_timer).is_equal_approx(0.0, 0.0001)


## The bar rescales to whichever is widest, and back down again, so a shield or a
## lingering chip is never drawn outside the frame.
func test_the_bar_rescales_for_shield_and_chip_and_back() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)
	assert_float(bar._display_max_cap).is_equal_approx(100.0, 0.001)

	unit.gain_shield(50)
	_run(bar, unit, 180)
	assert_float(bar._display_max_cap).is_greater(140.0)

	unit.reduce_shield(50)
	_run(bar, unit, 300)
	assert_float(bar._display_max_cap).is_less(110.0)


## A League decade ruler, scaled to this roster: 5 HP a hairline with a thick major every tenth,
## promoted 10x once a pool would cross ten majors so an endgame bar never becomes a barcode.
func test_tick_spacing_steps_with_the_bar_width() -> void:
	assert_float(HealthBarTicks.step_for(10.0)).is_equal(5.0)
	assert_float(HealthBarTicks.step_for(30.0)).is_equal(5.0)
	assert_float(HealthBarTicks.step_for(40.0)).is_equal(5.0)
	assert_float(HealthBarTicks.step_for(150.0)).is_equal(5.0)
	assert_float(HealthBarTicks.step_for(500.0)).is_equal(5.0)
	assert_float(HealthBarTicks.step_for(501.0)).is_equal(50.0)
	assert_float(HealthBarTicks.step_for(5000.0)).is_equal(50.0)
	assert_float(HealthBarTicks.step_for(5001.0)).is_equal(500.0)
	assert_float(HealthBarTicks.step_for(50000.0)).is_equal(500.0)
	assert_float(HealthBarTicks.step_for(50001.0)).is_equal(5000.0)
	assert_float(HealthBarTicks.step_for(500000.0)).is_equal(5000.0)
	assert_float(HealthBarTicks.step_for(500001.0)).is_equal(50000.0)


## The shipped roster runs 10-40 HP, so the ruler hangs 1-7 hairlines and no unit has earned a
## major yet: a starter bar reads as fragile, exactly what a level-up then visibly breaks past.
func test_a_roster_cap_hangs_hairlines_and_no_major_yet() -> void:
	var bar := UnitHealthBar.new()
	for cap: float in [10.0, 14.0, 16.0, 18.0, 30.0, 40.0]:
		var unit := _unit(int(cap))
		bar.reset(unit)
		_run(bar, unit, 240)
		var ticks: Array[Dictionary] = HealthBarTicks.positions(cap, cap, 116.0)
		var step: float = HealthBarTicks.step_for(cap)
		assert_int(ticks.size()).is_equal(int(floorf((cap - 0.05) / step)))
		assert_int(ticks.size()).is_less_equal(7)
		for i: int in ticks.size():
			assert_float(ticks[i]["hp"]).is_equal_approx(step * float(i + 1), 0.05)
			assert_bool(ticks[i]["major"]).is_false()
			assert_float(ticks[i]["alpha"]).is_equal_approx(1.0, 0.001)


## A unit leveled past 50 HP earns the first thick landmark, the one a tank in League wears at
## 1000: the milestone is bought with HP, never handed to a 10 HP minion.
func test_fifty_hp_earns_the_first_major_landmark() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	_run(bar, unit, 240)
	var ticks: Array[Dictionary] = HealthBarTicks.positions(bar._display_max_cap, 100.0, 116.0)
	assert_int(ticks.size()).is_equal(19)
	var majors: int = 0
	var major_hp: float = -1.0
	for tick: Dictionary in ticks:
		if tick["major"]:
			majors += 1
			major_hp = tick["hp"]
	assert_int(majors).is_equal(1)
	assert_float(major_hp).is_equal_approx(50.0, 0.05)


## Twenty hairlines already crowd this rail, so they fade out over the next ten segments and the
## majors carry it: a shield growing the cap dissolves the minors instead of popping them off.
func test_dense_hairlines_fade_out_and_leave_the_majors() -> void:
	var bar := UnitHealthBar.new()
	assert_float(HealthBarTicks.minor_alpha(100.0, 5.0)).is_equal_approx(1.0, 0.001)
	assert_float(HealthBarTicks.minor_alpha(125.0, 5.0)).is_equal_approx(0.5, 0.001)
	assert_float(HealthBarTicks.minor_alpha(150.0, 5.0)).is_equal_approx(0.0, 0.001)

	var unit := _unit(100)
	bar.reset(unit)
	unit.gain_shield(37)
	_run(bar, unit, 600)
	assert_float(bar._display_max_cap).is_equal_approx(137.0, 0.05)
	var fading: Array[Dictionary] = HealthBarTicks.positions(bar._display_max_cap, 137.0, 116.0)
	var minors: int = 0
	for tick: Dictionary in fading:
		if tick["major"]:
			continue
		minors += 1
		assert_float(tick["alpha"]).is_less(1.0)
		assert_float(tick["alpha"]).is_greater(0.0)
	assert_int(minors).is_equal(25)

	var dense_bar := UnitHealthBar.new()
	var dense_unit := _unit(100)
	dense_bar.reset(dense_unit)
	dense_unit.gain_shield(50)
	_run(dense_bar, dense_unit, 600)
	assert_float(dense_bar._display_max_cap).is_equal_approx(150.0, 0.05)
	var dense: Array[Dictionary] = HealthBarTicks.positions(
		dense_bar._display_max_cap, 150.0, 116.0
	)
	assert_int(dense.size()).is_equal(2)
	for tick: Dictionary in dense:
		assert_bool(tick["major"]).is_true()
		assert_float(tick["alpha"]).is_equal_approx(1.0, 0.001)


## Level-ups, bonus stats and shields stack for a whole run, so the ruler has to stay bounded at
## any endgame pool: a tick ceiling and a tappable gap between the ticks a dense bar still shows.
func test_an_endgame_pool_keeps_a_bounded_ruler() -> void:
	var bar := UnitHealthBar.new()
	for cap: float in [500.0, 501.0, 5000.0, 5001.0, 50000.0, 500001.0, 1000000.0]:
		var unit := _unit(int(cap))
		bar.reset(unit)
		_run(bar, unit, 4)
		var ticks: Array[Dictionary] = HealthBarTicks.positions(cap, cap, 116.0)
		var step: float = HealthBarTicks.step_for(cap)
		assert_int(ticks.size()).is_greater(0)
		assert_int(ticks.size()).is_less_equal(30)
		for i: int in ticks.size():
			var multiple: float = ticks[i]["hp"] / step
			assert_float(multiple).is_equal_approx(roundf(multiple), 0.001)
			if i > 0:
				assert_float(ticks[i]["x"] - ticks[i - 1]["x"]).is_greater(4.0)


## The seam divides the HP fill from the shield stacked on it, so it lands on the edge
## `_bar_rect` reports: a seam fed a canvas-space edge that the rail offset is added to twice
## sat three pixels inside the shield, leaving a white sliver left of the line.
func test_the_shield_seam_sits_on_the_fill_edge_it_divides() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	unit.gain_shield(50)
	_run(bar, unit, 240)
	var rail := Rect2(Vector2(3.0, 3.0), Vector2(116.0, 8.0))
	var px: float = rail.size.x / maxf(1.0, bar._display_max_cap)
	var hp_rect: Rect2 = bar._bar_rect(rail, px, 0.0, bar._display_hp)
	var seam: Rect2 = bar._seam_rect(rail, hp_rect.end.x)
	assert_float(absf(seam.get_center().x - hp_rect.end.x)).is_less_equal(0.75)
	assert_float(seam.size.x).is_equal(1.0)


## An idle bar holds the draw commands it queued at the old device scale, so a resize or a
## camera zoom reaches the owner as one redraw request and then reports settled.
func test_a_device_transform_change_asks_for_one_more_redraw() -> void:
	var bar := UnitHealthBar.new()
	assert_bool(bar.snap_changed(null)).is_false()
	bar._last_snap = Transform2D(Vector2(1.5, 0.0), Vector2(0.0, 1.5), Vector2.ZERO)
	assert_bool(bar.snap_changed(null)).is_true()
	assert_bool(bar.snap_changed(null)).is_false()


## A segment rect is clamped to the bar, so a shield or a chip wider than the frame can
## never draw outside it, and an inverted range is empty rather than negative.
func test_a_segment_rect_stays_inside_the_bar() -> void:
	var bar := UnitHealthBar.new()
	var inner := Rect2(Vector2(2.0, 2.0), Vector2(116.0, 8.0))

	var mid: Rect2 = bar._bar_rect(inner, 1.0, 10.0, 40.0)
	assert_float(mid.position.x).is_equal_approx(12.0, 0.001)
	assert_float(mid.size.x).is_equal_approx(30.0, 0.001)

	var wide: Rect2 = bar._bar_rect(inner, 1.0, 0.0, 1000.0)
	assert_float(wide.end.x).is_equal_approx(inner.end.x, 0.001)

	var inverted: Rect2 = bar._bar_rect(inner, 1.0, 40.0, 10.0)
	assert_float(inverted.size.x).is_equal_approx(0.0, 0.001)


## The shatter is view state, but it must not make a run unreproducible: the same seed and
## the same canvas always cut the same shards, however many times it is triggered.
func test_the_shatter_is_seeded_and_identical_every_time() -> void:
	var first := UnitHealthBar.new()
	var second := UnitHealthBar.new()
	first.trigger_death_shatter(CANVAS)
	second.trigger_death_shatter(CANVAS)

	var expected: int = UnitHealthBar.SHATTER_COLS * UnitHealthBar.SHATTER_ROWS * UnitHealthBar.SHATTER_SUBDIV
	assert_int(first._shatter_shards.size()).is_equal(expected)
	assert_float(first._shatter_timer).is_equal_approx(UnitHealthBar.SHATTER_DURATION, 0.0001)
	assert_str(str(first._shatter_shards)).is_equal(str(second._shatter_shards))

	first.trigger_death_shatter(CANVAS)
	assert_str(str(first._shatter_shards)).is_equal(str(second._shatter_shards))


func test_a_revival_clears_the_shards_and_refills_from_empty() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)

	unit.take_damage(100)
	assert_bool(unit.is_dead).is_true()
	var died: Dictionary = bar.step(0.0, unit, _delays(), CANVAS)
	assert_bool(died["died_now"]).is_true()
	assert_bool(died["is_dead_visual"]).is_true()
	assert_int(bar._shatter_shards.size()).is_greater(0)

	unit.heal(100)
	var revived: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
	assert_bool(revived["is_dead_visual"]).is_false()
	assert_int(bar._shatter_shards.size()).is_equal(0)
	assert_float(bar._display_hp).is_less(20.0)

	_run(bar, unit, 120)
	assert_float(bar._display_hp).is_equal_approx(100.0, 0.1)


## The death visual waits out the sprite's death animation before the shatter starts.
func test_the_death_visual_waits_for_the_sprite_delay() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)
	unit.take_damage(100)

	var early: Dictionary = bar.step(0.25, unit, _delays(0.5), CANVAS)
	assert_bool(early["died_now"]).is_false()
	assert_bool(early["is_dead_visual"]).is_false()
	assert_float(bar._display_hp).is_equal_approx(0.0, 0.001)
	assert_int(bar._shatter_shards.size()).is_equal(0)

	bar.step(0.2, unit, _delays(0.5), CANVAS)
	var late: Dictionary = bar.step(0.1, unit, _delays(0.5), CANVAS)
	assert_bool(late["died_now"]).is_true()
	assert_bool(late["is_dead_visual"]).is_true()


## A hit on a unit that is already showing its death visual is not a hit any more.
func test_a_damage_record_after_death_is_ignored() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)
	unit.take_damage(100)
	bar.step(0.0, unit, _delays(), CANVAS)

	assert_bool(bar.record_damage(10, 0, 0.0)).is_false()
	assert_int(bar._pending_hits.size()).is_equal(0)
	var alive := UnitHealthBar.new()
	alive.reset(_unit())
	assert_bool(alive.record_damage(0, 0, 0.0)).is_false()


func test_a_unit_name_normalises_to_its_asset_key() -> void:
	var ui: UnitUI = auto_free(UnitUI.new())
	assert_str(ui._normalize_unit_key("Normal Enemy!")).is_equal("normalenemy")
	assert_str(ui._normalize_unit_key("normal_enemy")).is_equal("normalenemy")
	assert_str(ui._normalize_unit_key("Ceres Fauna")).is_equal("ceresfauna")
	assert_str(ui._normalize_unit_key("IRyS")).is_equal("irys")


## The badge counter is clamped, so a deep stack reads as "99+" instead of overflowing the
## tile. This is the branch the unit-bar snapshot shot exercises.
func test_a_deep_status_stack_is_shown_as_99_plus() -> void:
	var strip: UnitStatusStrip = auto_free(UnitStatusStrip.new())

	var deep: Control = auto_free(strip._create_badge(null, 120, true))
	add_child(deep)
	assert_str((deep.get_child(1) as Label).text).is_equal("99+")

	var small: Control = auto_free(strip._create_badge(null, 2, false))
	add_child(small)
	assert_str((small.get_child(1) as Label).text).is_equal("2")


func after_test() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


## A photosensitive player who asked for fewer flashes still sees the damage land; only
## the bright hit and shield flashes are skipped.
func test_reduced_flashes_skips_the_hit_and_shield_flashes() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	AccessibilityProfile.reduce_flashes = true
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)

	unit.take_damage(30)
	bar.record_damage(30, 0, 0.2)
	bar.step(0.25, unit, _delays(), CANVAS)
	assert_float(bar._target_hp).is_equal_approx(70.0, 0.001)
	assert_float(bar._hit_flash_timer).is_equal_approx(0.0, 0.0001)
	assert_float(bar._chip_hp).is_greater(bar._display_hp)

	unit.gain_shield(30)
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._shield_flash_timer).is_equal_approx(0.0, 0.0001)


#region Reaction timing
## A unit's reaction animation delays are reset to zero in the shipped scene: the bar has
## to drop on the frame the hit lands, not after a stand-in delay. Reading the real scene
## is the only way to catch a delay being typed back into the inspector.
func test_the_shipped_unit_scene_reacts_immediately() -> void:
	var packed: PackedScene = load(UNIT_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return
	var ui: UnitUI = packed.instantiate() as UnitUI
	assert_object(ui).is_not_null()
	if ui == null:
		return
	add_child(ui)
	auto_free(ui)
	assert_float(ui.hit_flash_delay).is_equal_approx(0.0, 0.0001)

	var sprite: Node = ui.get_node_or_null(SPRITE_PATH)
	assert_object(sprite).is_not_null()
	if sprite == null:
		return
	assert_float(_float_field(sprite, "hit_reaction_delay")).is_equal_approx(0.0, 0.0001)
	assert_float(_float_field(sprite, "death_animation_delay")).is_equal_approx(0.0, 0.0001)


## With the delays at zero the bar drops its display on the very first frame it is stepped,
## so a hit is never held behind a delay the scene no longer authors.
func test_a_zero_delay_hit_lands_on_the_first_frame() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(20)
	bar.reset(unit)
	unit.take_damage(5)
	assert_bool(bar.record_damage(5, 0, 0.0)).is_true()
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._target_hp).is_equal_approx(15.0, 0.001)
	assert_float(bar._withheld_hp).is_equal_approx(0.0, 0.001)
	assert_float(bar._chip_hold_timer).is_greater(0.0)
#endregion


#region Frame states
## The boss bezel follows the template's own flag, not the unit id: `boss_enemy` in a wave is an
## hp/name override, so the frame has to be told apart from the id by data.
func test_a_boss_template_wears_the_boss_frame() -> void:
	var bar := UnitHealthBar.new()
	var boss := _unit(30)
	boss.data.unit_id = "boss_enemy"
	assert_int(bar.resolve_frame_state(boss)).is_equal(UnitHealthBar.FrameState.NORMAL)
	boss.data.is_boss = true
	assert_int(bar.resolve_frame_state(boss)).is_equal(UnitHealthBar.FrameState.BOSS)
	assert_int(bar.resolve_frame_state(_unit(10))).is_equal(UnitHealthBar.FrameState.NORMAL)
	assert_int(bar.resolve_frame_state(null)).is_equal(UnitHealthBar.FrameState.NORMAL)


## A pinned state is what a future ward or execute skill sets: it outlives the unit's own
## look, repaints the bar it was pinned on, and releases back to the unit's frame.
func test_a_pinned_frame_state_repaints_and_releases() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)
	_run(bar, unit, 10)
	var idle: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
	assert_bool(idle["needs_redraw"]).is_false()

	bar.set_frame_state(UnitHealthBar.FrameState.DEFENSIVE)
	assert_int(bar.resolve_frame_state(unit)).is_equal(UnitHealthBar.FrameState.DEFENSIVE)
	var pinned: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
	assert_bool(pinned["needs_redraw"]).is_true()

	bar.clear_frame_state_pin()
	assert_int(bar.resolve_frame_state(unit)).is_equal(UnitHealthBar.FrameState.NORMAL)
	var released: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
	assert_bool(released["needs_redraw"]).is_true()


## The execute notch and the shield family are bar state too: both repaint on the change and
## hold what they were given.
func test_the_execute_notch_and_shield_family_repaint_on_change() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)
	_run(bar, unit, 10)

	bar.set_execute_threshold(35.0)
	assert_float(bar._execute_threshold).is_equal_approx(35.0, 0.001)
	var notch: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
	assert_bool(notch["needs_redraw"]).is_true()

	bar.set_shield_type(UnitHealthBar.ShieldType.MAGIC)
	assert_int(bar._shield_type).is_equal(UnitHealthBar.ShieldType.MAGIC)
	var family: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
	assert_bool(family["needs_redraw"]).is_true()

	bar.set_execute_threshold(-4.0)
	assert_float(bar._execute_threshold).is_equal_approx(0.0, 0.001)


## The three shield families stay apart at a glance: silver for a normal shield, warm amber
## for a physical one and violet for a magic one - the League shield family.
func test_the_shield_families_stay_apart() -> void:
	var bar := UnitHealthBar.new()
	var normal: Color = bar._shield_body()
	assert_float(normal.b).is_greater(normal.r)

	bar.set_shield_type(UnitHealthBar.ShieldType.PHYSICAL)
	var physical: Color = bar._shield_body()
	bar.set_shield_type(UnitHealthBar.ShieldType.MAGIC)
	var magic: Color = bar._shield_body()
	assert_float(physical.r).is_greater(magic.r)
	assert_float(physical.g).is_greater(magic.g)
	assert_float(magic.b).is_greater(physical.b)


## Ticks measure the whole filled rail - HP and the shield stacked over it - so a shield is
## countable in HP units, and none is drawn over the empty trough past the fill. The reachable
## cap is what steps the ruler, never the fill: a bar wearing a shield keeps its own scale.
func test_ticks_span_the_shield_and_stop_at_the_filled_edge() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	unit.gain_shield(50)
	_run(bar, unit, 240)
	assert_float(bar._display_max_cap).is_equal_approx(150.0, 0.05)

	var with_shield: Array[Dictionary] = HealthBarTicks.positions(
		bar._display_max_cap, bar._display_hp + bar._display_shield, 120.0
	)
	assert_int(with_shield.size()).is_equal(2)
	assert_float(with_shield[0]["hp"]).is_equal_approx(50.0, 0.05)
	assert_float(with_shield[0]["x"]).is_equal_approx(40.0, 0.05)
	assert_bool(with_shield[0]["major"]).is_true()
	assert_float(with_shield[1]["hp"]).is_equal_approx(100.0, 0.05)
	assert_bool(with_shield[1]["major"]).is_true()

	var hp_only: Array[Dictionary] = HealthBarTicks.positions(
		bar._display_max_cap, bar._display_hp, 120.0
	)
	assert_int(hp_only.size()).is_equal(1)
	assert_float(hp_only[0]["hp"]).is_equal_approx(50.0, 0.05)


## A tick is a whole-pixel rect on a whole-pixel edge, never an antialiased stroke straddling two
## columns: a fractional x under a fractional width read as a blurred divider at every fifth step.
func test_a_tick_lands_on_whole_pixels_inside_the_rail() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	unit.gain_shield(37)
	_run(bar, unit, 300)
	assert_float(bar._display_max_cap).is_greater(130.0)

	var rail := Rect2(Vector2(3.0, 3.0), Vector2(116.0, 8.0))
	var ticks: Array[Dictionary] = HealthBarTicks.positions(
		bar._display_max_cap, bar._display_hp + bar._display_shield, rail.size.x
	)
	assert_int(ticks.size()).is_greater(2)
	var majors: int = 0
	for tick: Dictionary in ticks:
		var is_major: bool = tick["major"]
		if is_major:
			majors += 1
		var tick_x: float = tick["x"]
		var rect: Rect2 = bar._tick_rect(rail, tick_x, is_major)
		assert_float(rect.position.x).is_equal(roundf(rect.position.x))
		assert_float(rect.size.x).is_equal(roundf(rect.size.x))
		assert_float(rect.size.y).is_equal(roundf(rect.size.y))
		assert_float(rect.position.y).is_equal(rail.position.y)
		assert_float(rect.position.x).is_greater_equal(rail.position.x)
		assert_float(rect.end.x).is_less_equal(rail.end.x)
		assert_float(rect.size.x).is_equal(bar._tick_width(is_major, 1.0))
		assert_float(rect.size.x).is_equal(2.0 if is_major else 1.0)
	assert_int(majors).is_greater(0)

	var seam: Rect2 = bar._seam_rect(rail, 62.37)
	assert_float(seam.position.x).is_equal(roundf(seam.position.x))
	assert_float(seam.size.x).is_equal(1.0)
	assert_float(seam.position.y).is_equal(rail.position.y)
	assert_float(seam.size.y).is_equal(rail.size.y)
	assert_float(seam.position.x).is_greater_equal(rail.position.x)
	assert_float(seam.end.x).is_less_equal(rail.end.x)


## A camera pose hands the unit overlay a fractional zoom, so a tick counted in local pixels
## covers two device columns beside a one-column neighbour - the blurred rails a 1080p capture
## shows. A tick must land on a whole device pixel at one hairline width (two from 2x), a major
## must stay twice a minor, and a minor must stop on a whole device row.
func test_a_tick_keeps_one_device_width_under_a_fractional_zoom() -> void:
	var bar := UnitHealthBar.new()
	assert_bool(bar._screen_snap(null) == Transform2D.IDENTITY).is_true()
	var rail := Rect2(Vector2(3.0, 3.0), Vector2(116.0, 8.0))
	for zoom: float in [1.0, 1.06, 1.25, 1.5, 1.75, 2.0, 3.0]:
		var snap := Transform2D(Vector2(zoom, 0.0), Vector2(0.0, zoom), Vector2(100.37, 0.0))
		var rail_hi: float = roundf(snap.origin.x + rail.end.x * zoom)
		var minor_w: float = -1.0
		var major_w: float = -1.0
		for step: int in 22:
			var is_major: bool = step % 5 == 4
			var rect: Rect2 = bar._tick_rect(rail, 6.0 + float(step) * 4.3, is_major, snap)
			var phys_left: float = snap.origin.x + rect.position.x * zoom
			var phys_w: float = rect.size.x * zoom
			assert_float(phys_left).is_equal_approx(roundf(phys_left), 0.001)
			assert_float(phys_w).is_equal_approx(roundf(phys_w), 0.001)
			assert_float(phys_left + phys_w).is_less_equal(rail_hi)
			if is_major:
				if major_w < 0.0:
					major_w = phys_w
				assert_float(phys_w).is_equal_approx(major_w, 0.001)
			else:
				if minor_w < 0.0:
					minor_w = phys_w
				assert_float(phys_w).is_equal_approx(minor_w, 0.001)
				var phys_bottom: float = snap.origin.y + (rect.position.y + rect.size.y) * zoom
				assert_float(phys_bottom).is_equal_approx(roundf(phys_bottom), 0.001)
		var hairline: float = 2.0 if zoom >= 2.0 else 1.0
		assert_float(minor_w).is_equal_approx(hairline, 0.001)
		assert_float(major_w).is_equal_approx(hairline * 2.0, 0.001)

		var seam: Rect2 = bar._seam_rect(rail, 62.37, snap)
		var seam_left: float = snap.origin.x + seam.position.x * zoom
		var seam_w: float = seam.size.x * zoom
		assert_float(seam_left).is_equal_approx(roundf(seam_left), 0.001)
		assert_float(seam_w).is_equal_approx(roundf(seam_w), 0.001)
		assert_float(seam_w).is_greater_equal(1.0)


## A hit the shield ate is shield loss, never health loss: no chunk may appear behind a shield
## that still stands, which is what drew a red trail over an untouched HP bar.
func test_a_shield_absorbed_hit_arms_no_hp_chip() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	unit.gain_shield(30)
	_run(bar, unit, 180)
	assert_float(bar._display_shield).is_equal_approx(30.0, 0.05)

	unit.take_damage(20)
	assert_bool(bar.record_damage(0, 20, 0.0)).is_true()
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._chip_hp).is_equal_approx(100.0, 0.001)
	assert_float(bar._display_hp).is_equal_approx(100.0, 0.001)
	assert_float(bar._hit_flash_timer).is_equal_approx(0.0, 0.0001)
	assert_float(bar._display_shield).is_greater(10.0)
	assert_float(bar._display_shield).is_less(30.0)

	_run(bar, unit, 180)
	assert_float(bar._display_shield).is_equal_approx(10.0, 0.05)
	assert_float(bar._chip_hp).is_equal_approx(100.0, 0.001)


## A hit that breaks the shield and eats HP chips only the HP it took: the shield the hit
## absorbed is not drawn as health, so the trail is as wide as the damage that reached HP.
func test_a_shield_break_hit_chips_only_the_hp_lost() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	unit.gain_shield(20)
	_run(bar, unit, 180)

	unit.take_damage(40)
	assert_bool(bar.record_damage(20, 20, 0.0)).is_true()
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._chip_hp).is_equal_approx(100.0, 0.001)
	assert_float(bar._display_hp).is_equal_approx(80.0, 0.001)

	var rail := Rect2(Vector2(UnitHealthBar.FRAME_WIDTH, 3.0), Vector2(116.0, 10.0))
	var chip: Rect2 = bar._bar_rect(rail, 1.0, bar._display_hp, bar._chip_hp)
	assert_float(chip.size.x).is_equal_approx(20.0, 0.001)


## A hit that ignores the shield takes health while the shield stands, so the trail starts at
## the HP edge and the shield is drawn over it - never past the shield the player still owns.
func test_a_shield_ignoring_hit_chips_from_the_hp_edge() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	unit.gain_shield(30)
	_run(bar, unit, 180)

	unit.take_damage(25, true)
	assert_bool(bar.record_damage(25, 0, 0.0)).is_true()
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._chip_hp).is_equal_approx(100.0, 0.001)
	assert_float(bar._display_hp).is_equal_approx(75.0, 0.001)
	assert_float(bar._display_shield).is_equal_approx(30.0, 0.05)

	var rail := Rect2(Vector2(UnitHealthBar.FRAME_WIDTH, 3.0), Vector2(116.0, 10.0))
	var chip: Rect2 = bar._bar_rect(rail, 1.0, bar._display_hp, bar._chip_hp)
	assert_float(chip.position.x).is_equal_approx(UnitHealthBar.FRAME_WIDTH + 75.0, 0.001)
	assert_float(chip.size.x).is_equal_approx(25.0, 0.001)
## The trail drains on a fixed eased clock, so it leaves and arrives at rest: an exponential
## chase jumped the whole lag into the first frame, which is what read as a snap on a small bar.
func test_the_damage_trail_drains_without_a_snap() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	_run(bar, unit, 10)

	unit.take_damage(50)
	bar.record_damage(50, 0, 0.0)
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._chip_hp).is_equal_approx(100.0, 0.001)

	var largest: float = 0.0
	var previous: float = bar._chip_hp
	for _i: int in range(60):
		bar.step(FRAME, unit, _delays(), CANVAS)
		largest = maxf(largest, previous - bar._chip_hp)
		previous = bar._chip_hp
	assert_float(bar._chip_hp).is_equal_approx(bar._display_hp, 0.001)
	assert_float(largest).is_less(50.0 * FRAME / UnitHealthBar.CHIP_DRAIN_TIME * 2.0)


## A rebind hands the widget a fresh life: a frame, a shield family or an execute notch pinned
## by the previous unit cannot leak onto the next one.
func test_reset_clears_the_pinned_frame_shield_family_and_notch() -> void:
	var bar := UnitHealthBar.new()
	bar.set_frame_state(UnitHealthBar.FrameState.EXECUTE)
	bar.set_shield_type(UnitHealthBar.ShieldType.MAGIC)
	bar.set_execute_threshold(40.0)

	var unit := _unit()
	bar.reset(unit)
	assert_bool(bar._frame_state_pinned).is_false()
	assert_int(bar.resolve_frame_state(unit)).is_equal(UnitHealthBar.FrameState.NORMAL)
	assert_int(bar._shield_type).is_equal(UnitHealthBar.ShieldType.NORMAL)
	assert_float(bar._execute_threshold).is_equal_approx(0.0, 0.001)


## The trail is a slight red that still separates from the near-black trough and from the enemy
## fill it is drawn against once the health behind it is gone.
func test_the_damage_trail_separates_from_the_trough_and_the_enemy_fill() -> void:
	assert_float(UnitHealthBar.CHIP_FILL.r).is_greater(UnitHealthBar.TROUGH_COLOR.r + 0.5)
	assert_float(UnitHealthBar.CHIP_FILL.r).is_greater(UnitHealthBar.ENEMY_FILL.r)
	assert_float(UnitHealthBar.CHIP_FILL.g).is_less(UnitHealthBar.CHIP_FILL.r)


## The shipped boss carries the flag and the wave that overrides its hp and name keeps it, so
## the gold rail is a data fact a new boss copies rather than a string the UI hardcodes.
func test_the_shipped_boss_template_and_its_wave_variant_carry_the_boss_flag() -> void:
	var db: GameDatabase = DataLoader.load_database()
	var boss_raw: Variant = db.units.get("boss_enemy", null)
	assert_bool(boss_raw is UnitData).is_true()
	if not (boss_raw is UnitData):
		return
	var boss: UnitData = boss_raw
	assert_bool(boss.is_boss).is_true()

	var normal_raw: Variant = db.units.get("normal_enemy", null)
	assert_bool(normal_raw is UnitData).is_true()
	if normal_raw is UnitData:
		var normal: UnitData = normal_raw
		assert_bool(normal.is_boss).is_false()

	var variant: UnitData = null
	for wave_entry: Variant in db.waves:
		if not (wave_entry is Array):
			continue
		var wave_units: Array = wave_entry
		for unit_entry: Variant in wave_units:
			if not (unit_entry is UnitData):
				continue
			var wave_unit: UnitData = unit_entry
			if wave_unit.unit_id == "boss_enemy" and wave_unit.display_name != boss.display_name:
				variant = wave_unit
	assert_object(variant).is_not_null()
	if variant == null:
		return
	assert_bool(variant.is_boss).is_true()
	var bar := UnitHealthBar.new()
	assert_int(bar.resolve_frame_state(Unit.new(variant, 0))).is_equal(UnitHealthBar.FrameState.BOSS)
#endregion


#region Redraw budget
## The bar repaints only when a pixel of it moved: an idle board must not queue a redraw for
## every unit on every frame, which is what a hardcoded `needs_redraw = true` used to cost.
func test_an_idle_bar_asks_for_no_redraw() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)
	_run(bar, unit, 60)
	assert_float(bar._display_max_cap).is_equal_approx(100.0, 0.001)
	var idle: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
	var redrawn: bool = idle["needs_redraw"]
	assert_bool(redrawn).is_false()


## A max-HP change moves the rail's scale and nothing else, so the scale is the only value that
## can keep the bar repainting: left out of the dirty set it grew on screen without a redraw and
## the rail kept its old width until the next hit.
func test_a_max_hp_change_redraws_until_the_scale_settles() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit(100)
	bar.reset(unit)
	_run(bar, unit, 10)

	unit.raise_max_hp(160)
	var redraws: int = 0
	for _i: int in range(120):
		var scale_step: Dictionary = bar.step(FRAME, unit, _delays(), CANVAS)
		var moved: bool = scale_step["needs_redraw"]
		if moved:
			redraws += 1
	assert_int(redraws).is_greater(10)
	assert_float(bar._display_max_cap).is_equal_approx(160.0, 0.05)
#endregion


#region Helpers
func _float_field(source: Object, key: String) -> float:
	if source == null:
		return 0.0
	var raw: Variant = source.get(key)
	if raw is int:
		var int_value: int = raw
		return float(int_value)
	if raw is float:
		var float_value: float = raw
		return float_value
	return 0.0
#endregion

