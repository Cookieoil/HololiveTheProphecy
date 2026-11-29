# Debug audio

Placeholder sounds, so the mixer in `Core/Audio/` and `Managers/AudioManager.gd`
has something to play while the real soundtrack is being written. Nothing in the
code names a file: replace a sound by pointing `Data/Audio/SoundBank.tres` at the
shipped asset, or delete this folder and leave the bank empty (every cue is a
silent no-op).

## Where they came from

All of these are from the MIT-licensed
[godot-demo-projects](https://github.com/godotengine/godot-demo-projects) tree.

| file | source | licence |
| --- | --- | --- |
| `music_monkeys_spinning_monkeys.ogg` | `audio/audio_effects/sfx/` — "Monkeys Spinning Monkeys" by Kevin MacLeod (incompetech.com) | CC BY 3.0 |
| `ding.ogg` | `audio/audio_effects/sfx/Ding.wav` (Freesound 361564, MatthewWong) | CC0 |
| `whistle.ogg` | `audio/audio_effects/sfx/Whistle.wav` (Freesound 320150, OwlStorm) | CC0 |
| `glass_breaking.ogg` | `audio/audio_effects/sfx/glass_breaking.wav` (Freesound 244238, chewiesmissus) | CC0 |
| `negative_beeps.ogg` | `audio/audio_effects/sfx/negative_beeps.wav` (Freesound 253886, themusicalnomad) | CC0 |
| `sound_shoot.ogg` | `3d/platformer/player/sound_shoot.wav` | MIT |
| `sound_jump.ogg` | `3d/platformer/player/sound_jump.wav` | MIT |

The six effects were transcoded from the source WAV to OGG Vorbis
(`ffmpeg -c:a libvorbis -q:a 4`) so the repository carries 138 KB instead of
1.5 MB. The music track is the source file as published.

The one licence that is not public domain is the music: "Monkeys Spinning
Monkeys" by Kevin MacLeod is CC BY 3.0, so it has to be replaced — or the
attribution above carried into the credits — before a public build ships.
