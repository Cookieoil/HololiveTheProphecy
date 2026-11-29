<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Audio/AudioCue.gd` — `class_name AudioCue` extends `Resource`

`53` lines · [back to the map](../../../CODEBASE_MAP.md)

> One playable sound: the stream variants, the bus it belongs on, and the rules that stop a frame full of simultaneous hits from turning into a wall of noise. A c…

Sections: Exports · Public Methods

Exports:
- L14 `streams: Array[AudioStream] = []` — The variants a play picks from at random, so a repeated hit does not sound looped. One entry is a fixed sound; none is silence.
- L16 `bus: StringName = &"SFX"` — Mixer bus this cue plays on. One of AudioSettings.ALL_BUSES.
- L18 `volume_db: float = 0.0` — Per-cue trim in decibels, applied on top of the bus volume.
- L21 `pitch_min: float = 1.0` — Pitch is randomised inside this range on every play, which is the cheapest way to keep a run of identical hits from sounding like a stutter.
- L22 `pitch_max: float = 1.0`
- L25 `min_interval_sec: float = 0.04` — Minimum seconds between two plays of this cue. A multi-hit skill resolves on a single frame, and stacking ten copies of one sample clips the bus.
- L28 `max_polyphony: int = 3` — How many copies of this cue may overlap at once. The player pool is shared, so this is the cue's own share of it.

Public API:
- L33-34 `is_silent() -> bool` — True when this cue has nothing to play.
- L39-44 `pick_stream(rng: RandomNumberGenerator) -> AudioStream` — One stream for the next play, or null when the cue is silent. Randomised so a repeated cue does not sound like a loop.
- L48-51 `pick_pitch(rng: RandomNumberGenerator) -> float` — Pitch for the next play, inside the authored range.

Uses: —
Used by: Core/Audio/SoundBank.gd, GDTest/AudioSystemTest.gd, Managers/AudioManager.gd
Loads: —

