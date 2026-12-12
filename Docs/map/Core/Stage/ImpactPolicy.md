<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Stage/ImpactPolicy.gd` — `class_name ImpactPolicy` extends `RefCounted`

`55` lines · [back to the map](../../../CODEBASE_MAP.md)

> How hard a landed hit shakes the picture: the share of a target's hit points a blow has to take before the camera answers it at all, and where that answer reach…

Sections: Constants · Public Methods

Constants:
- L18 `SIGNIFICANT_SHARE: float = 0.25` — The share of a target's hit points a blow must take to shake the picture at all. Below it the hit still reads in the health bar and in the flinch; the camera st…
- L21 `FULL_SHARE: float = 0.6` — The share at which a blow shakes the picture as hard as it ever goes. Past it nothing gets louder: trauma is capped, so a bigger number would only stretch the s…
- L24 `MIN_STRENGTH: float = 0.35` — The punch the smallest significant hit earns, so clearing the threshold is felt at once instead of fading up from nothing.
- L27 `LETHAL_STRENGTH: float = 0.65` — What a killing blow is worth at least, so finishing a foe down to its last hit point - or on a status tick - still lands on the camera.

Public API:
- L38-53 `static significance(source: Unit, target: Unit, amount: int, hp_lost: int) -> float` — How hard one landed hit shakes the picture, 0 when it must not be felt at all.

Uses: Unit
Used by: GDTest/ImpactPolicyTest.gd, Scenes/BattleScene/StageBinding.gd
Loads: —

