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
## takes a camera transform while a cut or a hit is in flight. Drawn by `battle_parallax_stage`,
## moved by `battle_stage_motion`: off for a run leaves the flat backdrop the scene shipped with
## and rollback is one JSON edit.

#region Signals
## Emitted on the frame the picture comes to rest after a shot or a hit's shake, so a caller
## can hand the board back knowing nothing is sliding under the pointer.
signal shot_finished
#endregion

#region Constants
## Staged feature flag that bounds the stage (Core/FeatureFlags.gd).
const FLAG_NAME: String = "battle_parallax_stage"
## The flag that permits motion on an active stage: cuts, hit shake, turn lean and idle drift.
## Parked off leaves the planes drawn exactly where they were authored, so a backdrop can ship
## before the portraits that give a cut something to frame do.
const MOTION_FLAG_NAME: String = "battle_stage_motion"
## Above the scene's flat backdrop (-1) and below the unit row (1): still inside the
## Environment's `background_canvas_max_layer`, so the far planes take the glow.
const BACK_LAYER: int = UiLayers.STAGE_BACK
## Over the unit row (1) and under the HUD (2). See the class note on tree order.
const FORE_LAYER: int = UiLayers.STAGE_FORE
const ATMOSPHERE_SHADER: Shader = preload("res://Shaders/StageAtmosphere.gdshader")
const SKY_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/sky.png")
const TOWN_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/town-silhouette.png")
const HOUSES_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/near-houses.png")
const LAMP_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-lamp.png")
const BARREL_TEXTURE: Texture2D = preload("res://Scenes/BattleScene/Assets/Stages/SampleGothic/foreground-barrel.png")
## The row names inside the unit overlay, so a cue can frame a whole side without the scene
## having to hand a container down.
const ENEMY_ROW_NAME: String = "EnemiesRow"
const ALLY_ROW_NAME: String = "AlliesRow"
## Seconds a cue is stretched over when the caster has no Spine portrait to measure, one per
## incantation rank plus the Ultimate. They mirror Scenes/BattleUnit/SpinePortrait.gd's own
## numbers - the widget owns them, this copy exists only for a caller with no portrait - and
## GDTest/SpinePortraitFallbackTest.gd pins the two tables together.
const FALLBACK_ANIM_SECONDS: float = 0.5
const MERGED_FALLBACK_ANIM_SECONDS: float = 1.35
const SIGNATURE_FALLBACK_ANIM_SECONDS: float = 1.95
const ULTIMATE_FALLBACK_ANIM_SECONDS: float = 2.55
## The mist's own speed, in shader-seconds per real second. Frozen for reduced motion.
const MIST_SCROLL: float = 1.0
#endregion

#region Public Variables
## The camera arithmetic. Exposed so a test can drive a cut without a running battle.
var rig: BattleCameraRig = BattleCameraRig.new()
## The chrome that steps back while the cinema frame is closed, bound by StageBinding - the half
## that knows which of the scene's own nodes are combat chrome.
var chrome: CinematicChrome = CinematicChrome.new()
## The planes this stage was built from.
var theme: StageTheme
#endregion

#region Private Variables
var _overlay: CanvasLayer
var _back_layer: CanvasLayer
var _fore_layer: CanvasLayer
var _mist: ColorRect
var _vignette: ColorRect
var _letterbox: ColorRect
var _letterbox_copy: BackBufferCopy
var _mist_material: ShaderMaterial
var _vignette_material: ShaderMaterial
var _letterbox_material: ShaderMaterial
var _planes: Array[Dictionary] = []
var _viewport: Vector2 = Vector2(1280.0, 720.0)
var _drift: float = 0.0
var _built: bool = false
var _active: bool = false
var _motion_enabled: bool = true
var _root_viewport: Viewport
var _was_moving: bool = false
#endregion
#region Lifecycle Methods
## Builds the stage under `root` and hands it the unit row's canvas. Called once, from
## BattleScene._ready(), after the row exists and after every other overlay so this node is
## the scene root's last child - which is what puts the foreground planes over the units.
## Draws nothing yet: the first `set_active(true)` is what builds the planes, so a run whose
## flag is off never allocates a plane, a canvas or a shader for a picture nobody sees.
## @param root - the scene whose canvases the stage mounts on
## @param overlay - the CanvasLayer holding the unit rows
## @param p_theme - the planes to build; null falls back to the shipped sample
func setup(root: Node, overlay: CanvasLayer, p_theme: StageTheme = null) -> void:
	_overlay = overlay
	theme = p_theme if p_theme != null else sample_gothic_theme()
	_viewport = _current_viewport()
	rig.setup(_viewport)
	var viewport: Viewport = root.get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(rebuild):
		_root_viewport = viewport
		viewport.size_changed.connect(rebuild)
	set_process(false)


