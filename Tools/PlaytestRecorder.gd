class_name PlaytestRecorder
extends RefCounted
## Samples one `record` step: a trace row per frame per watched target, plus a downscaled PNG
## every stride frames, written together under `<output>/records/<name>`.
##
## The rows are the evidence - a pop that lasts one frame is in them - while the PNGs are only
## what `Tools/analyze_anim.py` tiles into one labelled filmstrip for the eye. Splitting this out
## of `Tools/PlaytestRunner.gd` keeps that runner a step machine: the runner resolves a target
## with the same grammar a gesture uses and hands the callable in, so `watch=enemy:0` names what
## the player saw and a trace never spells a node path the scenario did not.
##
## `Tools/analyze_anim.py` reads the short keys below; `legend` in the trace spells them out so a
## reader holding only the file knows what `r`, `s` and `a` hold.
##
## Every rect is measured in canvas space, so a `BattleStage` cut, zoom or shake moves it. A card's
## hover lift, deal flight and merge pop live on a child visual root rather than on the slot the
## player clicks, so `c` carries the union of the visible Control children and the reader prefers
## that rect whenever the trace has one.

#region Constants
const TRACE_NAME: String = "trace.json"
const FRAMES_DIR_NAME: String = "frames"
const FRAME_PREFIX: String = "frame"
const RECORDS_DIR_NAME: String = "records"
const FPS: int = 60
## PNGs are written at a quarter of the window: a tile only has to be readable, and `shot` is
## the step for a full-resolution frame.
const DOWNSCALE: int = 4
## How many visible children one row reads. A card's visual root sits near the top of its own
## subtree, so the cap bounds a 600-frame record's cost without ever missing the animation.
const DESCENDANT_PROBE_LIMIT: int = 64
const LEGEND: Dictionary = {
	"f": "frame index at 60 fps",
	"n": "one entry per watched target, in watch order",
	"p": "node path",
	"r": "canvas-space rect [x, y, width, height]",
	"c": "canvas-space union of the visible Control children",
	"s": "scale [x, y]",
	"rot": "rotation in degrees",
	"a": "modulate alpha, 0-1",
	"v": "visible",
	"z": "z_index",
	"anim": "the animation the target is playing, when it has one",
	"spine": "SpineSprite node path",
	"name": "active animation name",
	"time": "animation playback time in seconds",
	"length": "the clip's own duration in seconds, when the trace carries one",
	"loop": "whether the clip repeats when it reaches its length",
	"alpha": "Spine track alpha",
}
#endregion

#region Private Variables
var _output_abs: String = ""
var _resolve: Callable
var _viewport: Viewport
var _records: Array[Dictionary] = []
#endregion

#region Public Methods
## Hands the recorder the capture root, the runner's target resolver and the viewport to read
## frames from. Call once, before the first `record` step.
func setup(output_abs: String, resolve: Callable, viewport: Viewport) -> void:
	_output_abs = output_abs
	_resolve = resolve
	_viewport = viewport


## The manifest rows for every record this run wrote, in the order the steps ran.
func records() -> Array[Dictionary]:
	return _records


