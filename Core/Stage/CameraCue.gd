class_name CameraCue
extends RefCounted
## One beat of a camera shot, written the way a director thinks about it: which part of the
## board is in frame, how close the camera comes, and how long the move and the beat last as
## a share of the animation being framed.
##
## Shares rather than seconds, because a cue has to outlive any one animation: a slow
## Ultimate and a quick jab both read as one deliberate move, and the camera can never run
## past the action it frames or be clipped off by it. Scenes/BattleScene/BattleStage.gd
## turns a share into seconds and a zone into a point on screen;
## Core/Stage/CameraChoreography.gd is the only place a cue is written.

#region Enums
## Which part of the board a beat frames.
enum Zone {
	CASTER,    # The unit that is acting.
	TARGET,    # What the skill landed on, averaged.
	SELF_ROW,  # The caster's own row: where a party shield or heal reads.
	FOE_ROW,   # The row opposite the caster: where an area attack reads.
	BOARD,     # The whole picture, unfocused. Every shot ends on this one.
}

## How the move into a beat is shaped. Both leave and arrive at rest, so a beat never
## lurches off the frame it started on; they differ in where the move spends its speed.
enum Ease {
	ARRIVE,  # Front-weighted: settles early, then eases for the rest. The wind-up into a pose.
	GLIDE,   # Even at both ends: a pan across the board, and the ease home.
}
#endregion

#region Public Variables
var zone: Zone = Zone.CASTER
## Magnification at this beat, 1.0 at rest.
var zoom: float = 1.08
## How far the corners darken here, 0 at rest. Scaled by the theme's `focus_dim`.
var vignette: float = 0.35
## Share of the animation the move into this beat takes.
var travel_share: float = 0.22
## Share of the animation the beat is held for.
var hold_share: float = 0.2
var ease: Ease = Ease.GLIDE
## How far the cinema bars close over the picture here, 0 at rest and 1 for a full frame.
## The stage draws them as a feathered gradient with the picture behind it frosted, which
## is what makes an attack read as a shot rather than as a zoom.
var letterbox: float = 0.0
#endregion

#region Public Methods
static func make(
	p_zone: Zone,
	p_zoom: float,
	p_vignette: float,
	p_travel_share: float,
	p_hold_share: float,
	p_ease: Ease = Ease.GLIDE,
	p_letterbox: float = 0.0
) -> CameraCue:
	var cue: CameraCue = CameraCue.new()
	cue.zone = p_zone
	cue.zoom = p_zoom
	cue.vignette = p_vignette
	cue.travel_share = p_travel_share
	cue.hold_share = p_hold_share
	cue.ease = p_ease
	cue.letterbox = clampf(p_letterbox, 0.0, 1.0)
	return cue


## Share of the animation this beat consumes, move and hold together.
func share() -> float:
	return travel_share + hold_share
#endregion
