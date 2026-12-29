<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipInspectionPlaytestTest.gd` — `class_name TooltipInspectionPlaytestTest` extends `GdUnitTestSuite`

`546` lines · [back to the map](../../CODEBASE_MAP.md)

> Drives the player's own route through the shipped scene for the skill callout: what opens it, what keeps it on screen while it is being read, and what puts it a…

Sections: Constants · Private Variables · Opening · Freezing · Keyword cards · Pinning · Card drag · An ally's own kit · (+1 more)

Constants:
- L20 `SCENE_PATH: String`
- L22 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L23 `MAX_WAIT_FRAMES: int = 900`
- L24 `SETTLE_FRAMES: int = 24`
- L27 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven and a headless run has no vsync, so the clock is run faster while the board is being set up.
- L29 `OFF_BOARD: Vector2 = Vector2(640.0, 400.0)` — Board space with no widget under it, so leaving a control is the only thing the move does.
- L31 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / bind / display files, so playing never overwrites a real answer.
- L32 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L33 `HOTKEY_PATH: String = "user://_playtest_hotkeys.json"`
- L34 `DISPLAY_DIR: String = "user://_playtest_display"`
- L37 `SWEEP_STEP: float = 7.0` — How far apart the pointer steps while it is walked across the callout looking for a link. Small enough that an 11 px glyph cannot be stepped over.
- L39 `GRACE: float = TooltipInspectionState.HOVER_GRACE_SEC` — The two windows this suite measures, copied once so every wait is a plain `float`.
- L40 `LONG_PRESS: float = TooltipInspectionState.LONG_PRESS_SEC`

State:
- L44 `_scene: BattleScene`
- L45 `_driver: UiInteractionDriver`

Public API:
- L49-51 `before_test() -> void`
- L54-62 `after_test() -> void`
- L69-91 `test_a_hovered_orb_opens_the_callout_and_lists_no_keyword() -> void` — A hovered orb opens the callout and lists nothing beside it. The terms are linked inside the prose now, so a card appears only for the one the player points at…
- L97-121 `test_an_orb_callout_waits_out_its_capped_dwell() -> void` — The orb callout's own dwell: a pointer that passes before the capped wait never opens it, and a pointer that rests opens it once the cap (not the player's slowe…
- L128-151 `test_travelling_into_the_callout_freezes_it() -> void` — The panel is read, not glimpsed. Crossing from the orb into the callout keeps it open, and it stays open for as long as the pointer rests inside - which is the…
- L163-197 `test_a_tapped_term_opens_only_its_own_card() -> void` — A linked term opens exactly the card that explains it, and only that one. The term is found by walking the pointer across the prose and reading what the callout…
- L205-235 `test_holding_the_board_pins_the_callout_until_a_tap_outside() -> void` — A finger has no hover, so a press held on the board pins the callout: it then survives the pointer leaving every surface, and a tap outside is what puts it - an…
- L241-264 `test_escape_dismisses_a_pinned_callout() -> void` — The same dismiss from a keyboard: Escape releases the pin, so a pad or a keyboard player is never left with a panel only a pointer can clear - and the key is sw…
- L271-297 `test_a_held_card_opens_a_callout_that_never_freezes() -> void` — A held card opens a callout that is read-only: the pointer is pinning the button, so the panel must never freeze and must never sit between the card and the all…
- L305-341 `test_a_click_on_an_ally_opens_its_kit_and_a_passing_hover_opens_nothing() -> void` — An ally's two skills are only readable while a card is held over it, which is the hole this closes. They arrive on a click rather than under a passing pointer:…
- L347-371 `test_a_clicked_kit_survives_the_pointer_leaving_until_escape() -> void` — The pin is what makes the kit readable at all: the pointer has to leave the ally to reach the panel's own words, so a panel that closed on that walk would expla…
- L376-400 `test_escape_puts_a_tapped_terms_card_away_with_the_kit() -> void` — A tapped term pins its card - a finger has no hover to hold it - so Escape is the way out of one, and it has to take the card with the panel instead of leaving…
- L407-432 `test_the_pointer_feed_reports_the_words_and_the_move_off_them() -> void` — The release a card gets when a reader walks off the words rests on one thing the label cannot be asked for: its own report. So the pointer has to reach the stat…

Private:
- L437-461 `_open`
- L464-468 `_dismiss_consent`
- L471-476 `_wait_for_player_action`
- L479-481 `_frames`
- L484-487 `_wait_seconds`
- L490-495 `_body_rect`
- L498-509 `_tap_a_term`
- L512-517 `_first_ally`
- L520-525 `_enemy_orb`
- L528-532 `_card_at`
- L535-543 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, CardUI, GameState, HudTooltipOverlay, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, SkillPreviewFormatter, SkillTooltipPopup, TelemetryConsent, TooltipInspectionState, TooltipProfile, TooltipSettings, UiInteractionDriver, UnitInspectorBinding, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

