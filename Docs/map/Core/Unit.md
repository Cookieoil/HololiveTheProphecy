<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Unit.gd` — `class_name Unit` extends `RefCounted`

`381` lines · [back to the map](../../CODEBASE_MAP.md)

> Runtime instance of a unit on the board. Mutable HP/Shield state. This is all just data

Sections: Signals · Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L7 `damaged(hp_lost: int, shield_lost: int)`
- L8 `moxie_changed(current: int, maximum: int)`
- L10 `statuses_changed` — Fired whenever the status dictionary changes (applied / stacked / ticked / cleared).

Constants:
- L19 `COUNT_MODE_DURATION: String = "duration"` — Known buff/debuff definitions keyed by the status id used in skills.json ("apply_status" effects). "count_mode" decides what the icon counter means: duration ->…
- L20 `COUNT_MODE_STACKS: String = "stacks"`
- L21 `DEFAULT_COUNT_MODE: String = COUNT_MODE_STACKS`
- L22 `STATUS_REGENERATION: String = "regeneration"`
- L23 `STATUS_GLOOM: String = "gloom"`
- L24 `REGENERATION_HEAL_PER_TICK: int = 3`
- L25 `GLOOM_DAMAGE_PER_STACK: int = 1`
- L26 `STATUS_DEFS: Dictionary = {`

State:
- L41 `data: UnitData`
- L42 `current_hp: int`
- L43 `max_hp: int`
- L44 `shield: int = 0`
- L45 `moxie: int = 0`
- L46 `max_moxie: int = 20`
- L47 `ult_used_this_turn: bool = false`
- L48 `value_modifier: int`
- L49 `slot_index: int = -1 ## Board position (0,1,2)`
- L50 `is_ally: bool = true`
- L55 `statuses: Dictionary = {}` — Active statuses: status_id (String) -> { "count": int, "count_mode": String, "is_debuff": bool }
- L57 `can_cast_ultimate: bool:`
- L64 `is_dead: bool: #true if hp < = 0, false otherwise`
- L68 `missing_hp: int: #return the unit missing HP from max HP`

Public API:
- L90-98 `gain_moxie(amount: int) -> int`
- L100-103 `consume_moxie() -> void`
- L110-115 `clear_moxie() -> void` — Empties the Moxie gauge and releases the once-per-turn Ultimate lock, without pretending an Ultimate was cast. Used when a unit dies and when the battle ends, s…
- L122-126 `set_moxie(value: int) -> void` — Tester/debug hook: forces the Moxie gauge to `value` and clears the once-per-turn Ultimate lock, so a tester can fire an Ultimate on demand instead of waiting f…
- L133-155 `take_damage(amount: int, ignore_shield: bool = false) -> int` — Absorbs via shield, then applies the remainder to HP. Emits `damaged` after both values have been updated so UnitUI can react (flinch + bar drop). Also fires wh…
- L157-161 `heal(amount: int) -> int` — Capped at max_hp. Returns actual HP restored.
- L162-170 `gain_shield(amount: int) -> int`
- L171-173 `reset_shield() -> void`
- L177-181 `reduce_shield(amount: int) -> int` — Directly reduce shield (e.g. Buff merged skill 1). Can't go below 0.
- L186-188 `deal_true_damage(amount: int) -> int` — Deal damage to HP directly, bypassing shields. Can't go below 0.
- L191-192 `apply_value_modifier(amount: int) -> void` — Modify the value based on the amount
- L195-196 `clear_value_modifier() -> void` — Reset the value modifer to 0
- L200-203 `raise_max_hp(new_max: int) -> void` — raise the unit max HP based on the new max HP
- L209-223 `apply_status(status_id: String, amount: int = 1) -> int` — Applies (or stacks) a status. Duration statuses add to their remaining rounds, stack statuses add to their stack count.
- L227-231 `get_status_count(status_id: String) -> int`
- L234-235 `has_status(status_id: String) -> bool`
- L239-243 `clear_statuses() -> void` — Removes every status (used when a unit dies so no badge lingers).
- L251-307 `tick_round_end_statuses() -> Array[Dictionary]` — Runs every active status once, at the end of a round. "duration" statuses fire their effect then lose 1 round (expiring at 0), "stacks" statuses fire their effe…

Private:
- L78-86 `_init`
- L312-316 `_to_string`
- L320-321 `_normalize_status_id`
- L324-331 `_status_def`
- L334-337 `_def_int`
- L340-347 `_def_bool`
- L350-353 `_def_string`
- L356-360 `_entry_count`
- L363-379 `_coerce_int`

Uses: UnitData
Used by: Core/EnemyIntent.gd, Core/GameState.gd, Core/GameUI.gd, Core/Telemetry/TelemetryDecision.gd, Core/Telemetry/TelemetrySchema.gd, GDTest/AccessibilityProfileCoverageTest.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/EnemyUltAuraTest.gd, GDTest/SkillContextFactoryTest.gd, GDTest/StatusCatalogTest.gd, GDTest/TelemetryDecisionTest.gd, GDTest/TelemetryTest.gd, GDTest/TooltipIconCatalogTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHealthBarTest.gd, Managers/AudioManager.gd, Managers/DebugCommandRunner.gd, Managers/EventBus.gd, Managers/GameManager.gd, Managers/SkillContextFactory.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleUnit/StatusIconCatalog.gd, Scenes/BattleUnit/UnitHealthBar.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Scenes/BattleUnit/UnitUI.gd, Scenes/Cards/HandBar.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/MoxieOrbUI.gd, Scenes/HUD/TooltipIconCatalog.gd, Skills/EffectBlock.gd, Skills/SkillContext.gd, Skills/SkillPreviewFormatter.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

