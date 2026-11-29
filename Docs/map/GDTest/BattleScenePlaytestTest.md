<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleScenePlaytestTest.gd` — `class_name BattleScenePlaytestTest` extends `GdUnitTestSuite`

`669` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route through the battle scene: mount the shipped scene, then drive it the way a person does. Nothing here opens a panel through `open_me…

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L19 `MAX_WAIT_FRAMES: int = 900`
- L20 `SETTLE_FRAMES: int = 24`
- L22 `EMPTY_BOARD_POINT: Vector2 = Vector2(640.0, 300.0)` — Board space a card is dropped on to cancel its drag: nothing accepts a drop there.
- L24 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / bind files, so playing the game never overwrites a real answer.
- L25 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L26 `HOTKEY_PATH: String = "user://_playtest_hotkeys.json"`
- L31 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…

State:
- L33 `_scene: BattleScene`
- L34 `_driver: UiInteractionDriver`

Public API:
- L37-38 `before_test() -> void`
- L41-44 `after_test() -> void`
- L47-74 `test_player_moves_the_settings_window_and_cancels_its_edits() -> void`
- L77-101 `test_player_opens_moves_and_tabs_the_tester_palette() -> void`
- L104-126 `test_player_cancels_a_card_drag_then_merges_two_cards() -> void`
- L129-146 `test_player_plays_a_card_on_striker_and_answers_the_target_prompt() -> void`
- L149-164 `test_player_casts_an_ally_ultimate_by_clicking_its_orb() -> void`
- L167-201 `test_player_opens_the_hotkeys_page_and_rebinds_a_key() -> void`
- L204-229 `test_escape_drops_a_rebind_and_backspace_unbinds_a_slot() -> void`
- L232-262 `test_player_lights_a_quick_cast_bolt_on_the_hotkeys_page() -> void`
- L265-283 `test_player_selects_a_card_and_plays_it_by_keyboard() -> void`
- L286-299 `test_player_converts_and_ends_the_turn_by_keyboard() -> void`
- L302-317 `test_player_quick_casts_a_card_onto_the_hovered_ally() -> void`
- L325-355 `test_every_control_on_the_hotkeys_page_is_reachable_and_framed() -> void` — The page has to be reachable *and* look reachable: every keycap and every quick-cast chip hit-testable, the chip's glyph centred, its box framed on every state,…
- L360-383 `test_a_rebind_through_apply_ends_the_turn_on_the_new_key_only() -> void` — A rebind is only worth anything if it reaches the board: Apply, then the new key ends the turn and the old one does nothing at all.
- L388-410 `test_a_shifted_slot_key_merges_two_cards() -> void` — The chord a physical keyboard sends for `Shift+2` is `!` on key `2`; reading only the character made the merge work in a synthetic test and do nothing for a pla…
- L414-438 `test_turning_off_switch_on_press_makes_a_second_slot_merge() -> void` — The two option checkboxes have to change the keyboard, or they are decoration.
- L441-460 `test_the_indicator_option_decides_what_a_missed_quick_cast_does() -> void`
- L463-480 `test_escape_gives_back_a_held_card_before_it_opens_settings() -> void`
- L483-504 `test_a_ready_ultimate_previews_then_casts_on_the_second_press() -> void`

Private:
- L507-525 `_open`
- L530-534 `_dismiss_consent`
- L537-539 `_frames`
- L542-547 `_wait_for_player_action`
- L550-556 `_wait_for_turn`
- L559-560 `_press_slot_key`
- L563-569 `_open_hotkeys_page`
- L572-587 `_answer_target_prompts_by_key`
- L590-595 `_music_slider`
- L598-601 `_tab_container`
- L604-608 `_tab_index`
- L611-615 `_card_ui`
- L618-626 `_card_ui_for`
- L629-637 `_mergeable_pair`
- L640-641 `_ally_control`
- L644-650 `_click_living_enemies`
- L653-659 `_enemy_fingerprint`
- L662-667 `_orb_for`

Uses: AudioSettings, BattleScene, Card, CardUI, DebugMenuPopup, GameState, HotkeySettings, HotkeysTabView, MoxieOrbUI, SettingsPopup, TelemetryConsent, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

