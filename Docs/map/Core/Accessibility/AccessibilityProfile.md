<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Accessibility/AccessibilityProfile.gd` — `class_name AccessibilityProfile` extends `RefCounted`

`57` lines · [back to the map](../../../CODEBASE_MAP.md)

> The accessibility preferences currently in force, published as static state so a leaf widget (a card's deal tween, a unit's hit flash) can honour them without b…

Sections: Constants · Public Variables · Public Methods

Constants:
- L17 `NEAR_INSTANT: float = 0.01` — Short enough to read as instant, long enough that a tween still completes.

State:
- L22 `reduced_motion: bool = false` — Skips the card-deal and merge glides for players who find the motion uncomfortable.
- L24 `reduce_flashes: bool = false` — Suppresses the bright hit and auto-select flashes for photosensitive players.
- L26 `high_contrast_text: bool = false` — Draws the battle log in a brighter, easier-to-read colour.
- L28 `ui_scale: float = 1.0` — UI text and control scale, as a multiplier of the shipped layout.

Public API:
- L34-38 `static apply(settings: AccessibilitySettings) -> void` — Mirrors a record into the static fields. Called after every apply, so a preview and a saved change look the same to a widget.
- L42-46 `static reset() -> void` — Puts every flag back to the shipped behaviour.
- L52-55 `static motion_duration(full_seconds: float) -> float` — The duration an animation should use. A player who asked for reduced motion gets a near-zero duration rather than zero, so the tween still runs its callback and…

Uses: AccessibilitySettings
Used by: GDTest/AccessibilitySettingsTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleUnit/UnitHealthBar.gd, Scenes/Cards/CardAnimator.gd, Scenes/Cards/HandBar.gd, Tools/PlaytestRunner.gd
Loads: —

