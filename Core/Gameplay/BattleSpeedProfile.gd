class_name BattleSpeedProfile
extends RefCounted
## How fast the battle plays, published as static state so a leaf widget (a card's deal
## tween, a unit's Spine action, a hit countdown) can honour it without being handed the
## record through every constructor.
##
## The shape is deliberately AccessibilityProfile's, for the same reason: a test can set
## the stop, assert a widget's timing and call reset() without booting a battle.
##
## Scenes/BattleScene/GeneralOptionBinding.gd is the only writer. It mirrors the
## GameplaySettings it owns into `speed` on every apply, and a widget reads the scale
## at the moment it would animate. Every default is the shipped pacing, so a widget that
## never asks behaves exactly as it did before the option existed.
##
## Two scales compose rather than multiply. AccessibilityProfile.motion_duration() answers
## a reduced-motion player with NEAR_INSTANT, and a player who also raised Battle Speed
## must not compound down to a fraction of that: a tween still has to run its callback, and
## `motion_duration()` owns that rule. This profile therefore only ever *shortens* a
## shipped duration, and the explicit compose helper is `scale_duration()`.
##
## Engine.time_scale is deliberately not used. The whole gdUnit playtest suite sets it
## (8x-20x) to fast-forward a headless run, so a gameplay preference that wrote the same
## global would fight the harness; and it would also speed up the options window, the
## tooltips and every hover the player is still aiming at. Only the battle's own
## choreography is scaled here.

#region Public Variables
## Battle Speed in force: every scaled duration and wait is divided by this. Always one of
## GameplaySettings.SPEEDS, and the shipped pace while nothing has applied a record.
static var speed: float = GameplaySettings.DEFAULT_SPEED
#endregion

#region Public Methods
## Mirrors a record into the static field. Called after every apply, so a preview and a
## saved change look the same to a widget.
static func apply(settings: GameplaySettings) -> void:
	set_speed(settings.battle_speed)


## Sets a stop directly, for the callers that hold a number rather than a record. A value
## that is not a shipped stop snaps to one, so the battle can only ever play at a pace the
## gauge can draw and a player can name.
static func set_speed(value: float) -> void:
	speed = GameplaySettings.snap(value)


## Puts the pacing back to the shipped value.
static func reset() -> void:
	speed = GameplaySettings.DEFAULT_SPEED


## The multiplier a scaled duration is divided by. Clamped to the shipped pace from below so
## a stray write can only ever shorten an animation, never stretch one.
static func speed_scale() -> float:
	return maxf(GameplaySettings.DEFAULT_SPEED, speed)


## A shipped animation duration, shortened for the current stop. Never zero, so a tween still
## completes and every "when the animation finishes" listener still fires.
static func scale_duration(full_seconds: float) -> float:
	var scale: float = speed_scale()
	if scale <= GameplaySettings.DEFAULT_SPEED:
		return full_seconds
	return full_seconds / scale


## A shipped delay or hold, shortened for the current stop. A zero stays zero.
static func scale_delay(full_seconds: float) -> float:
	return scale_duration(full_seconds)
#endregion
