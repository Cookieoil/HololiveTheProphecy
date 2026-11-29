<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleScenePlaytestTest.gd` — `class_name BattleScenePlaytestTest` extends `GdUnitTestSuite`

`727` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L27 `DISPLAY_DIR: String = "user://_playtest_display"`
- L32 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…

State:
- L34 `_scene: BattleScene`
- L35 `_driver: UiInteractionDriver`

Public API:
- L38-40 `before_test() -> void`
- L43-48 `after_test() -> void`
- L62-89 `test_player_moves_the_settings_window_and_cancels_its_edits() -> void`
- L92-131 `test_player_previews_the_display_pages_then_cancels_both() -> void`
- L134-158 `test_player_opens_moves_and_tabs_the_tester_palette() -> void`
- L161-183 `test_player_cancels_a_card_drag_then_merges_two_cards() -> void`
- L186-203 `test_player_plays_a_card_on_striker_and_answers_the_target_prompt() -> void`
- L206-221 `test_player_casts_an_ally_ultimate_by_clicking_its_orb() -> void`
- L224-258 `test_player_opens_the_hotkeys_page_and_rebinds_a_key() -> void`
- L261-286 `test_escape_drops_a_rebind_and_backspace_unbinds_a_slot() -> void`
- L289-319 `test_player_lights_a_quick_cast_bolt_on_the_hotkeys_page() -> void`
- L322-340 `test_player_selects_a_card_and_plays_it_by_keyboard() -> void`
- L343-356 `test_player_converts_and_ends_the_turn_by_keyboard() -> void`
- L359-374 `test_player_quick_casts_a_card_onto_the_hovered_ally() -> void`
- L382-412 `test_every_control_on_the_hotkeys_page_is_reachable_and_framed() -> void` — The page has to be reachable *and* look reachable: every keycap and every quick-cast chip hit-testable, the chip's glyph centred, its box framed on every state,…
- L417-440 `test_a_rebind_through_apply_ends_the_turn_on_the_new_key_only() -> void` — A rebind is only worth anything if it reaches the board: Apply, then the new key ends the turn and the old one does nothing at all.
- L445-467 `test_a_shifted_slot_key_merges_two_cards() -> void` — The chord a physical keyboard sends for `Shift+2` is `!` on key `2`; reading only the character made the merge work in a synthetic test and do nothing for a pla…
- L471-495 `test_turning_off_switch_on_press_makes_a_second_slot_merge() -> void` — The two option checkboxes have to change the keyboard, or they are decoration.
- L498-517 `test_the_indicator_option_decides_what_a_missed_quick_cast_does() -> void`
- L520-537 `test_escape_gives_back_a_held_card_before_it_opens_settings() -> void`
- L540-561 `test_a_ready_ultimate_previews_then_casts_on_the_second_press() -> void`

Private:
- L51-59 `_remove_tree`
- L564-583 `_open`
- L588-592 `_dismiss_consent`
- L595-597 `_frames`
- L600-605 `_wait_for_player_action`
- L608-614 `_wait_for_turn`
- L617-618 `_press_slot_key`
- L621-627 `_open_hotkeys_page`
- L630-645 `_answer_target_prompts_by_key`
- L648-653 `_music_slider`
- L656-659 `_tab_container`
- L662-666 `_tab_index`
- L669-673 `_card_ui`
- L676-684 `_card_ui_for`
- L687-695 `_mergeable_pair`
- L698-699 `_ally_control`
- L702-708 `_click_living_enemies`
- L711-717 `_enemy_fingerprint`
- L720-725 `_orb_for`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DebugMenuPopup, DisplayOptionBinding, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, MoxieOrbUI, SettingsPopup, TelemetryConsent, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

