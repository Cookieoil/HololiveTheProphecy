<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Unit.gd` — `class_name Unit` extends `RefCounted`

`399` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L25 `COUNT_MODE_DURATION: String = "duration"` — Known buff/debuff definitions keyed by the status id used in skills.json ("apply_status"). "count_mode": duration counts down each round then expires, stacks ac…
- L26 `COUNT_MODE_STACKS: String = "stacks"`
- L27 `DEFAULT_COUNT_MODE: String = COUNT_MODE_STACKS`
- L28 `STATUS_REGENERATION: String = "regeneration"`
- L29 `STATUS_GLOOM: String = "gloom"`
- L30 `REGENERATION_HEAL_PER_TICK: int = 3`
- L31 `GLOOM_DAMAGE_PER_STACK: int = 1`
- L33 `TICK_NONE: String = "none"` — Tick kinds. TICK_NONE is the default, so a counter-only status needs no key.
- L34 `TICK_HEAL: String = "heal"`
- L35 `TICK_DAMAGE: String = "damage"`
- L37 `TICK_SCALE_FLAT: String = "flat"` — How a tick's amount scales: once per round, or once per stack held.
- L38 `TICK_SCALE_PER_STACK: String = "per_stack"`
- L40 `TICK_KINDS: PackedStringArray = [TICK_NONE, TICK_HEAL, TICK_DAMAGE]` — Every value `tick_kind` and `tick_scale` may take, so a test can hold the table to it.
- L41 `TICK_SCALES: PackedStringArray = [TICK_SCALE_FLAT, TICK_SCALE_PER_STACK]`
- L42 `STATUS_DEFS: Dictionary = {`

State:
- L61 `data: UnitData`
- L62 `current_hp: int`
- L63 `max_hp: int`
- L64 `shield: int = 0`
- L65 `moxie: int = 0`
- L66 `max_moxie: int = 20`
- L67 `ult_used_this_turn: bool = false`
- L68 `value_modifier: int`
- L69 `slot_index: int = -1 ## Board position (0,1,2)`
- L70 `is_ally: bool = true`
- L75 `statuses: Dictionary = {}` — Active statuses: status_id (String) -> { "count": int, "count_mode": String, "is_debuff": bool }
- L77 `can_cast_ultimate: bool:`
- L84 `is_dead: bool:`
- L88 `missing_hp: int:`

Public API:
- L110-118 `gain_moxie(amount: int) -> int`
- L120-123 `consume_moxie() -> void`
- L130-135 `clear_moxie() -> void` — Empties the Moxie gauge and releases the once-per-turn Ultimate lock, without pretending an Ultimate was cast. Used when a unit dies and when the battle ends, s…
- L142-146 `set_moxie(value: int) -> void` — Tester/debug hook: forces the Moxie gauge to `value` and clears the once-per-turn Ultimate lock, so a tester can fire an Ultimate on demand instead of waiting f…
- L153-173 `take_damage(amount: int, ignore_shield: bool = false) -> int` — Absorbs via shield, then applies the remainder to HP. Emits `damaged` after both values have been updated so UnitUI can react (flinch + bar drop). Also fires wh…
- L175-181 `heal(amount: int) -> int` — Capped at max_hp. Returns actual HP restored.
- L182-192 `gain_shield(amount: int) -> int`
- L193-195 `reset_shield() -> void`
- L199-204 `reduce_shield(amount: int) -> int` — Directly reduce shield (e.g. Buff merged skill 1). Can't go below 0.
- L209-211 `deal_true_damage(amount: int) -> int` — Deal damage to HP directly, bypassing shields. Can't go below 0.
- L214-215 `apply_value_modifier(amount: int) -> void` — Modify the value based on the amount
- L218-219 `clear_value_modifier() -> void` — Reset the value modifer to 0
- L223-226 `raise_max_hp(new_max: int) -> void` — raise the unit max HP based on the new max HP
- L232-246 `apply_status(status_id: String, amount: int = 1) -> int` — Applies (or stacks) a status. Duration statuses add to their remaining rounds, stack statuses add to their stack count.
- L250-254 `get_status_count(status_id: String) -> int`
- L257-258 `has_status(status_id: String) -> bool`
- L262-266 `clear_statuses() -> void` — Removes every status (used when a unit dies so no badge lingers).
- L276-326 `tick_round_end_statuses() -> Array[Dictionary]` — Runs every active status once, at the end of a round. What a status does comes from its STATUS_DEFS entry (`tick_kind` / `tick_scale` / `tick_amount`), so this…

Private:
- L98-106 `_init`
- L331-335 `_to_string`
- L338-339 `_normalize_status_id`
- L342-349 `_status_def`
- L352-355 `_def_int`
- L358-365 `_def_bool`
- L368-371 `_def_string`
- L374-378 `_entry_count`
- L381-397 `_coerce_int`

Uses: UnitData
Used by: Core/EnemyIntent.gd, Core/GameState.gd, Core/GameUI.gd, Core/Hooks/CombatModifier.gd, Core/Hooks/HookEvent.gd, Core/Hooks/HookPipeline.gd, Core/Hooks/ItemModifier.gd, Core/Hooks/ModifierQuery.gd, Core/Hooks/StatusModifierAdapter.gd, Core/Hooks/UnitValueModifier.gd, Core/Inventory/ItemDefinition.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, Core/Save/RunSaveSerializer.gd, Core/Stage/ImpactPolicy.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineTest.gd, GDTest/ImpactPolicyTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/KitProseFormatterTest.gd, GDTest/MergeDuringSkillPlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SkillCameraTargetsTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/StatusCatalogTest.gd, GDTest/StoneTextTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHealthBarTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitHudReadabilityTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Managers/AudioManager.gd, Managers/DebugCommandRunner.gd, Managers/EventBus.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/BattleStage.gd, Scenes/BattleScene/StageBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/BattleUnit/FloatingCombatText.gd, Scenes/BattleUnit/StatusIconCatalog.gd, Scenes/BattleUnit/UnitHealthBar.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/MoxieOrbUI.gd, Scenes/HUD/TooltipIconCatalog.gd, Scenes/HUD/UnitInspectorChrome.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorVitals.gd, Scenes/HUD/UnitPortraitResolver.gd, Skills/EffectBlock.gd, Skills/KeywordGlossary.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/ItemRules.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

