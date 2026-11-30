class_name FontOversampling
extends RefCounted
## How much denser than the window a glyph atlas has to be rasterised so UI text stays crisp
## when the canvas is not drawn at 1:1.
##
## A 1280x720 design canvas on a 1200 px wide monitor - a phone-shaped panel, or a window
## dragged narrow - is drawn at 0.9375. Godot 4.7's automatic font oversampling follows that
## canvas scale exactly, so a 12 px caption is rasterised at 11.25 px: its stems fall below
## one physical pixel and every edge dissolves into the background. Measured on that scale
## (Tools/font_probe.tscn, 11-20 px text, bright pixels per ink pixel, 1.0 = 0.6205 at 1:1):
## automatic gives 0.3047, forcing the automatic value back up to 1.0 gives 0.3298, and
## rasterising at twice the canvas scale gives 0.6370 - the 1:1 reading - while a flat 2.0
## reaches 0.6791. Rasterising at the canvas scale on a *larger* window loses it too: 1.5
## gives 0.5816, and twice 1.5 gives 0.7286.
##
## So the rule is "always supersample, never below the authored pixel size": the atlas is
## built at `SUPERSAMPLE` times the canvas scale, with `MIN_FACTOR` as the floor (a canvas
## drawn at 0.8 still gets a 2.0 atlas) and `MAX_FACTOR` as the ceiling, because a 4x atlas
## is sixteen times the memory of a 1:1 one and past that the cost stops buying legibility.
## A canvas already drawn above the ceiling keeps its own scale rather than being sampled
## down, so this can never make text worse than the engine's automatic value.
##
## Pure, like the rest of Core/Graphics/: nothing here reads a Window, and the canvas scale is
## passed in, so the whole policy is unit-tested headlessly (GDTest/FontOversamplingTest).
## Scenes/BattleScene/DisplayOptionBinding.gd reads the window's scale and writes the result.

#region Constants
## Source pixels per physical pixel. Two is what a 2:1 box downsample needs to keep an edge
## where the rasteriser put it instead of spreading it over the neighbouring pixel.
const SUPERSAMPLE: float = 2.0
## The floor, in atlas pixels per canvas pixel. Below 1.0 the glyph is drawn smaller than it
## was authored; at 1.0 it is drawn 1:1 and any fractional canvas position still resamples it.
const MIN_FACTOR: float = 2.0
## The ceiling. Beyond this the atlas grows quadratically for a difference the eye cannot see.
const MAX_FACTOR: float = 4.0
## A scale at or below this is treated as this: a canvas cannot be drawn at nothing, and a
## zero would divide the policy into meaninglessness.
const MIN_SCALE: float = 0.01
## The factor the engine reports when it rasterises at the canvas scale, i.e. its "auto".
const AUTOMATIC: float = 0.0
#endregion

#region Public Methods
## The oversampling factor to rasterise fonts with for a canvas drawn at `canvas_scale`.
##
## Measured on 0.8, 0.9375, 1.0 and 1.5: 2.0, 2.0, 2.0 and 3.0, each of them sharper than the
## engine's automatic factor at that scale and never below it.
static func for_scale(canvas_scale: float) -> float:
	var scale: float = maxf(canvas_scale, MIN_SCALE)
	var supersampled: float = clampf(scale * SUPERSAMPLE, MIN_FACTOR, MAX_FACTOR)
	return maxf(scale, supersampled)


## The factor to write for a tester's own choice. Zero hands the decision back to
## `for_scale`, which is the shipped behaviour.
static func resolved(choice: float, canvas_scale: float) -> float:
	if choice > AUTOMATIC:
		return choice
	return for_scale(canvas_scale)
#endregion
