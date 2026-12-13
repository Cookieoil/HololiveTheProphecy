class_name HudIntroFadeTest
extends GdUnitTestSuite
## Locks the opening fade (Scenes/BattleScene/HudIntroFade.gd): the chrome is hidden on the
## launch frame, stands at full alpha once the run's first state exists, and is handed over
## at once when the flag is off or the player asked for reduced motion.
##
## Headless, on a stand-in tree that carries the shipped node paths. Which nodes are really
## chrome, and that a pointer reaches them after the hand-over, is EndTurnButtonTest's job.

#region Constants
const EPSILON: float = 0.00001
const TOP_BAR_PATH: String = "HUD/TopBar"
const HAND_PATH: String = "HUD/HandBar"
const RAIL_PATH: String = "BattleOverlay/MoxieRailsLayer/EnemyMoxieRail"
#endregion

#region Lifecycle Methods
func after_test() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
#endregion

#region Helpers
func _root() -> Node:
	var root: Node = auto_free(Node.new())
	add_child(root)
	for path: String in HudIntroFade.CHROME_PATHS:
		_leaf(root, path)
	return root


func _leaf(root: Node, path: String) -> CanvasItem:
	var parts: PackedStringArray = path.split("/")
	var parent: Node = root
	for index: int in range(parts.size()):
		var existing: Node = parent.get_node_or_null(parts[index])
		if existing == null:
			existing = ColorRect.new() if index == parts.size() - 1 else Node.new()
			existing.name = parts[index]
			parent.add_child(existing)
		parent = existing
	return parent as CanvasItem


func _alpha(root: Node, path: String) -> float:
	var control: CanvasItem = root.get_node_or_null(path) as CanvasItem
	return control.modulate.a if control != null else -1.0
#endregion


#region The fade
## The launch frame draws no chrome, and the first state is handed over only once every bound
## control stands at full alpha - which is exactly the frame a player may aim at.
func test_the_chrome_is_hidden_at_launch_and_opaque_when_the_fade_finishes() -> void:
	var root: Node = _root()
	var fade: HudIntroFade = HudIntroFade.new()
	fade.prepare(root)
	assert_float(_alpha(root, TOP_BAR_PATH)).is_equal_approx(0.0, EPSILON)
	assert_float(_alpha(root, HAND_PATH)).is_equal_approx(0.0, EPSILON)
	assert_float(_alpha(root, RAIL_PATH)).is_equal_approx(0.0, EPSILON)

	fade.play({HudIntroFade.FLAG_NAME: true})
	await fade.wait_finished()
	assert_float(fade.alpha()).is_equal_approx(1.0, EPSILON)
	assert_float(_alpha(root, TOP_BAR_PATH)).is_equal_approx(1.0, EPSILON)
	assert_float(_alpha(root, HAND_PATH)).is_equal_approx(1.0, EPSILON)
	assert_float(_alpha(root, RAIL_PATH)).is_equal_approx(1.0, EPSILON)


## The control path: with the flag off the chrome is back to the frame the scene shipped, and
## no caller is left waiting on a fade that will never run.
func test_a_run_without_the_flag_gets_the_shipped_frame_at_once() -> void:
	var root: Node = _root()
	var fade: HudIntroFade = HudIntroFade.new()
	fade.prepare(root)
	fade.play({})
	await fade.wait_finished()
	assert_float(fade.alpha()).is_equal_approx(1.0, EPSILON)
	assert_float(_alpha(root, TOP_BAR_PATH)).is_equal_approx(1.0, EPSILON)


## A fade is motion, so the player who asked for reduced motion gets the opaque frame on the
## frame the state is shown rather than a shortened fade.
func test_a_reduced_motion_player_skips_the_fade() -> void:
	AccessibilityProfile.reduced_motion = true
	var root: Node = _root()
	var fade: HudIntroFade = HudIntroFade.new()
	fade.prepare(root)
	fade.play({HudIntroFade.FLAG_NAME: true})
	assert_float(_alpha(root, TOP_BAR_PATH)).is_equal_approx(1.0, EPSILON)
	assert_float(fade.alpha()).is_equal_approx(1.0, EPSILON)


## Every later state calls `play()` again, and a cut may have stepped the chrome back by then:
## the fade owns the alpha only on its first run, so it must not drag the chrome home.
func test_a_later_state_leaves_the_chrome_to_the_stage() -> void:
	var root: Node = _root()
	var fade: HudIntroFade = HudIntroFade.new()
	fade.prepare(root)
	fade.play({HudIntroFade.FLAG_NAME: true})
	await fade.finished
	var top_bar: CanvasItem = root.get_node_or_null(TOP_BAR_PATH) as CanvasItem
	top_bar.modulate.a = 0.5
	fade.play({HudIntroFade.FLAG_NAME: true})
	assert_float(top_bar.modulate.a).is_equal_approx(0.5, EPSILON)
#endregion
