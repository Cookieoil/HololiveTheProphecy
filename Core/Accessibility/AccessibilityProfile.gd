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
## Coverage is deliberately whole-screen rather than per-feature: `reduced_motion`
## reaches every tween and stagger the player can watch (deals, merges, hovers, row
## slides, intents, the tooltip, the result cutscene), `reduce_flashes` every bright
## burst the board emits (hit and shield flashes, the cast ripple, the death beam),
## and `high_contrast_text` every text surface the player has to read over art (the
## battle log, the hover tooltip, the skill callout, an enemy's intent badge).
##
## Static rather than an autoload on purpose: a test can set a flag, assert the
## widget's behaviour and call reset() without booting a scene tree or a battle.

#region Constants
## Short enough to read as instant, long enough that a tween still completes.
const NEAR_INSTANT: float = 0.01
#endregion

#region Public Variables
## Skips the motion a player can watch: the card deal and merge, every hover and row
## slide, the intent and HUD fades, the skill callout, the outline glow, and the result
## cutscene.
static var reduced_motion: bool = false
## Suppresses the bright bursts: the hit and shield flashes, the auto-select highlight,
## the Moxie cast ripple and the death shatter's beam.
static var reduce_flashes: bool = false
## Brightens the text a player has to read over art: the battle log, the top-bar
## tooltip, the skill callout and an enemy's intent badge.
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
##
## Battle Speed shortens the shipped duration here rather than at each tween, so a widget
## asks one question and gets both preferences answered: reduced motion wins outright
## (composing the two would land on a fraction of NEAR_INSTANT), and otherwise the
## battle's own speed divides the length down.
static func motion_duration(full_seconds: float) -> float:
	if reduced_motion:
		return NEAR_INSTANT
	return BattleSpeedProfile.scale_duration(full_seconds)


## The wait before an animation starts: a deal stagger, the beat between two parts of
## a cutscene. A reduced-motion player gets none of it, so a near-instant flight is not
## still held back by the pause that spaced the full-length one. A raised Battle Speed gets
## the same pause on the same shortened clock as the animation it spaces.
static func motion_delay(full_seconds: float) -> float:
	if reduced_motion:
		return 0.0
	return BattleSpeedProfile.scale_delay(full_seconds)
#endregion
