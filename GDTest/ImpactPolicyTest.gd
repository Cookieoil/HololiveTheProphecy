class_name ImpactPolicyTest
extends GdUnitTestSuite
## Locks what a landed hit is worth to the camera (Core/Stage/ImpactPolicy.gd): the blows worth
## a shake, the blows that are not, and that the threshold follows the target's own hit points
## rather than a flat damage number a growing table would outrun.
##
## Headless, because the policy is arithmetic. A graze that starts shaking the screen - or a big
## hit that stops doing it once the stats rise - fails here instead of in a playtest.

#region Constants
const EPSILON: float = 0.00001
#endregion

#region Helpers
func _unit(hp: int, is_enemy: bool = true) -> Unit:
	var data: UnitData = UnitData.new()
	data.display_name = "Dummy"
	data.is_enemy = is_enemy
	data.max_hp = hp
	data.max_moxie = 20
	var unit: Unit = auto_free(Unit.new(data))
	return unit


# A landed hit, resolved the way the board resolves one: the HP comes off the unit first, and
# the policy is then asked what the camera should feel.
func _hit(source: Unit, target: Unit, amount: int) -> float:
	var lost: int = target.take_damage(amount)
	return ImpactPolicy.significance(source, target, amount, lost)
#endregion


#region Nothing to punctuate
## A shield that held the whole blow took no hit points, so there is nothing to punctuate: the
## bar does not move, the flinch does not fire, and the picture must not either.
func test_a_hit_that_took_no_hit_points_is_not_felt() -> void:
	var attacker: Unit = _unit(20, false)
	var shielded: Unit = _unit(20)
	shielded.gain_shield(10)
	assert_float(_hit(attacker, shielded, 6)).is_equal_approx(0.0, EPSILON)
	assert_float(ImpactPolicy.significance(attacker, shielded, 6, 0)).is_equal_approx(0.0, EPSILON)
	assert_float(ImpactPolicy.significance(attacker, shielded, 0, 0)).is_equal_approx(0.0, EPSILON)
	assert_float(ImpactPolicy.significance(attacker, null, 5, 5)).is_equal_approx(0.0, EPSILON)


## A status tick burns the unit it is attached to and travels nowhere, so there is no blow to
## throw a recoil along. The damage is real; the impact is not.
func test_a_status_tick_does_not_shake_the_picture() -> void:
	var burning: Unit = _unit(20)
	var lost: int = burning.take_damage(3)
	assert_float(ImpactPolicy.significance(burning, burning, 3, lost)).is_equal_approx(0.0, EPSILON)


## The overuse a playtest found: a scratch that costs a few points of a deep health bar still
## reads in the bar, and the camera stays out of it.
func test_a_graze_below_the_threshold_leaves_the_camera_still() -> void:
	var attacker: Unit = _unit(20, false)
	var target: Unit = _unit(20)
	var graze: float = ImpactPolicy.SIGNIFICANT_SHARE * 20.0
	assert_float(_hit(attacker, target, int(graze) - 1)).is_equal_approx(0.0, EPSILON)
#endregion


#region A significant hit is graded, not floored
## The threshold itself is the smallest shake there is, so clearing it is felt on the frame the
## blow lands instead of fading up out of nothing.
func test_a_blow_at_the_threshold_is_felt_at_once() -> void:
	var attacker: Unit = _unit(20, false)
	var target: Unit = _unit(20)
	assert_float(_hit(attacker, target, 5)).is_equal_approx(
		ImpactPolicy.MIN_STRENGTH, EPSILON)


## Above the threshold the punch grows with the share the blow took, and it tops out at the
## full share rather than running on to a number the rig would have to clamp anyway.
func test_the_punch_grows_with_the_share_taken_and_tops_out() -> void:
	var attacker: Unit = _unit(20, false)
	var light: Unit = _unit(40)
	var heavy: Unit = _unit(40)
	var fatal: Unit = _unit(40)
	var light_punch: float = _hit(attacker, light, 12)
	var heavy_punch: float = _hit(attacker, heavy, 20)
	var fatal_punch: float = _hit(attacker, fatal, 24)
	assert_float(light_punch).is_greater(ImpactPolicy.MIN_STRENGTH)
	assert_float(heavy_punch).is_greater(light_punch)
	assert_float(fatal_punch).is_greater(heavy_punch)
	assert_float(fatal_punch).is_equal_approx(1.0, EPSILON)


## The whole point of measuring the target's share: the same blow is a graze on a unit with
## more hit points and a real hit on one with fewer, so the camera and the bar always agree.
func test_the_threshold_follows_the_target_not_a_flat_damage_number() -> void:
	var attacker: Unit = _unit(20, false)
	var small: Unit = _unit(10)
	var raised: Unit = _unit(100)
	var scaled: Unit = _unit(1000)
	assert_float(_hit(attacker, small, 6)).is_greater(0.0)
	assert_float(_hit(attacker, raised, 6)).is_equal_approx(0.0, EPSILON)
	assert_float(_hit(attacker, scaled, 6)).is_equal_approx(0.0, EPSILON)
	assert_float(_hit(attacker, scaled, 300)).is_greater(0.0)


## A finishing blow is the moment the fight turns, so it is heard however little of the bar it
## took - and a status tick that ends a unit is still a finisher.
func test_a_killing_blow_is_always_felt() -> void:
	var attacker: Unit = _unit(20, false)
	var doomed: Unit = _unit(30)
	doomed.take_damage(28)
	assert_float(_hit(attacker, doomed, 2)).is_equal_approx(ImpactPolicy.LETHAL_STRENGTH, EPSILON)

	var burning: Unit = _unit(20)
	burning.take_damage(19)
	var lost: int = burning.take_damage(3)
	assert_bool(burning.is_dead).is_true()
	assert_float(ImpactPolicy.significance(burning, burning, 3, lost)).is_equal_approx(
		ImpactPolicy.LETHAL_STRENGTH, EPSILON)
#endregion
