class_name CinematicChrome
extends RefCounted
## The scene's combat chrome - the top bar, the card hand, the Moxie rails, the debug button -
## stepped back while the cinema frame is closed over the picture, so a skill plays inside a
## shot instead of behind a HUD.
##
## The alpha is a function of how far the frame has closed, never a clock of its own: the
## chrome arrives and leaves with the bars, and a board at rest is exactly opaque, which is
## the frame a player aims at. It stops writing the moment it is handed back, because the
## result cutscene fades the rails on its own schedule and two writers on one alpha flicker.
##
## Which nodes are chrome is the scene's answer, not this class's: StageBinding resolves that
## list and binds it here. Everything else is arithmetic, so GDTest/CinematicChromeTest.gd
## drives the curve headlessly with plain Controls.

#region Constants
## How far the frame has to close before the chrome begins to step back. Low enough that the
## first frames of a cut already soften it, high enough that the idle sway never touches it.
const FADE_START: float = 0.05
## The frame depth at which the chrome is gone entirely. Every cut closes well past it - the
## shallowest is a self-buff at 0.74 - and the follow tier never closes the frame at all, so a
## card that stays on the board keeps its hand and a cut is watched with nothing under it. The
## band is wide on purpose: a fade that spans most of the closing frame is a dissolve, where a
## narrow one reads as a blink the instant the bars start moving.
const FADE_END: float = 0.62
#endregion

#region Private Variables
# The controls whose alpha this owns: bound once, from the scene's own answer.
var _controls: Array[CanvasItem] = []
var _alpha: float = 1.0
var _enabled: bool = true
#endregion


#region Public Methods
## Binds the controls this fades. A duplicate or a freed node is skipped, so the same scene
## resolved twice can never double-write.
## @param controls - the chrome to fade, in no particular order
func bind(controls: Array[CanvasItem]) -> void:
	_controls.clear()
	for control: CanvasItem in controls:
		if control != null and is_instance_valid(control) and not _controls.has(control):
			_controls.append(control)


## Steps the chrome back by how far the frame is closed. Writes nothing when the value has
## not changed, so a resting board costs no property set at all.
## @param frame - how far the cinema bars are closed, 0 at rest and 1 at a full frame
func apply(frame: float) -> void:
	if not _enabled:
		return
	_write(1.0 - smoothstep(FADE_START, FADE_END, clampf(frame, 0.0, 1.0)))


## Whether the chrome is still fading with the frame.
func is_enabled() -> bool:
	return _enabled


## Hands the chrome back to whoever owns the screen next, opaque, and stops writing to it.
## @param enabled - false to release the alpha, true to take it back
func set_enabled(enabled: bool) -> void:
	if _enabled == enabled:
		return
	_enabled = enabled
	if not _enabled:
		restore()


## Puts the chrome back to fully opaque on this frame.
func restore() -> void:
	_write(1.0)


## The alpha the chrome was last given, 1.0 at rest.
func alpha() -> float:
	return _alpha
#endregion


#region Private Methods
# One write per change rather than one per frame: the resting board sets nothing at all.
func _write(value: float) -> void:
	if is_equal_approx(value, _alpha):
		return
	_alpha = value
	for control: CanvasItem in _controls:
		if is_instance_valid(control):
			control.modulate.a = value
#endregion
