class_name AudioCue
extends Resource
## One playable sound: the stream variants, the bus it belongs on, and the rules
## that stop a frame full of simultaneous hits from turning into a wall of noise.
##
## A cue is data, not a node, so the mix can be authored in the editor while
## Managers/AudioManager.gd stays the single thing that owns players. An empty
## `streams` array is a silent no-op, which is what lets the whole system ship
## before the audio assets land.

#region Exports
## The variants a play picks from at random, so a repeated hit does not sound
## looped. One entry is a fixed sound; none is silence.
@export var streams: Array[AudioStream] = []
## Mixer bus this cue plays on. One of AudioSettings.ALL_BUSES.
@export var bus: StringName = &"SFX"
## Per-cue trim in decibels, applied on top of the bus volume.
@export_range(-24.0, 12.0, 0.1) var volume_db: float = 0.0
## Pitch is randomised inside this range on every play, which is the cheapest way
## to keep a run of identical hits from sounding like a stutter.
@export_range(0.5, 2.0, 0.01) var pitch_min: float = 1.0
@export_range(0.5, 2.0, 0.01) var pitch_max: float = 1.0
## Minimum seconds between two plays of this cue. A multi-hit skill resolves on a
## single frame, and stacking ten copies of one sample clips the bus.
@export_range(0.0, 2.0, 0.01) var min_interval_sec: float = 0.04
## How many copies of this cue may overlap at once. The player pool is shared, so
## this is the cue's own share of it.
@export_range(1, 16, 1) var max_polyphony: int = 3
#endregion

#region Public Methods
## True when this cue has nothing to play.
func is_silent() -> bool:
	return streams.is_empty()


## One stream for the next play, or null when the cue is silent. Randomised so a
## repeated cue does not sound like a loop.
func pick_stream(rng: RandomNumberGenerator) -> AudioStream:
	if streams.is_empty():
		return null
	if streams.size() == 1:
		return streams[0]
	return streams[rng.randi() % streams.size()]


## Pitch for the next play, inside the authored range.
func pick_pitch(rng: RandomNumberGenerator) -> float:
	if pitch_max <= pitch_min:
		return pitch_min
	return rng.randf_range(pitch_min, pitch_max)
#endregion
