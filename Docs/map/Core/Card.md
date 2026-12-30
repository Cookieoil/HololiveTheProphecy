<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Card.gd` — `class_name Card` extends `RefCounted`

`91` lines · [back to the map](../../CODEBASE_MAP.md)

> One card in a deck. An instance is created and destroyed as cards merge, and a merge consumes two cards and produces one, so the total shrinks by one.

State:
- L6 `_next_id: int = 0`
- L8 `id: int = -1`
- L9 `base_value: int`
- L10 `current_value: int`
- L11 `is_merged: bool = false`
- L12 `is_double_merged: bool = false`
- L15 `value_buff: int = 0` — Cleared when the card is discarded; both are folded into the effective value.
- L16 `value_debuff: int = 0`

Public API:
- L19-20 `static reset_id_counter() -> void` — Restarts the id counter, so a freshly built deck numbers its cards from card#0.
- L25-26 `static advance_id_counter_past(highest_id: int) -> void` — Moves the id counter past `highest_id`, so a deck rebuilt from a snapshot cannot hand a fresh card an id one of the restored cards already owns.
- L30-36 `get_suffix() -> String` — A human-readable suffix for this card's merge state.
- L38-39 `format_value(value: int) -> String` — The value as a coloured BBCode string with this card's merge suffix.
- L48-53 `reset_to_base() -> void` — Restores this card to its pristine starting state (unmerged, original value).
- L55-56 `get_effective_value() -> int` — The value the game actually plays with, buffs and debuffs included, floored at 1.
- L60-61 `is_odd() -> bool` — True when the effective value is odd: the skill the card plays depends on it.
- L65-66 `costs_action() -> bool` — False for a double-merged card: playing it is free.
- L70-72 `clear_temp_buffs() -> void` — Drops the buff and debuff, e.g. when the card is discarded.

Private:
- L41-45 `_init`
- L75-90 `_to_string`

Uses: ColorUtils
Used by: Core/GameState.gd, Core/GameUI.gd, Core/Hooks/HookEvent.gd, Core/Hooks/ModifierQuery.gd, Core/PileSummary.gd, Core/Save/RunSaveSerializer.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleControllerPlaytestTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardDrawAnimationTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/CardMergeAnimationTest.gd, GDTest/CardTest.gd, GDTest/CardUITest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/GameStateMergeTest.gd, GDTest/HookPipelineTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/PileSummaryTest.gd, GDTest/PileViewerPlaytestTest.gd, GDTest/RunRngTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, GDTest/UiSnapshotTest.gd, Managers/AudioManager.gd, Managers/DebugCommandRunner.gd, Managers/EventBus.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/CardDrag.gd, Scenes/Cards/CardFace.gd, Scenes/Cards/CardUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/PileViewerPopup.gd, Skills/EffectBlock.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

