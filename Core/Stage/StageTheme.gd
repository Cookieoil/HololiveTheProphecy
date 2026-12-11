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