func _exit_tree() -> void:
	if _root_viewport != null and is_instance_valid(_root_viewport) \
		and _root_viewport.size_changed.is_connected(rebuild):
		_root_viewport.size_changed.disconnect(rebuild)
	_root_viewport = null


func _process(delta: float) -> void:
	if not _built or not _active or not _motion_enabled:
		return
	if _current_viewport() != _viewport:
		rebuild()
	var calm: bool = AccessibilityProfile.reduced_motion
	rig.sway_pixels = 0.0 if calm else BattleCameraRig.IDLE_SWAY_PIXELS
	rig.turn_lean_range = Vector2.ZERO if calm else BattleCameraRig.TURN_LEAN
	rig.shot_speed = BattleSpeedProfile.speed_scale()
	rig.advance(delta)
	_drift += 0.0 if calm else delta * MIST_SCROLL
	_apply_camera()
	if _was_moving and not rig.is_moving():
		shot_finished.emit()
	_was_moving = rig.is_moving()
#endregion


#region Public Methods
## Whether the stage is drawing this run's planes. Off leaves the scene's flat backdrop in
## charge, exactly as it shipped.
func is_active() -> bool:
	return _active


## Turns the stage on or off for a run. Idempotent, so the scene can call it on every state
## change without rebuilding anything. Turning it on is what builds the planes; turning it off
## resets the rig first, so a board is never left zoomed or leaned by a stage that stopped
## drawing, and stops the frame clock.
## @param active - whether this run's flag allows the stage
func set_active(active: bool) -> void:
	if _active == active:
		return
	_active = active
	set_process(active and _motion_enabled)
	if _active:
		if not _built:
			_build()
		elif _current_viewport() != _viewport:
			rebuild()
	_set_layers_visible(active)
	if not active:
		rig.reset()
		_apply_camera()
		_was_moving = false
		shot_finished.emit()


## Whether the stage may move this run: off draws the planes where they were authored.
func is_motion_enabled() -> bool:
	return _motion_enabled


## Allows or forbids motion on an active stage. Off parks it: the rig lands on its rest pose and
## the idle terms are zeroed, so the planes draw exactly where they were authored, the frame
## clock stops so nothing is ticked that cannot move, and a caller awaiting `shot_finished` is
## answered rather than left hanging. Turning it back on resumes the clock, which rewrites both
## idle terms from the run's accessibility profile; a static run costs no per-frame work.
## @param enabled - whether this run's flags allow cuts, shake, lean and drift
func set_motion_enabled(enabled: bool) -> void:
	if _motion_enabled == enabled:
		return
	_motion_enabled = enabled
	set_process(_active and _motion_enabled)
	if not _motion_enabled:
		rig.sway_pixels = 0.0
		rig.turn_lean_range = Vector2.ZERO
		rig.reset()
		_drift = 0.0
		_apply_camera()
		_was_moving = false
		shot_finished.emit()


## Re-measures the viewport and rebuilds every plane. Connected to the viewport's own
## `size_changed`, so a letterbox or a display change never leaves a plane short of art or
## pinned to the old centre. A no-op while the stage is off: `set_active()` rebuilds whatever
## a resize made stale, so a parked run pays nothing for a window nobody sees it draw in.
func rebuild() -> void:
	if not _built or not _active:
		return
	_viewport = _current_viewport()
	rig.set_viewport(_viewport)
	_rebuild_planes()
	_apply_camera()


