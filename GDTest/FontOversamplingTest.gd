class_name FontOversamplingTest
extends GdUnitTestSuite
## Locks the atlas density policy on the scales this game really draws at.
##
## The numbers come from Tools/font_probe.tscn, which renders 11-20 px text at each window
## shape and reports bright pixels per ink pixel next to the engine's own `get_oversampling()`.
## The property that matters more than any single value is the last test: the factor is never
## below the canvas scale, so this can only ever supersample the atlas, never undersample it.


func test_a_canvas_drawn_below_one_is_supersampled_at_two() -> void:
	# The reported bug: a 1200 px wide panel cannot show the 1280 px design frame at 1:1.
	assert_float(FontOversampling.for_scale(0.9375)).is_equal(2.0)
	assert_float(FontOversampling.for_scale(0.8)).is_equal(2.0)
	assert_float(FontOversampling.for_scale(0.5)).is_equal(2.0)


func test_a_canvas_drawn_at_one_is_still_supersampled() -> void:
	# Measured neutral to better at 1:1 (0.6334 vs 0.6205 bright/ink), so the density does not
	# flicker as a window is dragged across the 1.0 boundary.
	assert_float(FontOversampling.for_scale(1.0)).is_equal(2.0)


func test_a_large_canvas_is_supersampled_by_two_up_to_the_ceiling() -> void:
	assert_float(FontOversampling.for_scale(1.5)).is_equal(3.0)
	assert_float(FontOversampling.for_scale(2.0)).is_equal(4.0)


func test_the_density_is_capped_and_never_reduced() -> void:
	assert_float(FontOversampling.for_scale(3.0)).is_equal(4.0)
	# Past the ceiling the engine's own value is kept rather than sampled down.
	assert_float(FontOversampling.for_scale(6.0)).is_equal(6.0)


func test_the_factor_is_never_below_the_scale_the_engine_would_pick() -> void:
	var scale: float = 0.25
	while scale <= 8.0:
		var factor: float = FontOversampling.for_scale(scale)
		assert_float(factor).is_greater_equal(scale)
		scale += 0.05


func test_a_nonsense_scale_still_answers_a_number() -> void:
	assert_float(FontOversampling.for_scale(0.0)).is_equal(2.0)
	assert_float(FontOversampling.for_scale(-3.0)).is_equal(2.0)


func test_a_tester_choice_replaces_the_policy_and_zero_returns_to_it() -> void:
	assert_float(FontOversampling.resolved(1.5, 0.9375)).is_equal(1.5)
	assert_float(FontOversampling.resolved(FontOversampling.AUTOMATIC, 0.9375)).is_equal(2.0)
