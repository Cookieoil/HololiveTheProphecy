<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleScenePlaytestTest.gd` — `class_name BattleScenePlaytestTest` extends `GdUnitTestSuite`

`901` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L36 `FOCUS_HOPS: int = 12` — How many focus moves the keyboard test will make before it stops looking. Deliberately generous: it walks pages and Tab stops instead of hard-coding their count…

State:
- L38 `_scene: BattleScene`
- L39 `_driver: UiInteractionDriver`

Public API:
- L42-44 `before_test() -> void`
- L47-54 `after_test() -> void`
- L68-94 `test_player_moves_the_settings_window_and_cancels_its_edits() -> void`
- L97-135 `test_player_previews_the_display_pages_then_cancels_both() -> void`
- L142-188 `test_every_display_page_control_takes_a_real_click() -> void` — Every control on the display pages has to take a real click at its own coordinates, not merely be on screen: the row caption keeps the pointer instead of ignori…
- L196-232 `test_a_keyboard_drives_the_settings_window_to_the_accessibility_switch() -> void` — The pointer is only used for the icon that opens the window. Everything after that is Tab, Left/Right and Space, which is the only route a player without a mous…
- L235-259 `test_player_opens_moves_and_tabs_the_tester_palette() -> void`
- L262-284 `test_player_cancels_a_card_drag_then_merges_two_cards() -> void`
- L287-304 `test_player_plays_a_card_on_striker_and_answers_the_target_prompt() -> void`
- L307-322 `test_player_casts_an_ally_ultimate_by_clicking_its_orb() -> void`
- L325-358 `test_player_opens_the_hotkeys_page_and_rebinds_a_key() -> void`
- L361-385 `test_escape_drops_a_rebind_and_backspace_unbinds_a_slot() -> void`
- L388-421 `test_player_lights_a_quick_cast_bolt_on_the_hotkeys_page() -> void`
- L424-442 `test_player_selects_a_card_and_plays_it_by_keyboard() -> void`
- L445-458 `test_player_converts_and_ends_the_turn_by_keyboard() -> void`
- L461-476 `test_player_quick_casts_a_card_onto_the_hovered_ally() -> void`
- L488-526 `test_every_control_on_the_hotkeys_page_is_reachable_and_framed() -> void` — The page has to be reachable *and* look reachable: every keycap and every quick-cast chip hit-testable, the chip's glyph centred, its box framed on every state,…
- L531-554 `test_a_rebind_through_apply_ends_the_turn_on_the_new_key_only() -> void` — A rebind is only worth anything if it reaches the board: Apply, then the new key ends the turn and the old one does nothing at all.
- L559-581 `test_a_shifted_slot_key_merges_two_cards() -> void` — The chord a physical keyboard sends for `Shift+2` is `!` on key `2`; reading only the character made the merge work in a synthetic test and do nothing for a pla…
- L587-617 `test_turning_off_switch_on_press_makes_a_second_slot_merge() -> void` — The two option checkboxes have to change the keyboard, or they are decoration. They sit at the bottom of a page that is taller than the window, so the page is s…
- L620-639 `test_the_indicator_option_decides_what_a_missed_quick_cast_does() -> void`
- L642-660 `test_escape_gives_back_a_held_card_before_it_opens_settings() -> void`
- L663-684 `test_a_ready_ultimate_previews_then_casts_on_the_second_press() -> void`

Private:
- L57-65 `_remove_tree`
- L687-706 `_open`
- L710-714 `_dismiss_consent`
- L717-723 `_open_options`
- L726-728 `_frames`
- L731-734 `_focused`
- L737-743 `_press_until_tab`
- L746-752 `_tab_until`
- L755-760 `_wait_for_player_action`
- L763-769 `_wait_for_turn`
- L772-773 `_press_slot_key`
- L776-781 `_open_hotkeys_page`
- L784-799 `_answer_target_prompts_by_key`
- L802-807 `_music_slider`
- L810-813 `_tab_container`
- L816-823 `_tab_page`
- L826-833 `_audit_paths`
- L836-840 `_tab_index`
- L843-847 `_card_ui`
- L850-858 `_card_ui_for`
- L861-869 `_mergeable_pair`
- L872-873 `_ally_control`
- L876-882 `_click_living_enemies`
- L885-891 `_enemy_fingerprint`
- L894-899 `_orb_for`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, BattleSpeedProfile, Card, CardUI, DebugMenuPopup, DisplayOptionBinding, DisplayRevertDialog, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, MoxieOrbUI, SettingsPopup, SoundTabView, TelemetryConsent, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

