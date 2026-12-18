<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Graphics/FontOversampling.gd` — `class_name FontOversampling` extends `RefCounted`

`51` lines · [back to the map](../../../CODEBASE_MAP.md)

> How much denser than the window a glyph atlas is rasterised so UI text stays crisp when the canvas is not drawn at 1:1. Godot 4.7's automatic oversampling follo…

Sections: Constants · Public Methods

Constants:
- L20 `SUPERSAMPLE: float = 2.0` — Source pixels per physical pixel. Two is what a 2:1 box downsample needs to keep an edge where the rasteriser put it instead of spreading it over the neighbouri…
- L23 `MIN_FACTOR: float = 2.0` — The floor, in atlas pixels per canvas pixel. Below 1.0 the glyph is drawn smaller than it was authored; at 1.0 it is drawn 1:1 and any fractional canvas positio…
- L25 `MAX_FACTOR: float = 4.0` — The ceiling. Beyond this the atlas grows quadratically for a difference the eye cannot see.
- L28 `MIN_SCALE: float = 0.01` — A scale at or below this is treated as this: a canvas cannot be drawn at nothing, and a zero would divide the policy into meaninglessness.
- L30 `AUTOMATIC: float = 0.0` — The factor the engine reports when it rasterises at the canvas scale, i.e. its "auto".

Public API:
- L38-41 `static for_scale(canvas_scale: float) -> float` — The oversampling factor to rasterise fonts with for a canvas drawn at `canvas_scale`. Measured on 0.8, 0.9375, 1.0 and 1.5: 2.0, 2.0, 2.0 and 3.0, each of them…
- L46-49 `static resolved(choice: float, canvas_scale: float) -> float` — The factor to write for a tester's own choice. Zero hands the decision back to `for_scale`, which is the shipped behaviour.

Uses: —
Used by: GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/FontOversamplingTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Tools/FontProbe.gd
Loads: —

