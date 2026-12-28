<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/HealthBarTicks.gd` — `class_name HealthBarTicks` extends `RefCounted`

`83` lines · [back to the map](../../../CODEBASE_MAP.md)

> The hanging-tick ruler of a `UnitHealthBar`: League's decade grammar at this roster's scale. A 5 HP hairline with a thick major every tenth, so a 10-40 HP start…

Sections: Constants · Public Methods

Constants:
- L17 `BASE_MINOR: float = 5.0` — League's decade ruler scaled to this roster: a 5 HP minor under a 50 HP major.
- L19 `MAJOR_INTERVAL: int = 10` — Every tenth minor is a major, the 100 / 1000 ratio a champion bar wears.
- L21 `MINOR_FADE_START: float = 20.0` — Past 20 segments the hairlines crowd into a black barcode, so they fade to nothing by 30.
- L22 `MINOR_FADE_END: float = 30.0`

Public API:
- L29-37 `static step_for(effective_max: float) -> float` — The HP one hairline stands for at this pool: `BASE_MINOR`, stepped 10x per decade so an endgame unit never draws more than ten majors' worth of ticks.
- L42-50 `static minor_alpha(effective_max: float, minor_step: float) -> float` — The opacity a hairline keeps at this pool: solid while the rail can still space them, then a linear fade to nothing, so a growing shield dissolves them instead…
- L56-81 `static positions(effective_max: float, filled_end: float, rail_width: float) -> Array[Dictionary]` — Every tick a rail of `rail_width` shows over `filled_end`, as `hp` / `x` / `major` / `alpha`. `effective_max` is what the rail is scaled to, so a shield widens…

Uses: —
Used by: GDTest/HealthBarTicksTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitHealthBar.gd
Loads: —

