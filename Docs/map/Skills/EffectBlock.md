<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/EffectBlock.gd` — `class_name EffectBlock` extends `SkillEffect`

`647` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L195-240 `compute_value_from_inputs(card_val: int, stored_val: int, state: GameState, sample_target: Unit = null, caster: Unit = null) -> int`
- L248-302 `execute(ctx: SkillContext) -> void`
- L589-625 `get_description() -> String`

Private:
- L108-109 `_color_unit`
- L112-171 `_resolve_targets`
- L175-191 `_check_condition`
- L242-244 `_resolve_value`
- L303-330 `_deal_damage`
- L332-350 `_gain_shield`
- L352-369 `_reduce_shield`
- L372-391 `_heal`
- L394-416 `_deal_true_damage`
- L419-425 `_add_bonus`
- L428-438 `_apply_modifier`
- L441-444 `_flash_auto_selected`
- L447-477 `_modify_card`
- L480-495 `_apply_card_mod`
- L498-537 `_discard_card`
- L540-549 `_draw_card`
- L552-555 `_set_next_skill_bonus`
- L558-573 `_apply_status`
- L576-585 `_raise_max_hp`
- L628-645 `_describe_value`

Uses: Card, ColorUtils, GameState, HookEvent, ModifierQuery, SkillContext, SkillEffect, Unit
Used by: Core/DataLoader.gd, Core/Stage/CameraChoreography.gd, GDTest/AllyKitTest.gd, GDTest/BattleEndTest.gd, GDTest/CameraChoreographyTest.gd, GDTest/DeterminismTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/HookPipelineTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/SkillCameraTargetsTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Skills/KeywordGlossary.gd, Skills/SkillPreviewFormatter.gd
Loads: —

