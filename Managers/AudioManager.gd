class_name AudioManager
extends Node
## The one node that owns sound: it applies the player's mixer settings to the
## AudioServer, plays cues through fixed pools of players, and hooks the battle's
## EventBus so a hit, a heal or a victory makes a noise without any gameplay code
## knowing a mixer exists.
##
## BattleScene creates one, exactly like it creates GameManager. The settings
## model is pure (Core/Audio/AudioSettings.gd) and this node is the only part that
## touches AudioServer, which is what keeps the volume maths unit-testable.
##
## `AudioManager.instance()` reaches the live manager from anywhere, so a cue can
## be played without threading a reference through every node.

#region Constants
## Crossfade length when the soundtrack changes, and the shorter tail when it
## stops: long enough to hide the seam, short enough to feel responsive.
const MUSIC_FADE_SEC: float = 0.8
const MUSIC_STOP_SEC: float = 0.5
## Pool sizes. A skill resolves a whole round of hits on one frame, so the SFX
## pool has to be wider than the number of sounds a single skill can stack.
const SFX_POOL_SIZE: int = 12
const UI_POOL_SIZE: int = 4
const VOICE_POOL_SIZE: int = 2
## A music deck's own volume at full mix. The bus carries the player's setting, so
## the deck only ever carries the crossfade.
const MUSIC_FULL_DB: float = 0.0
## Audio variety is randomised, but never from the global RNG: a bare `randi()` in
## shipped code would break the replay promise GDTest/DeterminismTest.gd audits.
## One generator, seeded once, keeps a cue's variant sequence reproducible too.
const AUDIO_RNG_SEED: int = 20260101
## A deal arrives as one burst of `card_drawn` signals. The riffle spaces the
## plays by the deal's own stagger and lifts each one a little, so five cards
## sound like a deck being riffled instead of one sample stacked five times.
## SYNC: HandBar.DEAL_STAGGER, so the sound ticks with the deal it accompanies.
const RIFFLE_STAGGER_SEC: float = 0.075
const RIFFLE_PITCH_STEP: float = 0.035
const RIFFLE_MAX_STEPS: int = 6
## Draws further apart than this are separate riffles. It is the gap between two
## draws, not the deal's length, so it only has to outlast the widest one inside a
## deal - the stagger above, plus a frame or two of slack.
const RIFFLE_WINDOW_MS: int = 400
## Exit flush wait: one audio mix step plus a scheduling margin, capped so a stalled
## driver can never hang shutdown.
const EXIT_MIX_MARGIN_MS: int = 20
const EXIT_MIX_WAIT_MAX_MS: int = 500
#endregion

#region Public Variables
## The player's mix. Replaced wholesale by `configure_storage_path`.
var settings: AudioSettings = null
## Moment id -> cue. An empty bank makes every play a silent no-op, which is how
## the system ships before the audio assets land.
var bank: SoundBank = SoundBank.new()
#endregion

#region Private Variables
static var _instance: AudioManager
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_live_is_a: bool = true
var _music_tween: Tween
var _cue_tweens: Array[Tween] = []
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _voice_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _ui_cursor: int = 0
var _voice_cursor: int = 0
var _voice_owner: Dictionary = {}
var _active_by_cue: Dictionary = {}
var _last_played: Dictionary = {}
var _riffle_count: int = 0
var _riffle_last_ms: int = -1_000_000
var _app_focused: bool = true
var _connected: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
#endregion

#region Lifecycle Methods
func _ready() -> void:
	_instance = self
	_rng.seed = AUDIO_RNG_SEED
	if settings == null:
		settings = AudioSettings.new()
	_build_pools()
	apply_settings()
	_connect_event_bus()


func _exit_tree() -> void:
	_disconnect_event_bus()
	var had_playback: bool = _has_live_playback()
	stop_all()
	if had_playback:
		_wait_for_exit_mix()
	if _instance == self:
		_instance = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_app_focused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_app_focused(false)
#endregion


#region Public Methods
## The live manager, so a cue can be played from anywhere without threading a
## reference through every node. Null until a scene creates one.
static func instance() -> AudioManager:
	return _instance


## Points this manager at a different settings file and reloads it. The UI
## snapshot runner and the test suite use it, so a run never writes over the
## developer's real `user://` mix.
func configure_storage_path(path: String) -> void:
	settings = AudioSettings.new(path)
	if is_inside_tree():
		apply_settings()


## Replaces the cue catalogue, so a designer can author sounds in the editor.
func configure_bank(sound_bank: SoundBank) -> void:
	if sound_bank != null:
		bank = sound_bank


