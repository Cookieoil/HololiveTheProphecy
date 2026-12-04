<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Card.gd` — `class_name Card` extends `RefCounted`

`86` lines · [back to the map](../../CODEBASE_MAP.md)

> One card in a deck. An instance is created and destroyed as cards merge, and a merge consumes two cards and produces one, so the total shrinks by one.

State:
- L7 `_next_id: int = 0`
- L9 `id: int = -1`
- L10 `base_value: int`
- L11 `current_value: int`
- L12 `is_merged: bool = false`
- L13 `is_double_merged: bool = false`
- L16 `value_buff: int = 0` — Cleared when the card is discarded; both are folded into the effective value.
- L17 `value_debuff: int = 0`

Public API:
- L20-21 `static reset_id_counter() -> void` — Restarts the id counter, so a freshly built deck numbers its cards from card#0.
- L25-31 `get_suffix() -> String` — A human-readable suffix for this card's merge state.
- L33-34 `format_value(value: int) -> String` — The value as a coloured BBCode string with this card's merge suffix.
- L43-48 `reset_to_base() -> void` — Restores this card to its pristine starting state (unmerged, original value).
- L50-51 `get_effective_value() -> int` — The value the game actually plays with, buffs and debuffs included, floored at 1.
- L55-56 `is_odd() -> bool` — True when the effective value is odd: the skill the card plays depends on it.
- L60-61 `costs_action() -> bool` — False for a double-merged card: playing it is free.
- L65-67 `clear_temp_buffs() -> void` — Drops the buff and debuff, e.g. when the card is discarded.

Private:
- L36-40 `_init`
- L70-85 `_to_string`

Uses: ColorUtils
Used by: Core/GameState.gd, Core/GameUI.gd, Core/PileSummary.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardTest.gd, GDTest/CardUITest.gd, GDTest/CombatDamagePreviewTest.gd, GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/GameStateMergeTest.gd, GDTest/PileSummaryTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunRngTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, GDTest/UiSnapshotTest.gd, GDTest/UnitHealthBarTest.gd, Managers/AudioManager.gd, Managers/DebugCommandRunner.gd, Managers/EventBus.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/CardDrag.gd, Scenes/Cards/CardFace.gd, Scenes/Cards/CardUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/DamagePreviewBinding.gd, Scenes/HUD/PileViewerPopup.gd, Skills/CombatDamagePreview.gd, Skills/EffectBlock.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

