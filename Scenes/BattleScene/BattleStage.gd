class_name BattleStage
extends Node
## The multi-plane backdrop behind the battle: a far sky, the town that recedes behind
## the unit row, a near row of houses and foreground dressing that slides past faster than
## the board - each at its own depth, so moving the camera reads as depth rather than as a
## picture being slid around.
##
## Built in code and mounted on its own canvases, like every other overlay here. The back
## planes sit at layer 0, above the flat backdrop the scene shipped with and below the unit
## row, so the Environment's glow still catches them. The front planes sit at layer 1 and
## rely on being the scene root's last child, which puts them over the units and under the
## HUD at layer 2.
##
## Input is the one thing this must never break: every plane is a Node2D, never a Control,
## so a foreground silhouette cannot swallow a click meant for a card, and the unit row only
## takes a camera transform while a cut or a hit is in flight. Behind the flag
## `battle_parallax_stage`; off for a run leaves the flat backdrop the scene shipped with and
## rollback is one JSON edit.

#region Constants
## Staged feature flag that bounds the stage (Core/FeatureFlags.gd).
const FLAG_NAME: String = "battle_parallax_stage"
## Above the scene's flat backdrop (-1) and below the unit row (1): still inside the
## Environment's `background_canvas_max_layer`, so the far planes take the glow.
const BACK_LAYER: int = 0
## Over the unit row (1) and under the HUD (2). See the class note on tree order.
const FORE_LAYER: int = 1
const ATMOSPHERE_SHADER: Shader = preload("res://Shaders/StageAtmosphere.gdshader")
const SKY_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/sky.png")
const TOWN_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/town-silhouette.png")
const HOUSES_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/near-houses.png")
const LAMP_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-lamp.png")
const BARREL_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-barrel.png")
## A player's own action: a short lean toward the unit that acted, held just long enough
## to read as a camera move and not as a glitch.
const SKILL_CUT_ZOOM: float = 1.08
const SKILL_CUT_RISE: float = 0.18
const SKILL_CUT_HOLD: float = 0.14
const SKILL_CUT_FALL: float = 0.28
## An Ultimate: the signature beat. Deeper, slower to arrive, and dimmed at the corners.
const ULTIMATE_CUT_ZOOM: float = 1.24
const ULTIMATE_CUT_RISE: float = 0.24
const ULTIMATE_CUT_HOLD: float = 0.40
const ULTIMATE_CUT_FALL: float = 0.44
## The mist's own speed, in shader-seconds per real second. Frozen for reduced motion.
const MIST_SCROLL: float = 1.0
#endregion

#region Public Variables
## The camera arithmetic. Exposed so a test can drive a cut without a running battle.
var rig: BattleCameraRig = BattleCameraRig.new()
## The planes this stage was built from.
var theme: StageTheme
#endregion

#region Private Variables
var _overlay: CanvasLayer
var _back_layer: CanvasLayer
var _fore_layer: CanvasLayer
var _mist: ColorRect
var _vignette: ColorRect
var _mist_material: ShaderMaterial
var _vignette_material: ShaderMaterial
# One entry per plane: `{layer, group, canvas, base}`, so the per-frame loop looks nothing up.
var _planes: Array[Dictionary] = []
var _viewport: Vector2 = Vector2(1280.0, 720.0)
var _drift: float = 0.0
var _built: bool = false
var _active: bool = false
var _root_viewport: Viewport
#endregion
#region Lifecycle Methods
## Builds the stage under `root` and hands it the unit row's canvas. Called once, from
## BattleScene._ready(), after the row exists and after every other overlay so this node is
## the scene root's last child - which is what puts the foreground planes over the units.
## @param root - the scene whose canvases the stage mounts on
## @param overlay - the CanvasLayer holding the unit rows
## @param p_theme - the planes to build; null falls back to the shipped sample
func setup(root: Node, overlay: CanvasLayer, p_theme: StageTheme = null) -> void:
	_overlay = overlay
	theme = p_theme if p_theme != null else sample_gothic_theme()
	_viewport = _current_viewport()
	rig.setup(_viewport)
	_build()
	var viewport: Viewport = root.get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(rebuild):
		_root_viewport = viewport
		viewport.size_changed.connect(rebuild)
	set_process(true)


# The viewport outlives this stage, so the connection it made goes when the stage does.
func _exit_tree() -> void:
	if _root_viewport != null and is_instance_valid(_root_viewport) \
		and _root_viewport.size_changed.is_connected(rebuild):
		_root_viewport.size_changed.disconnect(rebuild)
	_root_viewport = null


