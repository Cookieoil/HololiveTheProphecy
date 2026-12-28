<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/HudIntroFade.gd` — `class_name HudIntroFade` extends `RefCounted`

`104` lines · [back to the map](../../../CODEBASE_MAP.md)

> The battle chrome arriving with the run instead of blinking into place on the launch frame. `prepare()` hides the top bar, the card hand, the tester button and…

Sections: Signals · Constants · Private Variables · Public Methods · Private Methods

Signals:
- L18 `finished` — Emitted once the chrome stands at full alpha, whether it faded in or snapped there.

Constants:
- L23 `CHROME_PATHS: PackedStringArray = [` — The chrome that arrives with the run, resolved against the scene root.
- L32 `FADE_SECONDS: float = 0.45` — How long the chrome takes to arrive: long enough to read as a fade beside the unit intros and the opening deal, short enough to be over before the player reache…

State:
- L36 `_root: Node`
- L37 `_controls: Array[CanvasItem] = []`
- L38 `_tween: Tween`
- L39 `_alpha: float = 1.0`
- L40 `_started: bool = false`
- L41 `_done: bool = false`

Public API:
- L48-57 `prepare(root: Node) -> void` — Resolves the chrome under `root` and hides it for the launch frame. Called once from BattleScene._ready(), after the rails exist and the stage bound its own chr…
- L62-75 `play() -> void` — Fades the chrome in once, on the run's first state. A player who asked for reduced motion gets the shipped frame at once instead of a fade.
- L80-83 `wait_finished() -> void` — Waits until the chrome stands at full alpha, so a caller hands the board over on the frame the HUD has stopped moving. Returns at once when the fade has already…
- L87-88 `alpha() -> float` — The alpha the chrome was last given: 0.0 before the fade, 1.0 after it.

Private:
- L92-96 `_write`
- L99-102 `_finish`

Uses: AccessibilityProfile
Used by: GDTest/HudIntroFadeTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

