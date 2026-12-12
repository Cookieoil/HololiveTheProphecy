class_name CameraKeyframe
extends RefCounted
## One resolved pose a camera shot travels to: where the picture sits, how close the camera
## is, how dark the corners go, and how long the move and the beat last in seconds.
##
## The rig interpolates between these and nothing else, so a shot is a short list rather
## than a curve - which is what makes it interruptible: whatever is in flight can be read
## back as a pose, and the next shot starts from there instead of from neutral.
##
## Scenes/BattleScene/BattleStage.gd resolves Core/Stage/CameraCue.gd's zones into pixels
## and its shares into seconds, so a keyframe is the one place a shot meets the clock.

#region Public Variables
## Where the picture is drawn at this pose, in viewport pixels.
var offset: Vector2 = Vector2.ZERO
## Magnification at this pose, 1.0 at rest.
var zoom: float = 1.0
## How far the corners darken, 0 at rest.
var vignette: float = 0.0
## Seconds the move into this pose takes.
var travel: float = 0.0
## Seconds the pose is held before the next beat begins.
var hold: float = 0.0
var ease: CameraCue.Ease = CameraCue.Ease.GLIDE
## How far the cinema bars are closed over the picture here, 0 at rest.
var letterbox: float = 0.0
#endregion

#region Public Methods
static func make(
	p_offset: Vector2,
	p_zoom: float,
	p_vignette: float,
	p_travel: float,
	p_hold: float,
	p_ease: CameraCue.Ease = CameraCue.Ease.GLIDE,
	p_letterbox: float = 0.0
) -> CameraKeyframe:
	var key: CameraKeyframe = CameraKeyframe.new()
	key.offset = p_offset
	key.zoom = maxf(p_zoom, 0.01)
	key.vignette = clampf(p_vignette, 0.0, 1.0)
	key.travel = maxf(p_travel, 0.0)
	key.hold = maxf(p_hold, 0.0)
	key.ease = p_ease
	key.letterbox = clampf(p_letterbox, 0.0, 1.0)
	return key


## Seconds this beat takes, move and hold together.
func duration() -> float:
	return travel + hold


## Whether this pose is the resting state the board is authored at.
func is_rest() -> bool:
	return offset == Vector2.ZERO and is_equal_approx(zoom, 1.0) \
		and is_zero_approx(vignette) and is_zero_approx(letterbox)
#endregion
