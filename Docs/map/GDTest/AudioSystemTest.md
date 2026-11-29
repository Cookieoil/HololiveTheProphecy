<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AudioSystemTest.gd` — `class_name AudioSystemTest` extends `GdUnitTestSuite`

`622` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the audio system end to end: - the settings model: defaults, clamping, the perceptual dB curve and the three ways a bus can end up silent - the JSON recor…

Sections: The settings model · The cue · The manager · The options window · The battle scene wiring

Constants:
- L12 `TEMP_ROOT: String = "user://audio_test"`
- L13 `BUS_MASTER: String = AudioSettings.BUS_MASTER`
- L14 `BUS_MUSIC: String = AudioSettings.BUS_MUSIC`
- L15 `BUS_SFX: String = AudioSettings.BUS_SFX`
- L16 `BUS_VOICE: String = AudioSettings.BUS_VOICE`
- L17 `BUS_UI: String = AudioSettings.BUS_UI`
- L18 `CUE_ID: StringName = &"test_cue"`
- L19 `SCENE_PATH: String`

State:
- L21 `_temp_dir: String = ""`
- L22 `_settings_path: String = ""`

Public API:
- L25-26 `before() -> void`
- L29-31 `after() -> void`
- L34-36 `before_test() -> void`
- L95-106 `test_defaults_match_the_shipped_mix() -> void`
- L109-125 `test_volume_is_clamped_and_round_trips_through_percent() -> void`
- L128-134 `test_the_db_curve_is_perceptual_and_finite() -> void`
- L137-153 `test_mute_rules_cover_the_bus_the_switch_and_the_focus() -> void`
- L156-169 `test_a_snapshot_rolls_the_mix_back() -> void`
- L172-188 `test_the_record_survives_a_round_trip_and_a_corrupt_file_falls_back() -> void`
- L191-199 `test_restore_defaults_clears_every_override() -> void`
- L204-227 `test_a_cue_draws_its_variation_from_the_generator_it_is_given() -> void`
- L232-249 `test_the_manager_pushes_the_mix_into_the_audio_server() -> void`
- L252-266 `test_mute_all_and_unfocused_mute_reach_the_server() -> void`
- L269-275 `test_an_empty_bank_makes_every_play_a_silent_no_op() -> void`
- L278-289 `test_a_cue_plays_and_its_cooldown_throttles_a_burst() -> void`
- L292-301 `test_a_cue_never_exceeds_its_polyphony_cap() -> void`
- L304-317 `test_a_finished_voice_frees_its_slot() -> void`
- L320-330 `test_pools_are_built_on_the_right_buses() -> void`
- L333-340 `test_music_crossfades_between_two_decks() -> void`
- L369-388 `test_the_window_builds_one_row_per_bus() -> void`
- L391-413 `test_the_window_shows_the_mix_it_is_handed() -> void`
- L418-431 `test_a_refresh_never_echoes_back_as_a_change() -> void` — A refresh is the scene pushing state down, so it must never come back up as a player edit.
- L434-458 `test_a_slider_drag_asks_for_the_new_volume() -> void`
- L461-494 `test_the_mute_switches_and_restore_ask_for_their_change() -> void`
- L497-518 `test_okay_and_cancel_are_the_two_ways_out() -> void`
- L521-534 `test_the_window_centres_itself_and_stays_inside_the_viewport() -> void`
- L555-566 `test_the_top_bar_carries_a_settings_icon() -> void`
- L569-585 `test_the_icon_opens_the_window_and_cancel_puts_the_mix_back() -> void`
- L588-601 `test_okay_persists_the_mix_to_the_players_file() -> void`
- L604-620 `test_restore_defaults_refreshes_the_window() -> void`

Private:
- L39-46 `_remove_tree`
- L49-53 `_write_file`
- L58-66 `_make_stream`
- L69-76 `_make_cue`
- L79-84 `_make_manager`
- L87-91 `_make_popup`
- L345-350 `_slider`
- L353-358 `_mute_button`
- L361-366 `_readout`
- L539-552 `_mount_scene`

Uses: AudioCue, AudioManager, AudioSettings, BattleScene, SettingsPopup, SoundBank, TelemetrySchema
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

