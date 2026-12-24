<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/MergeDuringSkillPlaytestTest.gd` — `class_name MergeDuringSkillPlaytestTest` extends `GdUnitTestSuite`

`230` lines · [back to the map](../../CODEBASE_MAP.md)

> A merge the player drops while an ally's skill or ultimate is playing has to happen on the spot, not be refused into the void and not wait for the board to come…

Constants:
- L10 `SCENE_PATH: String`
- L12 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L13 `MAX_WAIT_FRAMES: int = 900`
- L14 `SETTLE_FRAMES: int = 24`
- L17 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: running the clock faster is how gdUnit's own scene runner buys the…
- L19 `CONSENT_PATH: String = "user://_merge_skill_consent.json"` — Throwaway consent / mix / language files, so a case never overwrites a real answer.
- L20 `AUDIO_PATH: String = "user://_merge_skill_audio.json"`
- L21 `LANGUAGE_PATH: String = "user://_merge_skill_language.json"`
- L22 `DISPLAY_DIR: String = "user://_merge_skill_display"`

State:
- L24 `_scene: BattleScene`
- L25 `_driver: UiInteractionDriver`

Public API:
- L28-30 `before_test() -> void`
- L33-38 `after_test() -> void`
- L44-79 `test_a_merge_dropped_while_an_ally_casts_runs_while_the_cast_still_plays() -> void` — The cast has already resolved every effect it will ever apply, so the hand is free while the animation plays: a merge dropped there runs on the frame the card i…
- L84-119 `test_a_merge_dropped_during_a_target_prompt_is_refused() -> void` — The queue must never answer a prompt on the player's behalf: while a skill is asking which unit it lands on, a card dropped on another card is refused and the c…

Private:
- L122-139 `_open`
- L142-146 `_dismiss_consent`
- L149-155 `_remove_tree`
- L158-160 `_frames`
- L163-168 `_wait_until_awaiting`
- L171-176 `_wait_for_target_prompt`
- L179-189 `_answer_the_target_prompt`
- L192-198 `_click_living_enemies`
- L201-206 `_orb_for`
- L209-217 `_mergeable_pair`
- L220-228 `_card_ui_for`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, Card, CardUI, GameState, MoxieOrbUI, TelemetryConsent, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

