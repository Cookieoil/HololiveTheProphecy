<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AudioSystemTest.gd` — `class_name AudioSystemTest` extends `GdUnitTestSuite`

`864` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L21 `POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"`

State:
- L23 `_temp_dir: String = ""`
- L24 `_settings_path: String = ""`

Public API:
- L27-28 `before() -> void`
- L31-33 `after() -> void`
- L36-38 `before_test() -> void`
- L120-131 `test_defaults_match_the_shipped_mix() -> void`
- L134-149 `test_volume_is_clamped_and_round_trips_through_percent() -> void`
- L152-156 `test_the_db_curve_is_perceptual_and_finite() -> void`
- L159-175 `test_mute_rules_cover_the_bus_the_switch_and_the_focus() -> void`
- L178-191 `test_a_snapshot_rolls_the_mix_back() -> void`
- L194-210 `test_the_record_survives_a_round_trip_and_a_corrupt_file_falls_back() -> void`
- L213-221 `test_restore_defaults_clears_every_override() -> void`
- L226-247 `test_a_cue_draws_its_variation_from_the_generator_it_is_given() -> void`
- L252-267 `test_the_manager_pushes_the_mix_into_the_audio_server() -> void`
- L270-284 `test_mute_all_and_unfocused_mute_reach_the_server() -> void`
- L287-293 `test_an_empty_bank_makes_every_play_a_silent_no_op() -> void`
- L296-306 `test_a_cue_plays_and_its_cooldown_throttles_a_burst() -> void`
- L309-318 `test_a_cue_never_exceeds_its_polyphony_cap() -> void`
- L324-341 `test_a_burst_of_draws_riffles_apart_and_steps_the_pitch() -> void` — A deal arrives as one burst of draws. The first plays at once, the rest are spaced by the deal's own stagger and each steps the pitch up, so a full hand sounds…
- L344-350 `test_the_riffle_pitch_stops_climbing_after_a_full_hand() -> void`
- L353-365 `test_a_finished_voice_frees_its_slot() -> void`
- L368-378 `test_pools_are_built_on_the_right_buses() -> void`
- L381-388 `test_music_crossfades_between_two_decks() -> void`
- L405-432 `test_teardown_stops_playing_cues_and_drops_their_streams() -> void` — Teardown stops live playback, detaches the EventBus and drops every stream reference: a headless quit while a cue is sounding otherwise leaks its Ogg playback o…
- L435-449 `test_teardown_cancels_scheduled_riffle_tweens() -> void`
- L478-497 `test_the_window_builds_one_row_per_bus() -> void`
- L502-510 `test_the_tab_has_no_duplicate_section_heading() -> void` — The tab is already titled "Sound", so the page must not print the same word again as a section heading.
- L513-536 `test_the_window_shows_the_mix_it_is_handed() -> void`
- L541-554 `test_a_refresh_never_echoes_back_as_a_change() -> void` — A refresh is the scene pushing state down, so it must never come back up as a player edit.
- L557-581 `test_a_slider_drag_asks_for_the_new_volume() -> void`
- L584-617 `test_the_mute_switches_and_restore_ask_for_their_change() -> void`
- L620-642 `test_the_window_centres_itself_and_stays_inside_the_viewport() -> void`
- L654-675 `test_apply_wears_an_outline_only_while_there_are_unsaved_changes() -> void` — The Apply button wears a thin outline only while there is something to save, so the player can see that a slider drag has not been committed yet.
- L680-702 `test_the_mute_button_swaps_its_icon_and_the_readout_turns_amber() -> void` — A mute toggle is a change too, and the channel's readout turns amber so a muted bus is obvious without reading the tooltip.
- L708-737 `test_the_shipped_bank_resolves_every_authored_cue() -> void` — The shipped bank is hand-authored data, so it is loaded and walked: a cue that points at a missing stream, or at a bus the layout does not have, would otherwise…
- L743-775 `test_apply_saves_and_cancel_reverts() -> void` — Apply is the save button: it closes the window and clears the unsaved marker. Cancel closes it too, and the X behaves exactly like Apply. The signal order is wh…
- L797-808 `test_the_top_bar_carries_a_settings_icon() -> void`
- L811-827 `test_the_icon_opens_the_window_and_cancel_puts_the_mix_back() -> void`
- L830-843 `test_okay_persists_the_mix_to_the_players_file() -> void`
- L846-862 `test_restore_defaults_refreshes_the_window() -> void`

Private:
- L41-48 `_remove_tree`
- L51-55 `_write_file`
- L58-66 `_make_stream`
- L69-76 `_make_cue`
- L80-94 `_make_riffle_cue`
- L97-102 `_make_manager`
- L105-110 `_make_popup`
- L113-116 `_opened_popup`
- L391-394 `_assert_player_stopped`
- L397-399 `_assert_pool_stopped`
- L454-459 `_slider`
- L462-467 `_mute_button`
- L470-475 `_readout`
- L645-649 `_apply_border_width`
- L780-794 `_mount_scene`

Uses: AudioCue, AudioManager, AudioSettings, BattleScene, SettingsPopup, SoundBank, SoundTabView, TelemetrySchema
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Data/Audio/SoundBank.tres, res://Scenes/HUD/SettingsPopup.tscn

