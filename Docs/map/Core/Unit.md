<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Unit.gd` — `class_name Unit` extends `RefCounted`

`396` lines · [back to the map](../../CODEBASE_MAP.md)

> Runtime instance of a unit on the board. Mutable HP/Shield state. This is all just data

Sections: Signals · Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L7 `damaged(hp_lost: int, shield_lost: int)`
- L8 `moxie_changed(current: int, maximum: int)`
- L10 `statuses_changed` — Fired whenever the status dictionary changes (applied / stacked / ticked / cleared).

Constants:
- L23 `COUNT_MODE_DURATION: String = "duration"` — Known buff/debuff definitions keyed by the status id used in skills.json ("apply_status" effects). "count_mode" decides what the icon counter means: duration ->…
- L24 `COUNT_MODE_STACKS: String = "stacks"`
- L25 `DEFAULT_COUNT_MODE: String = COUNT_MODE_STACKS`
- L26 `STATUS_REGENERATION: String = "regeneration"`
- L27 `STATUS_GLOOM: String = "gloom"`
- L28 `REGENERATION_HEAL_PER_TICK: int = 3`
- L29 `GLOOM_DAMAGE_PER_STACK: int = 1`
- L31 `TICK_NONE: String = "none"` — Tick kinds. TICK_NONE is the default, so a counter-only status needs no key.
- L32 `TICK_HEAL: String = "heal"`
- L33 `TICK_DAMAGE: String = "damage"`
- L35 `TICK_SCALE_FLAT: String = "flat"` — How a tick's amount scales: once per round, or once per stack held.
- L36 `TICK_SCALE_PER_STACK: String = "per_stack"`
- L38 `TICK_KINDS: PackedStringArray = [TICK_NONE, TICK_HEAL, TICK_DAMAGE]` — Every value `tick_kind` and `tick_scale` may take, so a test can hold the table to it.
- L39 `TICK_SCALES: PackedStringArray = [TICK_SCALE_FLAT, TICK_SCALE_PER_STACK]`
- L40 `STATUS_DEFS: Dictionary = {`

State:
- L59 `data: UnitData`
- L60 `current_hp: int`
- L61 `max_hp: int`
- L62 `shield: int = 0`
- L63 `moxie: int = 0`
- L64 `max_moxie: int = 20`
- L65 `ult_used_this_turn: bool = false`
- L66 `value_modifier: int`
- L67 `slot_index: int = -1 ## Board position (0,1,2)`
- L68 `is_ally: bool = true`
- L73 `statuses: Dictionary = {}` — Active statuses: status_id (String) -> { "count": int, "count_mode": String, "is_debuff": bool }
- L75 `can_cast_ultimate: bool:`
- L82 `is_dead: bool: #true if hp < = 0, false otherwise`
- L86 `missing_hp: int: #return the unit missing HP from max HP`

Public API:
- L108-116 `gain_moxie(amount: int) -> int`
- L118-121 `consume_moxie() -> void`
- L128-133 `clear_moxie() -> void` — Empties the Moxie gauge and releases the once-per-turn Ultimate lock, without pretending an Ultimate was cast. Used when a unit dies and when the battle ends, s…
- L140-144 `set_moxie(value: int) -> void` — Tester/debug hook: forces the Moxie gauge to `value` and clears the once-per-turn Ultimate lock, so a tester can fire an Ultimate on demand instead of waiting f…
- L151-173 `take_damage(amount: int, ignore_shield: bool = false) -> int` — Absorbs via shield, then applies the remainder to HP. Emits `damaged` after both values have been updated so UnitUI can react (flinch + bar drop). Also fires wh…
- L175-179 `heal(amount: int) -> int` — Capped at max_hp. Returns actual HP restored.
- L180-188 `gain_shield(amount: int) -> int`
- L189-191 `reset_shield() -> void`
- L195-199 `reduce_shield(amount: int) -> int` — Directly reduce shield (e.g. Buff merged skill 1). Can't go below 0.
- L204-206 `deal_true_damage(amount: int) -> int` — Deal damage to HP directly, bypassing shields. Can't go below 0.
- L209-210 `apply_value_modifier(amount: int) -> void` — Modify the value based on the amount
- L213-214 `clear_value_modifier() -> void` — Reset the value modifer to 0
- L218-221 `raise_max_hp(new_max: int) -> void` — raise the unit max HP based on the new max HP
- L227-241 `apply_status(status_id: String, amount: int = 1) -> int` — Applies (or stacks) a status. Duration statuses add to their remaining rounds, stack statuses add to their stack count.
- L245-249 `get_status_count(status_id: String) -> int`
- L252-253 `has_status(status_id: String) -> bool`
- L257-261 `clear_statuses() -> void` — Removes every status (used when a unit dies so no badge lingers).
- L271-322 `tick_round_end_statuses() -> Array[Dictionary]` — Runs every active status once, at the end of a round. What a status does comes from its STATUS_DEFS entry (`tick_kind` / `tick_scale` / `tick_amount`), so this…

Private:
- L96-104 `_init`
- L327-331 `_to_string`
- L335-336 `_normalize_status_id`
- L339-346 `_status_def`
- L349-352 `_def_int`
- L355-362 `_def_bool`
- L365-368 `_def_string`
- L371-375 `_entry_count`
- L378-394 `_coerce_int`

Uses: UnitData
Used by: Core/EnemyIntent.gd, Core/GameState.gd, Core/GameUI.gd, Core/Hooks/CombatModifier.gd, Core/Hooks/HookEvent.gd, Core/Hooks/HookPipeline.gd, Core/Hooks/ItemModifier.gd, Core/Hooks/ModifierQuery.gd, Core/Hooks/StatusModifierAdapter.gd, Core/Hooks/UnitValueModifier.gd, Core/Inventory/ItemDefinition.gd, Core/Inventory/StoneRunner.gd, Core/Inventory/StoneText.gd, Core/Save/RunSaveSerializer.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitHitTestTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/StatusCatalogTest.gd, GDTest/StoneTextTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHealthBarTest.gd, Managers/AudioManager.gd, Managers/DebugCommandRunner.gd, Managers/EventBus.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleUnit/StatusIconCatalog.gd, Scenes/BattleUnit/UnitHealthBar.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/AllyKitHitTest.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/MoxieOrbUI.gd, Scenes/HUD/TooltipIconCatalog.gd, Skills/EffectBlock.gd, Skills/KeywordGlossary.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/ItemRules.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

