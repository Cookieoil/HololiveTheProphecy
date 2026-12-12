class_name PlaytestRecorderTest
extends GdUnitTestSuite
## Locks the trace row a `record` step writes (Tools/PlaytestRecorder.gd).
##
## `Tools/analyze_anim.py` treats these numbers as the evidence, so a row that spells them in the
## wrong space is a false verdict rather than a missing one: a layout-space rect reports every
## camera cut as a still board, and a host-only rect reports a card whose whole hover lift and
## deal flight live on a child visual root as FROZEN. The SubViewport case is the trap in this
## project - a card's supersampled face is measured in that surface's own coordinates - and a
## plain Node2D has to trace at all, because the parallax planes are ones.


func test_the_rect_is_measured_in_canvas_space() -> void:
	var root: Control = _root()
	root.position = Vector2(100.0, 50.0)
	root.scale = Vector2(2.0, 2.0)
	var card: Control = Control.new()
	card.size = Vector2(40.0, 30.0)
	root.add_child(card)

	var entry: Dictionary = _trace(card)
	var rect: Array[float] = _numbers(entry, "r")
	var scale: Array[float] = _numbers(entry, "s")
	assert_int(rect.size()).is_equal(4)
	assert_vector(Vector2(rect[0], rect[1])).is_equal(Vector2(100.0, 50.0))
	assert_vector(Vector2(rect[2], rect[3])).is_equal(Vector2(80.0, 60.0))
	assert_vector(Vector2(scale[0], scale[1])).is_equal(Vector2(2.0, 2.0))
	assert_bool(entry.has("c")).is_false()


func test_a_child_that_lifts_is_what_the_union_reports() -> void:
	var host: Control = _root()
	host.size = Vector2(100.0, 100.0)
	var visual: Control = Control.new()
	visual.size = Vector2(100.0, 100.0)
	visual.position = Vector2(0.0, -30.0)
	host.add_child(visual)

	var union: Array[float] = _numbers(_trace(host), "c")
	assert_int(union.size()).is_equal(4)
	assert_float(union[1]).is_equal_approx(-30.0, 0.01)
	assert_float(union[3]).is_equal_approx(100.0, 0.01)


func test_a_subsurface_child_is_not_measured_in_the_board_space() -> void:
	var host: Control = _root()
	host.size = Vector2(100.0, 100.0)
	var surface: SubViewport = SubViewport.new()
	surface.size = Vector2i(64, 64)
	host.add_child(surface)
	var face: Control = Control.new()
	face.size = Vector2(200.0, 290.0)
	surface.add_child(face)

	assert_bool(_trace(host).has("c")).is_false()


func test_a_plain_node2d_target_traces_its_transform() -> void:
	var stage: Node2D = Node2D.new()
	stage.name = "Stage"
	stage.position = Vector2(50.0, 60.0)
	stage.scale = Vector2(3.0, 3.0)
	add_child(stage)
	auto_free(stage)

	var entry: Dictionary = _trace(stage)
	var rect: Array[float] = _numbers(entry, "r")
	var scale: Array[float] = _numbers(entry, "s")
	assert_str(str(entry.get("p", ""))).ends_with("Stage")
	assert_vector(Vector2(rect[0], rect[1])).is_equal(Vector2(50.0, 60.0))
	assert_vector(Vector2(scale[0], scale[1])).is_equal(Vector2(3.0, 3.0))


# The clip's own length and loop flag are what let Tools/analyze_anim.py tell a finished one-shot
# (parked on its last frame, not a problem) apart from a clock that stopped mid-clip.
func test_an_animation_clip_traces_its_length_and_loop() -> void:
	var host: Control = _root()
	var player: AnimationPlayer = AnimationPlayer.new()
	player.name = "Player"
	var clip: Animation = Animation.new()
	clip.length = 0.5
	clip.loop_mode = Animation.LOOP_NONE
	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation("swing", clip)
	player.add_animation_library("", library)
	host.add_child(player)
	player.play("swing")

	var anim: Dictionary = _trace(host).get("anim", {})
	assert_str(str(anim.get("name", ""))).is_equal("swing")
	assert_float(_number(anim, "length")).is_equal_approx(0.5, 0.001)
	var looped: Variant = anim.get("loop", true)
	assert_bool(looped is bool and looped == false).is_true()


func test_a_looping_clip_says_so() -> void:
	var host: Control = _root()
	var player: AnimationPlayer = AnimationPlayer.new()
	player.name = "Player"
	var clip: Animation = Animation.new()
	clip.length = 1.0
	clip.loop_mode = Animation.LOOP_LINEAR
	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation("idle", clip)
	player.add_animation_library("", library)
	host.add_child(player)
	player.play("idle")

	var anim: Dictionary = _trace(host).get("anim", {})
	var looped: Variant = anim.get("loop", false)
	assert_bool(looped is bool and looped == true).is_true()


func _number(entry: Dictionary, key: String) -> float:
	var raw: Variant = entry.get(key)
	if raw is int:
		var whole: int = raw
		return float(whole)
	if raw is float:
		var decimal: float = raw
		return decimal
	return -1.0


func _trace(item: CanvasItem) -> Dictionary:
	var recorder: PlaytestRecorder = PlaytestRecorder.new()
	return recorder._node_trace(item)


func _root() -> Control:
	var root: Control = Control.new()
	root.name = "Root"
	add_child(root)
	auto_free(root)
	return root


# A row's `[x, y]` or `[x, y, width, height]` as floats: the trace carries JSON numbers, and an
# untyped read of one is an unsafe argument at the next call.
func _numbers(entry: Dictionary, key: String) -> Array[float]:
	var numbers: Array[float] = []
	var raw: Variant = entry.get(key)
	if not (raw is Array):
		return numbers
	var values: Array = raw
	for value: Variant in values:
		if value is int:
			var whole: int = value
			numbers.append(float(whole))
		elif value is float:
			var decimal: float = value
			numbers.append(decimal)
	return numbers
