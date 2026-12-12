class_name CinematicChromeTest
extends GdUnitTestSuite
## Locks the chrome that steps back while the cinema frame is closed
## (Scenes/BattleScene/CinematicChrome.gd): that it arrives and leaves with the bars instead of
## on a clock of its own, that the resting board is exactly opaque, and that handing it back
## stops the writes so the result cutscene can own that fade.
##
## Headless, on plain Controls. The scene wiring - which nodes are chrome - is
## GDTest/BattleStagePlaytestTest.gd's job.

#region Constants
const EPSILON: float = 0.00001
#endregion

#region Helpers
func _controls(count: int = 2) -> Array[CanvasItem]:
	var controls: Array[CanvasItem] = []
	for _index: int in range(count):
		controls.append(auto_free(Control.new()))
	return controls
#endregion


#region The curve
## At rest the board is exactly opaque - that is the frame a player aims at - and at a full
## frame the chrome is gone, so an Ultimate is watched with nothing of the HUD under it.
func test_the_chrome_is_opaque_at_rest_and_gone_at_a_full_frame() -> void:
	var controls: Array[CanvasItem] = _controls()
	var chrome: CinematicChrome = CinematicChrome.new()
	chrome.bind(controls)
	chrome.apply(0.0)
	for control: CanvasItem in controls:
		assert_float(control.modulate.a).is_equal_approx(1.0, EPSILON)
	chrome.apply(1.0)
	for control: CanvasItem in controls:
		assert_float(control.modulate.a).is_equal_approx(0.0, EPSILON)


## A frame that is only part closed ghosts the chrome rather than hiding it, so a long shot
## still reads as the same board the player was looking at.
func test_a_part_closed_frame_only_ghosts_the_chrome() -> void:
	var controls: Array[CanvasItem] = _controls(1)
	var chrome: CinematicChrome = CinematicChrome.new()
	chrome.bind(controls)
	chrome.apply(CinematicChrome.FADE_START)
	assert_float(chrome.alpha()).is_equal_approx(1.0, EPSILON)
	chrome.apply(CinematicChrome.FADE_END)
	assert_float(chrome.alpha()).is_equal_approx(0.0, EPSILON)
	var halfway: float = (CinematicChrome.FADE_START + CinematicChrome.FADE_END) * 0.5
	chrome.apply(halfway)
	assert_float(chrome.alpha()).is_greater(0.0)
	assert_float(chrome.alpha()).is_less(1.0)


## Every cut the choreography can ask for has to take the chrome off the picture entirely by its
## deepest beat: a skill the HUD sits on top of reads as a cut that happened inside the HUD
## rather than one the HUD got out of the way of. The board-level tiers are the opposite
## promise - a card that stays on the board keeps its hand and its top bar, because the player
## still has two more to throw.
func test_every_preset_either_clears_the_chrome_or_leaves_it_whole() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		var deepest: float = 0.0
		for cue: CameraCue in CameraChoreography.cues(StringName(preset_text)):
			deepest = maxf(deepest, cue.letterbox)
		var chrome: CinematicChrome = CinematicChrome.new()
		chrome.bind(_controls(1))
		chrome.apply(deepest)
		if deepest <= 0.0:
			assert_float(chrome.alpha()).override_failure_message(
				"%s left the chrome at %f for a card that stays on the board" % [
					preset_text, chrome.alpha()
				]
			).is_equal_approx(1.0, EPSILON)
			continue
		assert_float(chrome.alpha()).override_failure_message(
			"%s closes only %f of the frame, leaving the chrome at %f" % [
				preset_text, deepest, chrome.alpha()
			]
		).is_equal_approx(0.0, EPSILON)
#endregion


#region Handing the chrome back
## The result cutscene fades the rails on its own tween. Once the chrome is handed back the
## stage must not write to it again, or the two fades fight and the rails stutter.
func test_handing_the_chrome_back_stops_the_writes() -> void:
	var controls: Array[CanvasItem] = _controls(1)
	var chrome: CinematicChrome = CinematicChrome.new()
	chrome.bind(controls)
	chrome.apply(1.0)
	assert_float(controls[0].modulate.a).is_equal_approx(0.0, EPSILON)
	chrome.set_enabled(false)
	assert_bool(chrome.is_enabled()).is_false()
	assert_float(controls[0].modulate.a).is_equal_approx(1.0, EPSILON)
	# A frame still closing may not drag it back down: the caller owns the alpha now.
	chrome.apply(1.0)
	assert_float(controls[0].modulate.a).is_equal_approx(1.0, EPSILON)
	chrome.restore()
	assert_float(controls[0].modulate.a).is_equal_approx(1.0, EPSILON)


## Binding the same node twice may not double-write, and a freed node may not be written at all.
func test_binding_skips_duplicates_and_freed_nodes() -> void:
	var kept: Control = auto_free(Control.new())
	var freed: Control = Control.new()
	freed.free()
	var controls: Array[CanvasItem] = [kept, kept, freed]
	var chrome: CinematicChrome = CinematicChrome.new()
	chrome.bind(controls)
	chrome.apply(1.0)
	assert_float(kept.modulate.a).is_equal_approx(0.0, EPSILON)
#endregion
