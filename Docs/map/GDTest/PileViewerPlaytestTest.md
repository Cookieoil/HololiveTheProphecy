<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PileViewerPlaytestTest.gd` — `class_name PileViewerPlaytestTest` extends `GdUnitTestSuite`

`411` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L27 `CENTRE_TOLERANCE: float = 1.5` — How far the two margins around the grid may differ before the list reads as lopsided.

State:
- L29 `_scene: BattleScene`
- L30 `_driver: UiInteractionDriver`

Public API:
- L33-35 `before_test() -> void`
- L38-45 `after_test() -> void`
- L113-131 `test_the_deck_stat_opens_the_draw_pile_and_escape_closes_it() -> void` — The Deck stat opens the draw pile, the list is the deck's own size, and Escape closes it again without leaking the press to the board behind the viewer.
- L136-156 `test_the_discard_tab_switches_the_page_and_the_close_button_shuts_it() -> void` — The viewer is modal, so the other pile is reached from its own tab strip; the close button is a real target the player can press.
- L161-183 `test_a_click_does_nothing_when_the_flag_is_off() -> void` — The flag is the kill switch: off for this run, the stat keeps its tooltip but a click on it does nothing at all and the pointer stays an arrow.
- L189-228 `test_hovering_a_stat_lifts_it_and_the_open_pile_keeps_it_lifted() -> void` — A stat that opens something has to say so before the click lands: a hovered stat lifts the way a Moxie orb does, the other stat stays flat, and the stat whose p…
- L249-274 `test_a_hovered_tile_lifts_and_settles_back() -> void` — A tile answers a hover the way a card in hand does - it grows about its own centre and draws over its neighbours - and it settles back down when the pointer lea…
- L279-307 `test_the_value_sort_button_reads_the_draw_pile_from_either_end() -> void` — The sort bar re-reads the page it sits on: choosing Value turns the draw pile around, and choosing it a second time turns it back.
- L312-341 `test_only_the_discard_page_offers_the_chronology() -> void` — The one fold the draw pile may never offer is the order it draws in, so its bar carries no Recent button; the discard pile's own chronology is exactly what a pl…
- L346-370 `test_the_grid_is_centred_in_its_page() -> void` — The list hangs from the middle of its page with the same slack on both sides, instead of sitting against the left edge with the rest of the width left empty.
- L375-409 `test_the_list_tiles_are_the_hand_card_face() -> void` — A tile in a list is the hand's own card face: the same frame, the same size, the same value line, the same stars and the same parity word, so a pile never draws…

Private:
- L48-56 `_remove_tree`
- L59-81 `_open`
- L84-88 `_dismiss_consent`
- L91-93 `_frames`
- L96-101 `_wait_for_player_action`
- L106-108 `_stat`
- L231-237 `_tile_ids`
- L240-244 `_card_ids`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, Card, CardFace, CardUI, GameState, PileSummary, PileViewerBinding, PileViewerPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

