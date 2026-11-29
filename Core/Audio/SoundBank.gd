class_name SoundBank
extends Resource
## Semantic catalogue of every sound the game can play, keyed by a stable id.
##
## Gameplay code and the EventBus hooks name a *moment* (`damage_hit`,
## `card_merge`), never a file: the bank is the one place that maps a moment to
## the cue that plays for it, so swapping a sample is a data edit. An id with no
## cue is silence, which is what lets the system ship before the assets land.

#region Constants
## Moment ids the game asks for. Constants rather than loose strings, so a typo is
## a compile error instead of a sound that silently never plays.
const UI_CLICK: StringName = &"ui_click"
const UI_HOVER: StringName = &"ui_hover"
const UI_PANEL_OPEN: StringName = &"ui_panel_open"
const UI_PANEL_CLOSE: StringName = &"ui_panel_close"
const CARD_DRAW: StringName = &"card_draw"
const CARD_PLAY: StringName = &"card_play"
const CARD_DISCARD: StringName = &"card_discard"
const CARD_MERGE: StringName = &"card_merge"
const DAMAGE_HIT: StringName = &"damage_hit"
const SHIELD_GAIN: StringName = &"shield_gain"
const SHIELD_BREAK: StringName = &"shield_break"
const UNIT_HEAL: StringName = &"unit_heal"
const UNIT_DEATH: StringName = &"unit_death"
const ULTIMATE_CAST: StringName = &"ultimate_cast"
const TURN_START: StringName = &"turn_start"
const WAVE_START: StringName = &"wave_start"
const VICTORY: StringName = &"victory"
const DEFEAT: StringName = &"defeat"
const BATTLE_BGM: StringName = &"battle_bgm"
#endregion

#region Exports
## Moment id -> AudioCue. Authored in the editor; an id that is absent is silent.
@export var cues: Dictionary = {}
#endregion

#region Public Methods
## The cue for a moment, or null when nothing playable is authored for it.
func cue_for(id: StringName) -> AudioCue:
	var raw: Variant = cues.get(id)
	if not raw is AudioCue:
		return null
	var cue: AudioCue = raw
	if cue.is_silent():
		return null
	return cue
#endregion
