<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/AudioManager.gd` — `class_name AudioManager` extends `Node`

`370` lines · [back to the map](../../CODEBASE_MAP.md)

> The one node that owns sound: it applies the player's mixer settings to the AudioServer, plays cues through fixed pools of players, and hooks the battle's Event…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L18 `MUSIC_FADE_SEC: float = 0.8` — Crossfade length when the soundtrack changes, and the shorter tail when it stops: long enough to hide the seam, short enough to feel responsive.
- L19 `MUSIC_STOP_SEC: float = 0.5`
- L22 `SFX_POOL_SIZE: int = 12` — Pool sizes. A skill resolves a whole round of hits on one frame, so the SFX pool has to be wider than the number of sounds a single skill can stack.
- L23 `UI_POOL_SIZE: int = 4`
- L24 `VOICE_POOL_SIZE: int = 2`
- L27 `MUSIC_FULL_DB: float = 0.0` — A music deck's own volume at full mix. The bus carries the player's setting, so the deck only ever carries the crossfade.
- L31 `AUDIO_RNG_SEED: int = 20260101` — Audio variety is randomised, but never from the global RNG: a bare `randi()` in shipped code would break the replay promise GDTest/DeterminismTest.gd audits. On…

State:
- L36 `settings: AudioSettings = null` — The player's mix. Replaced wholesale by `configure_storage_path`.
- L39 `bank: SoundBank = SoundBank.new()` — Moment id -> cue. An empty bank makes every play a silent no-op, which is how the system ships before the audio assets land.
- L43 `_instance: AudioManager`
- L44 `_music_a: AudioStreamPlayer`
- L45 `_music_b: AudioStreamPlayer`
- L46 `_music_live_is_a: bool = true`
- L47 `_music_tween: Tween`
- L48 `_sfx_pool: Array[AudioStreamPlayer] = []`
- L49 `_ui_pool: Array[AudioStreamPlayer] = []`
- L50 `_voice_pool: Array[AudioStreamPlayer] = []`
- L51 `_sfx_cursor: int = 0`
- L52 `_ui_cursor: int = 0`
- L53 `_voice_cursor: int = 0`
- L54 `_voice_owner: Dictionary = {}`
- L55 `_active_by_cue: Dictionary = {}`
- L56 `_last_played: Dictionary = {}`
- L57 `_app_focused: bool = true`
- L58 `_rng: RandomNumberGenerator = RandomNumberGenerator.new()`

Public API:
- L88-89 `static instance() -> AudioManager` — The live manager, so a cue can be played from anywhere without threading a reference through every node. Null until a scene creates one.
- L95-98 `configure_storage_path(path: String) -> void` — Points this manager at a different settings file and reloads it. The UI snapshot runner and the test suite use it, so a run never writes over the developer's re…
- L102-104 `configure_bank(sound_bank: SoundBank) -> void` — Replaces the cue catalogue, so a designer can author sounds in the editor.
- L109-117 `apply_settings() -> void` — Pushes the current mix into the AudioServer. Mute is a flag rather than a volume of -inf, so a slider position survives being switched off.
- L122-137 `play_cue(id: StringName) -> void` — Plays one authored moment. A moment with no cue, a cue inside its cooldown, or a cue already at its polyphony cap is a silent no-op.
- L141-152 `play_stream(stream: AudioStream, bus: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer` — Plays one stream straight away, for a caller that already holds the asset.
- L157-166 `play_music(stream: AudioStream, fade_sec: float = MUSIC_FADE_SEC) -> void` — Crossfades to a new soundtrack on the idle deck, so the outgoing track is still audible while the incoming one comes up.
- L170-175 `stop_music(fade_sec: float = MUSIC_STOP_SEC) -> void` — Fades the soundtrack out and stops it.
- L180-184 `set_app_focused(focused: bool) -> void` — Tells the mixer whether the game window has focus. Only "Mute When Unfocused" cares, and the mix is only re-applied when the answer actually changes.

Private:
- L62-69 `_ready`
- L72-74 `_exit_tree`
- L77-81 `_notification`
- L189-194 `_build_pools`
- L197-203 `_make_player`
- L206-210 `_make_pool`
- L213-218 `_next_player`
- L221-225 `_next_sfx_player`
- L228-232 `_next_ui_player`
- L235-239 `_next_voice_player`
- L242-243 `_may_play`
- L246-254 `_cooldown_elapsed`
- L257-258 `_voice_available`
- L261-264 `_claim_voice`
- L267-277 `_release_voice`
- L280-285 `_active_count`
- L288-289 `_on_pool_player_finished`
- L292-298 `_crossfade`
- L301-303 `_kill_music_tween`
- L306-318 `_connect_event_bus`
- L323-324 `_on_card_played`
- L327-328 `_on_card_drawn`
- L331-332 `_on_card_discarded`
- L335-336 `_on_damage_dealt`
- L339-340 `_on_shield_gained`
- L343-344 `_on_shield_reduced`
- L347-348 `_on_unit_healed`
- L351-352 `_on_unit_died`
- L355-356 `_on_ultimate_cast`
- L359-360 `_on_turn_started`
- L363-364 `_on_wave_started`
- L367-368 `_on_game_over`

Uses: AudioCue, AudioSettings, Card, SoundBank, Unit
Used by: GDTest/AudioSystemTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

