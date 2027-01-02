<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/AudioManager.gd` — `class_name AudioManager` extends `Node`

`510` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L36 `RIFFLE_STAGGER_SEC: float = 0.075` — A deal arrives as one burst of `card_drawn` signals. The riffle spaces the plays by the deal's own stagger and lifts each one a little, so five cards sound like…
- L37 `RIFFLE_PITCH_STEP: float = 0.035`
- L38 `RIFFLE_MAX_STEPS: int = 6`
- L42 `RIFFLE_WINDOW_MS: int = 400` — Draws further apart than this are separate riffles. It is the gap between two draws, not the deal's length, so it only has to outlast the widest one inside a de…
- L45 `EXIT_MIX_MARGIN_MS: int = 20` — Exit flush wait: one audio mix step plus a scheduling margin, capped so a stalled driver can never hang shutdown.
- L46 `EXIT_MIX_WAIT_MAX_MS: int = 500`

State:
- L51 `settings: AudioSettings = null` — The player's mix. Replaced wholesale by `configure_storage_path`.
- L54 `bank: SoundBank = SoundBank.new()` — Moment id -> cue. An empty bank makes every play a silent no-op, which is how the system ships before the audio assets land.
- L58 `_instance: AudioManager`
- L59 `_music_a: AudioStreamPlayer`
- L60 `_music_b: AudioStreamPlayer`
- L61 `_music_live_is_a: bool = true`
- L62 `_music_tween: Tween`
- L63 `_cue_tweens: Array[Tween] = []`
- L64 `_sfx_pool: Array[AudioStreamPlayer] = []`
- L65 `_ui_pool: Array[AudioStreamPlayer] = []`
- L66 `_voice_pool: Array[AudioStreamPlayer] = []`
- L67 `_sfx_cursor: int = 0`
- L68 `_ui_cursor: int = 0`
- L69 `_voice_cursor: int = 0`
- L70 `_voice_owner: Dictionary = {}`
- L71 `_active_by_cue: Dictionary = {}`
- L72 `_last_played: Dictionary = {}`
- L73 `_riffle_count: int = 0`
- L74 `_riffle_last_ms: int = -1_000_000`
- L75 `_app_focused: bool = true`
- L76 `_connected: bool = false`
- L77 `_rng: RandomNumberGenerator = RandomNumberGenerator.new()`

Public API:
- L112-113 `static instance() -> AudioManager` — The live manager, so a cue can be played from anywhere without threading a reference through every node. Null until a scene creates one.
- L119-122 `configure_storage_path(path: String) -> void` — Points this manager at a different settings file and reloads it. The UI snapshot runner and the test suite use it, so a run never writes over the developer's re…
- L126-128 `configure_bank(sound_bank: SoundBank) -> void` — Replaces the cue catalogue, so a designer can author sounds in the editor.
- L133-141 `apply_settings() -> void` — Pushes the current mix into the AudioServer. Mute is a flag rather than a volume of -inf, so a slider position survives being switched off.
- L148-163 `play_cue(id: StringName, pitch_scale: float = 1.0) -> void` — Plays one authored moment. A moment with no cue, a cue inside its cooldown, or a cue already at its polyphony cap is a silent no-op. `pitch_scale` rides on top…
- L167-178 `play_stream(stream: AudioStream, bus: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer` — Plays one stream straight away, for a caller that already holds the asset.
- L183-192 `play_music(stream: AudioStream, fade_sec: float = MUSIC_FADE_SEC) -> void` — Crossfades to a new soundtrack on the idle deck, so the outgoing track is still audible while the incoming one comes up.
- L196-201 `stop_music(fade_sec: float = MUSIC_STOP_SEC) -> void` — Fades the soundtrack out and stops it.
- L206-210 `set_app_focused(focused: bool) -> void` — Tells the mixer whether the game window has focus. Only "Mute When Unfocused" cares, and the mix is only re-applied when the answer actually changes.
- L215-227 `stop_all() -> void` — Stops every pooled player, clears its stream reference and cancels pending cue or crossfade tweens, so a tree teardown leaves no playback alive at exit.

Private:
- L81-88 `_ready`
- L91-98 `_exit_tree`
- L101-105 `_notification`
- L232-237 `_build_pools`
- L240-246 `_make_player`
- L249-253 `_make_pool`
- L256-261 `_next_player`
- L264-268 `_next_sfx_player`
- L271-275 `_next_ui_player`
- L278-282 `_next_voice_player`
- L285-286 `_may_play`
- L289-296 `_riffle_step`
- L299-309 `_schedule_cue`
- L312-316 `_kill_cue_tweens`
- L319-323 `_stop_player`
- L326-329 `_has_live_playback`
- L332-336 `_pool_has_playback`
- L339-340 `_player_has_playback`
- L343-347 `_wait_for_exit_mix`
- L350-358 `_cooldown_elapsed`
- L361-362 `_voice_available`
- L365-368 `_claim_voice`
- L371-381 `_release_voice`
- L384-389 `_active_count`
- L392-393 `_on_pool_player_finished`
- L396-402 `_crossfade`
- L405-407 `_kill_music_tween`
- L410-423 `_connect_event_bus`
- L426-441 `_disconnect_event_bus`
- L444-446 `_detach_signal`
- L451-452 `_on_card_played`
- L455-464 `_on_card_drawn`
- L467-468 `_on_card_discarded`
- L471-472 `_on_damage_dealt`
- L475-476 `_on_shield_gained`
- L479-480 `_on_shield_reduced`
- L483-484 `_on_unit_healed`
- L487-488 `_on_unit_died`
- L491-492 `_on_ultimate_cast`
- L495-496 `_on_turn_started`
- L499-500 `_on_wave_started`
- L503-504 `_on_game_over`
- L507-508 `_on_cue_tween_finished`

Uses: AudioCue, AudioSettings, BattleSpeedProfile, Card, SoundBank, Unit
Used by: GDTest/AudioSystemTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

