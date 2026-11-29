class_name ColorblindOverlay
extends CanvasLayer
## Full-screen colour-blind correction, drawn above every other layer.
##
## The filter is a screen-space shader on a ColorRect that ignores the pointer, so
## the board underneath stays clickable: a correction that swallowed a click would
## be worse than the problem it solves. The layer hides itself while the correction
## is off, so the extra full-screen pass costs nothing for players who do not need it.

#region Constants
## Above the settings window (25), the result cutscene (30) and the consent gate
## (35), so the correction covers every screen the player can be looking at.
const LAYER_INDEX: int = 40
const FILTER_SHADER: Shader = preload("res://Shaders/ColorblindFilter.gdshader")
const MODE_PARAMETER: StringName = &"mode"
const INTENSITY_PARAMETER: StringName = &"intensity"
#endregion

#region Public Variables
## The rectangle carrying the shader, exposed so a test can read its material back.
var filter: ColorRect
#endregion

#region Private Variables
var _material: ShaderMaterial
var _back_buffer: BackBufferCopy
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "ColorblindOverlay"
	layer = LAYER_INDEX
	visible = false
	_build()
#endregion

#region Public Methods
## Turns the correction on or off and sets how strongly it is mixed in. A mode of
## 0 or an intensity of 0 hides the layer entirely.
func apply(mode: int, intensity: float) -> void:
	var clamped: float = clampf(intensity, 0.0, 1.0)
	if _material != null:
		_material.set_shader_parameter(MODE_PARAMETER, mode)
		_material.set_shader_parameter(INTENSITY_PARAMETER, clamped)
	visible = mode > 0 and clamped > 0.0


## True while the correction is being drawn.
func is_active() -> bool:
	return visible
#endregion

#region Private Methods
func _build() -> void:
	# A canvas_item screen texture only reads what a BackBufferCopy drew before it,
	# so the copy sits first in the layer and the filter reads the whole viewport.
	_back_buffer = BackBufferCopy.new()
	_back_buffer.name = "BackBuffer"
	_back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_back_buffer)

	filter = ColorRect.new()
	filter.name = "Filter"
	filter.color = Color.WHITE
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = FILTER_SHADER
	filter.material = _material
	add_child(filter)
#endregion
