<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CombatPreviewAndGlossaryPlaytestTest.gd` — `class_name CombatPreviewAndGlossaryPlaytestTest` extends `GdUnitTestSuite`

`393` lines · [back to the map](../../CODEBASE_MAP.md)

> Drives the player's own route through the shipped scene for the two staged hovers: the keyword cards a skill callout chains into, and the damage a hover project…

Sections: Flag off · Card drag · Orb & intent hovers · Helpers

Constants:
- L17 `SCENE_PATH: String`
- L19 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L20 `MAX_WAIT_FRAMES: int = 900`
- L21 `SETTLE_FRAMES: int = 24`
- L24 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven and a headless run has no vsync, so the clock is run faster rather than waiting thousands of frames.
- L26 `OFF_BOARD: Vector2 = Vector2(640.0, 400.0)` — Board space with no widget under it, so leaving a control is the only thing the move does.
- L28 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / bind / display files, so playing never overwrites a real answer.
- L29 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L30 `HOTKEY_PATH: String = "user://_playtest_hotkeys.json"`
- L31 `DISPLAY_DIR: String = "user://_playtest_display"`

State:
- L33 `_scene: BattleScene`
- L34 `_driver: UiInteractionDriver`

Public API:
- L37-39 `before_test() -> void`
- L42-49 `after_test() -> void`
- L56-83 `test_with_the_flag_off_a_dragged_card_is_a_callout_alone() -> void` — Behind the control path the callout is all there is: no keyword stack, and no bar promises a number the game has not resolved. A preview leaking past its flag w…
- L92-138 `test_a_dragged_card_chains_its_keywords_and_projects_its_damage() -> void` — The whole feature in one gesture: the callout explains the skill, the glossary chains the terms it names beside it, and every enemy bar reads the loss the play…
- L143-161 `test_a_cancelled_drag_drops_the_projection() -> void` — A drag cancelled over empty board hands the card back and takes the projection with it, so nothing is left promising damage for a play that never happened.
- L166-189 `test_a_lethal_drag_marks_the_enemy_bar() -> void` — One HP left is a kill the hover has to name, because the player is deciding whether to spend the action. The lethal flag rides the same row the number comes fro…
- L196-221 `test_hovering_an_ultimate_orb_previews_it() -> void` — Hovering an ultimate orb is the other route into the same read: the callout chains the ultimate's keywords and the bars show what it would take off the other si…
- L226-248 `test_hovering_an_intent_previews_it_against_the_ally_row() -> void` — An enemy's rolled intent is readable on the boards it would hit, which is the read the whole turn is planned around.

Private:
- L253-275 `_open`
- L278-282 `_dismiss_consent`
- L285-290 `_wait_for_player_action`
- L293-295 `_frames`
- L298-302 `_card_at`
- L305-308 `_ally_at`
- L311-316 `_orb_for`
- L320-325 `_previewing`
- L328-336 `_preview_of`
- L341-355 `_plain_damage`
- L358-359 `_inside`
- L362-370 `_int_field`
- L373-378 `_bool_field`
- L381-389 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, Card, CardUI, DamagePreviewBinding, EffectBlock, GameState, KeywordTooltipStack, LethalPreviewBadge, MoxieOrbUI, SkillData, SkillEffect, SkillPreviewFormatter, SkillTooltipPopup, TelemetryConsent, UiInteractionDriver, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