func _process(delta: float) -> void:
	if not _built or not _active:
		return
	# `size_changed` is not promised before the first frame: re-measuring makes it correct.
	if _current_viewport() != _viewport:
		rebuild()
	var calm: bool = AccessibilityProfile.reduced_motion
	rig.sway_pixels = 0.0 if calm else BattleCameraRig.IDLE_SWAY_PIXELS
	rig.turn_lean_range = Vector2.ZERO if calm else BattleCameraRig.TURN_LEAN
	rig.advance(delta)
	_drift += 0.0 if calm else delta * MIST_SCROLL
	_apply_camera()
#endregion


#region Public Methods
## Whether the stage is drawing this run's planes. Off leaves the scene's flat backdrop in
## charge, exactly as it shipped.
func is_active() -> bool:
	return _active


## Turns the stage on or off for a run. Idempotent, so the scene can call it on every state
## change without rebuilding anything. Turning it off resets the rig first, so a board is
## never left zoomed or leaned by a stage that stopped drawing.
## @param active - whether this run's flag allows the stage
func set_active(active: bool) -> void:
	if _active == active:
		return
	_active = active
	if _active and _current_viewport() != _viewport:
		rebuild()
	_set_layers_visible(active)
	if not active:
		rig.reset()
		_apply_camera()


## Re-measures the viewport and rebuilds every plane. Connected to the viewport's own
## `size_changed`, so a letterbox or a display change never leaves a plane short of art or
## pinned to the old centre.
func rebuild() -> void:
	if not _built:
		return
	_viewport = _current_viewport()
	rig.set_viewport(_viewport)
	_rebuild_planes()
	_apply_camera()


## Leans the camera toward a unit that is about to act. Skipped while a cut is already in
## flight, so a chained enemy turn cannot restart the same move twice.
## @param unit_ui - the unit on screen to bring to the middle
func focus_unit(unit_ui: Control) -> void:
	_start_cut(unit_ui, SKILL_CUT_ZOOM, SKILL_CUT_RISE, SKILL_CUT_HOLD, SKILL_CUT_FALL, false)


## The deeper, slower cut an Ultimate earns. It takes over from a skill cut still falling
## back, because the Ultimate is the beat the player is meant to watch.
## @param unit_ui - the caster on screen
func focus_ultimate(unit_ui: Control) -> void:
	_start_cut(
		unit_ui, ULTIMATE_CUT_ZOOM, ULTIMATE_CUT_RISE, ULTIMATE_CUT_HOLD, ULTIMATE_CUT_FALL,
		true
	)


## Shakes the picture for a landed hit. `strength` is 0..1; trauma accumulates, so a flurry
## of hits reads as one long shake rather than as a burst of separate ones.
## @param strength - how hard the hit landed, 0..1
func impact(strength: float) -> void:
	if not _active or AccessibilityProfile.reduced_motion:
		return
	rig.impact(strength)


## Drops every camera move at once. Called the moment the board becomes aimable, so a
## player is never aiming at a unit that is still sliding.
func settle_now() -> void:
	rig.settle_now()
	_apply_camera()


## Leans the planes toward the enemy row while its phase plays, and releases them for the
## player's own. Planes only: the board never moves, so this cannot cost a click.
## @param active - whether an enemy is the side acting right now
func lean_toward_enemies(active: bool) -> void:
	if not _active:
		return
	rig.lean_toward_enemies(active)


## The point a running cut is aimed at, in viewport pixels.
func cut_focus() -> Vector2:
	return rig.cut_focus()


## The viewport the planes are measured against.
func viewport_size() -> Vector2:
	return _viewport


## How many plane groups are currently mounted, one per `StageTheme.layers` entry that has
## art. Exposed so a test can prove a rebuild replaced the planes rather than stacked a
## second copy of the town on top of the first.
func plane_count() -> int:
	return _planes.size()


