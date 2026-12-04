<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Gameplay/BattleSpeedProfile.gd` — `class_name BattleSpeedProfile` extends `RefCounted`

`75` lines · [back to the map](../../../CODEBASE_MAP.md)

> How fast the battle plays, published as static state so a leaf widget (a card's deal tween, a unit's Spine action, a hit countdown) can honour it without being…

Sections: Constants · Public Variables · Public Methods

Constants:
- L30 `FAST_SCALE: float = 2.0` — How much faster a Fast Mode run plays - 2.0 means every scaled duration and delay is halved.

State:
- L35 `fast_mode: bool = false` — Fast Mode is on: combat animations and the waits between them run at FAST_SCALE.

Public API:
- L41-42 `static apply(settings: GameplaySettings) -> void` — Mirrors a record into the static field. Called after every apply, so a preview and a saved change look the same to a widget.
- L46-47 `static set_fast_mode(enabled: bool) -> void` — Sets the switch directly, for the callers that hold a bool rather than a record.
- L51-52 `static reset() -> void` — Puts the pacing back to the shipped value.
- L56-59 `static speed_scale() -> float` — The multiplier a scaled duration is divided by: FAST_SCALE in Fast Mode, 1.0 otherwise.
- L64-68 `static scale_duration(full_seconds: float) -> float` — A shipped animation duration, shortened for Fast Mode. Never zero, so a tween still completes and every "when the animation finishes" listener still fires.
- L72-73 `static scale_delay(full_seconds: float) -> float` — A shipped delay or hold, shortened for Fast Mode. A zero stays zero.

Uses: GameplaySettings
Used by: Core/Accessibility/AccessibilityProfile.gd, GDTest/GameplaySettingsTest.gd, GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleUnit/SpinePortrait.gd, Scenes/Cards/HandBar.gd
Loads: —

