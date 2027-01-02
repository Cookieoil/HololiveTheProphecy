<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Gameplay/BattleSpeedProfile.gd` — `class_name BattleSpeedProfile` extends `RefCounted`

`59` lines · [back to the map](../../../CODEBASE_MAP.md)

> How fast the battle plays, published as static state so a leaf widget (a card's deal tween, a Spine action, a hit countdown) can honour it without being handed…

Sections: Public Variables · Public Methods

State:
- L18 `speed: float = GameplaySettings.DEFAULT_SPEED` — Battle Speed in force: every scaled duration and wait is divided by this. Always one of GameplaySettings.SPEEDS, and the shipped pace while nothing has applied…

Public API:
- L24-25 `static apply(settings: GameplaySettings) -> void` — Mirrors a record into the static field. Called after every apply, so a preview and a saved change look the same to a widget.
- L31-32 `static set_speed(value: float) -> void` — Sets a stop directly, for the callers that hold a number rather than a record. A value that is not a shipped stop snaps to one, so the battle can only ever play…
- L36-37 `static reset() -> void` — Puts the pacing back to the shipped value.
- L42-43 `static speed_scale() -> float` — The multiplier a scaled duration is divided by. Clamped to the shipped pace from below so a stray write can only ever shorten an animation, never stretch one.
- L48-52 `static scale_duration(full_seconds: float) -> float` — A shipped animation duration, shortened for the current stop. Never zero, so a tween still completes and every "when the animation finishes" listener still fire…
- L56-57 `static scale_delay(full_seconds: float) -> float` — A shipped delay or hold, shortened for the current stop. A zero stays zero.

Uses: GameplaySettings
Used by: Core/Accessibility/AccessibilityProfile.gd, GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AccessibilitySettingsTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleSceneSoakTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/ConvertButtonTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/GameplaySettingsTest.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/HudIntroFadeTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TopBarHoverPopTest.gd, GDTest/UiLayoutResolutionTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Managers/AudioManager.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleUnit/FloatingCombatText.gd, Scenes/BattleUnit/SpinePortrait.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/MoxieOrbUI.gd
Loads: —

