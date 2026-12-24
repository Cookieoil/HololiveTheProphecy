<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AudioSystemTest.gd` — `class_name AudioSystemTest` extends `GdUnitTestSuite`

`801` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L20 `BANK_PATH: String = "res://Data/Audio/SoundBank.tres"`

State:
- L22 `_temp_dir: String = ""`
- L23 `_settings_path: String = ""`

Public API:
- L26-27 `before() -> void`
- L30-32 `after() -> void`
- L35-37 `before_test() -> void`
- L118-129 `test_defaults_match_the_shipped_mix() -> void`
- L132-147 `test_volume_is_clamped_and_round_trips_through_percent() -> void`
- L150-154 `test_the_db_curve_is_perceptual_and_finite() -> void`
- L157-173 `test_mute_rules_cover_the_bus_the_switch_and_the_focus() -> void`
- L176-189 `test_a_snapshot_rolls_the_mix_back() -> void`
- L192-208 `test_the_record_survives_a_round_trip_and_a_corrupt_file_falls_back() -> void`
- L211-219 `test_restore_defaults_clears_every_override() -> void`
- L224-245 `test_a_cue_draws_its_variation_from_the_generator_it_is_given() -> void`
- L250-265 `test_the_manager_pushes_the_mix_into_the_audio_server() -> void`
- L268-282 `test_mute_all_and_unfocused_mute_reach_the_server() -> void`
- L285-291 `test_an_empty_bank_makes_every_play_a_silent_no_op() -> void`
- L294-304 `test_a_cue_plays_and_its_cooldown_throttles_a_burst() -> void`
- L307-316 `test_a_cue_never_exceeds_its_polyphony_cap() -> void`
- L322-339 `test_a_burst_of_draws_riffles_apart_and_steps_the_pitch() -> void` — A deal arrives as one burst of draws. The first plays at once, the rest are spaced by the deal's own stagger and each steps the pitch up, so a full hand sounds…
- L342-348 `test_the_riffle_pitch_stops_climbing_after_a_full_hand() -> void`
- L351-363 `test_a_finished_voice_frees_its_slot() -> void`
- L366-376 `test_pools_are_built_on_the_right_buses() -> void`
- L379-386 `test_music_crossfades_between_two_decks() -> void`
- L415-434 `test_the_window_builds_one_row_per_bus() -> void`
- L439-447 `test_the_tab_has_no_duplicate_section_heading() -> void` — The tab is already titled "Sound", so the page must not print the same word again as a section heading.
- L450-473 `test_the_window_shows_the_mix_it_is_handed() -> void`
- L478-491 `test_a_refresh_never_echoes_back_as_a_change() -> void` — A refresh is the scene pushing state down, so it must never come back up as a player edit.
- L494-518 `test_a_slider_drag_asks_for_the_new_volume() -> void`
- L521-554 `test_the_mute_switches_and_restore_ask_for_their_change() -> void`
- L557-579 `test_the_window_centres_itself_and_stays_inside_the_viewport() -> void`
- L591-612 `test_apply_wears_an_outline_only_while_there_are_unsaved_changes() -> void` — The Apply button wears a thin outline only while there is something to save, so the player can see that a slider drag has not been committed yet.
- L617-639 `test_the_mute_button_swaps_its_icon_and_the_readout_turns_amber() -> void` — A mute toggle is a change too, and the channel's readout turns amber so a muted bus is obvious without reading the tooltip.
- L645-674 `test_the_shipped_bank_resolves_every_authored_cue() -> void` — The shipped bank is hand-authored data, so it is loaded and walked: a cue that points at a missing stream, or at a bus the layout does not have, would otherwise…
- L680-712 `test_apply_saves_and_cancel_reverts() -> void` — Apply is the save button: it closes the window and clears the unsaved marker. Cancel closes it too, and the X behaves exactly like Apply. The signal order is wh…
- L734-745 `test_the_top_bar_carries_a_settings_icon() -> void`
- L748-764 `test_the_icon_opens_the_window_and_cancel_puts_the_mix_back() -> void`
- L767-780 `test_okay_persists_the_mix_to_the_players_file() -> void`
- L783-799 `test_restore_defaults_refreshes_the_window() -> void`

Private:
- L40-47 `_remove_tree`
- L50-54 `_write_file`
- L57-65 `_make_stream`
- L68-75 `_make_cue`
- L79-93 `_make_riffle_cue`
- L96-101 `_make_manager`
- L104-108 `_make_popup`
- L111-114 `_opened_popup`
- L391-396 `_slider`
- L399-404 `_mute_button`
- L407-412 `_readout`
- L582-586 `_apply_border_width`
- L717-731 `_mount_scene`

Uses: AudioCue, AudioManager, AudioSettings, BattleScene, SettingsPopup, SoundBank, SoundTabView, TelemetrySchema
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Data/Audio/SoundBank.tres

