class_name ImpactPolicy
extends RefCounted
## How hard a landed hit shakes the picture: the share of a target's hit points a blow has to
## take before the camera answers it at all, and where that answer reaches full strength.
##
## Significance is measured against the target rather than in flat damage, so a table whose
## stats rise later still shakes on the blows that matter instead of on every jab, and a
## killing blow always counts however little of the bar it took - that is the one a player
## remembers. A hit that cost no hit points is not a hit: a shield that swallowed all of it,
## a strike with nothing left to take, a status tick burning the unit that owns it. None of
## those move the picture.
##
## Pure arithmetic, so GDTest/ImpactPolicyTest.gd pins the curve without booting a battle.

#region Constants
## The share of a target's hit points a blow must take to shake the picture at all. Below it
## the hit still reads in the health bar and in the flinch; the camera stays still.
const SIGNIFICANT_SHARE: float = 0.25
## The share at which a blow shakes the picture as hard as it ever goes. Past it nothing gets
## louder: trauma is capped, so a bigger number would only stretch the same shake.
const FULL_SHARE: float = 0.6
## The punch the smallest significant hit earns, so clearing the threshold is felt at once
## instead of fading up from nothing.
const MIN_STRENGTH: float = 0.35
## What a killing blow is worth at least, so finishing a foe down to its last hit point - or
## on a status tick - still lands on the camera.
const LETHAL_STRENGTH: float = 0.65
#endregion


#region Public Methods
## How hard one landed hit shakes the picture, 0 when it must not be felt at all.
## @param source - who landed the blow, null or the target itself for a status tick
## @param target - who took it
## @param amount - the damage attempted, before a shield or the health left absorbed it
## @param hp_lost - the hit points it actually took
## @returns the punch, 0 at rest and 1 at the hardest the camera goes
static func significance(source: Unit, target: Unit, amount: int, hp_lost: int) -> float:
	if target == null or amount <= 0 or hp_lost <= 0:
		return 0.0
	# A tick burns the unit it is attached to: nothing travelled, so there is no blow to throw
	# the recoil along - unless it ends the unit, which is the moment the fight turns.
	if source == target and not target.is_dead:
		return 0.0
	var strength: float = 0.0
	var share: float = float(hp_lost) / float(maxi(target.max_hp, 1))
	if share >= SIGNIFICANT_SHARE:
		strength = lerpf(MIN_STRENGTH, 1.0, clampf(
			(share - SIGNIFICANT_SHARE) / (FULL_SHARE - SIGNIFICANT_SHARE), 0.0, 1.0
		))
	if target.is_dead:
		strength = maxf(strength, LETHAL_STRENGTH)
	return strength
#endregion
