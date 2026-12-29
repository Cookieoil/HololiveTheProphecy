<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EndTurnButtonTest.gd` — `class_name EndTurnButtonTest` extends `GdUnitTestSuite`

`370` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the End Turn plate (`Scenes/HUD/EndTurnButton.gd`): the square HUD chrome it wears, the warning ink of its hover, the glow it lights when the turn has no…

Sections: Constants · Private Variables · Harness · The plate's own chrome · The two states of a turn · The plate where a player now finds it

Constants:
- L12 `SCENE_PATH: String`
- L13 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"`
- L15 `RAIL_PATH: String` — The rail that occupies the right edge above the plate, and the path the plate was moved out of.
- L16 `TOP_BAR_PATH: String = "HUD/TopBar"`
- L17 `HAND_PATH: String = "HUD/HandBar"`
- L18 `OLD_BAR_PATH: String`
- L19 `PLATE_PATH: String = "HUD/EndTurnAnchor/EndTurnButton"`
- L24 `RIGHT_MARGIN_MAX: float = 56.0` — The plate is parked flush in the corner of `HUD/EndTurnAnchor`, whose own `offset_right` sets the gap from the screen edge (50 px). The cap keeps this check abo…
- L25 `ROOM_BELOW_MIN: float = 80.0`
- L26 `MAX_HEIGHT: float = 60.0`
- L27 `TITLE_TEXT: String = "End Turn"`
- L28 `BODY_TEXT: String = "End your turn to start the enemy turn."`
- L30 `SEED: int = 424242` — A fixed seed, so the deal behind the plate is the same on every run.
- L31 `SETTLE_FRAMES: int = 24`
- L32 `MAX_WAIT_FRAMES: int = 1800`
- L34 `TIME_SCALE: float = 8.0` — The intro, the deal and the fades are animation-driven, and a headless run has no vsync.
- L36 `SCRATCH_DIR: String = "user://end_turn_button_test"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.

State:
- L40 `_scene: BattleScene = null`
- L41 `_driver: UiInteractionDriver = null`

Public API:
- L45-48 `before_test() -> void`
- L51-57 `after_test() -> void`
- L143-166 `test_the_plate_wears_the_hud_square_chrome() -> void` — One language, no second button: the plate is the keycap surface every other HUD control wears, with square corners and the palette's warning tone on the hover i…
- L171-185 `test_the_plate_wraps_its_own_word() -> void` — The bar is its own word and padding, never a fixed frame: it is exactly its content minimum, it never wraps to a second line, and a longer word makes it wider r…
- L190-201 `test_the_plate_keeps_the_engine_tooltip_out() -> void` — The plate names itself on hover, and the engine's own popup stays out of the way: an empty `_get_tooltip()` is what leaves `HudTooltipOverlay` as the only slab…
- L207-222 `test_the_plate_lights_only_when_no_actions_are_left_and_a_press_is_allowed() -> void` — Zero actions means ending the turn is the only move left, so the plate lights; a disabled plate never does, because there is nothing a press could do.
- L227-243 `test_the_plate_fades_out_and_comes_back_with_the_next_turn() -> void` — The plate arrives with the turn and leaves with the press that spends it, so the enemy phase has no button left to press and the next turn opens on a button tha…
- L247-253 `test_a_reduced_motion_player_skips_the_fade() -> void` — A reduced-motion player gets the plate on the next frame instead of watching it arrive.
- L257-261 `test_the_plate_takes_its_word_from_the_locale_catalog() -> void` — The plate is the source of its own text, so a language change has to reach it in place.
- L269-307 `test_the_plate_sits_at_the_bottom_right_of_the_hand() -> void` — The relocation itself: the bar no longer carries the button, and the plate in the hand's free corner is the one the scene drives. It hugs the right edge, stands…
- L312-317 `test_the_plate_reads_the_turns_action_count() -> void` — The action count the plate reads is the top bar's own, pushed through the scene's refresh rather than the plate polling the run.
- L322-333 `test_hovering_the_plate_opens_no_slab_because_the_plate_names_itself() -> void` — The plate is one visible word, so it carries no slab: a pointer resting on it leaves the corner of the hand clear instead of covering the board with a copy of t…
- L338-350 `test_pressing_the_plate_hands_the_turn_over_and_takes_it_off_screen() -> void` — The press still ends the turn from where the plate now stands: it leaves the screen while the enemy acts and fades back in with the player's next turn.
- L356-368 `test_the_chrome_is_opaque_and_reachable_when_the_turn_is_handed_over() -> void` — The opening fade is over before the turn is handed over, so the bar and the hand stand opaque and a real pointer on the Settings icon still reaches it - a half-…

Private:
- L60-70 `_remove_tree`
- L73-75 `_frames`
- L78-81 `_make_plate`
- L84-104 `_open`
- L107-111 `_dismiss_consent`
- L114-119 `_wait_for_player_action`
- L122-126 `_wait_until_hidden`
- L129-137 `_texts`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, DebugMenuPopup, EndTurnButton, HotkeysTabView, HudTooltip, HudTooltipOverlay, RunSaveBinding, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

