<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Unit.gd` — `class_name Unit` extends `RefCounted`

`355` lines · [back to the map](../../CODEBASE_MAP.md)

> Runtime instance of a unit on the board. Mutable HP/Shield state. This is all just data

Sections: Signals · Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L7 `damaged(hp_lost: int, shield_lost: int)`
- L9 `hp_restored(amount: int)` — Fired when `heal()` actually restores HP, after the max-HP cap.
- L11 `shield_added(amount: int)` — Fired when `gain_shield()` actually grants shield.
- L13 `shield_removed(amount: int)` — Fired when `reduce_shield()` removes shield; a round-end `reset_shield()` stays silent.
- L14 `moxie_changed(current: int, maximum: int)`
- L16 `statuses_changed` — Fired whenever the status dictionary changes (applied / stacked / ticked / cleared).

Constants:
- L23 `COUNT_MODE_DURATION: String = "duration"` — The count modes and tick vocabulary a status definition in `statuses.json` may use. The definitions themselves live in `Core/StatusRegistry.gd`, so a status is…
- L24 `COUNT_MODE_STACKS: String = "stacks"`
- L25 `DEFAULT_COUNT_MODE: String = COUNT_MODE_STACKS`
- L26 `STATUS_REGENERATION: String = "regeneration"`
- L27 `STATUS_GLOOM: String = "gloom"`
- L28 `TICK_NONE: String = "none"`
- L29 `TICK_HEAL: String = "heal"`
- L30 `TICK_DAMAGE: String = "damage"`
- L31 `TICK_SCALE_FLAT: String = "flat"`
- L32 `TICK_SCALE_PER_STACK: String = "per_stack"`
- L33 `TICK_KINDS: PackedStringArray = [TICK_NONE, TICK_HEAL, TICK_DAMAGE]`
- L34 `TICK_SCALES: PackedStringArray = [TICK_SCALE_FLAT, TICK_SCALE_PER_STACK]`

State:
- L38 `data: UnitData`
- L39 `current_hp: int`
- L40 `max_hp: int`
- L41 `shield: int = 0`
- L42 `moxie: int = 0`
- L43 `max_moxie: int = 20`
- L44 `ult_used_this_turn: bool = false`
- L45 `value_modifier: int`
- L46 `slot_index: int = -1 ## Board position (0,1,2)`
- L47 `is_ally: bool = true`
- L52 `statuses: Dictionary = {}` — Active statuses: status_id (String) -> { "count": int, "count_mode": String, "is_debuff": bool }
- L54 `can_cast_ultimate: bool:`
- L61 `is_dead: bool:`
- L65 `missing_hp: int:`

Public API:
- L87-95 `gain_moxie(amount: int) -> int`
- L97-100 `consume_moxie() -> void`
- L107-112 `clear_moxie() -> void` — Empties the Moxie gauge and releases the once-per-turn Ultimate lock, without pretending an Ultimate was cast. Used when a unit dies and when the battle ends, s…
- L119-123 `set_moxie(value: int) -> void` — Tester/debug hook: forces the Moxie gauge to `value` and clears the once-per-turn Ultimate lock, so a tester can fire an Ultimate on demand instead of waiting f…
- L130-150 `take_damage(amount: int, ignore_shield: bool = false) -> int` — Absorbs via shield, then applies the remainder to HP. Emits `damaged` after both values have been updated so UnitUI can react (flinch + bar drop). Also fires wh…
- L152-158 `heal(amount: int) -> int` — Capped at max_hp. Returns actual HP restored.
- L159-169 `gain_shield(amount: int) -> int`
- L170-172 `reset_shield() -> void`
- L176-181 `reduce_shield(amount: int) -> int` — Directly reduce shield (e.g. Buff merged skill 1). Can't go below 0.
- L186-188 `deal_true_damage(amount: int) -> int` — Deal damage to HP directly, bypassing shields. Can't go below 0.
- L191-192 `apply_value_modifier(amount: int) -> void` — Modify the value based on the amount
- L195-196 `clear_value_modifier() -> void` — Reset the value modifer to 0
- L200-203 `raise_max_hp(new_max: int) -> void` — raise the unit max HP based on the new max HP
- L209-223 `apply_status(status_id: String, amount: int = 1) -> int` — Applies (or stacks) a status. Duration statuses add to their remaining rounds, stack statuses add to their stack count.
- L227-231 `get_status_count(status_id: String) -> int`
- L234-235 `has_status(status_id: String) -> bool`
- L239-243 `clear_statuses() -> void` — Removes every status (used when a unit dies so no badge lingers).
- L253-303 `tick_round_end_statuses() -> Array[Dictionary]` — Runs every active status once, at the end of a round. What a status does comes from its `StatusRegistry` entry (`tick_kind` / `tick_scale` / `tick_amount`), so…

Private:
- L75-83 `_init`
- L308-312 `_to_string`
- L315-316 `_normalize_status_id`
- L319-320 `_status_def`
- L323-326 `_def_int`
- L329-336 `_def_bool`
- L339-342 `_def_string`
- L345-349 `_entry_count`
- L352-353 `_coerce_int`

Uses: JsonCoerce, StatusRegistry, UnitData
Used by: Core/EnemyIntent.gd, Core/GameState.gd, Core/GameUI.gd, Core/Hooks/CombatModifier.gd, Core/Hooks/HookEvent.gd, Core/Hooks/HookPipeline.gd, Core/Hooks/ItemModifier.gd, Core/Hooks/ModifierQuery.gd, Core/Hooks/StatusModifierAdapter.gd, Core/Hooks/UnitValueModifier.gd, Core/Inventory/ItemDefinition.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, Core/Save/RunSaveSerializer.gd, Core/Stage/ImpactPolicy.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineTest.gd, GDTest/ImpactPolicyTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/KitProseFormatterTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/MoxieOrbHoverTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SkillCameraTargetsTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/StatusCatalogTest.gd, GDTest/StoneTextTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Managers/AudioManager.gd, Managers/DebugCommandRunner.gd, Managers/EventBus.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/BattleUnit/FloatingCombatText.gd, Scenes/BattleUnit/StatusIconCatalog.gd, Scenes/BattleUnit/UnitHealthBar.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/MoxieOrbUI.gd, Scenes/HUD/TooltipIconCatalog.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorVitals.gd, Scenes/HUD/UnitPortraitResolver.gd, Skills/EffectBlock.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