## Plays the camera move a skill earns. The preset's zones are resolved against the board
## and its shares against `anim_duration`, so the shot ends inside the animation it frames.
## A shot already in flight is not dropped: it is the pose the new one leaves from, which is
## what carries a chained enemy turn across the board instead of snapping home between foes.
## @param caster - the unit acting
## @param targets - what the skill landed on, in the order it resolved them
## @param preset - a name from Core/Stage/CameraChoreography.gd
## @param anim_duration - seconds the caster's action lasts, 0 when there is nothing to measure
func play_skill_cue(
	caster: Control, targets: Array[Control], preset: StringName, anim_duration: float
) -> void:
	if not _active or not _motion_enabled or caster == null or not is_instance_valid(caster):
		return
	if AccessibilityProfile.reduced_motion:
		return
	var cues: Array[CameraCue] = CameraChoreography.cues(preset)
	if cues.is_empty():
		return
	var seconds: float = maxf(anim_duration, 0.0)
	if seconds <= 0.0:
		seconds = FALLBACK_ANIM_SECONDS
	var keys: Array[CameraKeyframe] = []
	var aim: Vector2 = rig.centre()
	for cue: CameraCue in cues:
		var point: Vector2 = _zone_point(cue.zone, caster, targets)
		keys.append(CameraKeyframe.make(
			(rig.centre() - point) * cue.zoom,
			cue.zoom,
			cue.vignette,
			AccessibilityProfile.motion_duration(seconds * cue.travel_share),
			AccessibilityProfile.motion_duration(seconds * cue.hold_share),
			cue.ease,
			cue.letterbox
		))
		if cue.zone != CameraCue.Zone.BOARD:
			aim = point
	rig.play_shot(keys, aim)


## A cut toward one unit, for a caller that has no skill to describe it with. Prefer
## `play_skill_cue()`: it frames what the skill landed on and sizes the move to the action.
## @param unit_ui - the unit on screen to bring to the middle
func focus_unit(unit_ui: Control) -> void:
	var none: Array[Control] = []
	play_skill_cue(
		unit_ui, none, CameraChoreography.STRIKE_SINGLE, SIGNATURE_FALLBACK_ANIM_SECONDS
	)


## The deeper, dimmed cut an Ultimate earns, for a caller that has only the caster.
## @param unit_ui - the caster on screen
func focus_ultimate(unit_ui: Control) -> void:
	var none: Array[Control] = []
	play_skill_cue(unit_ui, none, CameraChoreography.ULT_STRIKE, ULTIMATE_FALLBACK_ANIM_SECONDS)


## The length a rig-less beat lasts at `rank`, which is what a shot is stretched over when
## there is no Spine portrait to measure. Mirrors SpinePortrait's own table.
## @param rank - 0 plain, 1 merged, 2 double merged
static func fallback_anim_seconds(rank: int) -> float:
	match rank:
		0:
			return FALLBACK_ANIM_SECONDS
		1:
			return MERGED_FALLBACK_ANIM_SECONDS
		_:
			return SIGNATURE_FALLBACK_ANIM_SECONDS


## Shakes the picture for a landed hit. `strength` is 0..1; trauma accumulates, so a flurry
## of hits reads as one long shake rather than as a burst of separate ones.
## @param strength - how hard the hit landed, 0..1
func impact(strength: float) -> void:
	if not _active or not _motion_enabled or AccessibilityProfile.reduced_motion:
		return
	rig.impact(strength)


## Punches the picture for a hit that just landed, thrown away from whoever dealt it, so the
## recoil travels the way the blow did. `impact()` is the version for a caller with no units.
## @param source - who landed the blow, which the recoil is thrown away from
## @param target - who took it
## @param strength - how hard the hit landed, 0..1
func impact_for(source: Unit, target: Unit, strength: float) -> void:
	if not _active or not _motion_enabled or AccessibilityProfile.reduced_motion:
		return
	var from: Control = unit_control(source)
	var to: Control = unit_control(target)
	if from == null or to == null:
		rig.impact(strength)
		return
	rig.impact(
		strength, to.get_global_rect().get_center() - from.get_global_rect().get_center()
	)


