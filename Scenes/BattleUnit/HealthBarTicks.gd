class_name HealthBarTicks
extends RefCounted
## The hanging-tick ruler of a `UnitHealthBar`: League's decade grammar at this roster's scale.
##
## A 5 HP hairline with a thick major every tenth, so a 10-40 HP starter hangs 1-7 minors and
## earns its first landmark only past 50 HP. Past 20 segments the hairlines fade out by 30, so a
## large shield or a late-game pool reads as its majors instead of a black barcode. The whole
## scale promotes 10x once a pool would cross ten majors (5 -> 50 at 500 HP, 50 -> 500 at 5000),
## which keeps an old major on its exact pixel as the new minor and bounds the ruler at any HP a
## run can reach: level-ups, bonus stats and shields all just step it up.
##
## Pure math on purpose. The bar owns the rail, the pixels and the snap, so what a tick scale
## looks like is testable headless and no scene has to exist to prove it.

#region Constants
## League's decade ruler scaled to this roster: a 5 HP minor under a 50 HP major.
const BASE_MINOR: float = 5.0
## Every tenth minor is a major, the 100 / 1000 ratio a champion bar wears.
const MAJOR_INTERVAL: int = 10
## Past 20 segments the hairlines crowd into a black barcode, so they fade to nothing by 30.
const MINOR_FADE_START: float = 20.0
const MINOR_FADE_END: float = 30.0
#endregion


#region Public Methods
## The HP one hairline stands for at this pool: `BASE_MINOR`, stepped 10x per decade so an
## endgame unit never draws more than ten majors' worth of ticks.
static func step_for(effective_max: float) -> float:
	if not is_finite(effective_max) or effective_max <= 0.0:
		return BASE_MINOR
	var minor_step: float = BASE_MINOR
	var promotion: float = BASE_MINOR * float(MAJOR_INTERVAL * MAJOR_INTERVAL)
	while effective_max > promotion:
		minor_step *= 10.0
		promotion *= 10.0
	return minor_step


## The opacity a hairline keeps at this pool: solid while the rail can still space them, then a
## linear fade to nothing, so a growing shield dissolves them instead of popping them off.
static func minor_alpha(effective_max: float, minor_step: float) -> float:
	if not is_finite(effective_max) or effective_max <= 0.0:
		return 1.0
	var segments: float = effective_max / maxf(minor_step, 0.001)
	if segments <= MINOR_FADE_START:
		return 1.0
	if segments >= MINOR_FADE_END:
		return 0.0
	return (MINOR_FADE_END - segments) / (MINOR_FADE_END - MINOR_FADE_START)


## Every tick a rail of `rail_width` shows over `filled_end`, as `hp` / `x` / `major` / `alpha`.
## `effective_max` is what the rail is scaled to, so a shield widens the pixels a tick covers
## while the fill is what stops the run: nothing is drawn over the empty trough past it.
static func positions(
	effective_max: float, filled_end: float, rail_width: float
) -> Array[Dictionary]:
	var ticks: Array[Dictionary] = []
	var cap: float = maxf(1.0, effective_max)
	if not is_finite(cap):
		return ticks
	var minor_step: float = step_for(cap)
	var alpha: float = minor_alpha(cap, minor_step)
	var px: float = rail_width / cap
	var tick_index: int = 1
	var tick_hp: float = minor_step
	while tick_hp < cap - 0.05 and tick_hp < filled_end - 0.05:
		var is_major: bool = tick_index % MAJOR_INTERVAL == 0
		if is_major or alpha > 0.0:
			ticks.append(
				{
					"hp": tick_hp,
					"x": tick_hp * px,
					"major": is_major,
					"alpha": 1.0 if is_major else alpha,
				}
			)
		tick_index += 1
		tick_hp = float(tick_index) * minor_step
	return ticks
#endregion