## Captures one step and answers `{ok, detail}`, the shape `PlaytestRunner._record` logs.
func record(step: Dictionary) -> Dictionary:
	var record_name: String = PlaytestActions.record_name_of(step)
	var frame_count: int = PlaytestActions.int_of(step, "frames")
	var stride: int = PlaytestActions.record_stride_of(step)
	var watched: Array[CanvasItem] = []
	var missing: PackedStringArray = PackedStringArray()
	for target_text: String in PlaytestActions.watch_of(step):
		var found: Variant = _resolve.call(target_text)
		if not (found is CanvasItem):
			missing.append(target_text)
			continue
		var item: CanvasItem = found
		if not watched.has(item):
			watched.append(item)
	if not missing.is_empty():
		return _failure("no node matches %s" % ", ".join(missing))
	var dir_abs: String = _output_abs.path_join(RECORDS_DIR_NAME).path_join(record_name)
	var frames_abs: String = dir_abs.path_join(FRAMES_DIR_NAME)
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(frames_abs)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		return _failure("cannot create %s" % frames_abs)
	var rows: Array[Dictionary] = []
	var captured: int = 0
	for frame: int in range(frame_count):
		await RenderingServer.frame_post_draw
		rows.append(_trace_row(frame, watched))
		if frame % stride == 0 or frame == frame_count - 1:
			if _save_frame(frames_abs, frame):
				captured += 1
	var trace: Dictionary = {
		"record": record_name,
		"frames": frame_count,
		"stride": stride,
		"fps": FPS,
		"window": _window(),
		"watch": PlaytestActions.watch_of(step),
		"legend": LEGEND,
		"rows": rows,
	}
	if not _write_json(dir_abs.path_join(TRACE_NAME), trace):
		return _failure("cannot write %s" % TRACE_NAME)
	_records.append({
		"name": record_name,
		"dir": ProjectSettings.localize_path(dir_abs),
		"frames": frame_count,
		"stride": stride,
		"captured": captured,
	})
	return {
		"ok": true,
		"detail": "%d frame(s), %d image(s), %d watched -> %s" % [
			frame_count, captured, watched.size(), ProjectSettings.localize_path(dir_abs)
		],
	}
#endregion

#region Private Methods
func _failure(reason: String) -> Dictionary:
	return {"ok": false, "detail": reason}


func _trace_row(frame: int, watched: Array[CanvasItem]) -> Dictionary:
	var row: Dictionary = {"f": frame}
	if watched.is_empty():
		return row
	var nodes: Array[Dictionary] = []
	for item: CanvasItem in watched:
		nodes.append(_node_trace(item))
	row["n"] = nodes
	return row


func _node_trace(item: CanvasItem) -> Dictionary:
	if item == null or not is_instance_valid(item):
		return {"p": "", "v": false}
	# The canvas transform is the one the player sees: BattleStage moves the unit row's own
	# CanvasLayer for a cut, zoom or shake, and a layout-space rect reports all of that as a
	# still board. Transform, scale and rotation come from the same place so they agree.
	var placed: Transform2D = item.get_global_transform_with_canvas()
	var local: Rect2 = Rect2(Vector2.ZERO, Vector2.ZERO)
	if item is Control:
		var control: Control = item
		local = Rect2(Vector2.ZERO, control.size)
	var rect: Rect2 = placed * local
	var scale: Vector2 = placed.get_scale()
	var entry: Dictionary = {
		"p": str(item.get_path()),
		"r": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
		"s": [scale.x, scale.y],
		"rot": rad_to_deg(placed.get_rotation()),
		"a": item.modulate.a,
		"v": item.visible,
		"z": item.z_index,
	}
	var bounds: Rect2 = _child_bounds(item)
	if bounds.size != Vector2.ZERO:
		entry["c"] = [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]
	var animated: Dictionary = _animation_trace(item)
	if not animated.is_empty():
		entry["anim"] = animated
	return entry


# What the watched node's children actually draw. A card's hover lift, deal flight and merge pop
# all happen on the visual root under its clickable slot, so the slot's own rect stays still and
# only this union moves - without it an animating card reads as frozen. A child inside a
# SubViewport (a card's supersampled face) is measured in that surface's space, not the board's,
# so it is skipped: its rect would otherwise swallow the union. That leaves a change the shader
# makes inside the face - a merge glow, a flip - out of the trace on purpose, because the
# FakeCard3D warp has no board-space rect to report; the captured PNGs are its evidence.
func _child_bounds(item: CanvasItem) -> Rect2:
	var union: Rect2 = Rect2()
	var host_viewport: Viewport = item.get_viewport()
	var seen: int = 0
	for node: Node in item.find_children("*", "Control", true, false):
		var child: Control = node as Control
		if child == null or not child.is_visible_in_tree() or child.get_viewport() != host_viewport:
			continue
		var rect: Rect2 = child.get_global_transform_with_canvas() \
			* Rect2(Vector2.ZERO, child.size)
		if rect.size == Vector2.ZERO:
			continue
		union = rect if union.size == Vector2.ZERO else union.merge(rect)
		seen += 1
		if seen >= DESCENDANT_PROBE_LIMIT:
			break
	return union


