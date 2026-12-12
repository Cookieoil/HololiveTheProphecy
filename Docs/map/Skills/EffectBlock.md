<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/EffectBlock.gd` — `class_name EffectBlock` extends `SkillEffect`

`652` lines · [back to the map](../../CODEBASE_MAP.md)

> The universal data skill effect component Use configureble resource for all effect scripts Execution pipeline: Phase 1: Resolve Targets Phase 2: Check Condition…

Sections: Shared Enums · Exports · Helpers · Phase 1: Resolve Targets · Phase 2: Check Conditions · Phase 3: Resolve Values · Phase 4: Execute Action · Auto-Generated Description
- L14-23 `enum TargetMode` = NONE, CACHED
- L26-29 `enum Condition` = NONE
- L32-46 `enum Action` = DEAL_DAMAGE
- L49-59 `enum ValueSource` = CARD_VALUE
- L62-66 `enum CardSelectMode` = PICK_N_CARD
- L69-72 `enum CardModType` = BUFF

Exports:
- L78 `target_mode: TargetMode = TargetMode.NONE`
- L79 `target_count: int = 1`
- L82 `condition: Condition = Condition.NONE`
- L83 `negate_condition: bool = false`
- L86 `action_type: Action = Action.DEAL_DAMAGE`
- L87 `card_select_mode: CardSelectMode = CardSelectMode.PICK_N_CARD`
- L88 `card_mod_type: CardModType = CardModType.BUFF`
- L89 `card_count: int = 1 # For draw_card and auto_top_n`
- L92 `status_id: String`
- L95 `value_source: ValueSource = ValueSource.CARD_VALUE`
- L96 `fixed_amount: int = 0`
- L97 `value_multiplier: int = 1`
- L98 `value_divisor: int = 1`
- L99 `value_offset: int = 0`
- L100 `value_cap: int = -1 # a negative value disables the cap`
- L103 `store_resolved_value: bool = false`

Public API:
- L198-245 `compute_value_from_inputs(card_val: int, stored_val: int, state: GameState, sample_target: Unit = null, caster: Unit = null) -> int`
- L253-307 `execute(ctx: SkillContext) -> void`
- L594-630 `get_description() -> String`

Private:
- L108-109 `_color_unit`
- L112-174 `_resolve_targets`
- L178-194 `_check_condition`
- L247-249 `_resolve_value`
- L308-335 `_deal_damage`
- L337-355 `_gain_shield`
- L357-374 `_reduce_shield`
- L377-396 `_heal`
- L399-421 `_deal_true_damage`
- L424-430 `_add_bonus`
- L433-443 `_apply_modifier`
- L446-449 `_flash_auto_selected`
- L452-482 `_modify_card`
- L485-500 `_apply_card_mod`
- L503-542 `_discard_card`
- L545-554 `_draw_card`
- L557-560 `_set_next_skill_bonus`
- L563-578 `_apply_status`
- L581-590 `_raise_max_hp`
- L633-650 `_describe_value`

Uses: Card, ColorUtils, GameState, HookEvent, ModifierQuery, SkillContext, SkillEffect, Unit
Used by: Core/DataLoader.gd, Core/Stage/CameraChoreography.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/CameraChoreographyTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HookPipelineTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/SkillCameraTargetsTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Skills/KeywordGlossary.gd, Skills/SkillPreviewFormatter.gd
Loads: —