## The sample theme: a CC0 gothic town by Luis Zuno (ansimuz), split into the planes the
## parallax needs. Attribution and the source URL live in `CREDITS.txt` beside the art.
## The numbers below are tuned against a 1280x720 capture, not guessed from the source
## resolutions: the town's ground band is placed on the line the unit row stands on, which
## is what makes the board read as being in the street rather than in front of a picture.
## The foreground props frame the bottom corners, below the row and outboard of the hand,
## so a lamp reads as something the player looks past rather than as a fence over a unit.
## The mid plane closes the alleys, so the near houses never look onto the far plane's floor.
static func sample_gothic_theme() -> StageTheme:
	var result: StageTheme = StageTheme.new()
	var far: StageLayerDef = _make_layer(SKY_TEXTURE, 0.14, 4.0, StageLayerDef.Anchor.CENTER)
	var town: StageLayerDef = _make_layer(TOWN_TEXTURE, 0.42, 1.9, StageLayerDef.Anchor.BOTTOM)
	town.offset = Vector2(0.0, -168.0)
	town.tint = Color(0.94, 0.92, 1.0, 1.0)
	# A larger, half-phase-shifted copy of the same skyline: its solid band closes the alleys.
	var mid: StageLayerDef = _make_layer(TOWN_TEXTURE, 0.58, 2.1, StageLayerDef.Anchor.BOTTOM)
	mid.offset = Vector2(-403.2, 60.0)
	mid.tint = Color(0.80, 0.75, 0.90, 1.0)
	var near: StageLayerDef = _make_layer(HOUSES_TEXTURE, 0.80, 1.8, StageLayerDef.Anchor.BOTTOM)
	near.offset = Vector2(0.0, 46.0)
	near.tint = Color(0.66, 0.62, 0.78, 1.0)
	var lamp_left: StageLayerDef = _make_front_layer(LAMP_TEXTURE, 1.20, 3.2)
	lamp_left.offset = Vector2(-614.0, 145.6)
	var lamp_right: StageLayerDef = _make_front_layer(LAMP_TEXTURE, 1.20, 3.2)
	lamp_right.offset = Vector2(614.0, 145.6)
	var barrel: StageLayerDef = _make_front_layer(BARREL_TEXTURE, 1.30, 3.6)
	barrel.offset = Vector2(-536.8, 0.0)
	var barrel_right: StageLayerDef = _make_front_layer(BARREL_TEXTURE, 1.30, 3.6)
	barrel_right.offset = Vector2(536.8, 0.0)
	result.layers = [far, town, mid, near, lamp_left, lamp_right, barrel, barrel_right]
	return result
#endregion


#region Private Methods
static func _make_layer(
	texture: Texture2D, depth: float, scale_factor: float, anchor: StageLayerDef.Anchor
) -> StageLayerDef:
	var layer: StageLayerDef = StageLayerDef.new()
	layer.texture = texture
	layer.depth = depth
	layer.scale_factor = scale_factor
	layer.anchor = anchor
	# Linear: this pack arrives at 2x-4x, and a soft upscale sits beside the portraits.
	layer.nearest = false
	return layer


static func _make_front_layer(texture: Texture2D, depth: float, scale_factor: float) -> StageLayerDef:
	var layer: StageLayerDef = _make_layer(
		texture, depth, scale_factor, StageLayerDef.Anchor.BOTTOM
	)
	layer.in_front = true
	# One prop per entry: at 0 copies a foreground plane tiles into a fence across the board.
	layer.copies = 1
	# Dark enough to read as the near street, light enough that its own shading survives.
	layer.tint = Color(0.46, 0.42, 0.58, 1.0)
	return layer


func _current_viewport() -> Vector2:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return _viewport
	return viewport.get_visible_rect().size


func _build() -> void:
	_clear_built()
	_back_layer = CanvasLayer.new()
	_back_layer.name = "StageBack"
	_back_layer.layer = BACK_LAYER
	add_child(_back_layer)

	_fore_layer = CanvasLayer.new()
	_fore_layer.name = "StageFore"
	_fore_layer.layer = FORE_LAYER
	add_child(_fore_layer)

	# Mist sits between the far planes and the units, or the planes read as one flat cut-out.
	_mist = _make_atmosphere(0)
	_back_layer.add_child(_mist)
	# The vignette closes the picture over the foreground dressing, still under the HUD.
	_vignette = _make_atmosphere(1)
	_fore_layer.add_child(_vignette)

	_built = true
	_rebuild_planes()
	_apply_camera()
	# Hidden until a run's flag asks for it, so a control-path run keeps the shipped backdrop.
	_set_layers_visible(false)


# A CanvasLayer is not a CanvasItem, so hiding this Node would hide nothing.
func _set_layers_visible(shown: bool) -> void:
	for layer: CanvasLayer in [_back_layer, _fore_layer]:
		if layer != null and is_instance_valid(layer):
			layer.visible = shown


# Rebuilt rather than resized, because the copy count is part of the answer: a wider
# letterbox can need one more tile of town. The old groups are freed first.
func _rebuild_planes() -> void:
	var stale: Array[Dictionary] = _planes.duplicate()
	_planes.clear()
	for entry: Dictionary in stale:
		var old_group: Node2D = entry["group"]
		var old_canvas: CanvasLayer = entry["canvas"]
		if not is_instance_valid(old_group):
			continue
		if is_instance_valid(old_canvas):
			old_canvas.remove_child(old_group)
		old_group.queue_free()
	for layer: StageLayerDef in theme.back_layers():
		_add_plane(layer, _back_layer)
	for layer: StageLayerDef in theme.front_layers():
		_add_plane(layer, _fore_layer)