## Drops every camera move at once, without a transition. A teleport, so it is for a reset
## or a cutscene taking the screen - a board about to become aimable calls
## `release_to_neutral()` instead, so the player never watches the picture snap. A parked
## stage has nothing to land, so this writes nothing.
func settle_now() -> void:
	if not _active or not _motion_enabled:
		return
	rig.settle_now()
	_apply_camera()


## Eases the picture home from wherever it is and drains the shake by the same clock, so the
## frame the board becomes aimable is also the frame nothing is sliding under the pointer.
## @param duration - seconds the ease home may take
func release_to_neutral(duration: float) -> void:
	if not _active or not _motion_enabled:
		return
	if AccessibilityProfile.reduced_motion:
		settle_now()
		return
	rig.release_to_neutral(AccessibilityProfile.motion_duration(duration))
	_apply_camera()


## Whether the picture is still moving.
func is_moving() -> bool:
	return _active and _motion_enabled and rig.is_moving()


## Whether a shot is still playing.
func is_cutting() -> bool:
	return rig.is_cutting()


## Seconds until the picture comes to rest, 0 when it already has.
func shot_time_left() -> float:
	return rig.shot_time_left()


## Leans the planes toward the enemy row while its phase plays, and releases them for the
## player's own. Planes only: the board never moves, so this cannot cost a click.
## @param active - whether an enemy is the side acting right now
func lean_toward_enemies(active: bool) -> void:
	if not _active or not _motion_enabled:
		return
	rig.lean_toward_enemies(active)


## The point a running cut is aimed at, in viewport pixels.
func cut_focus() -> Vector2:
	return rig.cut_focus()


## The viewport the planes are measured against.
func viewport_size() -> Vector2:
	return _viewport


## The card drawn for `unit`, or null when the board no longer draws it. The stage owns the
## rows, so this is where a unit model becomes a rect the camera can frame.
## @param unit - the model to find on screen
func unit_control(unit: Unit) -> Control:
	if unit == null or _overlay == null or not is_instance_valid(_overlay):
		return null
	for row_name: String in [ALLY_ROW_NAME, ENEMY_ROW_NAME]:
		var row: Node = _overlay.get_node_or_null(row_name)
		if row == null:
			continue
		for child: Node in row.get_children():
			var ui: UnitUI = child as UnitUI
			if ui != null and not ui.is_queued_for_deletion() and ui.unit == unit:
				return ui
	return null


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
	layer.nearest = false
	return layer


static func _make_front_layer(texture: Texture2D, depth: float, scale_factor: float) -> StageLayerDef:
	var layer: StageLayerDef = _make_layer(
		texture, depth, scale_factor, StageLayerDef.Anchor.BOTTOM
	)
	layer.in_front = true
	layer.copies = 1
	layer.tint = Color(0.46, 0.42, 0.58, 1.0)
	return layer


func _current_viewport() -> Vector2:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return _viewport
	return viewport.get_visible_rect().size


func _build() -> void:
	_clear_built()
	_viewport = _current_viewport()
	rig.set_viewport(_viewport)
	_back_layer = CanvasLayer.new()
	_back_layer.name = "StageBack"
	_back_layer.layer = BACK_LAYER
	add_child(_back_layer)

	_fore_layer = CanvasLayer.new()
	_fore_layer.name = "StageFore"
	_fore_layer.layer = FORE_LAYER
	add_child(_fore_layer)

	_mist = _make_atmosphere(0)
	_back_layer.add_child(_mist)
	_vignette = _make_atmosphere(1)
	_fore_layer.add_child(_vignette)

	_letterbox_copy = BackBufferCopy.new()
	_letterbox_copy.name = "LetterboxCopy"
	_letterbox_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_letterbox_copy.visible = false
	_fore_layer.add_child(_letterbox_copy)
	_letterbox = _make_atmosphere(2)
	_fore_layer.add_child(_letterbox)

	_built = true
	_rebuild_planes()
	_apply_camera()
	_set_layers_visible(false)


