class_name UnitHealthBarTest
extends GdUnitTestSuite
## Locks the HP / shield bar down before and after it moved out of `UnitUI`:
##   - a hit is withheld until its reaction delay elapses, and lands oldest-first
##   - a heal fills the bar upward while a delayed hit is still waiting
##   - a shield gain flashes, and a shield expiry shrinks smoothly without arming a chip
##   - the bar rescales to max HP / HP + shield / the lingering chip, and back again
##   - the tick spacing steps with the bar's width, and a segment rect stays inside it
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


# The delays a `UnitUI` would read off its sprite; zero unless a check needs otherwise.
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
	# The model lost 30 already, but the bar is still showing the pre-hit value.
	assert_float(bar._target_hp).is_equal_approx(100.0, 0.001)
	assert_float(bar._display_hp).is_equal_approx(100.0, 0.001)

	bar.step(0.15, unit, _delays(), CANVAS)
	# The delay is up: it lands, and it is armed as a chip with a flash.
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
	# The bar is heading for the healed value, withheld hit included...
	assert_float(bar._target_hp).is_equal_approx(80.0, 0.001)
	# ...and it is filling *up* toward it instead of dropping.
	assert_float(bar._display_hp).is_greater(60.0)
	assert_float(bar._display_hp).is_less(80.0)


func test_a_shield_gain_flashes_and_an_expiry_never_arms_a_chip() -> void:
	var bar := UnitHealthBar.new()
	var unit := _unit()
	bar.reset(unit)

	unit.gain_shield(30)
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._shield_flash_timer).is_greater(0.0)
	# The shield grows toward its value instead of appearing at full width.
	assert_float(bar._display_shield).is_less(30.0)

	_run(bar, unit, 180)
	assert_float(bar._display_shield).is_equal_approx(30.0, 0.05)

	# Expiry is not a hit: it shrinks smoothly and arms no chip hold.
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


func test_tick_spacing_steps_with_the_bar_width() -> void:
	var bar := UnitHealthBar.new()
	assert_float(bar._get_tick_step(30.0)).is_equal(5.0)
	assert_float(bar._get_tick_step(31.0)).is_equal(10.0)
	assert_float(bar._get_tick_step(150.0)).is_equal(10.0)
	assert_float(bar._get_tick_step(151.0)).is_equal(25.0)
	assert_float(bar._get_tick_step(400.0)).is_equal(25.0)
	assert_float(bar._get_tick_step(401.0)).is_equal(100.0)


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

	# A second shatter on the same bar is identical too, i.e. the generator is re-seeded
	# rather than carried on from the last death.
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
	# It refills from empty, so the heal reads as a heal rather than as a snap.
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
	# The bar itself has emptied (the model HP is gone), but the shatter has not started.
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
	# And a record with nothing lost is not a reaction either.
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
	assert_float(bar._chip_hold_timer).is_greater(0.0)

	unit.gain_shield(30)
	bar.step(FRAME, unit, _delays(), CANVAS)
	assert_float(bar._shield_flash_timer).is_equal_approx(0.0, 0.0001)


#region Damage preview bands
## The projected drain runs from the HP the target would keep up to the HP the bar is
## still showing. `CombatDamagePreview` already took the damage off `hp`, so subtracting
## `hp_damage` a second time would paint the band past the hit - and a lethal row, which
## leaves 0 HP, would paint nothing at all.
func test_a_projected_hit_draws_the_drain_over_the_live_bar() -> void:
	var bands: Dictionary = UnitHealthBar.preview_bands({
		"hp": 15, "shield": 0, "hp_damage": 5, "shield_damage": 0,
	})
	assert_int(_int_field(bands, "hp_from")).is_equal(15)
	assert_int(_int_field(bands, "hp_to")).is_equal(20)
	assert_int(_int_field(bands, "shield_from")).is_equal(0)
	assert_int(_int_field(bands, "shield_to")).is_equal(0)


func test_a_lethal_row_draws_the_whole_drain() -> void:
	var bands: Dictionary = UnitHealthBar.preview_bands({
		"hp": 0, "shield": 0, "hp_damage": 20, "shield_damage": 0, "is_lethal": true,
	})
	assert_int(_int_field(bands, "hp_from")).is_equal(0)
	assert_int(_int_field(bands, "hp_to")).is_equal(20)


## Shield that soaked part of the hit sits above the pre-hit HP, so the two losses the
## player takes are read as one event over the live bar.
func test_absorbed_shield_draws_above_the_pre_hit_hp() -> void:
	var bands: Dictionary = UnitHealthBar.preview_bands({
		"hp": 18, "shield": 0, "hp_damage": 2, "shield_damage": 3,
	})
	assert_int(_int_field(bands, "hp_from")).is_equal(18)
	assert_int(_int_field(bands, "hp_to")).is_equal(20)
	assert_int(_int_field(bands, "shield_from")).is_equal(0)
	assert_int(_int_field(bands, "shield_to")).is_equal(3)