func _add_plane(layer: StageLayerDef, canvas: CanvasLayer) -> void:
	if layer == null or layer.texture == null:
		return
	var group: Node2D = Node2D.new()
	group.name = "Plane_%s_%d" % [
		layer.texture.resource_path.get_file().get_basename(), roundi(layer.depth * 100.0)
	]
	canvas.add_child(group)
	# Behind the mist and the vignette on the back canvas, under the vignette on the front.
	if canvas == _back_layer and _mist != null:
		canvas.move_child(group, _mist.get_index())
	elif canvas == _fore_layer and _vignette != null:
		canvas.move_child(group, _vignette.get_index())

	var size: Vector2 = layer.plane_size()
	var count: int = layer.needed_copies(_viewport, BattleCameraRig.MAX_TRAVEL)
	for index: int in count:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = layer.texture
		sprite.centered = true
		sprite.scale = Vector2.ONE * layer.scale_factor
		sprite.modulate = layer.tint
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if layer.nearest \
			else CanvasItem.TEXTURE_FILTER_LINEAR
		# Laid out around the group's own origin, so the group zooms about its anchor point.
		sprite.position = Vector2((float(index) - (float(count) - 1.0) * 0.5) * size.x, 0.0)
		group.add_child(sprite)

	_planes.append({
		"layer": layer,
		"group": group,
		"canvas": canvas,
		"base": layer.anchored_position(_viewport),
	})
func _clear_built() -> void:
	_planes.clear()
	for child: CanvasLayer in [_back_layer, _fore_layer]:
		if child != null and is_instance_valid(child):
			child.queue_free()
	_back_layer = null
	_fore_layer = null
	_mist = null
	_vignette = null
	_mist_material = null
	_vignette_material = null


func _make_atmosphere(mode: int) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.name = "Mist" if mode == 0 else "Vignette"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.color = Color.WHITE
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ATMOSPHERE_SHADER
	material.set_shader_parameter(&"mode", mode)
	if mode == 0:
		material.set_shader_parameter(&"mist_color", theme.mist_color)
		material.set_shader_parameter(&"mist_strength", theme.mist_strength)
		_mist_material = material
	else:
		material.set_shader_parameter(&"vignette_color", theme.vignette_color)
		material.set_shader_parameter(&"vignette_strength", theme.vignette_strength)
		_vignette_material = material
	rect.material = material
	return rect


# One frame of the rig: every plane takes its own weighted share of the camera move, the
# unit row takes the picture's share, and the corners deepen with a cut.
func _apply_camera() -> void:
	if not _built:
		return
	var centre: Vector2 = rig.centre()
	for entry: Dictionary in _planes:
		var layer: StageLayerDef = entry["layer"]
		var group: Node2D = entry["group"]
		var base: Vector2 = entry["base"]
		if not is_instance_valid(group):
			continue
		var zoom: float = rig.plane_zoom(layer)
		group.scale = Vector2.ONE * zoom
		group.position = centre + (base - centre) * zoom + rig.plane_offset(layer)
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.transform = rig.unit_transform()
	var focus: float = rig.focus_amount()
	if _mist_material != null:
		_mist_material.set_shader_parameter(&"drift", _drift)
	if _vignette_material != null:
		_vignette_material.set_shader_parameter(&"dim", focus * theme.focus_dim)


# The unit's rect is measured through the layer's current transform and then unwound, so a
# cut asked for during another still aims at where the unit sits in a neutral picture.
func _start_cut(
	unit_ui: Control, zoom: float, rise: float, hold: float, fall: float, override: bool
) -> void:
	if not _active or unit_ui == null or not is_instance_valid(unit_ui):
		return
	if AccessibilityProfile.reduced_motion:
		return
	if not override and rig.is_cutting():
		return
	var measured: Vector2 = unit_ui.get_global_rect().get_center()
	var neutral_point: Vector2 = measured
	if _overlay != null and is_instance_valid(_overlay):
		neutral_point = _overlay.transform.affine_inverse() * measured
	rig.cut_to(
		neutral_point,
		zoom,
		AccessibilityProfile.motion_duration(rise),
		AccessibilityProfile.motion_duration(hold),
		AccessibilityProfile.motion_duration(fall)
	)
#endregion