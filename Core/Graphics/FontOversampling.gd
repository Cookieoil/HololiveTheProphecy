class_name FontOversampling
extends RefCounted
## How much denser than the window a glyph atlas is rasterised so UI text stays crisp when
## the canvas is not drawn at 1:1. Godot 4.7's automatic oversampling follows the canvas
## scale exactly, so a 12 px caption on a 0.9375 canvas is rasterised at 11.25 px and its
## edges dissolve (measured 0.3047 against 0.6205 at 1:1; twice the canvas scale reads
## 0.6370).
##
## So the rule is "always supersample, never below the authored pixel size": the atlas is
## built at `SUPERSAMPLE` times the canvas scale, floored by `MIN_FACTOR` and capped by
## `MAX_FACTOR` (a 4x atlas is sixteen times the memory of a 1:1 one). A canvas already
## above the ceiling keeps its own scale, so this never beats the engine's automatic value.
##
## Pure, like the rest of Core/Graphics/: the canvas scale is passed in, so the policy is
## unit-tested headlessly and Scenes/BattleScene/DisplayOptionBinding.gd writes the result.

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
