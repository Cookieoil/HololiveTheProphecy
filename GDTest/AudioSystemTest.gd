class_name AudioSystemTest
extends GdUnitTestSuite
## Locks the audio system end to end:
##   - the settings model: defaults, clamping, the perceptual dB curve and the
##     three ways a bus can end up silent
##   - the JSON record: a round trip, a corrupt file, and a snapshot rollback
##   - the manager: the AudioServer follows the mix, and a cue respects its
##     cooldown and its polyphony cap
##   - the options window: one row per bus, no echo on refresh, and Okay / Cancel
##   - the battle scene: the Settings icon opens it and Cancel puts the mix back

const TEMP_ROOT: String = "user://audio_test"
const BUS_MASTER: String = AudioSettings.BUS_MASTER
const BUS_MUSIC: String = AudioSettings.BUS_MUSIC
const BUS_SFX: String = AudioSettings.BUS_SFX
const BUS_VOICE: String = AudioSettings.BUS_VOICE
const BUS_UI: String = AudioSettings.BUS_UI
const CUE_ID: StringName = &"test_cue"
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const BANK_PATH: String = "res://Data/Audio/SoundBank.tres"
const POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"

var _temp_dir: String = ""
var _settings_path: String = ""


func before() -> void:
	_temp_dir = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]


func after() -> void:
	_remove_tree(_temp_dir)
	_remove_tree(TEMP_ROOT)


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_temp_dir))
	_settings_path = "%s/audio_%s.json" % [_temp_dir, TelemetrySchema.new_id()]


