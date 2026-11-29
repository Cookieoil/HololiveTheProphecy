class_name AccessibilityProfile
extends RefCounted
## The accessibility preferences currently in force, published as static state so a
## leaf widget (a card's deal tween, a unit's hit flash) can honour them without
## being handed the record through every constructor.
##
## DisplayOptionBinding is the only writer: it mirrors the AccessibilitySettings it
## owns into these fields on every apply, and a widget reads the flag at the moment
## it would animate. Every default is the shipped behaviour, so a widget that never
## asks behaves exactly as it did before the option existed.
##
## Static rather than an autoload on purpose: a test can set a flag, assert the
## widget's behaviour and call reset() without booting a scene tree or a battle.

#region Constants
## Short enough to read as instant, long enough that a tween still completes.
const NEAR_INSTANT: float = 0.01
#endregion

#region Public Variables
## Skips the card-deal and merge glides for players who find the motion uncomfortable.
static var reduced_motion: bool = false
## Suppresses the bright hit and auto-select flashes for photosensitive players.
static var reduce_flashes: bool = false
## Draws the battle log in a brighter, easier-to-read colour.
static var high_contrast_text: bool = false
## UI text and control scale, as a multiplier of the shipped layout.
static var ui_scale: float = 1.0
#endregion

#region Public Methods
## Mirrors a record into the static fields. Called after every apply, so a preview
## and a saved change look the same to a widget.
static func apply(settings: AccessibilitySettings) -> void:
	reduced_motion = settings.reduced_motion
	reduce_flashes = settings.reduce_flashes
	high_contrast_text = settings.high_contrast_text
	ui_scale = settings.scale_factor()


## Puts every flag back to the shipped behaviour.
static func reset() -> void:
	reduced_motion = false
	reduce_flashes = false
	high_contrast_text = false
	ui_scale = 1.0


## The duration an animation should use. A player who asked for reduced motion gets
## a near-zero duration rather than zero, so the tween still runs its callback and
## every "when the animation finishes" listener keeps firing.
static func motion_duration(full_seconds: float) -> float:
	if reduced_motion:
		return NEAR_INSTANT
	return full_seconds
#endregion
