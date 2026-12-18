<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AudioSystemTest.gd` — `class_name AudioSystemTest` extends `GdUnitTestSuite`

`751` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L100-111 `test_defaults_match_the_shipped_mix() -> void`
- L114-129 `test_volume_is_clamped_and_round_trips_through_percent() -> void`
- L132-136 `test_the_db_curve_is_perceptual_and_finite() -> void`
- L139-155 `test_mute_rules_cover_the_bus_the_switch_and_the_focus() -> void`
- L158-171 `test_a_snapshot_rolls_the_mix_back() -> void`
- L174-190 `test_the_record_survives_a_round_trip_and_a_corrupt_file_falls_back() -> void`
- L193-201 `test_restore_defaults_clears_every_override() -> void`
- L206-227 `test_a_cue_draws_its_variation_from_the_generator_it_is_given() -> void`
- L232-247 `test_the_manager_pushes_the_mix_into_the_audio_server() -> void`
- L250-264 `test_mute_all_and_unfocused_mute_reach_the_server() -> void`
- L267-273 `test_an_empty_bank_makes_every_play_a_silent_no_op() -> void`
- L276-286 `test_a_cue_plays_and_its_cooldown_throttles_a_burst() -> void`
- L289-298 `test_a_cue_never_exceeds_its_polyphony_cap() -> void`
- L301-313 `test_a_finished_voice_frees_its_slot() -> void`
- L316-326 `test_pools_are_built_on_the_right_buses() -> void`
- L329-336 `test_music_crossfades_between_two_decks() -> void`
- L365-384 `test_the_window_builds_one_row_per_bus() -> void`
- L389-397 `test_the_tab_has_no_duplicate_section_heading() -> void` — The tab is already titled "Sound", so the page must not print the same word again as a section heading.
- L400-423 `test_the_window_shows_the_mix_it_is_handed() -> void`
- L428-441 `test_a_refresh_never_echoes_back_as_a_change() -> void` — A refresh is the scene pushing state down, so it must never come back up as a player edit.
- L444-468 `test_a_slider_drag_asks_for_the_new_volume() -> void`
- L471-504 `test_the_mute_switches_and_restore_ask_for_their_change() -> void`
- L507-529 `test_the_window_centres_itself_and_stays_inside_the_viewport() -> void`
- L541-562 `test_apply_wears_an_outline_only_while_there_are_unsaved_changes() -> void` — The Apply button wears a thin outline only while there is something to save, so the player can see that a slider drag has not been committed yet.
- L567-589 `test_the_mute_button_swaps_its_icon_and_the_readout_turns_amber() -> void` — A mute toggle is a change too, and the channel's readout turns amber so a muted bus is obvious without reading the tooltip.
- L595-624 `test_the_shipped_bank_resolves_every_authored_cue() -> void` — The shipped bank is hand-authored data, so it is loaded and walked: a cue that points at a missing stream, or at a bus the layout does not have, would otherwise…
- L630-662 `test_apply_saves_and_cancel_reverts() -> void` — Apply is the save button: it closes the window and clears the unsaved marker. Cancel closes it too, and the X behaves exactly like Apply. The signal order is wh…
- L684-695 `test_the_top_bar_carries_a_settings_icon() -> void`
- L698-714 `test_the_icon_opens_the_window_and_cancel_puts_the_mix_back() -> void`
- L717-730 `test_okay_persists_the_mix_to_the_players_file() -> void`
- L733-749 `test_restore_defaults_refreshes_the_window() -> void`

Private:
- L40-47 `_remove_tree`
- L50-54 `_write_file`
- L57-65 `_make_stream`
- L68-75 `_make_cue`
- L78-83 `_make_manager`
- L86-90 `_make_popup`
- L93-96 `_opened_popup`
- L341-346 `_slider`
- L349-354 `_mute_button`
- L357-362 `_readout`
- L532-536 `_apply_border_width`
- L667-681 `_mount_scene`

Uses: AudioCue, AudioManager, AudioSettings, BattleScene, SettingsPopup, SoundBank, SoundTabView, TelemetrySchema
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Data/Audio/SoundBank.tres

