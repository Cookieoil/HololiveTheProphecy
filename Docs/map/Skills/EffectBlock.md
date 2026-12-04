<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/EffectBlock.gd` — `class_name EffectBlock` extends `SkillEffect`

`652` lines · [back to the map](../../CODEBASE_MAP.md)

> The universal data skill effect component Use configureble resource for all effect scripts Execution pipeline: Phase 1: Resolve Targets Phase 2: Check Condition…

Sections: Shared Enums · Exports · Helpers · Phase 1: Resolve Targets · Phase 2: Check Conditions · Phase 3: Resolve Values · Phase 4: Execute Action · Auto-Generated Description
- L14-23 `enum TargetMode` = NONE
- L26-29 `enum Condition` = NONE
- L32-46 `enum Action` = DEAL_DAMAGE
- L49-59 `enum ValueSource` = CARD_VALUE
- L62-66 `enum CardSelectMode` = PICK_N_CARD
- L69-72 `enum CardModType` = BUFF

Exports:
- L80 `target_mode: TargetMode = TargetMode.NONE`
- L81 `target_count: int = 1`
- L84 `condition: Condition = Condition.NONE`
- L85 `negate_condition: bool = false`
- L88 `action_type: Action = Action.DEAL_DAMAGE`
- L89 `card_select_mode: CardSelectMode = CardSelectMode.PICK_N_CARD`
- L90 `card_mod_type: CardModType = CardModType.BUFF`
- L91 `card_count: int = 1 # For draw_card and auto_top_n`
- L94 `status_id: String`
- L97 `value_source: ValueSource = ValueSource.CARD_VALUE`
- L98 `fixed_amount: int = 0`
- L99 `value_multiplier: int = 1`
- L100 `value_divisor: int = 1`
- L101 `value_offset: int = 0`
- L102 `value_cap: int = -1 # -1 = no cap`
- L105 `store_resolved_value: bool = false`

Public API:
- L198-245 `compute_value_from_inputs(card_val: int, stored_val: int, state: GameState, sample_target: Unit = null, caster: Unit = null) -> int`
- L253-310 `execute(ctx: SkillContext) -> void`
- L594-630 `get_description() -> String`

Private:
- L112-113 `_color_unit`
- L116-174 `_resolve_targets`
- L178-194 `_check_condition`
- L247-249 `_resolve_value`
- L311-335 `_deal_damage`
- L337-356 `_gain_shield`
- L358-376 `_reduce_shield`
- L379-398 `_heal`
- L401-422 `_deal_true_damage`
- L425-431 `_add_bonus`
- L434-444 `_apply_modifier`
- L447-450 `_flash_auto_selected`
- L453-483 `_modify_card`
- L486-501 `_apply_card_mod`
- L504-543 `_discard_card`
- L546-554 `_draw_card`
- L557-560 `_set_next_skill_bonus`
- L563-578 `_apply_status`
- L581-590 `_raise_max_hp`
- L633-650 `_describe_value`

Uses: Card, ColorUtils, GameState, SkillContext, SkillEffect, Unit
Used by: Core/DataLoader.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/CombatDamagePreviewTest.gd, GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, GDTest/UnitHealthBarTest.gd, Skills/CombatDamagePreview.gd, Skills/KeywordGlossary.gd, Skills/SkillPreviewFormatter.gd
Loads: —

