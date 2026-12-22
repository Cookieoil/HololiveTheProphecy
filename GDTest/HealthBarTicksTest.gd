class_name HealthBarTicksTest
extends GdUnitTestSuite
## Pins the decade ruler on its own, so the maths needs no bar, canvas or scene:
##   - the step promotes 10x once a pool would cross ten majors, never before
##   - the shipped roster hangs 1-7 hairlines and earns no major yet
##   - the hairlines fade out over the dense decade and leave the majors alone
##   - an endgame pool stays bounded, with a tappable gap between its ticks
##   - a degenerate pool (zero, negative, NaN, INF) sticks to the base ruler


## A decade per 10x of pool: the old ladder capped out at 100 HP a step, so 401+ HP drew a
## barcode. League's 100 / 1000 grammar only needs the ruler to keep stepping up.
func test_step_promotes_by_decade_past_ten_majors() -> void:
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
	for cap: float in [10.0, 14.0, 16.0, 18.0, 30.0, 40.0]:
		var ticks: Array[Dictionary] = HealthBarTicks.positions(cap, cap, 116.0)
		var step: float = HealthBarTicks.step_for(cap)
		assert_int(ticks.size()).is_equal(int(floorf((cap - 0.05) / step)))
		assert_int(ticks.size()).is_less_equal(7)
		for i: int in ticks.size():
			assert_float(ticks[i]["hp"]).is_equal_approx(step * float(i + 1), 0.05)
			assert_bool(ticks[i]["major"]).is_false()
			assert_float(ticks[i]["alpha"]).is_equal_approx(1.0, 0.001)


## Twenty hairlines already crowd the rail, so they fade out over the next ten segments and
## nothing pops: the alpha is a ramp, never a step, and it settles at nothing past 30.
func test_the_hairlines_fade_out_over_the_dense_decade() -> void:
	var step: float = HealthBarTicks.BASE_MINOR
	assert_float(HealthBarTicks.minor_alpha(100.0, step)).is_equal_approx(1.0, 0.001)
	assert_float(HealthBarTicks.minor_alpha(125.0, step)).is_equal_approx(0.5, 0.001)
	assert_float(HealthBarTicks.minor_alpha(150.0, step)).is_equal_approx(0.0, 0.001)
	assert_float(HealthBarTicks.minor_alpha(175.0, step)).is_equal_approx(0.0, 0.001)
	var dense: Array[Dictionary] = HealthBarTicks.positions(150.0, 150.0, 116.0)
	assert_int(dense.size()).is_equal(2)
	for tick: Dictionary in dense:
		assert_bool(tick["major"]).is_true()
		assert_float(tick["alpha"]).is_equal_approx(1.0, 0.001)


## Level-ups, bonus stats and shields stack for a whole run, so the ruler has to stay bounded at
## any endgame pool: a tick ceiling and a tappable gap between the ticks a dense bar still shows.
func test_an_endgame_pool_keeps_a_bounded_ruler() -> void:
	for cap: float in [500.0, 501.0, 5000.0, 5001.0, 50000.0, 500001.0, 1000000.0]:
		var ticks: Array[Dictionary] = HealthBarTicks.positions(cap, cap, 116.0)
		var step: float = HealthBarTicks.step_for(cap)
		assert_int(ticks.size()).is_greater(0)
		assert_int(ticks.size()).is_less_equal(30)
		for i: int in ticks.size():
			var multiple: float = ticks[i]["hp"] / step
			assert_float(multiple).is_equal_approx(roundf(multiple), 0.001)
			if i > 0:
				assert_float(ticks[i]["x"] - ticks[i - 1]["x"]).is_greater(4.0)


## A pool a bad caller fed zero, a negative or a non-finite number must not spin the loop or
## emit a NaN alpha: it falls back to the base ruler, exactly as an empty rail would read.
func test_a_degenerate_pool_stays_on_the_base_ruler() -> void:
	assert_float(HealthBarTicks.step_for(0.0)).is_equal(HealthBarTicks.BASE_MINOR)
	assert_float(HealthBarTicks.step_for(-10.0)).is_equal(HealthBarTicks.BASE_MINOR)
	assert_float(HealthBarTicks.step_for(INF)).is_equal(HealthBarTicks.BASE_MINOR)
	assert_float(HealthBarTicks.step_for(NAN)).is_equal(HealthBarTicks.BASE_MINOR)
	assert_float(HealthBarTicks.minor_alpha(0.0, HealthBarTicks.BASE_MINOR)).is_equal(1.0)
	assert_float(HealthBarTicks.minor_alpha(INF, HealthBarTicks.BASE_MINOR)).is_equal(1.0)
	assert_float(HealthBarTicks.minor_alpha(NAN, HealthBarTicks.BASE_MINOR)).is_equal(1.0)
	assert_int(HealthBarTicks.positions(0.0, 0.0, 116.0).size()).is_equal(0)
	assert_int(HealthBarTicks.positions(INF, INF, 116.0).size()).is_equal(0)
	assert_int(HealthBarTicks.positions(NAN, NAN, 116.0).size()).is_equal(0)
