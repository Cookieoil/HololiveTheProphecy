<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipInspectionPlaytestTest.gd` — `class_name TooltipInspectionPlaytestTest` extends `GdUnitTestSuite`

`377` lines · [back to the map](../../CODEBASE_MAP.md)

> Drives the player's own route through the shipped scene for the skill callout: what opens it, what keeps it on screen while it is being read, and what puts it a…

Sections: Constants · Private Variables · Opening · Freezing · Keyword cards · Pinning · Card drag · Helpers

Constants:
- L17 `SCENE_PATH: String`
- L19 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L20 `MAX_WAIT_FRAMES: int = 900`
- L21 `SETTLE_FRAMES: int = 24`
- L24 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven and a headless run has no vsync, so the clock is run faster while the board is being set up.
- L26 `OFF_BOARD: Vector2 = Vector2(640.0, 400.0)` — Board space with no widget under it, so leaving a control is the only thing the move does.
- L28 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / bind / display files, so playing never overwrites a real answer.
- L29 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L30 `HOTKEY_PATH: String = "user://_playtest_hotkeys.json"`
- L31 `DISPLAY_DIR: String = "user://_playtest_display"`
- L34 `SWEEP_STEP: float = 7.0` — How far apart the pointer steps while it is walked across the callout looking for a link. Small enough that an 11 px glyph cannot be stepped over.
- L36 `GRACE: float = TooltipInspectionState.HOVER_GRACE_SEC` — The two windows this suite measures, copied once so every wait is a plain `float`.
- L37 `LONG_PRESS: float = TooltipInspectionState.LONG_PRESS_SEC`

State:
- L41 `_scene: BattleScene`
- L42 `_driver: UiInteractionDriver`

Public API:
- L46-48 `before_test() -> void`
- L51-58 `after_test() -> void`
- L65-87 `test_a_hovered_orb_opens_the_callout_and_lists_no_keyword() -> void` — A hovered orb opens the callout and lists nothing beside it. The terms are linked inside the prose now, so a card appears only for the one the player points at…
- L95-120 `test_travelling_into_the_callout_freezes_it() -> void` — The panel is read, not glimpsed. Crossing from the orb into the callout keeps it open, and it stays open for as long as the pointer rests inside - which is the…
- L132-170 `test_a_tapped_term_opens_only_its_own_card() -> void` — A linked term opens exactly the card that explains it, and only that one. The term is found by walking the pointer across the prose and reading what the callout…
- L178-210 `test_holding_the_board_pins_the_callout_until_a_tap_outside() -> void` — A finger has no hover, so a press held on the board pins the callout: it then survives the pointer leaving every surface, and a tap outside is what puts it - an…
- L216-239 `test_escape_dismisses_a_pinned_callout() -> void` — The same dismiss from a keyboard: Escape releases the pin, so a pad or a keyboard player is never left with a panel only a pointer can clear - and the key is sw…
- L246-275 `test_a_held_card_opens_a_callout_that_never_freezes() -> void` — A held card opens a callout that is read-only: the pointer is pinning the button, so the panel must never freeze and must never sit between the card and the all…

Private:
- L280-302 `_open`
- L305-309 `_dismiss_consent`
- L312-317 `_wait_for_player_action`
- L320-322 `_frames`
- L327-330 `_wait_seconds`
- L337-348 `_tap_a_term`
- L351-356 `_enemy_orb`
- L359-363 `_card_at`
- L366-374 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, CardUI, GameState, KeywordGlossary, KeywordTooltipStack, MoxieOrbUI, SkillPreviewFormatter, SkillTooltipPopup, TelemetryConsent, TooltipInspectionState, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

