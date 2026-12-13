<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EndTurnButtonTest.gd` — `class_name EndTurnButtonTest` extends `GdUnitTestSuite`

`308` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the End Turn plate (`Scenes/HUD/EndTurnButton.gd`): the square HUD chrome it wears, the warning ink of its hover, the glow it lights when the turn has no…

Sections: Constants · Private Variables · Harness · The plate's own chrome · The two states of a turn · The plate where a player now finds it

Constants:
- L12 `SCENE_PATH: String`
- L13 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"`
- L15 `OLD_BAR_PATH: String` — The path the plate was moved out of, and the one it lives on now.
- L16 `PLATE_PATH: String = "HUD/EndTurnAnchor/EndTurnButton"`
- L17 `TITLE_TEXT: String = "End Turn"`
- L18 `BODY_TEXT: String = "End your turn to start the enemy turn."`
- L20 `SEED: int = 424242` — A fixed seed, so the deal behind the plate is the same on every run.
- L21 `SETTLE_FRAMES: int = 24`
- L22 `MAX_WAIT_FRAMES: int = 1800`
- L24 `TIME_SCALE: float = 8.0` — The intro, the deal and the fades are animation-driven, and a headless run has no vsync.
- L26 `SCRATCH_DIR: String = "user://end_turn_button_test"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.

State:
- L30 `_scene: BattleScene = null`
- L31 `_driver: UiInteractionDriver = null`

Public API:
- L35-38 `before_test() -> void`
- L41-47 `after_test() -> void`
- L133-156 `test_the_plate_wears_the_hud_square_chrome() -> void` — One language, no second button: the plate is the keycap surface every other HUD control wears, with square corners and the palette's warning tone on the hover i…
- L161-172 `test_the_plate_keeps_the_engine_tooltip_out() -> void` — The plate names itself on hover, and the engine's own popup stays out of the way: an empty `_get_tooltip()` is what leaves `HudTooltipOverlay` as the only slab…
- L178-193 `test_the_plate_lights_only_when_no_actions_are_left_and_a_press_is_allowed() -> void` — Zero actions means ending the turn is the only move left, so the plate lights; a disabled plate never does, because there is nothing a press could do.
- L198-214 `test_the_plate_fades_out_and_comes_back_with_the_next_turn() -> void` — The plate arrives with the turn and leaves with the press that spends it, so the enemy phase has no button left to press and the next turn opens on a button tha…
- L218-224 `test_a_reduced_motion_player_skips_the_fade() -> void` — A reduced-motion player gets the plate on the next frame instead of watching it arrive.
- L228-232 `test_the_plate_takes_its_word_from_the_locale_catalog() -> void` — The plate is the source of its own text, so a language change has to reach it in place.
- L240-262 `test_the_plate_sits_at_the_bottom_right_of_the_hand() -> void` — The relocation itself: the bar no longer carries the button, and the plate in the hand's free corner is the one the scene drives. It is square, in the right-bot…
- L267-272 `test_the_plate_reads_the_turns_action_count() -> void` — The action count the plate reads is the top bar's own, pushed through the scene's refresh rather than the plate polling the run.
- L277-289 `test_hovering_the_plate_opens_its_tooltip_on_the_board() -> void` — A real pointer on the plate opens the slab the board draws, with the two lines the plate promised - the hover text a player reads before spending the turn.
- L294-306 `test_pressing_the_plate_hands_the_turn_over_and_takes_it_off_screen() -> void` — The press still ends the turn from where the plate now stands: it leaves the screen while the enemy acts and fades back in with the player's next turn.

Private:
- L50-60 `_remove_tree`
- L63-65 `_frames`
- L68-71 `_make_plate`
- L74-94 `_open`
- L97-101 `_dismiss_consent`
- L104-109 `_wait_for_player_action`
- L112-116 `_wait_until_hidden`
- L119-127 `_texts`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, DebugMenuPopup, EndTurnButton, HotkeysTabView, HudTooltip, HudTooltipOverlay, RunSaveBinding, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

