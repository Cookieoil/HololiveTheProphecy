<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudIntroFadeTest.gd` — `class_name HudIntroFadeTest` extends `GdUnitTestSuite`

`107` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the opening fade (Scenes/BattleScene/HudIntroFade.gd): the chrome is hidden on the launch frame, stands at full alpha once the run's first state exists, a…

Sections: Constants · Lifecycle Methods · Helpers · The fade

Constants:
- L11 `EPSILON: float = 0.00001`
- L12 `TOP_BAR_PATH: String = "HUD/TopBar"`
- L13 `HAND_PATH: String = "HUD/HandBar"`
- L14 `RAIL_PATH: String`

Public API:
- L18-20 `after_test() -> void`
- L54-67 `test_the_chrome_is_hidden_at_launch_and_opaque_when_the_fade_finishes() -> void` — The launch frame draws no chrome, and the first state is handed over only once every bound control stands at full alpha - which is exactly the frame a player ma…
- L72-79 `test_a_run_without_the_flag_gets_the_shipped_frame_at_once() -> void` — The control path: with the flag off the chrome is back to the frame the scene shipped, and no caller is left waiting on a fade that will never run.
- L84-91 `test_a_reduced_motion_player_skips_the_fade() -> void` — A fade is motion, so the player who asked for reduced motion gets the opaque frame on the frame the state is shown rather than a shortened fade.
- L96-105 `test_a_later_state_leaves_the_chrome_to_the_stage() -> void` — Every later state calls `play()` again, and a cut may have stepped the chrome back by then: the fade owns the alpha only on its first run, so it must not drag t…

Private:
- L24-29 `_root`
- L32-42 `_leaf`
- L45-47 `_alpha`

Uses: AccessibilityProfile, BattleSpeedProfile, HudIntroFade
Used by: —
Loads: —