func _remove_tree(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_file(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_temp_dir))
	var file: FileAccess = FileAccess.open(_settings_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _make_stream() -> AudioStream:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 44100
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(4410 * 2)
	wav.data = bytes
	return wav


func _make_cue(interval: float = 0.0, polyphony: int = 3) -> AudioCue:
	var cue := AudioCue.new()
	var streams: Array[AudioStream] = [_make_stream()]
	cue.streams = streams
	cue.bus = &"SFX"
	cue.min_interval_sec = interval
	cue.max_polyphony = polyphony
	return cue


# WHY: a real sample outlasts the riffle verdict, so the test never races its ending.
func _make_riffle_cue() -> AudioCue:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 44100
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(44100 * 2 * 4)
	wav.data = bytes
	var cue := AudioCue.new()
	var streams: Array[AudioStream] = [wav]
	cue.streams = streams
	cue.bus = &"SFX"
	cue.min_interval_sec = 0.0
	cue.max_polyphony = 8
	return cue


func _make_manager() -> AudioManager:
	var manager: AudioManager = AudioManager.new()
	manager.configure_storage_path(_settings_path)
	add_child(manager)
	auto_free(manager)
	return manager


func _make_popup() -> SettingsPopup:
	var packed: PackedScene = load(POPUP_SCENE_PATH) as PackedScene
	var popup: SettingsPopup = packed.instantiate() as SettingsPopup
	add_child(popup)
	auto_free(popup)
	return popup


func _opened_popup() -> SettingsPopup:
	var popup: SettingsPopup = _make_popup()
	popup.open_with(AudioSettings.new(_settings_path).to_dict())
	return popup


#region The settings model
func test_defaults_match_the_shipped_mix() -> void:
	var settings: AudioSettings = AudioSettings.new(_settings_path)
	assert_float(settings.get_volume(BUS_MASTER)).is_equal_approx(1.0, 0.0001)
	assert_float(settings.get_volume(BUS_MUSIC)).is_equal_approx(0.75, 0.0001)
	assert_int(settings.get_volume_percent(BUS_MUSIC)).is_equal(75)
	assert_bool(settings.mute_all).is_false()
	assert_bool(settings.mute_when_unfocused).is_false()
	for bus: String in AudioSettings.ALL_BUSES:
		assert_bool(settings.is_bus_muted(bus)).is_false()
	assert_int(AudioSettings.ALL_BUSES.size()).is_equal(5)
	assert_bool(AudioSettings.ALL_BUSES.has(BUS_VOICE)).is_true()
	assert_bool(AudioSettings.ALL_BUSES.has(BUS_UI)).is_true()


func test_volume_is_clamped_and_round_trips_through_percent() -> void:
	var settings: AudioSettings = AudioSettings.new(_settings_path)
	settings.set_volume(BUS_SFX, 2.5)
	assert_float(settings.get_volume(BUS_SFX)).is_equal_approx(1.0, 0.0001)
	settings.set_volume(BUS_SFX, -3.0)
	assert_float(settings.get_volume(BUS_SFX)).is_equal_approx(0.0, 0.0001)

	settings.set_volume_percent(BUS_SFX, 250)
	assert_int(settings.get_volume_percent(BUS_SFX)).is_equal(100)
	settings.set_volume_percent(BUS_SFX, -10)
	assert_int(settings.get_volume_percent(BUS_SFX)).is_equal(0)
	settings.set_volume_percent(BUS_SFX, 40)
	assert_float(settings.get_volume(BUS_SFX)).is_equal_approx(0.4, 0.0001)

	settings.set_volume("NotABus", 0.5)
	assert_float(settings.get_volume("NotABus")).is_equal_approx(1.0, 0.0001)


func test_the_db_curve_is_perceptual_and_finite() -> void:
	assert_float(AudioSettings.linear_to_bus_db(0.0)).is_equal_approx(AudioSettings.SILENT_DB, 0.001)
	assert_float(AudioSettings.linear_to_bus_db(1.0)).is_equal_approx(0.0, 0.001)
	assert_float(AudioSettings.linear_to_bus_db(0.5)).is_equal_approx(-6.0206, 0.001)
	assert_bool(AudioSettings.linear_to_bus_db(0.0) > -1000.0).is_true()


func test_mute_rules_cover_the_bus_the_switch_and_the_focus() -> void:
	var settings: AudioSettings = AudioSettings.new(_settings_path)
	assert_bool(settings.is_effectively_muted(BUS_MUSIC, true)).is_false()

	settings.set_bus_muted(BUS_MUSIC, true)
	assert_bool(settings.is_effectively_muted(BUS_MUSIC, true)).is_true()
	assert_bool(settings.is_effectively_muted(BUS_SFX, true)).is_false()
	assert_float(settings.effective_db(BUS_MUSIC, true)).is_equal_approx(AudioSettings.SILENT_DB, 0.001)
	settings.set_bus_muted(BUS_MUSIC, false)

	settings.mute_when_unfocused = true
	assert_bool(settings.is_effectively_muted(BUS_MUSIC, false)).is_true()
	assert_bool(settings.is_effectively_muted(BUS_MUSIC, true)).is_false()

	settings.mute_all = true
	assert_bool(settings.is_effectively_muted(BUS_MUSIC, true)).is_true()
	assert_float(settings.effective_db(BUS_MUSIC, true)).is_equal_approx(AudioSettings.SILENT_DB, 0.001)


func test_a_snapshot_rolls_the_mix_back() -> void:
	var settings: AudioSettings = AudioSettings.new(_settings_path)
	var snapshot: Dictionary = settings.to_dict()

	settings.set_volume_percent(BUS_MUSIC, 5)
	settings.set_bus_muted(BUS_VOICE, true)
	settings.mute_all = true
	settings.mute_when_unfocused = true

	settings.apply_dict(snapshot)
	assert_int(settings.get_volume_percent(BUS_MUSIC)).is_equal(75)
	assert_bool(settings.is_bus_muted(BUS_VOICE)).is_false()
	assert_bool(settings.mute_all).is_false()
	assert_bool(settings.mute_when_unfocused).is_false()


func test_the_record_survives_a_round_trip_and_a_corrupt_file_falls_back() -> void:
	var settings: AudioSettings = AudioSettings.new(_settings_path)
	settings.set_volume_percent(BUS_SFX, 33)
	settings.set_bus_muted(BUS_UI, true)
	settings.mute_all = true
	assert_bool(settings.save_to_path()).is_true()
	assert_bool(FileAccess.file_exists(_settings_path)).is_true()

	var reloaded: AudioSettings = AudioSettings.new(_settings_path)
	assert_int(reloaded.get_volume_percent(BUS_SFX)).is_equal(33)
	assert_bool(reloaded.is_bus_muted(BUS_UI)).is_true()
	assert_bool(reloaded.mute_all).is_true()

	_write_file("this is not json")
	var corrupt: AudioSettings = AudioSettings.new(_settings_path)
	assert_int(corrupt.get_volume_percent(BUS_SFX)).is_equal(80)
	assert_bool(corrupt.mute_all).is_false()


func test_restore_defaults_clears_every_override() -> void:
	var settings: AudioSettings = AudioSettings.new(_settings_path)
	settings.set_volume_percent(BUS_MASTER, 1)
	settings.set_bus_muted(BUS_MUSIC, true)
	settings.mute_all = true
	settings.restore_defaults()
	assert_int(settings.get_volume_percent(BUS_MASTER)).is_equal(100)
	assert_bool(settings.is_bus_muted(BUS_MUSIC)).is_false()
	assert_bool(settings.mute_all).is_false()
#endregion


#region The cue
func test_a_cue_draws_its_variation_from_the_generator_it_is_given() -> void:
	var cue := AudioCue.new()
	var streams: Array[AudioStream] = [_make_stream(), _make_stream(), _make_stream()]
	cue.streams = streams
	cue.pitch_min = 0.9
	cue.pitch_max = 1.1

	# DET: same seed -> same variant and pitch; keeps audio off the global RNG.
	var first := RandomNumberGenerator.new()
	first.seed = 7
	var second := RandomNumberGenerator.new()
	second.seed = 7
	assert_object(cue.pick_stream(first)).is_same(cue.pick_stream(second))
	assert_float(cue.pick_pitch(first)).is_equal_approx(cue.pick_pitch(second), 0.0001)

	var silent := AudioCue.new()
	assert_bool(silent.is_silent()).is_true()
	assert_object(silent.pick_stream(first)).is_null()
	var single := AudioCue.new()
	var one: Array[AudioStream] = [_make_stream()]
	single.streams = one
	assert_object(single.pick_stream(first)).is_same(one[0])
#endregion


#region The manager
func test_the_manager_pushes_the_mix_into_the_audio_server() -> void:
	var manager: AudioManager = _make_manager()
	manager.settings.set_volume_percent(BUS_MUSIC, 50)
	manager.settings.set_bus_muted(BUS_UI, true)
	manager.apply_settings()

	for bus: String in AudioSettings.ALL_BUSES:
		assert_bool(AudioServer.get_bus_index(StringName(bus)) >= 0).is_true()

	var music: int = AudioServer.get_bus_index(&"Music")
	assert_float(AudioServer.get_bus_volume_db(music)).is_equal_approx(-6.0206, 0.001)
	assert_bool(AudioServer.is_bus_mute(music)).is_false()

	var ui: int = AudioServer.get_bus_index(&"UI")
	assert_bool(AudioServer.is_bus_mute(ui)).is_true()
	assert_float(AudioServer.get_bus_volume_db(ui)).is_equal_approx(-2.4988, 0.01)


func test_mute_all_and_unfocused_mute_reach_the_server() -> void:
	var manager: AudioManager = _make_manager()
	var music: int = AudioServer.get_bus_index(&"Music")

	manager.settings.mute_all = true
	manager.apply_settings()
	assert_bool(AudioServer.is_bus_mute(music)).is_true()

	manager.settings.mute_all = false
	manager.settings.mute_when_unfocused = true
	manager.set_app_focused(false)
	assert_bool(AudioServer.is_bus_mute(music)).is_true()

	manager.set_app_focused(true)
	assert_bool(AudioServer.is_bus_mute(music)).is_false()


func test_an_empty_bank_makes_every_play_a_silent_no_op() -> void:
	var manager: AudioManager = _make_manager()
	assert_object(manager.bank).is_not_null()
	assert_bool(manager.bank.cue_for(SoundBank.DAMAGE_HIT) == null).is_true()
	manager.play_cue(SoundBank.DAMAGE_HIT)
	assert_bool(manager.play_stream(null, BUS_SFX) == null).is_true()
	assert_int(manager._active_count(CUE_ID)).is_equal(0)


func test_a_cue_plays_and_its_cooldown_throttles_a_burst() -> void:
	var manager: AudioManager = _make_manager()
	var bank := SoundBank.new()
	bank.cues = {CUE_ID: _make_cue(0.5, 4)}
	manager.configure_bank(bank)

	manager.play_cue(CUE_ID)
	assert_int(manager._active_count(CUE_ID)).is_equal(1)

	manager.play_cue(CUE_ID)
	assert_int(manager._active_count(CUE_ID)).is_equal(1)


func test_a_cue_never_exceeds_its_polyphony_cap() -> void:
	var manager: AudioManager = _make_manager()
	var bank := SoundBank.new()
	bank.cues = {CUE_ID: _make_cue(0.0, 2)}
	manager.configure_bank(bank)

	manager.play_cue(CUE_ID)
	manager.play_cue(CUE_ID)
	manager.play_cue(CUE_ID)
	assert_int(manager._active_count(CUE_ID)).is_equal(2)


## A deal arrives as one burst of draws. The first plays at once, the rest are
## spaced by the deal's own stagger and each steps the pitch up, so a full hand
## sounds like a deck being riffled rather than one sample stacked.
func test_a_burst_of_draws_riffles_apart_and_steps_the_pitch() -> void:
	var manager: AudioManager = _make_manager()
	var bank := SoundBank.new()
	bank.cues = {SoundBank.CARD_DRAW: _make_riffle_cue()}
	manager.configure_bank(bank)

	for i: int in 3:
		manager._on_card_drawn(null)
	assert_int(manager._active_count(SoundBank.CARD_DRAW)).is_equal(1)

	await await_millis(400)
	var stepped: Array[float] = []
	for player: AudioStreamPlayer in manager._sfx_pool:
		if player.pitch_scale > 1.0:
			stepped.append(player.pitch_scale)
	stepped.sort()
	assert_int(stepped.size()).is_equal(2)
	assert_float(stepped[1]).is_greater(stepped[0])


func test_the_riffle_pitch_stops_climbing_after_a_full_hand() -> void:
	var manager: AudioManager = _make_manager()
	assert_int(manager._riffle_step()).is_equal(0)
	assert_int(manager._riffle_step()).is_equal(1)
	for i: int in 10:
		manager._riffle_step()
	assert_int(manager._riffle_step()).is_equal(AudioManager.RIFFLE_MAX_STEPS)


func test_a_finished_voice_frees_its_slot() -> void:
	var manager: AudioManager = _make_manager()
	var bank := SoundBank.new()
	bank.cues = {CUE_ID: _make_cue(0.0, 1)}
	manager.configure_bank(bank)

	manager.play_cue(CUE_ID)
	assert_int(manager._active_count(CUE_ID)).is_equal(1)
	for player: AudioStreamPlayer in manager._sfx_pool:
		player.finished.emit()
	assert_int(manager._active_count(CUE_ID)).is_equal(0)
	manager.play_cue(CUE_ID)
	assert_int(manager._active_count(CUE_ID)).is_equal(1)


func test_pools_are_built_on_the_right_buses() -> void:
	var manager: AudioManager = _make_manager()
	assert_int(manager._sfx_pool.size()).is_equal(AudioManager.SFX_POOL_SIZE)
	assert_int(manager._ui_pool.size()).is_equal(AudioManager.UI_POOL_SIZE)
	assert_int(manager._voice_pool.size()).is_equal(AudioManager.VOICE_POOL_SIZE)
	assert_str(str(manager._music_a.bus)).is_equal(BUS_MUSIC)
	assert_str(str(manager._music_b.bus)).is_equal(BUS_MUSIC)
	assert_str(str(manager._sfx_pool[0].bus)).is_equal(BUS_SFX)
	assert_str(str(manager._ui_pool[0].bus)).is_equal(BUS_UI)
	assert_str(str(manager._voice_pool[0].bus)).is_equal(BUS_VOICE)
	assert_object(AudioManager.instance()).is_same(manager)


func test_music_crossfades_between_two_decks() -> void:
	var manager: AudioManager = _make_manager()
	manager.play_music(_make_stream())
	assert_bool(manager._music_live_is_a).is_false()
	assert_object(manager._music_b.stream).is_not_null()
	manager.play_music(_make_stream())
	assert_bool(manager._music_live_is_a).is_true()
	assert_object(manager._music_a.stream).is_not_null()


func _assert_player_stopped(player: AudioStreamPlayer) -> void:
	assert_bool(player.playing).is_false()
	assert_bool(player.has_stream_playback()).is_false()
	assert_bool(player.stream == null).is_true()


func _assert_pool_stopped(pool: Array[AudioStreamPlayer]) -> void:
	for player: AudioStreamPlayer in pool:
		_assert_player_stopped(player)


## Teardown stops live playback, detaches the EventBus and drops every stream
## reference: a headless quit while a cue is sounding otherwise leaks its Ogg
## playback objects at exit.
func test_teardown_stops_playing_cues_and_drops_their_streams() -> void:
	var manager: AudioManager = _make_manager()
	var bank: SoundBank = load(BANK_PATH) as SoundBank
	assert_object(bank).is_not_null()
	if bank == null:
		return
	manager.configure_bank(bank)
	var bgm: AudioCue = bank.cue_for(SoundBank.BATTLE_BGM)
	assert_object(bgm).is_not_null()
	if bgm == null:
		return
	assert_bool(EventBus.wave_started.is_connected(manager._on_wave_started)).is_true()
	manager.play_cue(SoundBank.WAVE_START)
	manager.play_cue(SoundBank.TURN_START)
	manager.play_music(bgm.pick_stream(manager._rng))
	assert_int(manager._active_count(SoundBank.WAVE_START)).is_equal(1)
	assert_int(manager._active_count(SoundBank.TURN_START)).is_equal(1)

	remove_child(manager)
	assert_object(AudioManager.instance()).is_null()
	assert_bool(EventBus.wave_started.is_connected(manager._on_wave_started)).is_false()
	assert_int(manager._active_count(SoundBank.WAVE_START)).is_equal(0)
	assert_int(manager._active_count(SoundBank.TURN_START)).is_equal(0)
	_assert_player_stopped(manager._music_a)
	_assert_player_stopped(manager._music_b)
	_assert_pool_stopped(manager._sfx_pool)
	_assert_pool_stopped(manager._ui_pool)
	_assert_pool_stopped(manager._voice_pool)


func test_teardown_cancels_scheduled_riffle_tweens() -> void:
	var manager: AudioManager = _make_manager()
	var bank := SoundBank.new()
	bank.cues = {SoundBank.CARD_DRAW: _make_riffle_cue()}
	manager.configure_bank(bank)
	for i: int in 3:
		manager._on_card_drawn(null)
	assert_int(manager._active_count(SoundBank.CARD_DRAW)).is_equal(1)

	remove_child(manager)
	assert_int(manager._active_count(SoundBank.CARD_DRAW)).is_equal(0)
	_assert_pool_stopped(manager._sfx_pool)
	await await_millis(400)
	assert_int(manager._active_count(SoundBank.CARD_DRAW)).is_equal(0)
	_assert_pool_stopped(manager._sfx_pool)
#endregion


#region The options window
func _slider(popup: SettingsPopup, bus: String) -> HSlider:
	var raw: Variant = popup.sound_view.sliders.get(bus)
	if raw is HSlider:
		var slider: HSlider = raw
		return slider
	return null


func _mute_button(popup: SettingsPopup, bus: String) -> Button:
	var raw: Variant = popup.sound_view.mute_buttons.get(bus)
	if raw is Button:
		var button: Button = raw
		return button
	return null


func _readout(popup: SettingsPopup, bus: String) -> Label:
	var raw: Variant = popup.sound_view.readouts.get(bus)
	if raw is Label:
		var label: Label = raw
		return label
	return null


func test_the_window_builds_one_row_per_bus() -> void:
	var popup: SettingsPopup = _make_popup()
	assert_int(popup.sound_view.sliders.size()).is_equal(AudioSettings.ALL_BUSES.size())
	assert_int(popup.sound_view.mute_buttons.size()).is_equal(AudioSettings.ALL_BUSES.size())
	assert_int(popup.sound_view.readouts.size()).is_equal(AudioSettings.ALL_BUSES.size())
	assert_bool(popup.show_tab(SoundTabView.TAB_TITLE)).is_true()
	assert_str(popup.current_tab_title()).is_equal(SoundTabView.TAB_TITLE)
	for bus: String in AudioSettings.ALL_BUSES:
		var slider: HSlider = _slider(popup, bus)
		assert_object(slider).is_not_null()
		if slider == null:
			continue
		assert_float(slider.max_value).is_equal_approx(100.0, 0.001)
		assert_float(slider.step).is_equal_approx(1.0, 0.001)
	assert_object(popup.sound_view.mute_all_box).is_not_null()
	assert_object(popup.sound_view.mute_unfocused_box).is_not_null()
	assert_object(popup.apply_button).is_not_null()
	assert_object(popup.cancel_button).is_not_null()
	assert_object(popup.restore_button).is_not_null()
	assert_object(popup.close_button).is_not_null()


## The tab is already titled "Sound", so the page must not print the same word
## again as a section heading.
func test_the_tab_has_no_duplicate_section_heading() -> void:
	var popup: SettingsPopup = _make_popup()
	var titles: Array[String] = []
	for node: Node in popup.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label != null:
			titles.append(label.text)
	assert_bool(titles.has(SoundTabView.TAB_TITLE)).is_false()
	assert_bool(titles.has("Master Volume")).is_true()


func test_the_window_shows_the_mix_it_is_handed() -> void:
	var popup: SettingsPopup = _make_popup()
	var settings: AudioSettings = AudioSettings.new(_settings_path)
	settings.set_volume_percent(BUS_MUSIC, 42)
	settings.set_bus_muted(BUS_SFX, true)
	settings.mute_all = true
	popup.open_with(settings.to_dict())

	assert_bool(popup.is_open()).is_true()
	var slider: HSlider = _slider(popup, BUS_MUSIC)
	assert_object(slider).is_not_null()
	if slider != null:
		assert_float(slider.value).is_equal_approx(42.0, 0.001)
	var readout: Label = _readout(popup, BUS_MUSIC)
	assert_object(readout).is_not_null()
	if readout != null:
		assert_str(readout.text).is_equal("42")
	var mute: Button = _mute_button(popup, BUS_SFX)
	assert_object(mute).is_not_null()
	if mute != null:
		assert_bool(mute.button_pressed).is_true()
		assert_bool(mute.icon == SoundTabView.MUTE_ICON).is_true()
		assert_str(mute.text).is_empty()
	assert_bool(popup.sound_view.mute_all_box.button_pressed).is_true()


## A refresh is the scene pushing state down, so it must never come back up as a
## player edit.
func test_a_refresh_never_echoes_back_as_a_change() -> void:
	var popup: SettingsPopup = _make_popup()
	var seen: Array[String] = []
	popup.volume_changed.connect(func(bus: String, _linear: float) -> void: seen.append(bus))
	popup.bus_mute_toggled.connect(func(bus: String, _muted: bool) -> void: seen.append(bus))
	popup.mute_all_toggled.connect(func(_muted: bool) -> void: seen.append("all"))

	var settings: AudioSettings = AudioSettings.new(_settings_path)
	settings.set_volume_percent(BUS_MUSIC, 10)
	settings.set_bus_muted(BUS_UI, true)
	settings.mute_all = true
	popup.refresh(settings.to_dict())

	assert_int(seen.size()).is_equal(0)


func test_a_slider_drag_asks_for_the_new_volume() -> void:
	var popup: SettingsPopup = _make_popup()
	var buses: Array[String] = []
	var volumes: Array[float] = []
	popup.volume_changed.connect(
		func(bus: String, linear: float) -> void:
			buses.append(bus)
			volumes.append(linear)
	)
	var slider: HSlider = _slider(popup, BUS_MUSIC)
	assert_object(slider).is_not_null()
	if slider == null:
		return
	slider.value = 25

	assert_int(buses.size()).is_equal(1)
	assert_int(volumes.size()).is_equal(1)
	if buses.is_empty() or volumes.is_empty():
		return
	assert_str(buses[0]).is_equal(BUS_MUSIC)
	assert_float(volumes[0]).is_equal_approx(0.25, 0.0001)
	var readout: Label = _readout(popup, BUS_MUSIC)
	assert_object(readout).is_not_null()
	if readout != null:
		assert_str(readout.text).is_equal("25")


func test_the_mute_switches_and_restore_ask_for_their_change() -> void:
	var popup: SettingsPopup = _make_popup()
	var mute_buses: Array[String] = []
	var mute_flags: Array[bool] = []
	var globals: Array[bool] = []
	var restores: Array[bool] = []
	popup.bus_mute_toggled.connect(
		func(bus: String, muted: bool) -> void:
			mute_buses.append(bus)
			mute_flags.append(muted)
	)
	popup.mute_all_toggled.connect(func(muted: bool) -> void: globals.append(muted))
	popup.mute_unfocused_toggled.connect(func(muted: bool) -> void: globals.append(muted))
	popup.restore_defaults_requested.connect(func() -> void: restores.append(true))

	var mute: Button = _mute_button(popup, BUS_VOICE)
	assert_object(mute).is_not_null()
	if mute == null:
		return
	mute.button_pressed = true
	assert_int(mute_buses.size()).is_equal(1)
	assert_int(mute_flags.size()).is_equal(1)
	if mute_buses.is_empty() or mute_flags.is_empty():
		return
	assert_str(mute_buses[0]).is_equal(BUS_VOICE)
	assert_bool(mute_flags[0]).is_true()
	assert_bool(mute.icon == SoundTabView.MUTE_ICON).is_true()

	popup.sound_view.mute_all_box.button_pressed = true
	popup.sound_view.mute_unfocused_box.button_pressed = true
	assert_int(globals.size()).is_equal(2)

	popup.restore_button.pressed.emit()
	assert_int(restores.size()).is_equal(1)


func test_the_window_centres_itself_and_stays_inside_the_viewport() -> void:
	var popup: SettingsPopup = _make_popup()
	var viewport_size: Vector2 = popup.get_viewport_rect().size
	assert_bool(viewport_size.x > 0.0 and viewport_size.y > 0.0).is_true()
	var centre := Vector2(
		popup.offset_left + popup.offset_right,
		popup.offset_top + popup.offset_bottom
	) * 0.5
	assert_float(centre.x).is_equal_approx(0.0, 0.001)
	assert_float(centre.y).is_equal_approx(0.0, 0.001)

	var start_left: float = popup.offset_left
	var start_top: float = popup.offset_top
	popup._move_by(Vector2(-40.0, 30.0))
	assert_float(popup.offset_left).is_equal_approx(start_left - 40.0, 0.001)
	assert_float(popup.offset_top).is_equal_approx(start_top + 30.0, 0.001)

	var origin := Vector2(popup.anchor_left * viewport_size.x, popup.anchor_top * viewport_size.y)
	var width: float = maxf(popup.size.x, popup.custom_minimum_size.x)
	var height: float = maxf(popup.size.y, popup.custom_minimum_size.y)
	popup._move_by(Vector2(100000.0, 100000.0))
	assert_float(popup.offset_left).is_equal_approx(viewport_size.x - width - origin.x, 0.5)
	assert_float(popup.offset_top).is_equal_approx(viewport_size.y - height - origin.y, 0.5)


func _apply_border_width(popup: SettingsPopup) -> int:
	var box: StyleBoxFlat = popup.apply_button.get_theme_stylebox("normal") as StyleBoxFlat
	if box == null:
		return -1
	return box.border_width_top


## The Apply button wears a thin outline only while there is something to save, so
## the player can see that a slider drag has not been committed yet.
func test_apply_wears_an_outline_only_while_there_are_unsaved_changes() -> void:
	var popup: SettingsPopup = _make_popup()
	popup.open_with(AudioSettings.new(_settings_path).to_dict())
	assert_bool(popup.is_dirty()).is_false()
	assert_int(_apply_border_width(popup)).is_equal(0)

	var slider: HSlider = _slider(popup, BUS_MUSIC)
	assert_object(slider).is_not_null()
	if slider == null:
		return
	slider.value = 20

	assert_bool(popup.is_dirty()).is_true()
	assert_int(_apply_border_width(popup)).is_equal(SettingsPopup.APPLY_OUTLINE_WIDTH)
	var box: StyleBoxFlat = popup.apply_button.get_theme_stylebox("normal") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box != null:
		assert_bool(box.border_color.is_equal_approx(SettingsPopup.APPLY_OUTLINE_COLOR)).is_true()

	popup.apply_button.pressed.emit()
	assert_bool(popup.is_dirty()).is_false()
	assert_int(_apply_border_width(popup)).is_equal(0)


## A mute toggle is a change too, and the channel's readout turns amber so a muted
## bus is obvious without reading the tooltip.
func test_the_mute_button_swaps_its_icon_and_the_readout_turns_amber() -> void:
	var popup: SettingsPopup = _make_popup()
	var mute: Button = _mute_button(popup, BUS_SFX)
	assert_object(mute).is_not_null()
	if mute == null:
		return
	assert_bool(mute.icon == SoundTabView.UNMUTE_ICON).is_true()
	assert_bool(mute.text.is_empty()).is_true()
	assert_bool(mute.expand_icon).is_true()

	mute.button_pressed = true
	assert_bool(mute.icon == SoundTabView.MUTE_ICON).is_true()
	assert_bool(mute.tooltip_text.contains("Unmute")).is_true()
	assert_bool(popup.is_dirty()).is_true()
	var readout: Label = _readout(popup, BUS_SFX)
	assert_object(readout).is_not_null()
	if readout != null:
		assert_bool(readout.get_theme_color("font_color").is_equal_approx(SoundTabView.MUTED_COLOR)).is_true()

	mute.button_pressed = false
	assert_bool(mute.icon == SoundTabView.UNMUTE_ICON).is_true()
	if readout != null:
		assert_bool(readout.get_theme_color("font_color").is_equal_approx(SoundTabView.READOUT_COLOR)).is_true()


## The shipped bank is hand-authored data, so it is loaded and walked: a cue that
## points at a missing stream, or at a bus the layout does not have, would
## otherwise only show up as silence in a real battle.
func test_the_shipped_bank_resolves_every_authored_cue() -> void:
	var bank: SoundBank = load(BANK_PATH) as SoundBank
	assert_object(bank).is_not_null()
	if bank == null:
		return
	assert_int(bank.cues.size()).is_greater(0)

	var checked: int = 0
	for raw: Variant in bank.cues.keys():
		var key: StringName = raw
		var cue: AudioCue = bank.cue_for(key)
		assert_object(cue).is_not_null()
		if cue != null:
			assert_bool(cue.streams.is_empty()).is_false()
			assert_bool(AudioSettings.ALL_BUSES.has(String(cue.bus))).is_true()
			for stream: AudioStream in cue.streams:
				assert_object(stream).is_not_null()
		checked += 1
	assert_int(checked).is_equal(bank.cues.size())

	var buses: Array[String] = []
	for raw: Variant in bank.cues.values():
		var cue: AudioCue = raw
		if cue != null and not buses.has(String(cue.bus)):
			buses.append(String(cue.bus))
	for bus: String in AudioSettings.ALL_BUSES:
		if bus == AudioSettings.BUS_MASTER:
			continue
		assert_bool(buses.has(bus)).is_true()
	assert_bool(buses.has(AudioSettings.BUS_MASTER)).is_false()


## Apply is the save button: it closes the window and clears the unsaved marker.
## Cancel closes it too, and the X behaves exactly like Apply. The signal order is
## what is asserted, so a stray extra emission cannot hide behind a count.
func test_apply_saves_and_cancel_reverts() -> void:
	var popup: SettingsPopup = _opened_popup()
	assert_bool(popup.is_open()).is_true()
	assert_bool(popup.is_dirty()).is_false()
	var signals: Array[String] = []
	popup.accepted.connect(func() -> void: signals.append("apply"))
	popup.cancelled.connect(func() -> void: signals.append("cancel"))

	var music: HSlider = _slider(popup, BUS_MUSIC)
	assert_object(music).is_not_null()
	if music == null:
		return
	music.value = 30
	assert_bool(popup.is_dirty()).is_true()
	popup.apply_button.pressed.emit()
	assert_int(signals.size()).is_equal(1)
	assert_str(signals[0]).is_equal("apply")
	assert_bool(popup.is_open()).is_false()
	assert_bool(popup.is_dirty()).is_false()

	popup.open_with(AudioSettings.new(_settings_path).to_dict())
	music.value = 60
	popup.cancel_button.pressed.emit()
	assert_int(signals.size()).is_equal(2)
	assert_str(signals[1]).is_equal("cancel")
	assert_bool(popup.is_open()).is_false()
	assert_bool(popup.is_dirty()).is_false()

	popup.open_with(AudioSettings.new(_settings_path).to_dict())
	popup.close_button.pressed.emit()
	assert_int(signals.size()).is_equal(3)
	assert_str(signals[2]).is_equal("apply")
	assert_bool(popup.is_open()).is_false()
#endregion


#region The battle scene wiring
func _mount_scene() -> BattleScene:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	assert_object(scene).is_not_null()
	if scene == null:
		return null
	scene.fixed_seed_override = 1337
	scene.audio_settings_path_override = _settings_path
	scene.language_settings_path_override = _settings_path.get_basename() + "_language.json"
	add_child(scene)
	auto_free(scene)
	return scene


func test_the_top_bar_carries_a_settings_icon() -> void:
	var scene: BattleScene = _mount_scene()
	if scene == null:
		return
	assert_object(scene.settings_button).is_not_null()
	assert_str(scene.settings_button.text).is_empty()
	assert_bool(scene.settings_button.icon != null).is_true()
	assert_bool(scene.settings_button.tooltip_text.contains("\n")).is_true()
	assert_object(scene.audio_manager).is_not_null()
	assert_object(scene.settings_popup).is_not_null()
	assert_bool(scene.settings_popup.is_open()).is_false()
	assert_int(scene.settings_layer.layer).is_greater(scene.debug_layer.layer)


func test_the_icon_opens_the_window_and_cancel_puts_the_mix_back() -> void:
	var scene: BattleScene = _mount_scene()
	if scene == null:
		return
	scene.open_settings()
	assert_bool(scene.settings_popup.is_open()).is_true()

	var music: HSlider = _slider(scene.settings_popup, BUS_MUSIC)
	assert_object(music).is_not_null()
	if music == null:
		return
	music.value = 5
	assert_int(scene.audio_manager.settings.get_volume_percent(BUS_MUSIC)).is_equal(5)

	scene.settings_popup.cancel()
	assert_bool(scene.settings_popup.is_open()).is_false()
	assert_int(scene.audio_manager.settings.get_volume_percent(BUS_MUSIC)).is_equal(75)


func test_okay_persists_the_mix_to_the_players_file() -> void:
	var scene: BattleScene = _mount_scene()
	if scene == null:
		return
	scene.open_settings()
	var sfx: HSlider = _slider(scene.settings_popup, BUS_SFX)
	assert_object(sfx).is_not_null()
	if sfx == null:
		return
	sfx.value = 12
	scene.settings_popup.accept()

	assert_bool(FileAccess.file_exists(_settings_path)).is_true()
	assert_int(AudioSettings.new(_settings_path).get_volume_percent(BUS_SFX)).is_equal(12)


func test_restore_defaults_refreshes_the_window() -> void:
	var scene: BattleScene = _mount_scene()
	if scene == null:
		return
	scene.open_settings()
	var master: HSlider = _slider(scene.settings_popup, BUS_MASTER)
	assert_object(master).is_not_null()
	if master == null:
		return
	master.value = 3
	scene.settings_popup.restore_button.pressed.emit()

	assert_int(scene.audio_manager.settings.get_volume_percent(BUS_MASTER)).is_equal(100)
	var shown: HSlider = _slider(scene.settings_popup, BUS_MASTER)
	assert_object(shown).is_not_null()
	if shown != null:
		assert_float(shown.value).is_equal_approx(100.0, 0.001)
#endregion
