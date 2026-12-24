<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/AudioManager.gd` — `class_name AudioManager` extends `Node`

`414` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L42 `RIFFLE_WINDOW_MS: int = 400` — Draws further apart than this are separate draws, not one riffle. It has to clear a full deal: `RIFFLE_MAX_STEPS` cards at the stagger above, plus the flight th…

State:
- L47 `settings: AudioSettings = null` — The player's mix. Replaced wholesale by `configure_storage_path`.
- L50 `bank: SoundBank = SoundBank.new()` — Moment id -> cue. An empty bank makes every play a silent no-op, which is how the system ships before the audio assets land.
- L54 `_instance: AudioManager`
- L55 `_music_a: AudioStreamPlayer`
- L56 `_music_b: AudioStreamPlayer`
- L57 `_music_live_is_a: bool = true`
- L58 `_music_tween: Tween`
- L59 `_sfx_pool: Array[AudioStreamPlayer] = []`
- L60 `_ui_pool: Array[AudioStreamPlayer] = []`
- L61 `_voice_pool: Array[AudioStreamPlayer] = []`
- L62 `_sfx_cursor: int = 0`
- L63 `_ui_cursor: int = 0`
- L64 `_voice_cursor: int = 0`
- L65 `_voice_owner: Dictionary = {}`
- L66 `_active_by_cue: Dictionary = {}`
- L67 `_last_played: Dictionary = {}`
- L68 `_riffle_count: int = 0`
- L69 `_riffle_last_ms: int = -1_000_000`
- L70 `_app_focused: bool = true`
- L71 `_rng: RandomNumberGenerator = RandomNumberGenerator.new()`

Public API:
- L101-102 `static instance() -> AudioManager` — The live manager, so a cue can be played from anywhere without threading a reference through every node. Null until a scene creates one.
- L108-111 `configure_storage_path(path: String) -> void` — Points this manager at a different settings file and reloads it. The UI snapshot runner and the test suite use it, so a run never writes over the developer's re…
- L115-117 `configure_bank(sound_bank: SoundBank) -> void` — Replaces the cue catalogue, so a designer can author sounds in the editor.
- L122-130 `apply_settings() -> void` — Pushes the current mix into the AudioServer. Mute is a flag rather than a volume of -inf, so a slider position survives being switched off.
- L137-152 `play_cue(id: StringName, pitch_scale: float = 1.0) -> void` — Plays one authored moment. A moment with no cue, a cue inside its cooldown, or a cue already at its polyphony cap is a silent no-op. `pitch_scale` rides on top…
- L156-167 `play_stream(stream: AudioStream, bus: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer` — Plays one stream straight away, for a caller that already holds the asset.
- L172-181 `play_music(stream: AudioStream, fade_sec: float = MUSIC_FADE_SEC) -> void` — Crossfades to a new soundtrack on the idle deck, so the outgoing track is still audible while the incoming one comes up.
- L185-190 `stop_music(fade_sec: float = MUSIC_STOP_SEC) -> void` — Fades the soundtrack out and stops it.
- L195-199 `set_app_focused(focused: bool) -> void` — Tells the mixer whether the game window has focus. Only "Mute When Unfocused" cares, and the mix is only re-applied when the answer actually changes.

Private:
- L75-82 `_ready`
- L85-87 `_exit_tree`
- L90-94 `_notification`
- L204-209 `_build_pools`
- L212-218 `_make_player`
- L221-225 `_make_pool`
- L228-233 `_next_player`
- L236-240 `_next_sfx_player`
- L243-247 `_next_ui_player`
- L250-254 `_next_voice_player`
- L257-258 `_may_play`
- L261-268 `_riffle_step`
- L271-279 `_schedule_cue`
- L282-290 `_cooldown_elapsed`
- L293-294 `_voice_available`
- L297-300 `_claim_voice`
- L303-313 `_release_voice`
- L316-321 `_active_count`
- L324-325 `_on_pool_player_finished`
- L328-334 `_crossfade`
- L337-339 `_kill_music_tween`
- L342-354 `_connect_event_bus`
- L359-360 `_on_card_played`
- L363-372 `_on_card_drawn`
- L375-376 `_on_card_discarded`
- L379-380 `_on_damage_dealt`
- L383-384 `_on_shield_gained`
- L387-388 `_on_shield_reduced`
- L391-392 `_on_unit_healed`
- L395-396 `_on_unit_died`
- L399-400 `_on_ultimate_cast`
- L403-404 `_on_turn_started`
- L407-408 `_on_wave_started`
- L411-412 `_on_game_over`

Uses: AudioCue, AudioSettings, BattleSpeedProfile, Card, SoundBank, Unit
Used by: GDTest/AudioSystemTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

