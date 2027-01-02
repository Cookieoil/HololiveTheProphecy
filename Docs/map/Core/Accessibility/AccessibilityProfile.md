<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Accessibility/AccessibilityProfile.gd` — `class_name AccessibilityProfile` extends `RefCounted`

`83` lines · [back to the map](../../../CODEBASE_MAP.md)

> The accessibility preferences currently in force, published as static state so a leaf widget (a card's deal tween, a unit's hit flash) can honour them without b…

Sections: Constants · Public Variables · Public Methods

Constants:
- L24 `NEAR_INSTANT: float = 0.01` — Short enough to read as instant, long enough that a tween still completes.

State:
- L31 `reduced_motion: bool = false` — Skips the motion a player can watch: the card deal and merge, every hover and row slide, the intent and HUD fades, the skill callout, the outline glow, and the…
- L34 `reduce_flashes: bool = false` — Suppresses the bright bursts: the hit and shield flashes, the auto-select highlight, the Moxie cast ripple and the death shatter's beam.
- L37 `high_contrast_text: bool = false` — Brightens the text a player has to read over art: the battle log, the top-bar tooltip, the skill callout and an enemy's intent badge.
- L39 `ui_scale: float = 1.0` — UI text and control scale, as a multiplier of the shipped layout.

Public API:
- L45-49 `static apply(settings: AccessibilitySettings) -> void` — Mirrors a record into the static fields. Called after every apply, so a preview and a saved change look the same to a widget.
- L53-57 `static reset() -> void` — Puts every flag back to the shipped behaviour.
- L68-71 `static motion_duration(full_seconds: float) -> float` — The duration an animation should use. A player who asked for reduced motion gets a near-zero duration rather than zero, so the tween still runs its callback and…
- L78-81 `static motion_delay(full_seconds: float) -> float` — The wait before an animation starts: a deal stagger, the beat between two parts of a cutscene. A reduced-motion player gets none of it, so a near-instant flight…

Uses: AccessibilitySettings, BattleSpeedProfile
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AccessibilitySettingsTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/BattleSceneSoakTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CanvasDropdownPlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/ConvertButtonTest.gd, GDTest/DebugMenuTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayRevertPlaytestTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/GameplaySettingsTest.gd, GDTest/HudIntroFadeTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/MoxieOrbHoverTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/SettingsViewportPlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TopBarHoverPopTest.gd, GDTest/UiLayoutResolutionTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/DisplayOptionBinding.gd, Scenes/BattleScene/HudIntroFade.gd, Scenes/BattleUnit/FloatingCombatText.gd, Scenes/BattleUnit/UnitHealthBar.gd, Scenes/BattleUnit/UnitHpReadout.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/CardAnimator.gd, Scenes/Cards/CardUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/BattleResultOverlay.gd, Scenes/HUD/BattleResultPrompt.gd, Scenes/HUD/ConvertButton.gd, Scenes/HUD/EndTurnButton.gd, Scenes/HUD/HoverPopCurve.gd, Scenes/HUD/HudTooltip.gd, Scenes/HUD/HudTooltipOverlay.gd, Scenes/HUD/HudValues.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd, Scenes/HUD/KeywordTooltipStack.gd, Scenes/HUD/MoxieOrbUI.gd, Scenes/HUD/OutlineGlow.gd, Scenes/HUD/PileViewerPopup.gd, Scenes/HUD/ResumeRunPrompt.gd, Scenes/HUD/SkillTooltipPopup.gd, Scenes/HUD/TelemetryConsentPopup.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorVitals.gd, Tools/PlaytestRunner.gd
Loads: —