## True damage never claims a shield band: the shield the target keeps is drawn as it is.
func test_true_damage_draws_no_shield_band() -> void:
	var bands: Dictionary = UnitHealthBar.preview_bands({
		"hp": 16, "shield": 5, "hp_damage": 4, "shield_damage": 0, "is_true_damage": true,
	})
	assert_int(_int_field(bands, "hp_from")).is_equal(16)
	assert_int(_int_field(bands, "hp_to")).is_equal(20)
	assert_int(_int_field(bands, "shield_from")).is_equal(5)
	assert_int(_int_field(bands, "shield_to")).is_equal(5)


## A row that takes nothing is empty, so the bar paints no slab at all instead of a
## zero-width band sitting on the live segments.
func test_a_row_that_takes_nothing_draws_no_band() -> void:
	assert_bool(UnitHealthBar.preview_bands({}).is_empty()).is_true()
	assert_bool(UnitHealthBar.preview_bands({
		"hp": 20, "shield": 4, "hp_damage": 0, "shield_damage": 0,
	}).is_empty()).is_true()


## The band a hover paints and the row it came from agree: the drain ends exactly on the
## model HP the bar holds, because the bar withholds a hit until its flinch connects.
func test_the_projected_band_ends_on_the_model_hp() -> void:
	var enemy: Unit = _unit(20, false)
	var ally: Unit = _unit(20, true)
	var state: GameState = GameState.new()
	state.allies = [ally]
	state.enemies = [enemy]
	var block: EffectBlock = EffectBlock.new()
	block.action_type = EffectBlock.Action.DEAL_DAMAGE
	block.target_mode = EffectBlock.TargetMode.ALL_ENEMIES
	block.value_source = EffectBlock.ValueSource.CARD_VALUE
	var effects: Array[SkillEffect] = [block]
	var skill: SkillData = SkillData.new()
	skill.base_effects = effects

	var row: Dictionary = _row_of(
		CombatDamagePreview.preview_card(skill, ally, Card.new(5), state, [enemy]), enemy
	)
	assert_bool(row.is_empty()).is_false()
	if row.is_empty():
		return

	var bands: Dictionary = UnitHealthBar.preview_bands(row)
	assert_int(_int_field(bands, "hp_to")).is_equal(enemy.current_hp)
	assert_int(_int_field(bands, "hp_from")).is_equal(_int_field(row, "hp"))
	assert_int(_int_field(bands, "hp_from") + _int_field(row, "hp_damage")).is_equal(
		enemy.current_hp
	)
#endregion


#region Badge copy
## The pill a bar wears: the kill it would land, the plain loss it would take, the floor of
## a skill that still depends on a draw, and nothing at all when the hit takes nothing.
func test_the_badge_says_what_the_row_projects() -> void:
	var lethal: Dictionary = {"is_lethal": true, "total_damage": 20}
	assert_str(LethalPreviewBadge.label(lethal)).is_equal("LETHAL")

	var plain: Dictionary = {"is_lethal": false, "total_damage": 5}
	assert_str(LethalPreviewBadge.label(plain)).is_equal("-5")

	var uncertain: Dictionary = {"is_lethal": false, "total_damage": 5, "is_uncertain": true}
	assert_str(LethalPreviewBadge.label(uncertain)).is_equal("-5+")

	var none: Dictionary = {"is_lethal": false, "total_damage": 0}
	assert_str(LethalPreviewBadge.label(none)).is_empty()
	assert_str(LethalPreviewBadge.label({})).is_empty()
#endregion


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
	# The chip is still draining the lost chunk, so the drop reads as a loss.
	assert_float(bar._chip_hold_timer).is_greater(0.0)
#endregion


#region Helpers
func _int_field(source: Dictionary, key: String) -> int:
	var raw: Variant = source.get(key, 0)
	if raw is int:
		var int_value: int = raw
		return int_value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0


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


# One row out of a CombatDamagePreview result, or `{}` when the unit is not in it.
func _row_of(result: Dictionary, unit: Unit) -> Dictionary:
	var raw_rows: Variant = result.get("rows", {})
	if not (raw_rows is Dictionary):
		return {}
	var rows: Dictionary = raw_rows
	var raw_row: Variant = rows.get(unit, {})
	if not (raw_row is Dictionary):
		return {}
	var row: Dictionary = raw_row
	return row
#endregion

