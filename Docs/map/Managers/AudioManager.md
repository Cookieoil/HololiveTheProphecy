<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/AudioManager.gd` — `class_name AudioManager` extends `Node`

`412` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L36 `RIFFLE_STAGGER_SEC: float = 0.052` — A deal arrives as one burst of `card_drawn` signals. The riffle spaces the plays by the deal's own stagger and lifts each one a little, so five cards sound like…
- L37 `RIFFLE_PITCH_STEP: float = 0.035`
- L38 `RIFFLE_MAX_STEPS: int = 6`
- L40 `RIFFLE_WINDOW_MS: int = 160` — Draws further apart than this are separate draws, not one riffle.

State:
- L45 `settings: AudioSettings = null` — The player's mix. Replaced wholesale by `configure_storage_path`.
- L48 `bank: SoundBank = SoundBank.new()` — Moment id -> cue. An empty bank makes every play a silent no-op, which is how the system ships before the audio assets land.
- L52 `_instance: AudioManager`
- L53 `_music_a: AudioStreamPlayer`
- L54 `_music_b: AudioStreamPlayer`
- L55 `_music_live_is_a: bool = true`
- L56 `_music_tween: Tween`
- L57 `_sfx_pool: Array[AudioStreamPlayer] = []`
- L58 `_ui_pool: Array[AudioStreamPlayer] = []`
- L59 `_voice_pool: Array[AudioStreamPlayer] = []`
- L60 `_sfx_cursor: int = 0`
- L61 `_ui_cursor: int = 0`
- L62 `_voice_cursor: int = 0`
- L63 `_voice_owner: Dictionary = {}`
- L64 `_active_by_cue: Dictionary = {}`
- L65 `_last_played: Dictionary = {}`
- L66 `_riffle_count: int = 0`
- L67 `_riffle_last_ms: int = -1_000_000`
- L68 `_app_focused: bool = true`
- L69 `_rng: RandomNumberGenerator = RandomNumberGenerator.new()`

Public API:
- L99-100 `static instance() -> AudioManager` — The live manager, so a cue can be played from anywhere without threading a reference through every node. Null until a scene creates one.
- L106-109 `configure_storage_path(path: String) -> void` — Points this manager at a different settings file and reloads it. The UI snapshot runner and the test suite use it, so a run never writes over the developer's re…
- L113-115 `configure_bank(sound_bank: SoundBank) -> void` — Replaces the cue catalogue, so a designer can author sounds in the editor.
- L120-128 `apply_settings() -> void` — Pushes the current mix into the AudioServer. Mute is a flag rather than a volume of -inf, so a slider position survives being switched off.
- L135-150 `play_cue(id: StringName, pitch_scale: float = 1.0) -> void` — Plays one authored moment. A moment with no cue, a cue inside its cooldown, or a cue already at its polyphony cap is a silent no-op. `pitch_scale` rides on top…
- L154-165 `play_stream(stream: AudioStream, bus: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer` — Plays one stream straight away, for a caller that already holds the asset.
- L170-179 `play_music(stream: AudioStream, fade_sec: float = MUSIC_FADE_SEC) -> void` — Crossfades to a new soundtrack on the idle deck, so the outgoing track is still audible while the incoming one comes up.
- L183-188 `stop_music(fade_sec: float = MUSIC_STOP_SEC) -> void` — Fades the soundtrack out and stops it.
- L193-197 `set_app_focused(focused: bool) -> void` — Tells the mixer whether the game window has focus. Only "Mute When Unfocused" cares, and the mix is only re-applied when the answer actually changes.

Private:
- L73-80 `_ready`
- L83-85 `_exit_tree`
- L88-92 `_notification`
- L202-207 `_build_pools`
- L210-216 `_make_player`
- L219-223 `_make_pool`
- L226-231 `_next_player`
- L234-238 `_next_sfx_player`
- L241-245 `_next_ui_player`
- L248-252 `_next_voice_player`
- L255-256 `_may_play`
- L259-266 `_riffle_step`
- L269-277 `_schedule_cue`
- L280-288 `_cooldown_elapsed`
- L291-292 `_voice_available`
- L295-298 `_claim_voice`
- L301-311 `_release_voice`
- L314-319 `_active_count`
- L322-323 `_on_pool_player_finished`
- L326-332 `_crossfade`
- L335-337 `_kill_music_tween`
- L340-352 `_connect_event_bus`
- L357-358 `_on_card_played`
- L361-370 `_on_card_drawn`
- L373-374 `_on_card_discarded`
- L377-378 `_on_damage_dealt`
- L381-382 `_on_shield_gained`
- L385-386 `_on_shield_reduced`
- L389-390 `_on_unit_healed`
- L393-394 `_on_unit_died`
- L397-398 `_on_ultimate_cast`
- L401-402 `_on_turn_started`
- L405-406 `_on_wave_started`
- L409-410 `_on_game_over`

Uses: AudioCue, AudioSettings, BattleSpeedProfile, Card, SoundBank, Unit
Used by: GDTest/AudioSystemTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

