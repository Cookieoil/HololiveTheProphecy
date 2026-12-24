<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/MergeDuringSkillPlaytestTest.gd` — `class_name MergeDuringSkillPlaytestTest` extends `GdUnitTestSuite`

`227` lines · [back to the map](../../CODEBASE_MAP.md)

> A merge the player drops while an ally's skill is playing has to reach the turn loop instead of vanishing: the hand holds it and the loop runs it the moment the…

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
- L44-75 `test_a_merge_dropped_while_an_ally_casts_runs_when_the_hand_returns() -> void` — The hand used to accept a merge and then drop it on the floor: the target lit its glow and the `action_decided` the drop fired had no coroutine parked on it whi…
- L80-116 `test_a_merge_dropped_during_a_target_prompt_is_refused() -> void` — The queue must never answer a prompt on the player's behalf: while a skill is asking which unit it lands on, a card dropped on another card is refused and the c…

Private:
- L119-136 `_open`
- L139-143 `_dismiss_consent`
- L146-152 `_remove_tree`
- L155-157 `_frames`
- L160-165 `_wait_until_awaiting`
- L168-173 `_wait_for_target_prompt`
- L176-186 `_answer_the_target_prompt`
- L189-195 `_click_living_enemies`
- L198-203 `_orb_for`
- L206-214 `_mergeable_pair`
- L217-225 `_card_ui_for`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, Card, CardUI, GameState, MoxieOrbUI, TelemetryConsent, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

