class_name StageTheme
extends Resource
## The set of parallax planes a battle stage is built from, plus the atmosphere laid
## over them: the mist between the far planes and the unit row, and the vignette that
## frames the whole picture.
##
## A theme is data, so swapping the sample gothic town for a final arena is a resource
## edit and never a code change. Scenes/BattleScene/BattleStage.gd owns the only
## factory that builds one today (`sample_gothic_theme`), and the flag
## `battle_parallax_stage` decides whether the stage asks for it at all.

#region Exports
## The planes, drawn in this order. Front planes (`in_front`) are pulled out and drawn
## over the unit row instead, so the list reads back to front either way.
@export var layers: Array[StageLayerDef] = []
## The colour the stage clears to before the first plane is drawn. Matches the flat
## backdrop the battle shipped with, so a theme that fails to load still looks deliberate.
@export var clear_color: Color = Color(0.11, 0.12, 0.14, 1.0)
## Drifting haze drawn between the far planes and the unit row, which is what stops the
## planes reading as one flat cut-out.
@export var mist_color: Color = Color(0.62, 0.56, 0.72, 1.0)
@export_range(0.0, 1.0, 0.01) var mist_strength: float = 0.16
@export var vignette_color: Color = Color(0.03, 0.02, 0.05, 1.0)
@export_range(0.0, 1.0, 0.01) var vignette_strength: float = 0.46
## How much darker the corners go while a zoom cut is holding, so the caster reads
## against the stage instead of drowning in it.
@export_range(0.0, 1.0, 0.01) var focus_dim: float = 0.24
## How opaque the cinema bars get at full openness. Below 1.0 the picture stays faintly
## visible through them, which reads as a frame rather than as a curtain.
@export_range(0.0, 1.0, 0.01) var letterbox_strength: float = 0.92
## How much of the height each bar covers at full openness.
@export_range(0.0, 0.45, 0.01) var letterbox_depth: float = 0.16
## How softly a bar's inner edge falls away, as a share of the height. A short feather
## reads as a black rectangle; a long one is the gradient the frame is drawn for.
@export_range(0.01, 0.5, 0.01) var letterbox_feather: float = 0.13
## How far the picture behind the gradient is frosted, in screen pixels.
@export_range(0.0, 24.0, 0.5) var letterbox_blur: float = 10.0
## The bars' own colour: near-black rather than a clipped black, so they still read on an
## OLED panel and beside the stage's own vignette.
@export var letterbox_color: Color = Color(0.012, 0.012, 0.02, 1.0)
#endregion

#region Public Methods
## The planes drawn behind the unit row.
func back_layers() -> Array[StageLayerDef]:
	var result: Array[StageLayerDef] = []
	for layer: StageLayerDef in layers:
		if layer != null and not layer.in_front:
			result.append(layer)
	return result


## The planes drawn over the unit row, in list order.
func front_layers() -> Array[StageLayerDef]:
	var result: Array[StageLayerDef] = []
	for layer: StageLayerDef in layers:
		if layer != null and layer.in_front:
			result.append(layer)
	return result
#endregion