func _set_layers_visible(shown: bool) -> void:
	for layer: CanvasLayer in [_back_layer, _fore_layer]:
		if layer != null and is_instance_valid(layer):
			layer.visible = shown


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
	_letterbox = null
	_letterbox_copy = null
	_mist_material = null
	_vignette_material = null
	_letterbox_material = null


func _make_atmosphere(mode: int) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.name = "Mist" if mode == 0 else ("Vignette" if mode == 1 else "Letterbox")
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
	elif mode == 2:
		material.set_shader_parameter(&"letterbox_color", theme.letterbox_color)
		material.set_shader_parameter(&"letterbox_strength", theme.letterbox_strength)
		material.set_shader_parameter(&"letterbox_depth", theme.letterbox_depth)
		material.set_shader_parameter(&"letterbox_feather", theme.letterbox_feather)
		material.set_shader_parameter(&"letterbox_blur", theme.letterbox_blur)
		_letterbox_material = material
	else:
		material.set_shader_parameter(&"vignette_color", theme.vignette_color)
		material.set_shader_parameter(&"vignette_strength", theme.vignette_strength)
		_vignette_material = material
	rect.material = material
	return rect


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
		group.rotation = rig.shake_rotation()
		group.position = centre + (base - centre) * zoom + rig.plane_offset(layer)
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.transform = rig.unit_transform()
	var focus: float = rig.focus_amount()
	if _mist_material != null:
		_mist_material.set_shader_parameter(&"drift", _drift)
	if _vignette_material != null:
		_vignette_material.set_shader_parameter(&"dim", focus * theme.focus_dim)
	var frame: float = rig.letterbox_amount()
	if _letterbox_material != null:
		_letterbox_material.set_shader_parameter(&"letterbox", frame)
	var closed: bool = frame > 0.001
	if _letterbox != null and is_instance_valid(_letterbox):
		_letterbox.visible = closed
	if _letterbox_copy != null and is_instance_valid(_letterbox_copy):
		_letterbox_copy.visible = closed
	chrome.apply(frame)


func _zone_point(zone: CameraCue.Zone, caster: Control, targets: Array[Control]) -> Vector2:
	var caster_is_ally: bool = _is_ally(caster)
	match zone:
		CameraCue.Zone.TARGET:
			return _target_point(targets, caster, caster_is_ally)
		CameraCue.Zone.SELF_ROW:
			return _row_point(caster_is_ally)
		CameraCue.Zone.FOE_ROW:
			return _row_point(not caster_is_ally)
		CameraCue.Zone.CASTER:
			return _focus_of(caster)
	return rig.centre()


func _focus_of(control: Control) -> Vector2:
	if control == null or not is_instance_valid(control):
		return rig.centre()
	return _body_center(control)


func _body_center(control: Control) -> Vector2:
	var ui: UnitUI = control as UnitUI
	if ui != null and is_instance_valid(ui.sprite):
		return ui.sprite.get_global_rect().get_center()
	return control.get_global_rect().get_center()


func _is_ally(control: Control) -> bool:
	var ui: UnitUI = control as UnitUI
	return ui != null and ui.unit != null and ui.unit.is_ally


func _target_point(targets: Array[Control], caster: Control, caster_is_ally: bool) -> Vector2:
	var total: Vector2 = Vector2.ZERO
	var counted: int = 0
	for target: Control in targets:
		if target == null or not is_instance_valid(target):
			continue
		total += _focus_of(target)
		counted += 1
	if counted > 0:
		return total / float(counted)
	var across: Vector2 = _row_point(not caster_is_ally)
	if across.is_equal_approx(rig.centre()):
		return _focus_of(caster)
	return across


func _row_point(is_ally: bool) -> Vector2:
	var row: Control = null
	if _overlay != null and is_instance_valid(_overlay):
		var row_name: String = ALLY_ROW_NAME if is_ally else ENEMY_ROW_NAME
		row = _overlay.get_node_or_null(row_name) as Control
	if row == null:
		return rig.centre()
	return _focus_of(row)
#endregion