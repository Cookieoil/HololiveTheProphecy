<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EndTurnButtonTest.gd` — `class_name EndTurnButtonTest` extends `GdUnitTestSuite`

`349` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the End Turn plate (`Scenes/HUD/EndTurnButton.gd`): the square HUD chrome it wears, the warning ink of its hover, the glow it lights when the turn has no…

Sections: Constants · Private Variables · Harness · The plate's own chrome · The two states of a turn · The plate where a player now finds it

Constants:
- L12 `SCENE_PATH: String`
- L13 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"`
- L15 `RAIL_PATH: String` — The rail that occupies the right edge above the plate, and the path the plate was moved out of.
- L16 `OLD_BAR_PATH: String`
- L17 `PLATE_PATH: String = "HUD/EndTurnAnchor/EndTurnButton"`
- L20 `RIGHT_MARGIN_MAX: float = 40.0` — How far from the right edge the plate may stand, how much room it has to leave below itself for the next control in that corner, and the tallest a one-word bar…
- L21 `ROOM_BELOW_MIN: float = 80.0`
- L22 `MAX_HEIGHT: float = 60.0`
- L23 `TITLE_TEXT: String = "End Turn"`
- L24 `BODY_TEXT: String = "End your turn to start the enemy turn."`
- L26 `SEED: int = 424242` — A fixed seed, so the deal behind the plate is the same on every run.
- L27 `SETTLE_FRAMES: int = 24`
- L28 `MAX_WAIT_FRAMES: int = 1800`
- L30 `TIME_SCALE: float = 8.0` — The intro, the deal and the fades are animation-driven, and a headless run has no vsync.
- L32 `SCRATCH_DIR: String = "user://end_turn_button_test"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.

State:
- L36 `_scene: BattleScene = null`
- L37 `_driver: UiInteractionDriver = null`

Public API:
- L41-44 `before_test() -> void`
- L47-53 `after_test() -> void`
- L139-162 `test_the_plate_wears_the_hud_square_chrome() -> void` — One language, no second button: the plate is the keycap surface every other HUD control wears, with square corners and the palette's warning tone on the hover i…
- L167-181 `test_the_plate_wraps_its_own_word() -> void` — The bar is its own word and padding, never a fixed frame: it is exactly its content minimum, it never wraps to a second line, and a longer word makes it wider r…
- L186-197 `test_the_plate_keeps_the_engine_tooltip_out() -> void` — The plate names itself on hover, and the engine's own popup stays out of the way: an empty `_get_tooltip()` is what leaves `HudTooltipOverlay` as the only slab…
- L203-218 `test_the_plate_lights_only_when_no_actions_are_left_and_a_press_is_allowed() -> void` — Zero actions means ending the turn is the only move left, so the plate lights; a disabled plate never does, because there is nothing a press could do.
- L223-239 `test_the_plate_fades_out_and_comes_back_with_the_next_turn() -> void` — The plate arrives with the turn and leaves with the press that spends it, so the enemy phase has no button left to press and the next turn opens on a button tha…
- L243-249 `test_a_reduced_motion_player_skips_the_fade() -> void` — A reduced-motion player gets the plate on the next frame instead of watching it arrive.
- L253-257 `test_the_plate_takes_its_word_from_the_locale_catalog() -> void` — The plate is the source of its own text, so a language change has to reach it in place.
- L265-303 `test_the_plate_sits_at_the_bottom_right_of_the_hand() -> void` — The relocation itself: the bar no longer carries the button, and the plate in the hand's free corner is the one the scene drives. It hugs the right edge, stands…
- L308-313 `test_the_plate_reads_the_turns_action_count() -> void` — The action count the plate reads is the top bar's own, pushed through the scene's refresh rather than the plate polling the run.
- L318-330 `test_hovering_the_plate_opens_its_tooltip_on_the_board() -> void` — A real pointer on the plate opens the slab the board draws, with the two lines the plate promised - the hover text a player reads before spending the turn.
- L335-347 `test_pressing_the_plate_hands_the_turn_over_and_takes_it_off_screen() -> void` — The press still ends the turn from where the plate now stands: it leaves the screen while the enemy acts and fades back in with the player's next turn.

Private:
- L56-66 `_remove_tree`
- L69-71 `_frames`
- L74-77 `_make_plate`
- L80-100 `_open`
- L103-107 `_dismiss_consent`
- L110-115 `_wait_for_player_action`
- L118-122 `_wait_until_hidden`
- L125-133 `_texts`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, DebugMenuPopup, EndTurnButton, HotkeysTabView, HudTooltip, HudTooltipOverlay, RunSaveBinding, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