## Pushes the current mix into the AudioServer. Mute is a flag rather than a
## volume of -inf, so a slider position survives being switched off.
func apply_settings() -> void:
	if settings == null:
		return
	for bus: String in AudioSettings.ALL_BUSES:
		var index: int = AudioServer.get_bus_index(StringName(bus))
		if index < 0:
			continue
		AudioServer.set_bus_volume_db(index, AudioSettings.linear_to_bus_db(settings.get_volume(bus)))
		AudioServer.set_bus_mute(index, settings.is_effectively_muted(bus, _app_focused))


## Plays one authored moment. A moment with no cue, a cue inside its cooldown, or
## a cue already at its polyphony cap is a silent no-op. `pitch_scale` rides on
## top of the cue's own pitch range, for a caller that is stepping a run of
## sounds on purpose (the card riffle below).
func play_cue(id: StringName, pitch_scale: float = 1.0) -> void:
	var cue: AudioCue = bank.cue_for(id)
	if cue == null or not _may_play(id, cue):
		return
	var stream: AudioStream = cue.pick_stream(_rng)
	if stream == null:
		return
	var player: AudioStreamPlayer = _next_player(cue.bus)
	if player == null:
		return
	_claim_voice(player, id)
	player.stream = stream
	player.volume_db = cue.volume_db
	player.pitch_scale = cue.pick_pitch(_rng) * pitch_scale
	_last_played[id] = Time.get_ticks_msec()
	player.play()


