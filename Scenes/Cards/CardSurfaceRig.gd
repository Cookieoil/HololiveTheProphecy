class_name CardSurfaceRig
extends RefCounted
## The offscreen half of a fake-3D card: a SubViewport holding one card face, and the
## perspective quad that samples it through res://Shaders/FakeCard3D.gdshader.
##
## Both the cards in hand and the two plates of a merge are the same face on the same errand,
## so they build it the same way here instead of each keeping a copy of the layout numbers.
##
## The surface is rendered at the density the canvas is drawn at. The face is composited
## offscreen and then stretched over the card's slot by the canvas transform, so a surface
## built at the design density alone is resampled by the canvas - magnified at 1.25x/1.5x (a
## window resolution above 1280x720) and minified at 0.9375x (a 1200-wide monitor). Every other
## glyph on screen rasterises on the pixel grid it is drawn into; building the surface at that
## same density is what puts the card back on it.
##
## The density moves whenever the window is resized, sent to another monitor or given a
## different accessibility UI scale, none of which rebuilds the hand, so the rig follows the
## viewport's own `size_changed`.

#region Constants
const CARD_SIZE: Vector2 = Vector2(100, 145)
const CARD_PADDING: Vector2 = Vector2(20, 20)
## Padded quad (and matching SubViewport design size) in logical pixels. The padding is what
## keeps a strongly tilted card's near corners inside the surface instead of clipping them.
const QUAD_SIZE: Vector2 = Vector2(140, 185)
const CORNER_RADIUS: float = 6.0
## Band the surface density is clamped to. Below the floor the face throws away texels the
## frame cannot get back; above the ceiling one card costs more video memory than the window
## it is drawn into.
const DENSITY_MIN: float = 0.5
const DENSITY_MAX: float = 4.0
## The hand-space band value and the gleam value that mean "no light at all": a built card
## starts dry, and the deal is the only thing that ever lights it.
const RESTING_SWEEP: float = -3.0
const RESTING_SHEEN: float = -1.0
const SHADER: Shader = preload("res://Shaders/FakeCard3D.gdshader")
#endregion

#region Public Variables
## The offscreen face.
var surface: SubViewport
## The padded quad that shows the surface through the warp, positioned at -CARD_PADDING so the
## face lines up with the slot the card is laid out in.
var quad: TextureRect
## The per-card warp material. One per card: a shared one would tilt every card in hand at once.
var material: ShaderMaterial
#endregion

#region Private Variables
var _host: Control
var _multiplier: float = 1.0
#endregion

#region Lifecycle Methods
## Builds the surface, the quad and the material under `host`, and moves `face` into the
## surface. `draw_back` is false for the merge plates, which fold edge on before the printed
## back could be seen and would otherwise flash a card back at the seam.
func build(host: Control, face: Control, draw_back: bool = true) -> void:
	_host = host
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("quad_size", QUAD_SIZE)
	material.set_shader_parameter("card_size", CARD_SIZE)
	material.set_shader_parameter("corner_radius", CORNER_RADIUS)
	material.set_shader_parameter("draw_back", draw_back)
	material.set_shader_parameter("x_rot", 0.0)
	material.set_shader_parameter("y_rot", 0.0)
	# LIGHT: a card that was never dealt sits with the sweep off the hand and no gleam.
	material.set_shader_parameter("sweep_center", RESTING_SWEEP)
	material.set_shader_parameter("sheen_progress", RESTING_SHEEN)

	surface = SubViewport.new()
	surface.name = "CardSurface"
	surface.transparent_bg = true
	surface.gui_disable_input = true
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(surface)

	if face.is_inside_tree():
		face.reparent(surface)
	else:
		surface.add_child(face)
	face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	# GODOT: grow-both re-centres on every size change; the face lands outside the surface.
	face.grow_horizontal = Control.GROW_DIRECTION_END
	face.grow_vertical = Control.GROW_DIRECTION_END
	face.size = CARD_SIZE
	face.position = CARD_PADDING
	face.pivot_offset = Vector2.ZERO

	quad = TextureRect.new()
	quad.name = "CardQuad"
	quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quad.stretch_mode = TextureRect.STRETCH_SCALE
	quad.texture = surface.get_texture()
	quad.material = material
	quad.set_anchors_preset(Control.PRESET_TOP_LEFT)
	quad.position = -CARD_PADDING
	quad.size = QUAD_SIZE
	host.add_child(quad)

	if host.is_inside_tree():
		apply_density()
#endregion

#region Public Methods
## The density a card face is rendered at, given the canvas oversampling the window reports.
static func density_for(oversampling: float) -> float:
	return clampf(oversampling, DENSITY_MIN, DENSITY_MAX)


## Asks for the surface to be rendered at `multiplier` times the canvas density: 1.0 while the
## card rests, more only where an animation warps it far enough to need the resolution.
func set_multiplier(multiplier: float) -> void:
	_multiplier = maxf(multiplier, 0.0)
	apply_density()


## Re-reads the canvas density and sizes the surface for it. Called by `set_multiplier()` and by
## the node that owns the rig from the viewport's own `size_changed`, which is where a window
## resize, a monitor hop and an accessibility UI-scale change all arrive.
func apply_density() -> void:
	if surface == null:
		return
	var density: float = density_for(_oversampling()) * _multiplier
	surface.size = Vector2i(roundi(QUAD_SIZE.x * density), roundi(QUAD_SIZE.y * density))
	surface.canvas_transform = Transform2D(0.0, Vector2.ONE * density, 0.0, Vector2.ZERO)
#endregion

#region Private Methods
func _oversampling() -> float:
	if _host == null or not is_instance_valid(_host):
		return 1.0
	var viewport: Viewport = _host.get_viewport()
	if viewport == null:
		return 1.0
	return viewport.get_oversampling()
#endregion
