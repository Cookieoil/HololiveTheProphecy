class_name BattleSpeedProfile
extends RefCounted
## How fast the battle plays, published as static state so a leaf widget (a card's deal
## tween, a unit's Spine action, a hit countdown) can honour it without being handed the
## record through every constructor.
##
## The shape is deliberately AccessibilityProfile's, for the same reason: a test can set
## the flag, assert a widget's timing and call reset() without booting a battle.
##
## Scenes/BattleScene/GeneralOptionBinding.gd is the only writer. It mirrors the
## GameplaySettings it owns into `fast_mode` on every apply, and a widget reads the scale
## at the moment it would animate. Every default is the shipped pacing, so a widget that
## never asks behaves exactly as it did before the option existed.
##
## Two scales compose rather than multiply. AccessibilityProfile.motion_duration() answers
## a reduced-motion player with NEAR_INSTANT, and a player who also turned Fast Mode on
## must not compound down to a fraction of that: a tween still has to run its callback, and
## `motion_duration()` owns that rule. This profile therefore only ever *shortens* a
## shipped duration, and the explicit compose helper is `scale_duration()`.
##
## Engine.time_scale is deliberately not used. The whole gdUnit playtest suite sets it
## (8x-20x) to fast-forward a headless run, so a gameplay preference that wrote the same
## global would fight the harness; and it would also speed up the options window, the
## tooltips and every hover the player is still aiming at. Only the battle's own
## choreography is scaled here.

#region Constants
## How much faster a Fast Mode run plays - 2.0 means every scaled duration and delay is
## halved.
const FAST_SCALE: float = 2.0
#endregion

#region Public Variables
## Fast Mode is on: combat animations and the waits between them run at FAST_SCALE.
static var fast_mode: bool = false
#endregion

#region Public Methods
## Mirrors a record into the static field. Called after every apply, so a preview and a
## saved change look the same to a widget.
static func apply(settings: GameplaySettings) -> void:
	set_fast_mode(settings.fast_mode)


## Sets the switch directly, for the callers that hold a bool rather than a record.
static func set_fast_mode(enabled: bool) -> void:
	fast_mode = enabled


## Puts the pacing back to the shipped value.
static func reset() -> void:
	fast_mode = false


## The multiplier a scaled duration is divided by: FAST_SCALE in Fast Mode, 1.0 otherwise.
static func speed_scale() -> float:
	if fast_mode:
		return FAST_SCALE
	return 1.0


## A shipped animation duration, shortened for Fast Mode. Never zero, so a tween still
## completes and every "when the animation finishes" listener still fires.
static func scale_duration(full_seconds: float) -> float:
	var scale: float = speed_scale()
	if scale <= 1.0:
		return full_seconds
	return full_seconds / scale


## A shipped delay or hold, shortened for Fast Mode. A zero stays zero.
static func scale_delay(full_seconds: float) -> float:
	return scale_duration(full_seconds)
#endregion