## Plays one stream straight away, for a caller that already holds the asset.
func play_stream(stream: AudioStream, bus: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer:
	if stream == null:
		return null
	var player: AudioStreamPlayer = _next_player(bus)
	if player == null:
		return null
	_release_voice(player)
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()
	return player


## Crossfades to a new soundtrack on the idle deck, so the outgoing track is
## still audible while the incoming one comes up.
func play_music(stream: AudioStream, fade_sec: float = MUSIC_FADE_SEC) -> void:
	if stream == null:
		return
	var incoming: AudioStreamPlayer = _music_b if _music_live_is_a else _music_a
	var outgoing: AudioStreamPlayer = _music_a if _music_live_is_a else _music_b
	incoming.stream = stream
	incoming.volume_db = AudioSettings.SILENT_DB
	incoming.play()
	_crossfade(outgoing, incoming, fade_sec)
	_music_live_is_a = not _music_live_is_a


## Fades the soundtrack out and stops it.
func stop_music(fade_sec: float = MUSIC_STOP_SEC) -> void:
	var live: AudioStreamPlayer = _music_a if _music_live_is_a else _music_b
	_kill_music_tween()
	_music_tween = create_tween()
	_music_tween.tween_property(live, "volume_db", AudioSettings.SILENT_DB, fade_sec).from(MUSIC_FULL_DB)
	_music_tween.tween_callback(live.stop)


## Tells the mixer whether the game window has focus. Only "Mute When Unfocused"
## cares, and the mix is only re-applied when the answer actually changes.
func set_app_focused(focused: bool) -> void:
	if _app_focused == focused:
		return
	_app_focused = focused
	apply_settings()


## Stops every pooled player, clears its stream reference and cancels pending cue
## or crossfade tweens, so a tree teardown leaves no playback alive at exit.
func stop_all() -> void:
	_kill_music_tween()
	_kill_cue_tweens()
	_stop_player(_music_a)
	_stop_player(_music_b)
	for player: AudioStreamPlayer in _sfx_pool:
		_stop_player(player)
	for player: AudioStreamPlayer in _ui_pool:
		_stop_player(player)
	for player: AudioStreamPlayer in _voice_pool:
		_stop_player(player)
	_voice_owner.clear()
	_active_by_cue.clear()
#endregion


#region Private Methods
func _build_pools() -> void:
	_music_a = _make_player(AudioSettings.BUS_MUSIC, "MusicA")
	_music_b = _make_player(AudioSettings.BUS_MUSIC, "MusicB")
	_sfx_pool = _make_pool(AudioSettings.BUS_SFX, SFX_POOL_SIZE, "Sfx")
	_ui_pool = _make_pool(AudioSettings.BUS_UI, UI_POOL_SIZE, "Ui")
	_voice_pool = _make_pool(AudioSettings.BUS_VOICE, VOICE_POOL_SIZE, "Voice")


func _make_player(bus: String, player_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.bus = StringName(bus)
	player.finished.connect(_on_pool_player_finished.bind(player))
	add_child(player)
	return player


func _make_pool(bus: String, count: int, prefix: String) -> Array[AudioStreamPlayer]:
	var pool: Array[AudioStreamPlayer] = []
	for i: int in range(count):
		pool.append(_make_player(bus, "%s%d" % [prefix, i + 1]))
	return pool


func _next_player(bus: String) -> AudioStreamPlayer:
	if bus == AudioSettings.BUS_UI:
		return _next_ui_player()
	if bus == AudioSettings.BUS_VOICE:
		return _next_voice_player()
	return _next_sfx_player()


func _next_sfx_player() -> AudioStreamPlayer:
	if _sfx_pool.is_empty():
		return null
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	return _sfx_pool[_sfx_cursor]


func _next_ui_player() -> AudioStreamPlayer:
	if _ui_pool.is_empty():
		return null
	_ui_cursor = (_ui_cursor + 1) % _ui_pool.size()
	return _ui_pool[_ui_cursor]


func _next_voice_player() -> AudioStreamPlayer:
	if _voice_pool.is_empty():
		return null
	_voice_cursor = (_voice_cursor + 1) % _voice_pool.size()
	return _voice_pool[_voice_cursor]


func _may_play(id: StringName, cue: AudioCue) -> bool:
	return _cooldown_elapsed(id, cue) and _voice_available(id, cue)


func _riffle_step() -> int:
	var now: int = Time.get_ticks_msec()
	var step: int = 0
	if now - _riffle_last_ms <= RIFFLE_WINDOW_MS:
		step = mini(_riffle_count + 1, RIFFLE_MAX_STEPS)
	_riffle_count = step
	_riffle_last_ms = now
	return step


func _schedule_cue(id: StringName, delay_sec: float, pitch_scale: float) -> void:
	if bank.cue_for(id) == null:
		return
	if delay_sec <= 0.0 or not is_inside_tree():
		play_cue(id, pitch_scale)
		return
	var timer: Tween = create_tween()
	_cue_tweens.append(timer)
	timer.finished.connect(_on_cue_tween_finished.bind(timer))
	timer.tween_interval(delay_sec)
	timer.tween_callback(play_cue.bind(id, pitch_scale))


func _kill_cue_tweens() -> void:
	for timer: Tween in _cue_tweens:
		if timer != null and timer.is_valid():
			timer.kill()
	_cue_tweens.clear()


func _stop_player(player: AudioStreamPlayer) -> void:
	if not is_instance_valid(player):
		return
	player.stop()
	player.stream = null


func _has_live_playback() -> bool:
	if _player_has_playback(_music_a) or _player_has_playback(_music_b):
		return true
	return _pool_has_playback(_sfx_pool) or _pool_has_playback(_ui_pool) or _pool_has_playback(_voice_pool)


func _pool_has_playback(pool: Array[AudioStreamPlayer]) -> bool:
	for player: AudioStreamPlayer in pool:
		if _player_has_playback(player):
			return true
	return false


func _player_has_playback(player: AudioStreamPlayer) -> bool:
	return is_instance_valid(player) and player.has_stream_playback()


func _wait_for_exit_mix() -> void:
	# GODOT: 4.8 AudioServer::finish() only cleans mixed-out playbacks; wait for one mix after stop.
	var remaining_ms: float = maxf(AudioServer.get_time_to_next_mix(), 0.0) * 1000.0
	var wait_ms: int = mini(int(ceilf(remaining_ms)) + EXIT_MIX_MARGIN_MS, EXIT_MIX_WAIT_MAX_MS)
	OS.delay_msec(wait_ms)


func _cooldown_elapsed(id: StringName, cue: AudioCue) -> bool:
	if cue.min_interval_sec <= 0.0:
		return true
	var raw: Variant = _last_played.get(id)
	if not raw is int:
		return true
	var last: int = raw
	var elapsed: int = Time.get_ticks_msec() - last
	return elapsed >= int(cue.min_interval_sec * 1000.0)


func _voice_available(id: StringName, cue: AudioCue) -> bool:
	return _active_count(id) < cue.max_polyphony


func _claim_voice(player: AudioStreamPlayer, id: StringName) -> void:
	_release_voice(player)
	_voice_owner[player] = id
	_active_by_cue[id] = _active_count(id) + 1


func _release_voice(player: AudioStreamPlayer) -> void:
	var raw: Variant = _voice_owner.get(player)
	if not raw is StringName:
		return
	var id: StringName = raw
	_voice_owner.erase(player)
	var remaining: int = _active_count(id) - 1
	if remaining <= 0:
		_active_by_cue.erase(id)
	else:
		_active_by_cue[id] = remaining


func _active_count(id: StringName) -> int:
	var raw: Variant = _active_by_cue.get(id)
	if raw is int:
		var count: int = raw
		return count
	return 0


func _on_pool_player_finished(player: AudioStreamPlayer) -> void:
	_release_voice(player)


func _crossfade(outgoing: AudioStreamPlayer, incoming: AudioStreamPlayer, fade_sec: float) -> void:
	_kill_music_tween()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", MUSIC_FULL_DB, fade_sec).from(AudioSettings.SILENT_DB)
	_music_tween.tween_property(outgoing, "volume_db", AudioSettings.SILENT_DB, fade_sec)
	_music_tween.chain().tween_callback(outgoing.stop)


func _kill_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()


func _connect_event_bus() -> void:
	EventBus.card_played.connect(_on_card_played)
	EventBus.card_drawn.connect(_on_card_drawn)
	EventBus.card_discarded.connect(_on_card_discarded)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.shield_gained.connect(_on_shield_gained)
	EventBus.shield_reduced.connect(_on_shield_reduced)
	EventBus.unit_healed.connect(_on_unit_healed)
	EventBus.unit_died.connect(_on_unit_died)
	EventBus.ultimate_cast.connect(_on_ultimate_cast)
	EventBus.turn_started.connect(_on_turn_started)
	EventBus.wave_started.connect(_on_wave_started)
	EventBus.game_over.connect(_on_game_over)
	_connected = true


func _disconnect_event_bus() -> void:
	if not _connected:
		return
	_detach_signal(EventBus.card_played, _on_card_played)
	_detach_signal(EventBus.card_drawn, _on_card_drawn)
	_detach_signal(EventBus.card_discarded, _on_card_discarded)
	_detach_signal(EventBus.damage_dealt, _on_damage_dealt)
	_detach_signal(EventBus.shield_gained, _on_shield_gained)
	_detach_signal(EventBus.shield_reduced, _on_shield_reduced)
	_detach_signal(EventBus.unit_healed, _on_unit_healed)
	_detach_signal(EventBus.unit_died, _on_unit_died)
	_detach_signal(EventBus.ultimate_cast, _on_ultimate_cast)
	_detach_signal(EventBus.turn_started, _on_turn_started)
	_detach_signal(EventBus.wave_started, _on_wave_started)
	_detach_signal(EventBus.game_over, _on_game_over)
	_connected = false


func _detach_signal(sig: Signal, handler: Callable) -> void:
	if sig.is_connected(handler):
		sig.disconnect(handler)
#endregion


#region Signal Handlers
func _on_card_played(_card: Card, _ally: Unit) -> void:
	play_cue(SoundBank.CARD_PLAY)


func _on_card_drawn(_card: Card) -> void:
	var step: int = _riffle_step()
	if step <= 0:
		play_cue(SoundBank.CARD_DRAW)
		return
	_schedule_cue(
		SoundBank.CARD_DRAW,
		BattleSpeedProfile.scale_delay(RIFFLE_STAGGER_SEC * float(step)),
		1.0 + RIFFLE_PITCH_STEP * float(step)
	)


func _on_card_discarded(_card: Card) -> void:
	play_cue(SoundBank.CARD_DISCARD)


func _on_damage_dealt(_source: Unit, _target: Unit, _amount: int, _hp_lost: int) -> void:
	play_cue(SoundBank.DAMAGE_HIT)


func _on_shield_gained(_target: Unit, _amount: int) -> void:
	play_cue(SoundBank.SHIELD_GAIN)


func _on_shield_reduced(_target: Unit, _amount: int) -> void:
	play_cue(SoundBank.SHIELD_BREAK)


func _on_unit_healed(_target: Unit, _amount: int) -> void:
	play_cue(SoundBank.UNIT_HEAL)


func _on_unit_died(_target: Unit) -> void:
	play_cue(SoundBank.UNIT_DEATH)


func _on_ultimate_cast(_caster: Unit, _skill_name: String) -> void:
	play_cue(SoundBank.ULTIMATE_CAST)


func _on_turn_started(_turn_number: int) -> void:
	play_cue(SoundBank.TURN_START)


func _on_wave_started(_wave_index: int) -> void:
	play_cue(SoundBank.WAVE_START)


func _on_game_over(victory: bool) -> void:
	play_cue(SoundBank.VICTORY if victory else SoundBank.DEFEAT)


func _on_cue_tween_finished(timer: Tween) -> void:
	_cue_tweens.erase(timer)
#endregion