func _animation_trace(item: CanvasItem) -> Dictionary:
	var spine: Dictionary = _spine_trace(item)
	if not spine.is_empty():
		return spine
	var player: AnimationPlayer = _playing_animation(item)
	if player == null:
		return {}
	var clip: Animation = player.get_animation(player.current_animation)
	return {
		"player": str(player.get_path()),
		"name": player.current_animation,
		"time": player.current_animation_position,
		"length": player.current_animation_length,
		"loop": clip != null and clip.loop_mode != Animation.LOOP_NONE,
	}


# Spine is reached through `call` because a build without the runtime has no class to type
# against, and the clip's own length is what tells a finished one-shot from a frozen clock.
func _spine_trace(item: CanvasItem) -> Dictionary:
	var spine: Node = _node_with_method(item, "get_animation_state")
	if spine == null:
		return {}
	var raw_state: Variant = spine.call("get_animation_state")
	if not (raw_state is Object):
		return {}
	var state: Object = raw_state
	var raw_track: Variant = state.call("get_current", 0)
	if not (raw_track is Object):
		return {}
	var track: Object = raw_track
	var raw_animation: Variant = track.call("get_animation")
	if not (raw_animation is Object):
		return {}
	var animation: Object = raw_animation
	var entry: Dictionary = {
		"spine": str(spine.get_path()),
		"name": str(animation.call("get_name")),
		"time": _number_of(track, "get_track_time", 0.0),
		"alpha": _number_of(track, "get_alpha", 1.0),
		# A build that cannot answer `get_loop` reads as looping, so an unknown ending keeps
		# reporting a freeze instead of excusing one.
		"loop": _bool_of(track, "get_loop", true),
	}
	var length: float = _number_of(animation, "get_duration", 0.0)
	if length > 0.0:
		entry["length"] = length
	return entry


func _node_with_method(root: CanvasItem, method: String) -> Node:
	if root.has_method(method):
		return root
	for node: Node in root.find_children("*", "", true, false):
		if node.has_method(method):
			return node
	return null


func _playing_animation(item: CanvasItem) -> AnimationPlayer:
	for node: Node in item.find_children("*", "AnimationPlayer", true, false):
		var player: AnimationPlayer = node as AnimationPlayer
		if player != null and player.is_playing():
			return player
	return null


func _number_of(target: Object, method: String, fallback: float) -> float:
	if target == null or not target.has_method(method):
		return fallback
	var raw: Variant = target.call(method)
	if raw is int:
		var int_value: int = raw
		return float(int_value)
	if raw is float:
		var float_value: float = raw
		return float_value
	return fallback


func _bool_of(target: Object, method: String, fallback: bool) -> bool:
	if target == null or not target.has_method(method):
		return fallback
	var raw: Variant = target.call(method)
	if raw is bool:
		var value: bool = raw
		return value
	return fallback


func _save_frame(frames_abs: String, frame: int) -> bool:
	var image: Image = _viewport.get_texture().get_image()
	if image == null:
		return false
	var width: int = maxi(1, int(float(image.get_width()) / float(DOWNSCALE)))
	var height: int = maxi(1, int(float(image.get_height()) / float(DOWNSCALE)))
	image.resize(width, height, Image.INTERPOLATE_BILINEAR)
	return image.save_png(frames_abs.path_join("%s_%04d.png" % [FRAME_PREFIX, frame])) == OK


func _window() -> Array[float]:
	var size: Vector2 = _viewport.get_visible_rect().size
	var pair: Array[float] = [size.x, size.y]
	return pair


func _write_json(path: String, data: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return true
#endregion
