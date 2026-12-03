<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PileViewerPlaytestTest.gd` — `class_name PileViewerPlaytestTest` extends `GdUnitTestSuite`

`264` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route into the Deck / Discard pile viewer: mount the shipped scene, then click the two top-bar stats with real pointer input and press Es…

Constants:
- L11 `SCENE_PATH: String`
- L13 `SEED: int = 424242` — A fixed seed, so the dealt hand and the piles are the same on every run.
- L14 `MAX_WAIT_FRAMES: int = 900`
- L15 `SETTLE_FRAMES: int = 24`
- L18 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…
- L20 `CONSENT_PATH: String = "user://_pile_playtest_consent.json"` — Throwaway consent / mix / bind files, so a gate run never overwrites a real answer.
- L21 `AUDIO_PATH: String = "user://_pile_playtest_audio.json"`
- L22 `HOTKEY_PATH: String = "user://_pile_playtest_hotkeys.json"`
- L23 `CONTROLLER_PATH: String = "user://_pile_playtest_controller.json"`
- L24 `LANGUAGE_PATH: String = "user://_pile_playtest_language.json"`
- L25 `DISPLAY_DIR: String = "user://_pile_playtest_display"`

State:
- L27 `_scene: BattleScene`
- L28 `_driver: UiInteractionDriver`

Public API:
- L31-33 `before_test() -> void`
- L36-42 `after_test() -> void`
- L110-128 `test_the_deck_stat_opens_the_draw_pile_and_escape_closes_it() -> void` — The Deck stat opens the draw pile, the list is the deck's own size, and Escape closes it again without leaking the press to the board behind the viewer.
- L133-153 `test_the_discard_tab_switches_the_page_and_the_close_button_shuts_it() -> void` — The viewer is modal, so the other pile is reached from its own tab strip; the close button is a real target the player can press.
- L158-180 `test_a_click_does_nothing_when_the_flag_is_off() -> void` — The flag is the kill switch: off for this run, the stat keeps its tooltip but a click on it does nothing at all and the pointer stays an arrow.
- L186-222 `test_hovering_a_stat_lifts_it_and_the_open_pile_keeps_it_lifted() -> void` — A stat that opens something has to say so before the click lands: a hovered stat lifts the way a Moxie orb does, the other stat stays flat, and the stat whose p…
- L228-262 `test_the_list_tiles_are_the_hand_card_face() -> void` — A tile in a list is the hand's own card face: the same frame, the same size, the same value line, the same stars and the same parity word, so a pile never draws…

Private:
- L45-53 `_remove_tree`
- L56-78 `_open`
- L81-85 `_dismiss_consent`
- L88-90 `_frames`
- L93-98 `_wait_for_player_action`
- L103-105 `_stat`

Uses: AccessibilityProfile, BattleScene, Card, CardFace, CardUI, GameState, PileSummary, PileViewerBinding, PileViewerPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

